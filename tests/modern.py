"""modern.py - .docx, .odt, .xlsx, .ods, DIF, VisiCalc, MouseCalc and MouseWrite
files: small ones made here for the tests, and readers for the ones that the
converter makes. MIT License - (C) 2026 Michele Di Paola"""
import datetime, io, itertools, re, struct, zipfile
import xml.etree.ElementTree as ET
from xml.sax.saxutils import escape
B, I, U, SUP, SUB = 1, 2, 4, 0x40, 0x80     # (as samples.py)
W = 'http://schemas.openxmlformats.org/wordprocessingml/2006/main'
M = 'http://schemas.openxmlformats.org/spreadsheetml/2006/main'
O = 'urn:oasis:names:tc:opendocument:xmlns:'
NS = ' '.join('xmlns:%s="%s%s:1.0"' % (p, O, n) for p, n in dict(office = 'office', text = 'text', table = 'table', style = 'style',
    number = 'datastyle', fo = 'xsl-fo-compatible').items()) + ' xmlns:of="%sof:1.2"' % O
HEAD = '<?xml version="1.0" encoding="UTF-8"?>\n'

def pack(files, kind = None):
    f = io.BytesIO(); z = zipfile.ZipFile(f, 'w', zipfile.ZIP_DEFLATED)
    if kind: z.writestr('mimetype', kind, zipfile.ZIP_STORED)
    for n, t in files.items(): z.writestr(n, HEAD + t)
    z.close(); return f.getvalue()

def damaged(data, name):
    """some bytes in the middle of one of its files are changed"""
    i = next(z for z in zipfile.ZipFile(io.BytesIO(data)).infolist() if z.filename == name.decode()); at = i.header_offset + 30 + len(name) + i.compress_size // 2
    return data[:at] + bytes(b ^ 0x55 for b in data[at:at + 8]) + data[at + 8:]

def paragraphs(doc):
    """[(new page, [(text, style)])]"""
    out = [(False, [])]
    for t, s in doc:
        for c in re.findall(r'[\n\f]|[^\n\f]+', t):
            if c == '\n': out.append((False, []))
            elif c == '\f': out[-1] = (True, [])
            else: out[-1][1].append((c, s))
    return out if out[-1][1] else out[:-1]

def docx(doc):
    """bold and italics by styles that come from others, underline as it is"""
    run = lambda t, s: '<w:r><w:rPr>%s%s%s</w:rPr>%s</w:r>' % (
        '<w:rStyle w:val="%s"/>' % ' BIX'[s & 3] if s & 3 else '', '<w:u w:val="single"/>' if s & U else '<w:u w:val="none"/>',
        '<w:vertAlign w:val="%s"/>' % ('superscript' if s & SUP else 'subscript') if s & (SUP | SUB) else '',
        '<w:tab/>'.join('<w:t xml:space="preserve">%s</w:t>' % escape(x) for x in t.split('\t')))
    p = ''.join('<w:p><w:pPr>%s<w:rPr><w:b/></w:rPr></w:pPr>%s</w:p>' % ('<w:pageBreakBefore/>' if f else '', ''.join(run(*r) for r in x)) for f, x in paragraphs(doc))
    st = lambda i, o, x: '<w:style w:type="character" w:styleId="%s">%s<w:rPr>%s</w:rPr></w:style>' % (i, o and '<w:basedOn w:val="%s"/>' % o, x)
    rel = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships'
    return pack({'[Content_Types].xml': '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"/>',
        '_rels/.rels': '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="r1" Type="%s/officeDocument" Target="word/document.xml"/></Relationships>' % rel,
        'word/document.xml': '<w:document xmlns:w="%s"><w:body>%s<w:p><w:del><w:r><w:delText>via</w:delText></w:r></w:del></w:p></w:body></w:document>' % (W, p),
        'word/styles.xml': '<w:styles xmlns:w="%s">%s</w:styles>' % (W, st('B', '', '<w:b/>') + st('I', '', '<w:i w:val="true"/>') + st('X', 'I', '<w:b w:val="1"/>'))})

def odt(doc):
    st = {s for _, s in doc}; cr = lambda s: ' '.join([x for b, x in (
        (B, 'fo:font-weight="bold"'), (I, 'fo:font-style="italic"'), (U, 'style:text-underline-style="solid"'), (SUP, 'style:text-position="super 58%"'), (SUB, 'style:text-position="sub 58%"')) if s & b])
    tx = lambda t: re.sub(' ( +)', lambda m: ' <text:s text:c="%d"/>' % len(m[1]), escape(t)).replace('\t', '<text:tab/>')
    p = ''.join('<text:p text:style-name="%s">%s</text:p>\n' % ('PB' if f else 'P', ''.join('<text:span text:style-name="T%d">%s</text:span>' % (s, tx(t)) if s else tx(t) for t, s in x)) for f, x in paragraphs(doc))
    return pack({'styles.xml': '<office:document-styles %s><office:styles><style:style style:name="Bold" style:family="text"><style:text-properties fo:font-weight="bold"/></style:style></office:styles></office:document-styles>' % NS,
        'content.xml': '<office:document-content %s><office:automatic-styles><style:style style:name="PB" style:family="paragraph"><style:paragraph-properties fo:break-before="page"/></style:style>%s</office:automatic-styles><office:body><office:text>\n%s</office:text></office:body></office:document-content>'
        % (NS, ''.join('<style:style style:name="T%d" style:family="text"><style:text-properties %s/></style:style>' % (s, cr(s)) for s in st if s), p)}, 'application/vnd.oasis.opendocument.text')

# a sheet: (row, column): (value, formula in Excel's way, how it looks)
SHEET = {(0, 0): ('Città & <altro>', None, ''), (0, 1): ('Quanti', None, ''), (1, 0): ('Mela', None, ''), (1, 1): (12.5, None, '2'), (2, 0): ('Pera', None, ''), (2, 1): (-3.0, None, '2'),
         (3, 0): ('Mela', None, ''), (3, 1): (1234567.25, None, '$'), (4, 1): (1234576.75, 'SUM(B2:B4)', '$'), (5, 1): ('sì', 'IF(AND(B2>0,B3<0),"sì","no")', ''),
         (6, 1): (.125, None, '%'), (7, 1): (46384.0, None, 'd'), (8, 1): (6.25, 'ROUND($B$2/2,2)', ''), (9, 1): (-1.5, 'B3*0.5', ''), (12, 40): (1e-7, None, ''), (12, 41): (3.0, 'LEN(A2)-1', '')}
LOOKS = ['', '2', '$', '%', 'd']
def ref(r, c): return (chr(64 + c // 26) if c > 25 else '') + chr(65 + c % 26) + str(r + 1)
def rows(cells): return [(r, [(c, cells[r, c]) for _, c in sorted(g)]) for r, g in itertools.groupby(sorted(cells), lambda k: k[0])]

def xlsx(cells):
    sst = sorted({v for v, f, _ in cells.values() if isinstance(v, str) and not f})
    def cell(r, c, v, f, k):
        a = '<c r="%s" s="%d"' % (ref(r, c), LOOKS.index(k))
        if f: return a + (' t="str"' if isinstance(v, str) else '') + '><f>%s</f><v>%s</v></c>' % (escape(f), v)
        return a + (' t="s"><v>%d</v></c>' % sst.index(v) if isinstance(v, str) else '><v>%r</v></c>' % v)
    rel = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships'
    return pack({'[Content_Types].xml': '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"/>',
        'xl/_rels/workbook.xml.rels': '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId7" Type="%s/worksheet" Target="worksheets/sheet1.xml"/></Relationships>' % rel,
        'xl/workbook.xml': '<workbook xmlns="%s" xmlns:r="%s"><sheets><sheet name="Uno" sheetId="1" r:id="rId7"/></sheets></workbook>' % (M, rel),
        'xl/styles.xml': '<styleSheet xmlns="%s"><numFmts count="2"><numFmt numFmtId="170" formatCode="&quot;$&quot;#,##0.00"/><numFmt numFmtId="171" formatCode="yyyy\\-mm\\-dd"/></numFmts><cellXfs count="5">%s</cellXfs></styleSheet>' % (M, ''.join('<xf numFmtId="%d"/>' % n for n in (0, 2, 170, 10, 171))),
        'xl/sharedStrings.xml': '<sst xmlns="%s">%s</sst>' % (M, ''.join('<si><t>%s</t></si>' % escape(s) for s in sst)),
        'xl/worksheets/sheet1.xml': '<worksheet xmlns="%s"><sheetData>%s</sheetData></worksheet>' % (M, ''.join('<row r="%d">%s</row>' % (r + 1, ''.join(cell(r, c, *v) for c, v in x)) for r, x in rows(cells)))})

def ods(cells):
    day = lambda v: (datetime.date(1899, 12, 30) + datetime.timedelta(v)).isoformat()
    def cell(v, f, k):
        a = '<table:table-cell table:style-name="c%d"' % LOOKS.index(k)
        if f: a += ' table:formula="of:=%s"' % escape(re.sub(r'(\$?[A-Z]+\$?\d+)(:\$?[A-Z]+\$?\d+)?', lambda m: '[.%s%s]' % (m[1], ':.' + m[2][1:] if m[2] else ''), f).replace(',', ';'), {'"': '&quot;'})
        if isinstance(v, str): return a + ' office:value-type="string"><text:p>%s</text:p></table:table-cell>' % escape(v)
        return a + (' office:value-type="date" office:date-value="%s"/>' % day(v) if k == 'd' else ' office:value-type="float" office:value="%r"/>' % v)
    t = ''; at = 0
    for r, x in rows(cells):
        if r > at: t += '<table:table-row table:number-rows-repeated="%d"><table:table-cell/></table:table-row>' % (r - at)
        t += '<table:table-row>'; n = 0; at = r + 1
        for c, v in x:
            if c > n: t += '<table:table-cell table:number-columns-repeated="%d"/>' % (c - n)
            t += cell(*v); n = c + 1
        t += '</table:table-row>\n'
    num = '<number:number number:decimal-places="2"%s/>'; g = ' number:grouping="true"'
    fm = ('<number:number-style style:name="N0">%s</number:number-style><number:number-style style:name="N1">%s</number:number-style>' % ('<number:number/>', num % '')
        + '<number:currency-style style:name="N2"><number:currency-symbol>$</number:currency-symbol>%s</number:currency-style><number:percentage-style style:name="N3">%s<number:text>%%</number:text></number:percentage-style>' % (num % g, num % '')
        + '<number:date-style style:name="N4"><number:year/><number:text>-</number:text><number:month/><number:text>-</number:text><number:day/></number:date-style>'
        + ''.join('<style:style style:name="c%d" style:family="table-cell" style:data-style-name="N%d"/>' % (i, i) for i in range(5)))
    return pack({'content.xml': '<office:document-content %s><office:automatic-styles>%s</office:automatic-styles><office:body><office:spreadsheet><table:table table:name="Uno">%s</table:table></office:spreadsheet></office:body></office:document-content>' % (NS, fm, t)},
        'application/vnd.oasis.opendocument.spreadsheet')

VISICALC = ('\r'.join(['>B12:@SUM(B2...B4)/3', '>C4:+B4*2', '>C3:@IF(B3>5,1,0)', '>B4:12.5', '>A4:"Terzo', '>B3:7', '>A3:"Secondo', '>B2:3.25', '>A2:/FR"Primo',
    '>B1:"Prezzo', '/W1', '/GOC', '/GRA', '/GC12', '/X>A1:>A1:']) + '\r').encode() + bytes(20)
VISICALC_CELLS = {(0, 1): 'Prezzo', (1, 0): 'Primo', (1, 1): 3.25, (2, 0): 'Secondo', (2, 1): 7.0, (3, 0): 'Terzo', (3, 1): 12.5}

def mousewrite(width = 40):
    """what it says, and how: soft line ends, a hyphenated word, a new page"""
    row = lambda b: b.ljust(width, b' '); h = bytearray(512); h[:2] = b'MW'; h[0x41] = width
    return bytes(h) + b''.join(map(row, [b'Titolo \x05in grassetto\x05\r', b'\r', b'Una riga lunga che continua nella', b'prossima e una con il tratti-', b'no, \x0acorsivo\x0a e \x04sotto\x04.\r', b'\x0c\r', b'Altra pagina \x082\x08\r']))
MOUSEWRITE = [('Titolo ', 0), ('in grassetto', B), ('\n\nUna riga lunga che continua nella prossima e una con il tratti-no, ', 0), ('corsivo', I), (' e ', 0), ('sotto', U), ('.\n\f\nAltra pagina ', 0), ('2', SUP), ('\n', 0)]

# ---- reading what the converter makes ----
def parts(data):
    z = zipfile.ZipFile(io.BytesIO(data)); assert z.testzip() is None
    r = {n: z.read(n) for n in z.namelist()}
    for n, t in r.items():
        if n.endswith(('.xml', '.rels')): r[n] = ET.fromstring(t)
    if 'mimetype' in r: assert z.namelist()[0] == 'mimetype' and z.infolist()[0].compress_type == 0
    return r

def text(data):
    """[(character, style)], as run.words()"""
    r = parts(data); out = []
    if 'word/document.xml' in r:
        w = lambda n: '{%s}%s' % (W, n)
        for p in r['word/document.xml'].iter(w('p')):
            if p.find('%s/%s' % (w('pPr'), w('pageBreakBefore'))) is not None: out.append(('\f', 0))
            for x in p.iter(w('r')):
                q = x.find(w('rPr')); has = lambda n: q is not None and q.find(w(n)) is not None; s = B * has('b') | I * has('i') | U * has('u')
                if has('vertAlign'): s |= SUP if q.find(w('vertAlign')).get(w('val')) == 'superscript' else SUB
                for e in x: out += [(c, s) for c in (e.text or '' if e.tag == w('t') else '\t' if e.tag == w('tab') else '')]
            out.append(('\n', 0))
        return out
    q = lambda p, n: '{%s%s:1.0}%s' % (O, p, n); st = {}
    for e in r['content.xml'].iter(q('style', 'style')):
        t = e.find(q('style', 'text-properties')); g = (lambda p, n: t.get(q(p, n), '')) if t is not None else lambda p, n: ''
        s = B * (g('xsl-fo-compatible', 'font-weight') == 'bold') | I * (g('xsl-fo-compatible', 'font-style') == 'italic') | U * (g('style', 'text-underline-style') == 'solid')
        s |= {'su': SUB if g('style', 'text-position')[:3] == 'sub' else SUP}.get(g('style', 'text-position')[:2], 0)
        x = e.find(q('style', 'paragraph-properties')); st[e.get(q('style', 'name'))] = s, x is not None and x.get(q('xsl-fo-compatible', 'break-before')) == 'page'
    def walk(e, s):
        for c in e.text or '': out.append((c, s))
        for x in e:
            if x.tag == q('text', 's'): out.extend([(' ', s)] * int(x.get(q('text', 'c'), 1)))
            elif x.tag == q('text', 'tab'): out.append(('\t', s))
            else: walk(x, st[x.get(q('text', 'style-name'))][0])
            for c in x.tail or '': out.append((c, s))
    for p in r['content.xml'].iter(q('text', 'p')):
        if st.get(p.get(q('text', 'style-name')), (0, 0))[1]: out.append(('\f', 0))
        walk(p, 0); out.append(('\n', 0))
    return out

def cells(data):
    """{(row, column): (value, formula or None)}"""
    r = parts(data); out = {}
    if 'content.xml' not in r:
        m = lambda n: '{%s}%s' % (M, n); sst = [''.join(t.text or '' for t in e.iter(m('t'))) for e in r['xl/sharedStrings.xml']] if 'xl/sharedStrings.xml' in r else []
        for c in next(t for n, t in r.items() if n.startswith('xl/worksheets/sheet')).iter(m('c')):
            a, n = re.match('([A-Z]+)([0-9]+)', c.get('r')).groups(); k = 0
            for x in a: k = k * 26 + ord(x) - 64
            v, f, t = c.find(m('v')), c.find(m('f')), c.get('t', 'n')
            v = sst[int(v.text)] if t == 's' else ''.join(e.text or '' for e in c.iter(m('t'))) if t == 'inlineStr' else None if v is None else v.text if t in ('str', 'e') else float(v.text)
            if v is not None or f is not None: out[int(n) - 1, k - 1] = v, f if f is None else f.text
        return out
    q = lambda p, n: '{%s%s:1.0}%s' % (O, p, n); y = 0
    for w in r['content.xml'].iter(q('table', 'table-row')):
        x = 0
        for c in w:
            t = c.get(q('office', 'value-type')); f = c.get(q('table', 'formula')); n = int(c.get(q('table', 'number-columns-repeated'), 1))
            if t or f:
                v = '\n'.join(''.join(p.itertext()) for p in c.iter(q('text', 'p'))) if t in ('string', None) else float((datetime.date.fromisoformat(c.get(q('office', 'date-value'))[:10]) - datetime.date(1899, 12, 30)).days) if t == 'date' else float(c.get(q('office', 'value'), 0))
                out[y, x] = v, f
            x += n
        y += int(w.get(q('table', 'number-rows-repeated'), 1))
    return out
