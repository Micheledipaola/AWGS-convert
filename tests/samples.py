"""samples.py - the test files, made from one description: a text with styles,
written in each DOS format, and tables with formulas. (Not saved by the DOS
programs: made after their descriptions.) MIT License - (C) 2026 Michele Di Paola"""
import struct

B, I, U, SUP, SUB = 1, 2, 4, 0x40, 0x80
# (text, style); \n a paragraph, \f a new page, \t a tab
STYLED = [('Titolo in neretto', B), ('\nNormale, ', 0), ('corsivo', I), (' e ', 0), ('sottolineato', U),
          (' e ', 0), ('tutti e tre', B | I | U), ('.\nE=mc', 0), ('2', SUP), (' e H', 0), ('2', SUB),
          ('O.\n\nCittà, perché, così, più: è già qui.\n\fPagina due\tdopo il tab\n', 0)]
STYLED += [x for i in range(300) for x in (('Paragrafo %d ' % i, (0, B, I, U)[i % 4]), ('continua fino alla fine.\n', 0))]
NOITALIC = [(t, s & ~I) for t, s in STYLED]
TEACH = [(t.replace('\f', '\n'), s & 7) for t, s in STYLED]        # (no pages)
ASCII = [(''.join({'à': "a'", 'é': "e'", 'è': "e'", 'ì': "i'", 'ò': "o'", 'ù': "u'"}.get(c, c) for c in t), s) for t, s in NOITALIC]
HALF = [('Mezzo: ½.\n', 0)]
PLAIN = [('Riga uno: città, perché, così.\n\nPrezzo: 12,50 £ «virgolette» ñ ü ß\n\tdopo il tab\n', 0),
         ('\fPagina nuova\nultima riga\n', 0)]
LONG = [('%05d una riga lunga di testo normale, per riempire molti settori: città.\n' % i, 0) for i in range(9000)]

def plain(doc, enc, eol = b'\r\n'):
    return ''.join(t for t, _ in doc).encode(enc).replace(b'\n', eol)

def coded(doc, char, on, off):
    """each style that begins or ends: on(bit), off(bit); char(c) -> bytes"""
    o, cur = b'', 0
    for t, s in doc:
        for b in (SUB, SUP, U, I, B):
            if cur & b and not s & b: o += off(b)
        for b in (B, I, U, SUP, SUB):
            if s & b and not cur & b: o += on(b)
        cur = s
        o += b''.join(char(c) for c in t)
    return o

def rtf(doc):
    w = {B: ('b', 'b0'), I: ('i', 'i0'), U: ('ul', 'ulnone'), SUP: ('super', 'nosupersub'), SUB: ('sub', 'nosupersub')}
    def ch(c):
        if c in '\n\f\t': return {'\n': b'\\par\r\n', '\f': b'\\page ', '\t': b'\\tab '}[c]
        if c in '\\{}': return b'\\' + c.encode()
        return c.encode() if ord(c) < 128 else b"\\'%02x" % c.encode('cp1252')[0]
    return (rb'{\rtf1\ansi\ansicpg1252\deff0{\fonttbl{\f0\froman Times New Roman;}}{\info{\title Non testo}}\f0\fs24 '
            + coded(doc, ch, lambda b: b'\\' + w[b][0].encode() + b' ', lambda b: b'\\' + w[b][1].encode() + b' ') + b'}')

def wordstar(doc, new):
    """3 and 4 ($20 with bit 7 at the ends of the words), or 5 to 7"""
    code = {B: b'\x02', I: b'\x19', U: b'\x13', SUP: b'\x14', SUB: b'\x16'}
    def ch(c):
        if c == '\n': return b'\r\n'
        if c == '\f': return b'.pa\r\n'
        if ord(c) > 127: return b'\x1b' + c.encode('cp437') + b'\x1c'
        return c.encode()
    d = bytearray(coded(doc, ch, code.get, code.get))
    if not new:
        for i in range(len(d) - 1):
            if chr(d[i]).isalpha() and d[i + 1] == 32: d[i] |= 0x80
        return bytes(d) + b'\x1a' * (-len(d) % 128)
    h = b'\0' + b'\x50' + bytes(120)
    return b'\x1d\x7d\0' + h + b'\x7d\0\x1d' + bytes(d) + b'\x1a'

WP5CH = {'à': 33, 'è': 47, 'é': 41, 'ì': 55, 'ù': 73, 'ò': 65}      # character set 1
def wp5(doc):
    att = {B: 12, I: 8, U: 14, SUP: 5, SUB: 6}
    def ch(c):
        if c in WP5CH: return bytes([0xC0, WP5CH[c], 1, 0xC0])
        return {'\n': b'\n', '\f': b'\x0c', '\t': bytes([0xC1, 0, 0, 0, 0, 0, 0, 0, 0xC1])}.get(c) or c.encode()
    body = coded(doc, ch, lambda b: bytes([0xC3, att[b], 0xC3]), lambda b: bytes([0xC4, att[b], 0xC4]))
    font = bytes([0xD1, 1, 6, 0]) + b'FONTNO' + bytes([6, 0, 1, 0xD1])[:0]
    return b'\xffWPC' + struct.pack('<I', 16 + 8) + bytes([1, 10, 0, 1]) + bytes(4) + b'prefix..' + body

def wp4(doc):
    on = {B: b'\x9d', I: b'\xb2', U: b'\x94'}; off = {B: b'\x9c', I: b'\xb3', U: b'\x95'}
    o, cur = b'', 0
    for t, s in doc:
        for b in (U, I, B):
            if cur & b and not s & b: o += off[b]
        for b in (B, I, U):
            if s & b and not cur & b: o += on[b]
        cur = s
        for c in t:
            if s & SUP: o += b'\xbc'
            if s & SUB: o += b'\xbd'
            o += b'\xe1' + c.encode('cp437') + b'\xe1' if ord(c) > 127 else c.encode()
    return o

# ---- tables ----
CSV = ('Nome;Quantità;Prezzo;Codice;Nota\r\nMela;12;1,50;00123;"dice ""ciao""; e va"\r\nPera;-3;1.234,50;39061234567;\r\n'
       '"su due\r\nrighe";0;0,005;1E3;€\r\n')
CSV_CELLS = {(0, 0): 'Nome', (0, 1): 'Quantità', (0, 2): 'Prezzo', (0, 3): 'Codice', (0, 4): 'Nota', (1, 0): 'Mela', (1, 1): 12.0, (1, 2): 1.5,
             (1, 3): '00123', (1, 4): 'dice "ciao"; e va', (2, 0): 'Pera', (2, 1): -3.0, (2, 2): 1234.5, (2, 3): 39061234567.0,
             (3, 1): 0.0, (3, 2): .005}
BIG = '\r\n'.join('%d,riga numero %d %s,%d.25' % (i, i, 'abcdefghij' * (i % 7), i * 3) for i in range(6000)) + '\r\n'

def dbf():
    f = [('NOME', 'C', 12, 0), ('QUANTI', 'N', 8, 2), ('DATA', 'D', 8, 0), ('OK', 'L', 1, 0)]
    r = [(' ', 'Città', '12.50', '20261224', 'T'), ('*', 'Tolto', '1', '20200101', 'F'), (' ', 'Però', '-3.00', '19000105', 'F'),
         (' ', 'Vuoto', '', '', '?')]
    n = sum(x[2] for x in f) + 1
    o = struct.pack('<4BIHH20x', 3, 126, 12, 27, len(r), 32 * len(f) + 33, n)
    for a, t, l, d in f: o += a.encode().ljust(11, b'\0') + t.encode() + bytes(4) + bytes([l, d]) + bytes(14)
    o += b'\r'
    for x in r:
        o += x[0].encode()
        for (a, t, l, d), v in zip(f, x[1:]):
            v = v.encode('cp850'); o += v.rjust(l) if t == 'N' else v.ljust(l)
    return o + b'\x1a'
DBF_CELLS = {(0, 0): 'NOME', (0, 1): 'QUANTI', (0, 2): 'DATA', (0, 3): 'OK', (1, 0): 'Città', (1, 1): 12.5, (1, 2): 46380.0,
             (2, 0): 'Però', (2, 1): -3.0, (2, 2): 5.0, (3, 0): 'Vuoto'}

class Lotus:
    """a WK1; formulas in reverse Polish from a small notation"""
    OP = {'+': 9, '-': 10, '*': 11, '/': 12, '^': 13, '=': 14, '<>': 15, '<=': 16, '>=': 17, '<': 18, '>': 19, '#and#': 20, '#or#': 21,
          'not': 22, 'neg': 8, '()': 4, '&': 0x18, 'na': 0x1F, 'abs': 0x21, 'int': 0x22, 'sqrt': 0x23, 'pi': 0x26, 'mod': 0x2F, 'date': 0x36,
          'pmt': 0x38, 'pv': 0x39, 'fv': 0x3A, 'if': 0x3B, 'year': 0x3E, 'round': 0x3F, 'sum': 0x50, 'avg': 0x51, 'count': 0x52, 'min': 0x53,
          'max': 0x54, 'vlookup': 0x55, 'npv': 0x56, 'var': 0x57, 'std': 0x58, 'irr': 0x59, 'choose': 0x30, 'length': 0x46,
          'upper': 0x67, 'left': 0x69, 'repeat': 0x66}
    def __init__(s): s.b = struct.pack('<HHH', 0, 2, 0x406)
    def rec(s, t, d): s.b += struct.pack('<HH', t, len(d)) + d
    def width(s, c, w): s.rec(8, struct.pack('<HB', c, w))
    def num(s, r, c, v, f = 0xFF): s.rec(14, struct.pack('<BHHd', f, c, r, v))
    def int(s, r, c, v, f = 0xFF): s.rec(13, struct.pack('<BHHh', f, c, r, v))
    def text(s, r, c, v): s.rec(15, struct.pack('<BHH', 0xFF, c, r) + v.encode('cp850') + b'\0')
    def formula(s, r, c, v, items, f = 0xFF):
        o = b''
        def ref(a):
            col, row = ord(a[0]) - 65, int(a[1:]) - 1
            return struct.pack('<HH', (col - c) & 0x3FFF | 0x8000, (row - r) & 0x3FFF | 0x8000)
        for x in items:
            if isinstance(x, int): o += struct.pack('<Bh', 5, x)
            elif isinstance(x, float): o += struct.pack('<Bd', 0, x)
            elif x[0] == '"': o += b'\6' + x[1:].encode('cp850') + b'\0'
            elif x[0] == '$': o += b'\1' + struct.pack('<HH', ord(x[1]) - 65, int(x[2:]) - 1)
            elif ':' in x: a, b = x.split(':'); o += b'\2' + ref(a) + ref(b)
            elif x[0].isupper(): o += b'\1' + ref(x)
            elif '/' in x and x != '/': n, k = x.split('/'); o += bytes([s.OP[n], int(k)])
            else: o += bytes([s.OP[x]])
        o += b'\3'
        if isinstance(v, str):
            s.rec(16, struct.pack('<BHH', f, c, r) + bytes(6) + b'\xff\xff' + struct.pack('<H', len(o)) + o)
            s.rec(0x33, struct.pack('<BHH', f, c, r) + v.encode('cp850') + b'\0')
        else: s.rec(16, struct.pack('<BHHdH', f, c, r, v, len(o)) + o)
    def end(s): s.rec(1, b''); return s.b

def lotus():
    """the file, its cells {(row, column): value}, how many formulas become values"""
    w = Lotus(); cells = {}
    w.width(0, 20); w.width(3, 12)
    for c, t in enumerate(["'Città", '"Destra', '^Centro', "'Risultato"]): w.text(0, c, t); cells[0, c] = t[1:]
    v = [10, 20.5, -30, 40, 5.25]
    for i, x in enumerate(v):
        w.num(i + 1, 1, x, 0x02); cells[i + 1, 1] = x
        w.int(i + 1, 2, i * 7 + 1, 0x90 >> 4 | 0x40); cells[i + 1, 2] = i * 7 + 1
    w.num(6, 1, .125, 0x31); cells[6, 1] = .125
    w.num(6, 2, 46380, 0x72); cells[6, 2] = 46380
    pmt = lambda p, i, n: p * i / (1 - (1 + i) ** -n)
    F = [(['B2:B6', 'sum/1'], sum(v)), (['B2:B6', 'C2', 'avg/2'], (sum(v) + 1) / 6), (['B2:B6', 'max/1'], 40), (['B2:B6', 'min/1'], -30),
         (['B2:B6', 'count/1'], 5), (['B2', 'B3', '+', '()', 2, '*'], 61), (['B2', 'neg', 2, '^'], None), (['B2', 'B4', '>', '"sì', '"no', 'if'], 'sì'),
         (['B2:B6', 'var/1'], 0), (['B2:B6', 'std/1'], 0), ([1000, .01, 12, 'pmt'], pmt(1000, .01, 12)), ([100, .01, 12, 'pv'], 100 * (1 - 1.01 ** -12) / .01),
         ([100, .01, 12, 'fv'], 100 * (1.01 ** 12 - 1) / .01), (['B3', 'int'], 20), (['B3', 3, 'mod'], 2.5), ([2.345, 2, 'round'], 2.35),
         (['$B2', '$C3', '*'], 80), ([126, 12, 24, 'date'], 46380), (['C6', 'B2:C6', 1, 'vlookup'], None), (['"ab', '"cd', '&'], 'abcd'),
         ([1, '"uno', '"due', '"tre', 'choose/4'], 'due'), (['B2', 0, '>', 'B3', 0, '<', '#or#', 'not'], 0), (['"città', 'length'], 5),
         ([.1, 'B2:B6', 'npv'], sum(x / 1.1 ** (i + 1) for i, x in enumerate(v))), (['pi', 2, '*', '()', 3, '/'], 2 * 3.141592653589793 / 3)]
    m = sum(v) / 5; F[8] = (F[8][0], sum((x - m) ** 2 for x in v) / 5); F[9] = (F[9][0], F[8][1] ** .5)
    F[6] = (F[6][0], -100.0); F[18] = (['B2', 'B2:C6', 1, 'vlookup'], 1)
    F[6] = (['B2', 2, '^', 'neg'], -100.0)
    for i, (f, x) in enumerate(F):
        w.formula(i + 1, 3, x, f, 0x72 if 'date' in f else 0x02 if i < 2 else 0xFF); cells[i + 1, 3] = x
    return w.end(), cells, 1                # (@CHOOSE)

def lotus_long():
    """formulas as long as the converter's buffers, and longer"""
    w = Lotus(); w.num(0, 0, 1.5); cells = {(0, 0): 1.5}
    for i, n in enumerate((20, 40, 43, 44, 50, 54, 55, 60, 72, 73, 74, 90, 120, 200)):
        w.formula(i + 1, 0, 1.5 * (n + 1), ['A1'] + ['A1', '+'] * n); cells[i + 1, 0] = 1.5 * (n + 1)
    return w.end(), cells
