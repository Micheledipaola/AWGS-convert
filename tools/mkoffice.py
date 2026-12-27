"""mkoffice.py OUT.s - the fixed parts of the Office files (office.py) and the
Unicode of the Apple IIgs's characters, for the assembler.
MIT License - (C) 2026 Michele Di Paola"""
import sys
from office import *
o = ['* made by tools/mkoffice.py: do not edit']
def table(label, data, note = ''):
    if note: o.append('* ' + note)
    for i in range(0, len(data), 32):
        o.append('%-9shex %s' % ('' if i else label, data[i:i + 32].hex().upper()))
def value(name, n): o.append('%-9s= %d' % (name, n))
table('cfhdr', cfb_header()[:CFB_DIFAT], 'the header of a compound file, up to the list of the FAT sectors')
value('CFNFAT', CFB_NFAT); value('CFDIR', CFB_DIR)
table('docdir', DOCDIR, "a document's directory"); table('xlsdir', XLSDIR, "a workbook's")
value('DSTART', D_START)
table('fibt', fib(), "Word 97's file information block"); value('FIBLEN', len(fib()))
value('FIBMAC', F_MAC); value('FIBCBM', F_CBMAC); value('FIBCCP', F_CCP)
for k in FC: value('FB' + k.upper(), F_FCLCB + 8 * FC[k])
for i, s in enumerate(SHEETS): table('stsh%d' % i, s, 'style sheet: ' + ('paragraphs' if i else 'columns'))
value('STSHLEN', len(SHEETS[0])); assert len(SHEETS[0]) == len(SHEETS[1])
table('dopt', dop(), 'document properties'); value('DOPLEN', len(dop()))
table('ffnt', fonts(), 'fonts'); value('FFNLEN', len(fonts()))
table('sepa4', sepx('A4'), 'the page: A4, US letter'); table('seplt', sepx('US')); value('SEPLEN', len(sepx('A4')))
g = xls_globals()
table('xglob', g, "a workbook up to its sheet's record"); value('XGLEN', len(g))
table('xbof', SHEET_BOF); value('XBOFLEN', len(SHEET_BOF))
table('xwin', WINDOW2); value('XWINLEN', len(WINDOW2))
for n, v in (('XFLAB', XF_LABEL), ('XFBOLD', XF_BOLD), ('XFFILL', XF_FILL), ('XFDATE', XF_DATE), ('XFNUM', XF_NUM)): value(n, v)
table('cvmuni', b''.join(u16(ord(bytes([c]).decode('mac_roman'))) for c in range(128, 256)), 'Apple IIgs $80-$FF -> Unicode')
open(sys.argv[1], 'w').write('\n'.join(o) + '\n')
