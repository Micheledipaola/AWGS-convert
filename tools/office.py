"""office.py - the fixed parts of a Word 97 document and of an Excel 97
workbook, for ../src/offtabs.s (mkoffice.py) and for the reference writer that
the tests compare with (../tests/model.py).

The formats are Microsoft's published ones: [MS-CFB] compound files, [MS-DOC]
Word 97-2003, [MS-XLS] Excel 97-2003.
MIT License - (C) 2026 Michele Di Paola"""
import struct

def u16(*v): return struct.pack('<%dH' % len(v), *[x & 0xFFFF for x in v])
def u32(*v): return struct.pack('<%dI' % len(v), *[x & 0xFFFFFFFF for x in v])

# ---- the compound file: header and directory ----
FREE, END, FATSECT = 0xFFFFFFFF, 0xFFFFFFFE, 0xFFFFFFFD
MAXFAT = 109                            # FAT sectors that the header can list

def cfb_header():                       # number of FAT sectors, directory: to fill
    return (bytes.fromhex('D0CF11E0A1B11AE1') + bytes(16)
        + u16(0x3E, 3, 0xFFFE, 9, 6) + bytes(10)
        + u32(0, 0, 0, 0x1000, END, 0, END, 0) + u32(*[FREE] * MAXFAT))
CFB_NFAT, CFB_DIR, CFB_DIFAT = 44, 48, 76

def entry(name, kind, left = FREE, child = FREE, clsid = bytes(16), start = END, black = 1):
    n = name.encode('utf-16-le')
    return (n.ljust(64, b'\0') + u16(len(n) + 2 if n else 0) + bytes([kind, black])
        + u32(left, FREE, child) + clsid + bytes(20) + u32(start, 0, 0))
D_START, D_SIZE = 116, 120              # in an entry
EMPTY = bytes(66) + bytes(2) + u32(FREE, FREE, FREE) + bytes(48)

def clsid(d): return u32(d) + u16(0, 0) + bytes.fromhex('C000000000000046')
DOCDIR = (entry('Root Entry', 5, child = 1, clsid = clsid(0x20906))
    + entry('WordDocument', 2, left = 2) + entry('1Table', 2, black = 0) + EMPTY)
XLSDIR = (entry('Root Entry', 5, child = 1, clsid = clsid(0x20820))
    + entry('Workbook', 2) + EMPTY + EMPTY)

# ---- Word 97 ----
FCMIN = 1024                            # where the text starts in WordDocument
FONTS = [('Times New Roman', 0x12, 0x16), ('Symbol', 0x12, 0x16),
         ('Arial', 0x22, 0x26), ('Courier New', 0x35, 0x35)]

def fonts():
    o = u16(len(FONTS), 0)
    for i, (n, f, _) in enumerate(FONTS):
        b = (bytes([f | 4]) + u16(400) + bytes([2 if n == 'Symbol' else 0, 0]) + bytes(10)
             + bytes(24) + n.encode('utf-16-le') + bytes(2))
        o += bytes([len(b)]) + b
    return o

def style(sti, name, kind, base, nxt, *upx):
    n = name.encode('utf-16-le')
    b = u16(sti, kind | base << 4, len(upx) | nxt << 4, 0, 0) + u16(len(name)) + n + bytes(2)
    for x in upx:
        b += u16(len(x)) + x
        if len(b) & 1: b += b'\0'
    b = b[:6] + u16(len(b)) + b[8:]
    return u16(len(b)) + b

def stylesheet(font, half):
    """Normal: font (an index in FONTS), size in half points"""
    chpx = b''.join(u16(s, font) for s in (0x4A4F, 0x4A50, 0x4A51)) + u16(0x4A43, half)
    stshi = u16(15, 10, 1, 91, 15, 0, 0, 0, 0)
    o = u16(len(stshi)) + stshi
    o += style(0, 'Normal', 1, 0xFFF, 0, u16(0), chpx)
    o += u16(0) * 9
    o += style(65, 'Default Paragraph Font', 2, 0xFFF, 10, b'')
    return o + u16(0) * 4
SHEETS = (stylesheet(3, 20), stylesheet(2, 24))     # columns; paragraphs

def dop():
    d = bytearray(500)
    d[0:2] = u16(0x0002)                # widow control
    d[2:4] = u16(1 << 2)                # notes from 1
    d[8:10] = u16(0)
    d[10:12] = u16(720)                 # tab stops
    d[14:16] = u16(360)
    d[32:34] = u16(1)
    return bytes(d)

def sepx(paper):
    w, h = (11906, 16838) if paper == 'A4' else (12240, 15840)
    b = u16(0xB01F, w, 0xB020, h, 0xB021, 1134, 0xB022, 1134, 0x9023, 1134, 0x9024, 1134)
    return u16(len(b)) + b

FC = dict(stsh = 1, sed = 6, chpx = 12, papx = 13, ffn = 15, dop = 31, clx = 33)
def fib():
    b = u16(0xA5EC, 0xC1, 0, 0x409, 0, 0x1200, 0xBF) + bytes(10) + u32(FCMIN, 0)
    assert len(b) == 32
    b += u16(14) + u16(*[0] * 13, 0x409)
    b += u16(22) + u32(*[0] * 22)
    b += u16(93) + bytes(93 * 8) + u16(0)
    return b
F_MAC, F_CBMAC, F_CCP, F_FCLCB = 28, 64, 76, 154

# ---- Excel 97 ----
def rec(t, b): return u16(t, len(b)) + b
XF_LABEL, XF_BOLD, XF_FILL, XF_DATE, XF_NUM = 15, 19, 23, 24, 25
def formats():
    """number formats after the built-in ones, and each XF's: fixed,
    dollars, commas, per cent with 0-7 decimals, scientific with 0-7"""
    fm, use = [], []
    def num(s):
        built = {'General': 0, '0': 1, '0.00': 2, '#,##0': 3, '#,##0.00': 4,
                 '0%': 9, '0.00%': 10, '0.00E+00': 11}
        if s in built: return built[s]
        if s not in fm: fm.append(s)
        return 164 + fm.index(s)
    d = [''] + ['.' + '0' * n for n in range(1, 8)]
    for f in ('0%s', '"$"#,##0%s', '#,##0%s', '0%s%%', '0%sE+00'):
        use += [num(f % x) for x in d]
    return fm, use

def xls_globals():
    """up to the sheet's record: its name and what follows is made there"""
    fm, use = formats()
    def font(weight): return rec(0x31, u16(200, 0, 0x7FFF, weight, 0) + bytes(4)
        + bytes([5, 0]) + 'Arial'.encode())
    o = rec(0x809, u16(0x600, 5, 0x0DBB, 0x07CC) + u32(0x41, 6))
    o += rec(0x42, u16(1200)) + rec(0x3D, u16(0, 0, 0x3000, 0x2000, 0x38, 0, 0, 1, 600))
    o += rec(0x22, u16(0))
    o += font(400) * 4 + font(700)      # (the bold one is number 5: there is no 4)
    for i, f in enumerate(fm):
        o += rec(0x41E, u16(164 + i, len(f)) + b'\0' + f.encode())
    def xf(font = 0, fmt = 0, align = 0, sty = False, used = 0):
        return rec(0xE0, u16(font, fmt, 0xFFF5 if sty else 1) + bytes([0x20 | align, 0, 0, used])
                   + u32(0, 0) + u16(0x20C0))
    o += xf(sty = True)
    for f in (1, 1, 2, 2) + (0,) * 10: o += xf(f, sty = True, used = 0xF4)
    for f in (0, 5):                    # text: as it is, left, centre, right
        for a in (0, 1, 2, 3): o += xf(f, 0, a, used = 0x18 if f or a else 0)
    o += xf(0, 0, 4, used = 0x10) + xf(0, 14, used = 4)
    for f in use: o += xf(0, f, used = 4)
    return o + rec(0x293, u16(0x8000) + b'\0\xFF')

SHEET_BOF = rec(0x809, u16(0x600, 0x10, 0x0DBB, 0x07CC) + u32(0x41, 6))
WINDOW2 = rec(0x23E, u16(0x6B6, 0, 0, 64, 0, 0, 0) + u32(0)) + rec(0x0A, b'')
