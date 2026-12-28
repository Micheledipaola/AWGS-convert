"""gss.py - AppleWorks GS spreadsheets for the tests (docs/awgs-ss.md): cells(data)
gives {(row, column): (value, formula or None, flags, decimals)}, from 0, and
checks that every length and place in the file is right; wrong(got, want) and
excel(data, FILE.xls) say what is not as it should be.
MIT License - (C) 2026 Michele Di Paola"""
import struct, sys
W = lambda d, o: struct.unpack_from('<H', d, o)[0]
L = lambda d, o: struct.unpack_from('<I', d, o)[0]
OPS = {0x60: '&', 0x61: '^', 0x62: '|', 0x63: '~', 0x64: '*', 0x65: '+', 0x66: '=', 0x67: '-', 0x68: '<>', 0x69: '/', 0x6A: '-', 0x6B: '>', 0x6C: '>=', 0x6D: '<=', 0x6E: '<'}
FUNS = dict(zip(range(0x08, 0x4B), 'Frac Inf Abs Exp ? ? Int Ln Log Mod Round Sign Sqrt Average Count Max Min Product Random Stdev Sum Var Acos Asin Atan '
    'Cos Deg Pi Rad Sin Tan FV Irr Npv Pmt PV Rate Term And False If IsBlank IsEmpty IsError IsNA IsNumber IsText Not Or True Concat '
    'Len Lower Null Position Proper SubStr Upper Asc Char String Val Alert Choose Error ? NA'.split()))
ALONE = 0x0D, 0x23, 0x2F, 0x39, 0x48, 0x4A

def number(b):
    m = int.from_bytes(b[:8], 'little'); e = W(b, 8); s = -1 if e & 0x8000 else 1; e &= 0x7FFF
    return s * (float('inf') if e == 0x7FFF else m * 2.0 ** (e - 16446))

def ref(d, o, row, col):
    f = d[o]; r, c = W(d, o + 1), W(d, o + 3); assert f & 0x70 == 0
    r = r - 1 if f & 2 else row + r if f & 1 else row - r; c = c - 1 if f & 8 else col + c if f & 4 else col - c
    assert 0 <= r < 9999 and 0 <= c < 702, (r, c)
    n = (chr(64 + c // 26) if c > 25 else '') + chr(65 + c % 26)
    return '$' * bool(f & 8) + n + '$' * bool(f & 2) + str(r + 1)

def formula(d, row, col):
    code, con = W(d, 0), W(d, 2); refs = (con - 4) // 5; assert (con - 4) % 5 == 0 and code >= con; p = code; out = ''; nest = []; jumps = []
    seen = 0; odd = False                   # (the look-ups and the dates are not written)
    while d[p]:
        t = d[p]; p += 1
        if t in (1, 2, 5, 8, 9): w = W(d, p); p += 2
        if t in jumps: pass
        if t == 1: assert w == 4 + 5 * seen; out += ref(d, w, row, col); seen += 1
        elif t == 5: assert w == 4 + 5 * seen and d[w] & 0x80; out += ref(bytes([d[w] & 0x7F]) + d[w + 1:w + 5], 0, row, col) + '.' + ref(d, w + 5, row, col); seen += 2
        elif t == 2:
            o = con + w; s = d[o + 11:o + 11 + d[o + 10]].decode(); x = float(s[:-1]) / 100 if s[-1] == '%' else float(s); assert abs(x - number(d[o:o + 10])) <= 1e-14 * abs(x), s; out += s
        elif t == 9: o = con + w; out += '"' + d[o + 1:o + 1 + d[o]].decode('mac_roman') + '"'
        elif t in (3, 4): out += '()'[t - 3]
        elif t in (7, 8):
            assert nest[-1][0] == 'f' and (t == 8) == (nest[-1][1] == 0x30)
            if t == 8: assert nest[-1][2] in (0, p - 3); nest[-1][2] = p - 3 + w
            out += ','
        elif t == 0x5D: n = nest.pop(); assert n[0] == 'f' and n[2] in (0, p - 1); out += ')'
        elif t == 0x5E: assert nest.pop()[0] == 'o'
        elif t in OPS: nest.append(('o', t)); out += OPS[t]
        elif t in ALONE: out += FUNS[t]
        else: nest.append(['f', t, 0]); odd |= FUNS.get(t, '?') == '?'; out += FUNS.get(t, 'F%02X' % t) + '('
    assert not nest and seen == refs or odd; return '=' + out

def cells(d):
    n = W(d, 0x166); o = 0x168 + n + 4; size = L(d, o + 4); end = o + size
    assert L(d, 0x11C) == size + 0x50 + n and len(d) == end + 4 and (W(d, 0x150), W(d, 0x152)) == (W(d, o), W(d, o + 2))
    rows, cols = W(d, o), W(d, o + 2); o += 8; out = {}; last = (0, 0)
    while o < end:
        r, c, l, f, g = struct.unpack_from('<5H', d, o); assert (l & 1 or f & 0x4000) and last < (r, c) and r <= rows and c <= cols; last = r, c
        k = d[o + 10]; v = d[o + 11:o + 11 + k]; p = o + 11 + k; x = None
        if f & 0x2000: assert k == 10; v = number(v)
        else: v = v.decode('mac_roman')
        if f & 0x4000: x = formula(d[p:o + l], r - 1, c - 1)
        elif not f & 0x2000 and not v: v = d[p + 1:p + 1 + d[p]].decode('mac_roman')
        if f & 0x20: v = 'ERR' if f & 0x10 else 'NA'
        out[r - 1, c - 1] = v, x, f, g; o += l
    assert o == end; return out

def same(v, x):
    """the value in the sheet, the one it comes from (dates are texts there)"""
    if v == 'ERR' and x == float('inf'): return True    # (without its formula)
    if isinstance(v, str) and isinstance(x, (int, float)):
        import datetime
        return v == str(datetime.date(1899, 12, 30) + datetime.timedelta(int(x) + (x < 60)))
    if isinstance(v, str): return v == x[:250].replace('\n', ' ')
    return not isinstance(x, str) and (v == x or abs(v - x) <= 1e-9 * max(1, abs(x)))

def wrong(got, want):
    return ['%s %r for %r' % (k, got.get(k, ('nothing',))[0], x) for k, x in want.items() if k not in got or not same(got[k][0], x)]

def excel(data, name):
    """against xlrd: every cell of the first sheet that shows, up to where ours can be"""
    import xlrd
    b = xlrd.open_workbook(name, formatting_info = True); s = next(s for s in b.sheets() if s.visibility == 0); got = cells(data); out = []
    for r in range(min(s.nrows, 9999)):
        for c in range(s.ncols):
            t, x = s.cell_type(r, c), s.cell_value(r, c)
            if t in (0, 6) or x == '': continue
            v = got.get((r, c), (None,))[0]
            if t == 5: ok = v in ('ERR', 'NA', 'ND') or v == float('inf')
            elif t == 4: ok = v in ('TRUE', 'FALSE')[1 - x:][:1] + ('',) or v == x
            elif t == 3: ok = v == x or isinstance(v, str) and ('-' in v or ':' in v)
            else: ok = v is not None and same(v, x)
            if not ok: out.append('%s %r for %r' % ((r, c), v, x))
    return out

if __name__ == '__main__':
    for k, v in cells(open(sys.argv[1], 'rb').read()).items(): print(k, v[0], v[1] or '', '%04X %d' % v[2:])
