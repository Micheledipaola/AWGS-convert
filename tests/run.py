"""run.py - the conversions, on an emulated Apple IIgs, compared with the
model (model.py) and with other readers of Word and Excel files.

    ./build.sh test
    python3 tests/run.py make BOOT.po WORK     a disk that converts by itself
      (WORK/test0.po ... test8.po: start each; when the clock becomes
      an arrow it has ended, and the emulator can be stopped)
    python3 tests/run.py check WORK

BOOT.po: any GS/OS volume (Apple's System is not in this repository). Needs
xlrd, antiword, soffice for the last checks. MIT License - (C) 2026 Michele Di Paola"""
import os, re, struct, subprocess, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE, HERE + '/../tools']
from mkdisk import *
import gss, model, modern as N, samples as S

GUESS = 0xFF
TX = lambda d, **k: ('doc', d, k)
LOTUS, LCELLS, LVALUES = S.lotus(); LLONG, LLCELLS = S.lotus_long()
FILES = {                                   # name: type, aux, data
 'T850': (4, 0, S.plain(S.PLAIN, 'cp850')), 'T437': (4, 0, S.plain([(t.replace('Prezzo', '╔═╕ ≥ Prezzo'), s) for t, s in S.PLAIN], 'cp437')),
 'TWIN': (4, 0, S.plain(S.PLAIN, 'cp1252')), 'TMAC': (4, 0, S.plain([(t.replace('ñ', '…'), s) for t, s in S.PLAIN], 'mac_roman', b'\r')),
 'LONG': (4, 0, S.plain(S.LONG, 'cp850')), 'RTF': (6, 0, S.rtf(S.STYLED)), 'WS4': (6, 0, S.wordstar(S.STYLED, 0)),
 'WS7': (6, 0, S.wordstar(S.STYLED, 1)), 'WP5': (6, 0, S.wp5(S.STYLED)), 'WP4': (6, 0, S.wp4(S.STYLED)),
 'HALF': (4, 0, S.plain(S.HALF, 'cp850')), 'EMPTY': (4, 0, b'\r\n'), 'CSV': (4, 0, S.CSV.encode('cp1252')), 'BIG.CSV': (4, 0, S.BIG.encode()), 'DBF': (6, 0, S.dbf()), 'WK1': (6, 0, LOTUS), 'WKL': (6, 0, LLONG),
 'DOCX': (6, 0, N.docx(S.STYLED)), 'ODT': (6, 0, N.odt(S.STYLED)), 'MW': (6, 0, N.mousewrite()),
 'XLSX': (6, 0, N.xlsx(N.SHEET)), 'ODS': (6, 0, N.ods(N.SHEET)), 'VC': (4, 0, N.VISICALC),
 'ZIP': (6, 0, N.pack({'a.xml': '<a/>'})), 'XLSX.BAD': (6, 0, N.damaged(N.xlsx(N.SHEET), b'xl/worksheets/sheet1.xml')), 'ODT.BAD': (6, 0, N.odt(S.STYLED)[:-600]), 'DOCX.BAD': (6, 0, N.damaged(N.docx(S.STYLED), b'word/document.xml'))}
SHEET = {k: v[0] for k, v in N.SHEET.items()}; SF = sum(v[1] is not None for v in N.SHEET.values()); LF = 24   # formulas
JOBS = [                                    # source, cvfrom, cvto, new file, what it must be
 ('T850', 0, 14, 'D.T850', TX(S.PLAIN, par = 0)), ('T437', 1, 14, 'D.T437', None), ('TWIN', 2, 14, 'D.TWIN', TX(S.PLAIN, par = 0)),
 ('TMAC', 3, 14, 'D.TMAC', None), ('RTF', GUESS, 14, 'D.RTF', TX(S.STYLED)), ('WS4', GUESS, 14, 'D.WS4', TX(S.NOITALIC)),
 ('WS7', GUESS, 14, 'D.WS7', TX(S.STYLED)), ('WP5', GUESS, 14, 'D.WP5', TX(S.STYLED)), ('WP4', GUESS, 14, 'D.WP4', TX(S.STYLED)),
 ('HALF', 0, 14, 'D.HALF', TX([('Mezzo: ?.\n', 0)], par = 0)), ('EMPTY', 0, 14, 'D.EMPTY', TX([('\n', 0)], par = 0)),
 # through the IIgs's own formats, and back
 ('RTF', GUESS, 11, 'A.GWP', None), ('A.GWP', GUESS, 14, 'D.GWP', TX(S.STYLED)), ('A.GWP', GUESS, 10, 'A.RTF', None),
 ('A.RTF', GUESS, 14, 'D.RTF2', TX(S.STYLED)), ('RTF', GUESS, 13, 'A.WP42', None), ('A.WP42', GUESS, 14, 'D.WP42', TX(S.STYLED)),
 ('RTF', GUESS, 0, 'A.TEACH', None), ('A.TEACH', GUESS, 14, 'D.TEACH', TX(S.TEACH)), ('RTF', GUESS, 12, 'A.WPGS', None),
 ('A.WPGS', GUESS, 14, 'D.WPGS', TX(S.ASCII)), ('RTF', GUESS, 2, 'A.AWP', None), ('A.AWP', GUESS, 14, 'D.AWP', None),
 ('T850', 0, 5, 'A.WIN', ('raw', S.plain(S.PLAIN, 'cp1252'))), ('TWIN', 2, 3, 'A.850', ('raw', S.plain(S.PLAIN, 'cp850'))),
 ('CSV', GUESS, 15, 'X.CSV', ('xls', S.CSV_CELLS)), ('DBF', GUESS, 15, 'X.DBF', ('xls', S.DBF_CELLS)), ('WK1', GUESS, 15, 'X.WK1', ('xls', LCELLS)),
 ('WK1', GUESS, 6, 'A.ASS', None), ('A.ASS', GUESS, 15, 'X.ASS', None), ('DBF', GUESS, 7, 'A.ADB', None), ('A.ADB', GUESS, 15, 'X.ADB', None),
 ('WK1', GUESS, 9, 'A.CSV9', None), ('WK1', GUESS, 8, 'A.CSV8', None),
 ('BIG.CSV', GUESS, 15, 'X.BIG', None), ('LONG', 0, 14, 'D.LONG', TX(S.LONG, par = 0)),
 # towards AppleWorks GS, and from Word and Excel
 ('CSV', GUESS, 16, 'G.CSV', ('gss', S.CSV_CELLS)), ('DBF', GUESS, 16, 'G.DBF', ('gss', S.DBF_CELLS)), ('WK1', GUESS, 16, 'G.WK1', ('gss', LCELLS)),
 ('WKL', GUESS, 16, 'G.WKL', ('gss', LLCELLS)), ('WKL', GUESS, 15, 'X.WKL', ('xls', LLCELLS)), ('X.WKL', GUESS, 16, 'G.XWKL', ('gss', LLCELLS)), ('G.WKL', GUESS, 15, 'X.GWKL', ('xls', LLCELLS)),
 ('G.WK1', GUESS, 15, 'X.GWK1', ('xls', {k: v for k, v in LCELLS.items() if k not in ((6, 2), (18, 3))})),
 ('WK1', GUESS, 15, 'X.W', None), ('X.W', GUESS, 16, 'G.XW', ('gss', LCELLS)), ('X.W', GUESS, 9, 'C.XW', None), ('X.W', GUESS, 6, 'A.XW', None),
 ('RTF', GUESS, 14, 'D.R1', TX(S.STYLED)), ('D.R1', GUESS, 11, 'G.R1', None), ('G.R1', GUESS, 14, 'D.R2', TX(S.STYLED)),
 ('D.R1', GUESS, 10, 'R.R1', None), ('R.R1', GUESS, 14, 'D.R3', TX(S.STYLED)),
 ('TWIN', 2, 14, 'D.W1', None), ('D.W1', GUESS, 5, 'W.W1', ('raw', S.plain(S.PLAIN, 'cp1252'))),
 # the formats of 1.2: read, made, and made and read again
 ('DOCX', GUESS, 14, 'D.DOCX', TX(S.STYLED + [('\n', 0)])), ('ODT', GUESS, 14, 'D.ODT', TX(S.STYLED)), ('MW', GUESS, 14, 'D.MW', TX(N.MOUSEWRITE, par = 0)),
 ('RTF', GUESS, 17, 'W.RTF', ('text', S.STYLED)), ('RTF', GUESS, 18, 'O.RTF', ('text', S.STYLED)), ('W.RTF', GUESS, 18, 'O.W', ('text', S.STYLED)),
 ('O.W', GUESS, 17, 'W.O', ('text', S.STYLED)), ('O.W', GUESS, 14, 'D.O', TX(S.STYLED)), ('DOCX.BAD', GUESS, 14, 'E.1', ('error', 0xFFFE)), ('ODT.BAD', GUESS, 10, 'E.2', ('error', 0xFFFE)), ('ZIP', GUESS, 14, 'E.3', ('error', 0xFFFD)), ('W.O', GUESS, 11, 'G.W', None), ('G.W', GUESS, 18, 'O.G', ('text', S.STYLED)),
 ('T850', 0, 17, 'W.T850', ('text', S.PLAIN)), ('EMPTY', 0, 18, 'O.EMPTY', ('text', [('\n', 0)])),
 ('XLSX', GUESS, 15, 'X.XLSX', ('xls', SHEET)), ('ODS', GUESS, 15, 'X.ODS', ('xls', SHEET)), ('XLSX', GUESS, 20, 'O.XLSX', ('zip', SHEET, SF)), ('ODS', GUESS, 19, 'S.ODS', ('zip', SHEET, SF)),
 ('S.ODS', GUESS, 16, 'G.S', ('gss', {**SHEET, (7, 1): '2026-12-28'})), ('G.S', GUESS, 20, 'O.GS', ('zip', {**SHEET, (7, 1): '2026-12-28'}, SF)), ('XLSX.BAD', GUESS, 15, 'E.4', ('error', 0xFFFE)), ('X.XLSX', GUESS, 19, 'S.X', ('zip', SHEET, SF)),
 ('WK1', GUESS, 19, 'S.WK1', ('zip', LCELLS, LF)), ('WK1', GUESS, 20, 'O.WK1', ('zip', LCELLS, LF)), ('O.WK1', GUESS, 15, 'X.O', ('xls', LCELLS)), ('S.WK1', GUESS, 15, 'X.S', ('xls', LCELLS)),
 ('CSV', GUESS, 20, 'O.CSV', ('zip', S.CSV_CELLS, 0)), ('DBF', GUESS, 19, 'S.DBF', ('zip', S.DBF_CELLS, 0)),
 ('CSV', GUESS, 21, 'F.CSV', None), ('F.CSV', GUESS, 19, 'S.DIF', ('zip', {**S.CSV_CELLS, (0, 1): "Quantita'", (3, 0): None}, 0)), ('VC', GUESS, 19, 'S.VC', ('zip', N.VISICALC_CELLS, 3)),
 ('ODS', GUESS, 22, 'M.ODS', None), ('M.ODS', GUESS, 19, 'S.MC', ('zip', {k: v for k, v in SHEET.items() if k not in ((0, 0), (5, 1), (7, 1))}, None)),
 ('BIG.CSV', GUESS, 19, 'S.BIG', None), ('S.BIG', GUESS, 15, 'X.SBIG', None)]

def extra():
    """AppleWorks GS spreadsheets, if there are any in WORK/ss; Word and Excel
    files, in WORK/office"""
    d = sys.argv[-1] + '/ss'; out = {}
    if os.path.isdir(d):
        for i, n in enumerate(sorted(os.listdir(d))): out['SS%d' % i] = (0x51, 0x8010, load(d + '/' + n))
    for i, p in enumerate(office()): out['%s%d' % (p[-3:].upper(), i)] = (6, 0, load(p))
    return out

def office():
    d = sys.argv[-1] + '/office'
    return [d + '/' + n for n in sorted(os.listdir(d)) if n[-4:] in ('.doc', '.xls')] if os.path.isdir(d) else []

def jobs(x):
    """in parts, each on its own disk, that can run at the same time"""
    i = [j[3] for j in JOBS].index
    return [JOBS[:i('A.GWP')], JOBS[i('A.GWP'):i('A.WIN')], JOBS[i('A.WIN'):i('X.BIG')], JOBS[i('X.BIG'):i('G.CSV')],
            [j for n in x if n[0] == 'S' for j in ((n, GUESS, 15, 'X.' + n, None), (n, GUESS, 8, 'C.' + n, None), (n, GUESS, 16, 'G.' + n, ('ss', x[n][2])))],
            JOBS[i('G.CSV'):i('D.DOCX')],
            [j for n in x if n[0] != 'S' for j in ([(n, GUESS, 16, 'G.' + n, ('office', office()[int(n[3:])]))] if n[0] == 'X' else [(n, GUESS, 11, 'G.' + n, None), (n, GUESS, 10, 'R.' + n, None)])],
            JOBS[i('D.DOCX'):i('X.XLSX')], JOBS[i('X.XLSX'):]]

def make(boot, work):
    x = extra(); os.makedirs(work, exist_ok = True); d = Disk(boot); O = HERE + '/../out/test/AWGS.CONVERT'
    p = lambda s: (struct.pack('<H', len(s)) + s.encode()).ljust(34, b'\0')
    for i, part in enumerate(jobs(x)):
        t = d.tree(); sysd = next(e for e in t if e['name'] == 'SYSTEM')
        b = b''.join(struct.pack('<4H', f, k, 0, 1) + p('9:' + s) + p('9:' + n) for s, f, k, n, _ in part)
        s = next(e for e in sysd['dir'] if e['name'] == 'START'); s['name'] = 'FINDER'
        sysd['dir'] = [e for e in sysd['dir'] if e['name'] not in ('DESK.ACCS', 'CDEVS')] + [
            file('START', 0xB3, 0xDB03, load(O), load(O + '.r')), file('LIST', 6, 0, b + bytes(76))]
        for n, (k, a, c) in {**FILES, **x}.items():
            if n in [j[0] for j in part]: sysd['dir'].append(file(n, k, a, c))
        v = Volume('TEST', 65535, [e for e in t if e['name'] in ('SYSTEM', 'PRODOS')], d.block(0) + d.block(1))
        open(work + '/test%d.po' % i, 'wb').write(v.image)

def words(spec):
    """the characters that model.doc() wants"""
    return [(13 if c == '\n' else c.encode('cp1252')[0], s) for t, s in spec[1] for c in t]

def check(work):
    os.makedirs(work + '/new', exist_ok = True)
    n = [part(work, i, j) for i, j in enumerate(jobs(extra()))]
    print('failed: %d, not done: %d' % (sum(a for a, _ in n), sum(b for _, b in n))); return any(a or b for a, b in n)

def part(work, number, J):
    paper = 'Letter'                        # (res/strings_en.py)
    d = Disk(work + '/test%d.po' % number); sysd = {e['name']: e for e in next(e for e in d.tree() if e['name'] == 'SYSTEM')['dir']}
    bad = 0; r = sysd['RESULT']['data'] if 'RESULT' in sysd else b''
    print('part %d: %d of %d done' % (number, len(r) // 10, len(J)))
    for i, (s, f, t, n, want) in enumerate(J[:len(r) // 10]):
        k, err, loss, cut, form = struct.unpack_from('<5H', r, i * 10); note = ''; ok = err == 0
        if want and want[0] == 'error':
            bad += err != want[1] or n in sysd; print('%-4s %-8s %-8s refused, err %04X%s' % ('ok' if err == want[1] and n not in sysd else 'BAD', s, n, err, ', but the file is there' if n in sysd else '')); continue
        data = sysd[n]['data'] if n in sysd else b''
        if ok:
            name = work + '/new/' + n + {14: '.doc', 15: '.xls', 16: '.gss', 10: '.rtf', 8: '.csv', 9: '.csv', 17: '.docx', 18: '.odt', 19: '.xlsx', 20: '.ods', 21: '.dif'}.get(t, ''); open(name, 'wb').write(data)
            if want and want[0] == 'raw': ok = data == want[1]
            if t == 16:                     # (the ones that AppleWorks GS makes: the texts with & and | are And, Or in ours)
                try:
                    g = gss.cells(data); note = '%d cells, %d formulas' % (len(g), sum(v[1] is not None for v in g.values()))
                    w = gss.wrong(g, want[1]) if want[0] == 'gss' else gss.excel(data, want[1]) if want[0] == 'office' else gss.wrong(g, {k: v[0] for k, v in gss.cells(want[1]).items() if v[0] != ''})
                except AssertionError as e: w = ['damaged %s' % e]
                ok = not w; note += ''.join(' WRONG ' + z for z in w[:4])
            if want and want[0] == 'doc':
                m = model.doc(words(want), paper = paper, **want[2]) if want[2] else model.doc(words(want), paper = paper); ok = data == m
                if not ok:
                    open(name + '.model', 'wb').write(m)
                    note = 'differs at %s, %d and %d bytes' % (next((j for j in range(min(len(m), len(data))) if m[j] != data[j]), '-'), len(data), len(m))
            if want and want[0] == 'text':
                flat = lambda t: [('\n' if c == '\r' else c, 0 if c in '\r\n\f' else y) for c, y in t]
                m, g = flat([(c, y) for t, y in want[1] for c in t]), flat(N.text(data))
                j = next((j for j in range(max(len(m), len(g))) if m[j:j + 1] != g[j:j + 1]), None); ok = j is None
                note = '%d characters' % len(g) + ('' if ok else ' WRONG at %s: %r for %r' % (j, g[(j or 0):][:9], m[(j or 0):][:9]))
            if want and want[0] == 'zip':
                g = N.cells(data); nf = sum(f is not None for _, f in g.values()); note = '%d cells, %d formulas' % (len(g), nf)
                w = ['%s %r for %r' % (k, g.get(k, (None,))[0], v) for k, v in want[1].items() if v is not None and not (g.get(k, (None,))[0] == v or isinstance(v, (int, float)) and isinstance(g.get(k, (None,))[0], float) and abs(g[k][0] - v) <= 1e-9 * max(1, abs(v)))]
                if want[2] is not None and nf != want[2]: w.append('%d formulas for %d' % (nf, want[2]))
                ok = not w; note += ''.join(' WRONG ' + z for z in w[:4])
            if s == 'WK1' and t == 15: ok = form == LVALUES and not loss
            if t == 15:
                note += cells(name, want and want[1]); ok = ok and 'WRONG' not in note
        bad += not ok
        print('%-4s %-8s %-8s from %2d to %2d err %04X lost %d cut %d values %d  %s' % ('ok' if ok else 'BAD', s, n, k, t, err, loss, cut, form, note))
    return bad, len(J) - len(r) // 10

def cells(name, want):
    import xlrd
    try: b = xlrd.open_workbook(name, formatting_info = True)
    except Exception as e: return 'WRONG ' + repr(e)
    s = b.sheet_by_index(0); out = '%d x %d' % (s.nrows, s.ncols)
    for (r, c), v in (want or {}).items():
        x = s.cell_value(r, c) if r < s.nrows and c < s.ncols else None
        if isinstance(v, str) != isinstance(x, str) or (x != v if isinstance(v, str) else abs(x - v) > 1e-9 * max(1, abs(v))):
            out += ' WRONG (%d,%d) %r for %r' % (r, c, x, v)
    return out

if __name__ == '__main__':
    if sys.argv[1] == 'make': make(*sys.argv[2:4])
    else: sys.exit(1 if check(sys.argv[2]) else 0)
