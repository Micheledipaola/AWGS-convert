"""model.py - a reference writer of Word 97 and Excel 97 files, in Python: the
Apple IIgs program must make the same bytes (compare.py).
MIT License - (C) 2026 Michele Di Paola"""
import os, struct, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'tools'))
from office import *

def pad(b, n): return b + bytes(-len(b) % n)

def compound(directory, streams):
    """streams: (index in the directory, bytes). Directory after them, then FAT"""
    d, fat, body = bytearray(directory), [], b''
    def chain(n):
        s = len(fat); fat.extend(range(s + 1, s + n)); fat.append(END); return s
    for i, b in streams:
        b = pad(b.ljust(4096, b'\0'), 512)
        struct.pack_into('<II', d, i * 128 + D_START, chain(len(b) // 512), len(b))
        body += b
    dirsect = chain(1)
    n = 1
    while n * 128 < len(fat) + n: n += 1
    first = len(fat)
    fat += [FATSECT] * n
    f = u32(*fat); f += b'\xFF' * (-len(f) % 512)
    h = bytearray(cfb_header())
    struct.pack_into('<II', h, CFB_NFAT, n, dirsect)
    for i in range(n): struct.pack_into('<I', h, CFB_DIFAT + 4 * i, first + i)
    return bytes(h) + body + bytes(d) + f

def doc(chars, par = 1, paper = 'A4'):
    """chars: (character of Windows, style); 13 a paragraph, 12 a new page"""
    text, runs, ends, brk, openp, cur = bytearray(), [], [], 0, 0, None
    def endp():
        nonlocal brk, openp
        text.append(13); ends.append((FCMIN + len(text), brk)); brk = openp = 0
    for c, s in chars:
        s &= 0xC7
        if s != cur:
            cur = s; runs.append((FCMIN + len(text), s))
        if c == 13: endp()
        elif c == 12:
            if openp: endp()
            brk = 1
        else: text.append(c); openp = 1
    if openp or brk or not ends: endp()
    end = FCMIN + len(text)
    runs = [(a, b, s) for (a, s), (b, _) in zip(runs, runs[1:] + [(end, 0)]) if b > a]
    if not runs: runs = [(FCMIN, end, 0)]
    w = pad(bytes(FCMIN) + text, 512)
    def pages(items, per, make):
        nonlocal w
        fc, pn = [], []
        for i in range(0, len(items), per):
            fc.append(items[i][0]); pn.append(len(w) // 512)
            w += make(items[i:i + per])
        return u32(*fc, end) + u32(*pn)
    def chpx(p):
        n = len(p); b = bytearray(512); b[511] = n
        struct.pack_into('<%dI' % (n + 1), b, 0, *[r[0] for r in p], p[-1][1])
        for i, (_, _, s) in enumerate(p):
            g = b''
            if s & 1: g += b'\x35\x08\x01'
            if s & 2: g += b'\x36\x08\x01'
            if s & 4: g += b'\x3E\x2A\x01'
            if s & 0x40: g += b'\x48\x2A\x01'
            elif s & 0x80: g += b'\x48\x2A\x02'
            if g:
                at = 136 + 14 * i
                b[4 * (n + 1) + i] = at // 2
                b[at:at + 1 + len(g)] = bytes([len(g)]) + g
        return bytes(b)
    def papx(p):
        n = len(p); b = bytearray(512); b[511] = n
        struct.pack_into('<%dI' % (n + 1), b, 0, *[r[0] for r in p], p[-1][1])
        for i, (_, _, k) in enumerate(p):
            if k:
                b[4 * (n + 1) + 13 * i] = 252
                b[504:510] = b'\x03\0\0\x07\x24\x01'
        return bytes(b)
    bc = pages(runs, 26, chpx)
    pars = [(a, b, k) for a, (b, k) in zip([FCMIN] + [e for e, _ in ends], ends)]
    bp = pages(pars, 29, papx)
    fcsepx = len(w); w += pad(sepx(paper), 512)
    ccp = len(text)
    parts = [('stsh', SHEETS[1 if par else 0]), ('dop', dop()), ('ffn', fonts()),
             ('sed', u32(0, ccp) + u16(0) + u32(fcsepx) + u16(0) + u32(FREE)),
             ('clx', b'\x02' + u32(16) + u32(0, ccp) + u16(0) + u32(FCMIN * 2 | 0x40000000) + u16(0)),
             ('chpx', bc), ('papx', bp)]
    f, t = bytearray(fib()), b''
    for k, b in parts:
        struct.pack_into('<II', f, F_FCLCB + 8 * FC[k], len(t), len(b)); t = pad(t + b, 4)
    struct.pack_into('<I', f, F_MAC, end)
    struct.pack_into('<I', f, F_CCP, ccp)
    w = w.ljust(4096, b'\0')
    struct.pack_into('<I', f, F_CBMAC, len(w))
    return compound(DOCDIR, [(1, bytes(f) + w[len(f):]), (2, t)])

def ustr(s):
    """a string: 1 byte for each character, or 2 if one is over 255"""
    n = u16(len(s))
    if all(ord(c) < 256 for c in s): return n + b'\0' + s.encode('latin-1')
    return n + b'\1' + s.encode('utf-16-le')

def xls(cells, widths = {}, name = 'Sheet1'):
    """cells: (row, column, kind, value, xf[, result]); kind 's' a text, 'n' a
    number, 'f' a formula: value = tokens, result a number (8 bytes) or a text"""
    g = xls_globals()
    st = [c[3] for c in cells if c[2] == 's']
    nm = ustr(name)[2:]
    lb = len(g) + 4; g += rec(0x85, u32(0) + u16(0) + bytes([len(name)]) + nm)
    r, first = u32(len(st), len(st)), True
    for s in st:
        b = ustr(s)
        if len(r) + len(b) > 8192:
            g += rec(0xFC if first else 0x3C, r); r, first = b'', False
        r += b
    g += rec(0xFC if first else 0x3C, r) + rec(0x0A, b'')
    g = g[:lb] + u32(len(g)) + g[lb + 4:]
    o = SHEET_BOF
    for c in sorted(widths): o += rec(0x7D, u16(c, c, widths[c] * 256 + 183, 15, 0, 0))
    rows = max([c[0] for c in cells], default = -1) + 1; cols = max([c[1] for c in cells], default = -1) + 1
    o += rec(0x200, u32(0, rows) + u16(0, cols, 0))
    i = 0
    for c in cells:
        h = u16(c[0], c[1], c[4])
        if c[2] == 's': o += rec(0xFD, h + u32(i)); i += 1
        elif c[2] == 'n': o += rec(0x203, h + c[3])
        else:
            t = isinstance(c[5], str)
            v = b'\0' * 6 + b'\xFF\xFF' if t else c[5]
            o += rec(0x06, h + v + u16(2) + u32(0) + u16(len(c[3])) + c[3])
            if t: o += rec(0x207, ustr(c[5]))
    return compound(XLSDIR, [(1, g + o + WINDOW2)])

if __name__ == '__main__':
    out = sys.argv[1]
    d = lambda x: struct.pack('<d', x)
    ch = []
    def put(s, k = 0): ch.extend((b, k) for b in s.encode('cp1252'))
    put('Titolo in neretto\r', 1); put('normale, '); put('corsivo', 2); put(' e '); put('sottolineato\r', 4)
    put('E=mc'); put('2', 0x40); put(' H'); put('2', 0x80); put('O – “perché” €\r\r\x0cPagina due\ttab\r')
    for i in range(200): put('Paragrafo %d ' % i, i & 1); put('fine\r')
    open(out + '/a.doc', 'wb').write(doc(ch)); open(out + '/b.doc', 'wb').write(doc([]))
    cs = [(0, 0, 's', 'Città', 19), (0, 1, 's', 'Prezzo €', 22), (1, 0, 's', 'Roma', 15), (1, 1, 'n', d(12.5), 25 + 8 + 2),
          (2, 1, 'n', d(1234.5), 25 + 16 + 2), (3, 1, 'f', bytes.fromhex('25 0100 0200 01C0 01C0 22 01 0400'), 25 + 2, d(1247)),
          (4, 0, 'f', bytes.fromhex('17 02 00') + b'ab' + bytes.fromhex('17 02 00') + b'cd' + b'\x08', 15, 'abcd'),
          (5, 0, 'n', d(43895), 24), (6, 0, 's', '-', 23)]
    cs += [(r, c, 's', 'cella %d,%d %s' % (r, c, 'x' * (r % 90)), 15) for r in range(7, 400) for c in range(3)]
    open(out + '/a.xls', 'wb').write(xls(cs, {0: 20, 1: 12}))
