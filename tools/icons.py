"""icons.py - the icons of AWGS Convert, drawn from shapes in the Finder's
dithered 640-mode colours: '#' black, '.' white, ' ' clear, and COLOURS.

    python3 icons.py src/setico.s OUT.ICONS

writes the big icon of the window (Merlin hex lines) and the Finder's icon
file (type $CA). MIT License - (C) 2026 Michele Di Paola"""
import struct, sys
W, H = 28, 28                   # a pixel: two 640-mode dots, one line
COLOURS = {'#': 0x0, '.': 0xF, 'b': 0x1, 'r': 0x4, 'G': 0xC, 'p': 0x7}

# the diamond with a hand by which the Finder shows AppleWorks GS
# (a design of Claris: it stands here for the program the files go to)
AWGS = """
          #
         bb#
        bbbb#
       bbbbbG#
      bbbbbGGG#
     bbbbbGGGGG#
    bbbbbGGGGGGG#
   bbbbbGGGGGGGGG#
  ##bbbGGGGGGGGGGG#
 ####bGGGGGGGGGGGGG#
#####.GGGGGG#####GGG#
 ###...GGGG#ppppp#G#
  #.....GG#pp#pppp###bbb
   #.....G#p#G#ppppppbbb
    #...######pppppppbbb
     #.....#pppppppppbbb
      #.....#########bbb
       #.....#       bbb
        #...#
         #.#
          #""".split('\n')[1:]

def rect(c, x0, y0, x1, y1, fill = '.'):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            c[y][x] = '#' if y in (y0, y1) or x in (x0, x1) else fill

def app():
    """a DOS text page, an arrow, AppleWorks GS"""
    c = [[' '] * W for _ in range(H)]
    rect(c, 0, 0, 13, 13, 'b')                          # DOS: white on blue
    for y, n in ((2, 9), (4, 7), (6, 9), (8, 5), (10, 6)):
        for x in range(2, 2 + n): c[y][x] = '.'
    for y, r in enumerate(AWGS, 7):
        for x, p in enumerate(r, 4):
            if p != ' ': c[y][x] = p
    for x in range(0, 4): c[23][x] = c[24][x] = 'r'     # the arrow, clear of it
    for i in range(4):
        for y in range(20 + i, 28 - i): c[y][3 + i] = 'r'
    return [''.join(r) for r in c]
APP = app()
SMALL = ["#####   ", "#bbb#   ", "#b.b##  ", "#bb##G# ", "####G#G#", "    ..# ", "rr   #  ", "        "]

def icon(rows):
    """type ($8000: colour), image size, height, width, image, mask"""
    w = len(rows[0]); img = msk = b''
    for r in rows:
        for x in range(0, w, 2):
            v = [(0xF, 0) if p == ' ' else (COLOURS[p], 0xF) for p in r[x:x + 2]]
            img += bytes([v[0][0] << 4 | v[1][0]]); msk += bytes([v[0][1] << 4 | v[1][1]])
    return struct.pack('<4H', 0x8000, len(img), len(rows), w) + img + msk

def record(name, kind, aux, big, small):
    p = lambda s, n: (bytes([len(s)]) + s.encode()).ljust(n, b'\0')
    b = p('', 64) + p(name, 16) + struct.pack('<HH', kind, aux) + icon(big) + icon(small)
    return struct.pack('<H', len(b) + 2) + b

if __name__ == '__main__':
    d = icon([''.join(p * 2 for p in r) for r in APP for _ in (0, 1)])
    with open(sys.argv[1], 'w') as f:
        f.write('* made by tools/icons.py: do not edit\n')
        for i in range(0, len(d), 32):
            f.write('%-9shex %s\n' % ('' if i else 'seticon', d[i:i + 32].hex().upper()))
    with open(sys.argv[2], 'wb') as f:
        f.write(struct.pack('<IHI', 0, 1, 0) + bytes(16) + record('AWGS.CONVERT*', 0xB3, 0, APP, SMALL) + b'\0\0')
