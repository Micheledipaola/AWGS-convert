"""mkxml.py SHEETS.s TEXTS.s - the fixed parts of the ODF and Office Open XML
files, the names of the functions, the start of a Mouse Calc sheet, for the
assembler.   mkxml.py check: the functions against xlrd's list
MIT License - (C) 2026 Michele Di Paola"""
import sys

# ---- functions: Excel 97's number, name, arguments (-1: any number of them),
# which of them are references (bit i: argument i; bit 7: all the others)
FUNCTIONS = '''0 COUNT -1 ff|1 IF -1 00|2 ISNA 1 0|3 ISERROR 1 0|4 SUM -1 ff|5 AVERAGE -1 ff|6 MIN -1 ff|7 MAX -1 ff|8 ROW -1 ff
9 COLUMN -1 ff|10 NA 0 0|11 NPV -1 fe|12 STDEV -1 ff|13 DOLLAR -1 0|14 FIXED -1 0|15 SIN 1 0|16 COS 1 0|17 TAN 1 0|18 ATAN 1 0
19 PI 0 0|20 SQRT 1 0|21 EXP 1 0|22 LN 1 0|23 LOG10 1 0|24 ABS 1 0|25 INT 1 0|26 SIGN 1 0|27 ROUND 2 0|28 LOOKUP -1 fe
29 INDEX -1 01|30 REPT 2 0|31 MID 3 0|32 LEN 1 0|33 VALUE 1 0|34 TRUE 0 0|35 FALSE 0 0|36 AND -1 ff|37 OR -1 ff|38 NOT 1 0
39 MOD 2 0|40 DCOUNT 3 ff|41 DSUM 3 ff|42 DAVERAGE 3 ff|43 DMIN 3 ff|44 DMAX 3 ff|45 DSTDEV 3 ff|46 VAR -1 ff|47 DVAR 3 ff
48 TEXT 2 0|56 PV -1 0|57 FV -1 0|58 NPER -1 0|59 PMT -1 0|60 RATE -1 0|61 MIRR 3 01|62 IRR -1 01|63 RAND 0 0|64 MATCH -1 06
65 DATE 3 0|66 TIME 3 0|67 DAY 1 0|68 MONTH 1 0|69 YEAR 1 0|70 WEEKDAY -1 0|71 HOUR 1 0|72 MINUTE 1 0|73 SECOND 1 0|74 NOW 0 0
76 ROWS 1 01|77 COLUMNS 1 01|78 OFFSET -1 01|82 SEARCH -1 0|86 TYPE 1 0|97 ATAN2 2 0|98 ASIN 1 0|99 ACOS 1 0|100 CHOOSE -1 00
101 HLOOKUP -1 06|102 VLOOKUP -1 06|105 ISREF 1 01|109 LOG -1 0|111 CHAR 1 0|112 LOWER 1 0|113 UPPER 1 0|114 PROPER 1 0
115 LEFT -1 0|116 RIGHT -1 0|117 EXACT 2 0|118 TRIM 1 0|119 REPLACE 4 0|120 SUBSTITUTE -1 0|121 CODE 1 0|124 FIND -1 0
126 ISERR 1 0|127 ISTEXT 1 0|128 ISNUMBER 1 0|129 ISBLANK 1 0|130 T 1 01|131 N 1 01|140 DATEVALUE 1 0|141 TIMEVALUE 1 0
142 SLN 3 0|143 SYD 4 0|144 DDB -1 0|148 INDIRECT -1 0|162 CLEAN 1 0|167 IPMT -1 0|168 PPMT -1 0|169 COUNTA -1 ff
183 PRODUCT -1 ff|184 FACT 1 0|190 ISNONTEXT 1 0|193 STDEVP -1 ff|194 VARP -1 ff|197 TRUNC -1 0|198 ISLOGICAL 1 0
199 DCOUNTA 3 ff|212 ROUNDUP 2 0|213 ROUNDDOWN 2 0|216 RANK -1 02|219 ADDRESS -1 0|220 DAYS360 -1 0|221 TODAY 0 0|222 VDB -1 0
227 MEDIAN -1 ff|228 SUMPRODUCT -1 ff|229 SINH 1 0|230 COSH 1 0|231 TANH 1 0|232 ASINH 1 0|233 ACOSH 1 0|234 ATANH 1 0
247 DB -1 0|269 AVEDEV -1 ff|276 COMBIN 2 0|279 EVEN 1 0|285 FLOOR 2 0|288 CEILING 2 0|298 ODD 1 0|299 PERMUT 2 0
318 DEVSQ -1 ff|319 GEOMEAN -1 ff|320 HARMEAN -1 ff|321 SUMSQ -1 ff|325 LARGE 2 01|326 SMALL 2 01|327 QUARTILE 2 01
328 PERCENTILE 2 01|330 MODE -1 ff|336 CONCATENATE -1 00|337 POWER 2 0|342 RADIANS 1 0|343 DEGREES 1 0|344 SUBTOTAL -1 fe
345 SUMIF -1 05|346 COUNTIF 2 01|347 COUNTBLANK 1 01|354 ROMAN -1 0'''
FUNCTIONS = [(int(a), b, int(c), int(d, 16)) for a, b, c, d in (x.split() for x in FUNCTIONS.replace('\n', '|').split('|'))]

# ---- files. \1 \2 \3: a number, a digit, decimals (zip.s, zt)
XML = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n'
OX = 'http://schemas.openxmlformats.org/'
PK, OD = OX + 'package/2006/', OX + 'officeDocument/2006/'
def types(*parts):
    return (XML + '<Types xmlns="' + PK + 'content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        + ''.join('<Override PartName="%s" ContentType="application/vnd.openxmlformats-officedocument.%s+xml"/>' % p for p in parts) + '</Types>')
def rels(*r):
    return (XML + '<Relationships xmlns="' + PK + 'relationships">'
        + ''.join('<Relationship Id="rId%d" Type="%srelationships/%s" Target="%s"/>' % (i + 1, OD, k, t) for i, (k, t) in enumerate(r)) + '</Relationships>')
SS = 'xmlns="' + OX + 'spreadsheetml/2006/main"'
AL = ['', 'left', 'center', 'right']
def xf(font = 0, fmt = 0, align = ''):
    return '<xf numFmtId="%s" fontId="%d" fillId="0" borderId="0" xfId="0"%s%s%s' % (fmt, font, ' applyNumberFormat="1"' if fmt else '',
        ' applyFont="1"' if font else '', ' applyAlignment="1"><alignment horizontal="%s"/></xf>' % align if align else '/>')
def style(name, fam, body, more = ''): return '<style:style style:name="%s" style:family="%s"%s>%s</style:style>' % (name, fam, more, body)
NS = 'urn:oasis:names:tc:opendocument:xmlns:'
def odf(root, *names):
    w = dict(office = 'office', style = 'style', text = 'text', table = 'table', number = 'datastyle', fo = 'xsl-fo-compatible', svg = 'svg-compatible')
    return '<?xml version="1.0" encoding="UTF-8"?>\n<office:' + root + ''.join(' xmlns:%s="%s%s:1.0"' % (n, NS, w[n]) for n in names)
def manifest(kind):
    f = lambda p, t: '<manifest:file-entry manifest:full-path="%s" manifest:media-type="%s"/>' % (p, t)
    return ('<?xml version="1.0" encoding="UTF-8"?>\n<manifest:manifest xmlns:manifest="' + NS + 'manifest:1.0" manifest:version="1.2">'
        + f('/', kind) + f('content.xml', 'text/xml') + f('styles.xml', 'text/xml') + '</manifest:manifest>')
ODSK, ODTK = ('application/vnd.oasis.opendocument.' + x for x in ('spreadsheet', 'text'))
NUM = '<number:number number:min-integer-digits="1" number:decimal-places="\2"%s/>'
def nst(kind, body): return '<number:%s-style style:name="N\1">%s</number:%s-style>' % (kind, body, kind)
def cst(k, body, more = ''): return style('c%s' % k, 'table-cell', body, more)
def tal(a): return '<style:table-cell-properties style:text-align-source="fix"/><style:paragraph-properties fo:text-align="%s"/>' % dict(left = 'start', center = 'center', right = 'end')[a] if a else ''
BOLD = '<style:text-properties fo:font-weight="bold"/>'

SHEETS = dict(
 xs_ct = types(('/xl/workbook.xml', 'spreadsheetml.sheet.main'), ('/xl/worksheets/sheet1.xml', 'spreadsheetml.worksheet'), ('/xl/styles.xml', 'spreadsheetml.styles')),
 xs_rl = rels(('officeDocument', 'xl/workbook.xml')),
 xs_wb1 = XML + '<workbook ' + SS + ' xmlns:r="' + OD + 'relationships"><sheets><sheet name="',
 xs_wb2 = '" sheetId="1" r:id="rId1"/></sheets><calcPr calcId="0" fullCalcOnLoad="1"/></workbook>',
 xs_wr = rels(('worksheet', 'worksheets/sheet1.xml'), ('styles', 'styles.xml')),
 xs_st1 = XML + '<styleSheet ' + SS + '><numFmts count="40">',
 xs_f0 = '<numFmt numFmtId="\1" formatCode="0\3"/>', xs_f1 = '<numFmt numFmtId="\1" formatCode="&quot;$&quot;#,##0\3"/>',
 xs_f2 = '<numFmt numFmtId="\1" formatCode="#,##0\3"/>', xs_f3 = '<numFmt numFmtId="\1" formatCode="0\3%"/>', xs_f4 = '<numFmt numFmtId="\1" formatCode="0\3E+00"/>',
 xs_st2 = '</numFmts><fonts count="2"><font><sz val="10"/><name val="Arial"/><family val="2"/></font><font><b/><sz val="10"/><name val="Arial"/><family val="2"/></font></fonts>'
   '<fills count="2"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill></fills><borders count="1"><border/></borders>'
   '<cellStyleXfs count="1"><xf/></cellStyleXfs><cellXfs count="50">' + ''.join(xf(f, 0, a) for f in (0, 1) for a in AL) + xf(0, 0, 'fill') + xf(0, 14),
 xs_xf = xf(0, '\1'),
 xs_st3 = '</cellXfs><cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles></styleSheet>',
 xs_sh1 = XML + '<worksheet ' + SS + '><cols>', xs_col = '<col min="\1" max="\1" width="', xs_col2 = '.7" customWidth="1"/>',
 xs_sh2 = '</cols><sheetData>', xs_row = '<row r="\1">', xs_rowe = '</row>', xs_c = '<c r="', xs_s = '" s="', xs_n = '"><v>', xs_e = '</v></c>',
 xs_t = '" t="inlineStr"><is><t xml:space="preserve">', xs_te = '</t></is></c>', xs_f = '"><f>', xs_fs = '" t="str"><f>', xs_fe = '" t="e"><f>', xs_v = '</f><v>', xs_fn = '</f></c>',
 xs_sh3 = '</sheetData></worksheet>',
 os_mt = ODSK, os_mf = manifest(ODSK),
 os_st = odf('document-styles', 'office', 'style', 'fo') + ' office:version="1.2"><office:styles><style:default-style style:family="table-cell"><style:text-properties style:font-name="Arial" fo:font-family="Arial" fo:font-size="10pt"/></style:default-style></office:styles></office:document-styles>',
 os_c1 = odf('document-content', 'office', 'style', 'text', 'table', 'number', 'fo') + ' xmlns:of="urn:oasis:names:tc:opendocument:xmlns:of:1.2" office:version="1.2"><office:automatic-styles>',
 os_f0 = nst('number', NUM % ''), os_f1 = nst('currency', '<number:currency-symbol>$</number:currency-symbol>' + NUM % ' number:grouping="true"'),
 os_f2 = nst('number', NUM % ' number:grouping="true"'), os_f3 = nst('percentage', NUM % '' + '<number:text>%</number:text>'),
 os_f4 = nst('number', '<number:scientific-number number:min-integer-digits="1" number:decimal-places="\2" number:min-exponent-digits="2"/>'),
 os_xf = cst('\1', '', ' style:data-style-name="N\1"'),
 os_c2 = '<number:date-style style:name="ND" number:automatic-order="true" number:format-source="language"><number:day number:style="long"/><number:text>/</number:text>'
   '<number:month number:style="long"/><number:text>/</number:text><number:year number:style="long"/></number:date-style>'
   + ''.join(cst(b * 4 + i, tal(a) + BOLD * b) for b in (0, 1) for i, a in enumerate(AL) if a or b)
   + cst(8, '<style:table-cell-properties style:repeat-content="true"/>') + cst(9, '', ' style:data-style-name="ND"'),
 os_co = '<style:style style:name="w\1" style:family="table-column"><style:table-column-properties style:column-width="', os_co2 = 'mm"/></style:style>',
 os_c3 = '</office:automatic-styles><office:body><office:spreadsheet><table:table table:name="',
 os_cu = '<table:table-column table:style-name="w\1"/>',
 os_gap = '<table:table-row table:number-rows-repeated="\1"><table:table-cell/></table:table-row>', os_row = '<table:table-row>', os_rowe = '</table:table-row>',
 os_cg = '<table:table-cell table:number-columns-repeated="\1"/>', os_cell = '<table:table-cell', os_sn = ' table:style-name="c\1"',
 os_fo = ' table:formula="of:=', os_vs = ' office:value-type="string"', os_vf = ' office:value-type="float" office:value="', os_vp = ' office:value-type="percentage" office:value="',
 os_vc = ' office:value-type="currency" office:currency="USD" office:value="', os_vd = ' office:value-type="date" office:date-value="',
 os_p = '><text:p>', os_pe = '</text:p></table:table-cell>', os_e = '</table:table></office:spreadsheet></office:body></office:document-content>',
)
W = 'xmlns:w="' + OX + 'wordprocessingml/2006/main"'
def wst(font, half): return ('<w:rPrDefault><w:rPr><w:rFonts w:ascii="%s" w:hAnsi="%s" w:cs="%s"/><w:sz w:val="%d"/><w:szCs w:val="%d"/></w:rPr></w:rPrDefault>' % (font, font, font, half, half))
def ost(font, pt): return '<style:text-properties fo:font-family="%s" fo:font-size="%dpt"/>' % (font, pt)
def page(w, h): return '<w:pgSz w:w="%d" w:h="%d"/>' % (w, h)
def opage(w, h): return ' fo:page-width="%s" fo:page-height="%s"' % (w, h)
TEXTS = dict(
 dx_ct = types(('/word/document.xml', 'wordprocessingml.document.main'), ('/word/styles.xml', 'wordprocessingml.styles')),
 dx_rl = rels(('officeDocument', 'word/document.xml')), dx_dr = rels(('styles', 'styles.xml')),
 dx_st1 = XML + '<w:styles ' + W + '><w:docDefaults>', dx_sa = wst('Arial', 24), dx_sb = wst('Courier New', 20),
 dx_st2 = '</w:docDefaults><w:style w:type="paragraph" w:default="1" w:styleId="Normal"><w:name w:val="Normal"/></w:style></w:styles>',
 dx_h = XML + '<w:document ' + W + '><w:body>', dx_p = '<w:p>', dx_pb = '<w:pPr><w:pageBreakBefore/></w:pPr>', dx_pe = '</w:p>',
 dx_r = '<w:r>', dx_rp = '<w:rPr>', dx_b = '<w:b/>', dx_i = '<w:i/>', dx_u = '<w:u w:val="single"/>',
 dx_su = '<w:vertAlign w:val="superscript"/>', dx_sd = '<w:vertAlign w:val="subscript"/>', dx_rpe = '</w:rPr>',
 dx_t = '<w:t xml:space="preserve">', dx_te = '</w:t>', dx_tab = '<w:tab/>', dx_re = '</w:r>',
 dx_e1 = '<w:sectPr>', dx_a4 = page(11906, 16838), dx_us = page(12240, 15840),
 dx_e2 = '<w:pgMar w:top="1134" w:right="1134" w:bottom="1134" w:left="1134" w:header="720" w:footer="720" w:gutter="0"/></w:sectPr></w:body></w:document>',
 ot_mt = ODTK, ot_mf = manifest(ODTK),
 ot_s1 = odf('document-styles', 'office', 'style', 'fo') + ' office:version="1.2"><office:styles><style:default-style style:family="paragraph"><style:paragraph-properties style:tab-stop-distance="0.5in"/>',
 ot_sa = ost('Arial', 12), ot_sb = ost('Courier New', 10),
 ot_s2 = '</style:default-style></office:styles><office:automatic-styles><style:page-layout style:name="L"><style:page-layout-properties', ot_a4 = opage('21cm', '29.7cm'), ot_us = opage('8.5in', '11in'),
 ot_s3 = ' fo:margin="2cm"/></style:page-layout></office:automatic-styles><office:master-styles><style:master-page style:name="Standard" style:page-layout-name="L"/></office:master-styles></office:document-styles>',
 ot_c1 = odf('document-content', 'office', 'style', 'text', 'fo') + ' office:version="1.2"><office:automatic-styles>' + style('B', 'paragraph', '<style:paragraph-properties fo:break-before="page"/>'),
 ot_t = '<style:style style:name="T\1" style:family="text"><style:text-properties', ot_b = ' fo:font-weight="bold"', ot_i = ' fo:font-style="italic"',
 ot_u = ' style:text-underline-style="solid" style:text-underline-width="auto" style:text-underline-color="font-color"',
 ot_su = ' style:text-position="super 58%"', ot_sd = ' style:text-position="sub 58%"', ot_te = '/></style:style>',
 ot_c2 = '</office:automatic-styles><office:body><office:text>', ot_p = '<text:p>', ot_pb = '<text:p text:style-name="B">', ot_pe = '</text:p>',
 ot_sp = '<text:span text:style-name="T\1">', ot_spe = '</text:span>', ot_s = '<text:s/>', ot_tab = '<text:tab/>', ot_e = '</office:text></office:body></office:document-content>',
)

# ---- Mouse Calc 1.1: a sheet begins with $883 bytes of the program's own
# variables. They are the ones of an empty sheet (6502retro's RetroInv writes
# them too, build/mchdr.pk), without the texts that were in memory by chance.
# address: bytes, or byte * times; everything else is 0
MOUSECALC = '''0:8C9583004F031701010B00C00000011400000107FBC9AAD0F7EABD8CC03004BD88C060A9008000007E 29:FF*190 E7:04-16 FA:FF*235 203:29 204:2B-9F 322:01-FE 420:01-3F
47B:11158300605A0863631E5A00640079047D930DCB00864D5C00001A007D 49F:01 4AC:2006F3A0A01303 4BF:0C 503:817E*128
603:4C35AC4CB4A64C9EBE4C229B4CBF9F00F0FD00C100C200C300C4209B00C6209B1BFD00C100C200C300C4209B00C6209B07C305C34BB84EB85B9EA59B0601A37E000004
64A:0C00010005000001000000041001 65C:C3 664:0601
66D:0403BCBC80028D85BE8EA8BC291FAABD5FB88D86BEAEA8BC2000BFCCDDBEB00160A212DD40BAF005CA10F8A213BD53BAAEA8BC38600007BCBCC3
6AF:01BCA0A0BCBC80020ABCBCE30400000101 6C9:020101020003BCBC007D0103017F0D04010002EF000C000100 6E2:A0*21 6F7:B34CF0A24C3CA396 783:20*256'''
def mouse():
    h = bytearray(0x883)
    for w in MOUSECALC.split():
        a, b = w.split(':'); a = int(a, 16)
        b, n = b.split('*') if '*' in b else (b, '1')
        if '-' in b: x, y = (int(v, 16) for v in b.split('-')); b = bytes(range(x, y + 1))
        else: b = bytes.fromhex(b)
        b *= int(n); h[a:a + len(b)] = b
    return h
def packbits(d):
    out, i = bytearray(), 0
    def run(k):
        j = k
        while j < len(d) and j - k < 128 and d[j] == d[k]: j += 1
        return j - k
    while i < len(d):
        n = run(i)
        if n >= 3: out += bytes([257 - n, d[i]]); i += n; continue
        k = i
        while k < len(d) and k - i < 128 and run(k) < 3: k += 1
        out += bytes([k - i - 1]) + d[i:k]; i = k
    return bytes(out)

def pack(d):
    """the texts with the pairs of bytes that come most often as one, 128 to
    255; those may be in others (zip.s, zt) -> the texts, the pairs"""
    t = {k: list(v.encode()) for k, v in d.items()}; pairs = []
    while len(pairs) < 128:
        n = {}
        for v in t.values():
            last = None
            for a, b in zip(v, v[1:]):
                if a > 3 and b > 3:
                    if a == b == last: last = None; continue
                    n[a, b] = n.get((a, b), 0) + 1; last = a if a == b else None
        p = max(n, key = lambda x: (n[x], x)); c = 128 + len(pairs); pairs.append(p)
        for k, v in t.items():
            o, i = [], 0
            while i < len(v):
                if tuple(v[i:i + 2]) == p: o.append(c); i += 2
                else: o.append(v[i]); i += 1
            t[k] = o
    return t, pairs
def data(label, b):
    return ['%-9shex %s' % ('' if i else label, bytes(b[i:i + 32]).hex().upper()) for i in range(0, len(b), 32)]
def texts(d):
    t, p = pack(d); o = data('zspair', [x for q in p for x in q])
    for k, v in t.items(): o += data(k, v + [0])
    return o
if __name__ == '__main__':
    if sys.argv[1] == 'check':
        from xlrd.formula import func_defs
        for n, name, c, m in FUNCTIONS:
            d = func_defs[n]
            if d[0] != name or (d[1] == d[2]) != (c >= 0) or (c >= 0 and c != d[1]): print(n, name, c, d)
            for i in range(d[2] if d[2] < 30 else 4):
                k = d[6][min(i, len(d[6]) - 1)] if d[6] else ''
                if (k == 'R') != bool(m >> min(i, 7) & 1): print(n, name, 'argument', i, d)
        sys.exit()
    o = ['* made by tools/mkxml.py: do not edit', '* the functions: name, number, arguments ($FF: any), which are references']
    for i, (n, name, c, m) in enumerate(FUNCTIONS):
        o += ["%-9sasc '%s',00" % ('' if i else 'fntab', name), '         dw %d' % n, '         dfb %d,%d' % (c & 255, m)]
    o += ['         dfb 0', '* the start of a Mouse Calc sheet, packed']
    o += data('mchdr', packbits(mouse()) + bytes([128])) + texts(SHEETS)
    open(sys.argv[1], 'w').write('\n'.join(o) + '\n')
    o = ['* made by tools/mkxml.py: do not edit'] + texts(TEXTS)
    open(sys.argv[2], 'w').write('\n'.join(o) + '\n')
