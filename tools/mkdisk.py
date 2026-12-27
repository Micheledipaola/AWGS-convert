"""mkdisk.py - ProDOS volumes for the Apple IIgs: reads them, and makes new
ones, with files that have a resource fork.

    python3 mkdisk.py OUT.po [en it ...]     the 800K disk of AWGS Convert,
                                             from out/ (see ../build.sh)
MIT License - (C) 2026 Michele Di Paola"""
import datetime, os, struct, sys

NOW = datetime.datetime(2026, 12, 27, 12, 0)

def date(d = NOW):
    return struct.pack('<HH', d.year % 100 << 9 | d.month << 5 | d.day, d.hour << 8 | d.minute)

def file(name, kind, aux, data, rsrc = None, **more):
    return dict(name = name, type = kind, aux = aux, data = data, rsrc = rsrc, **more)

class Volume:
    """files: from file(); directories: dict(name, dir = [...])"""
    def __init__(self, name, blocks, files, boot = b''):
        self.name, self.blocks, self.image = name, blocks, bytearray(blocks * 512)
        self.free = 6 + (blocks + 4095) // 4096
        self.put(0, boot[:1024])
        self.directory(files, root = True)
        for b in range(self.free, blocks): self.image[3072 + b // 8] |= 0x80 >> b % 8

    def block(self):
        self.free += 1
        if self.free > self.blocks: raise SystemExit('the volume is full')
        return self.free - 1

    def put(self, n, data): self.image[n * 512:n * 512 + len(data)] = data

    def index(self, blocks):
        b = self.block()
        self.put(b, bytes(x & 255 for x in blocks).ljust(256, b'\0') + bytes(x >> 8 for x in blocks))
        return b

    def fork(self, data):
        """-> storage type, first block, blocks, length"""
        first, b = self.free, []
        for i in range(0, max(1, len(data)), 512):
            d = data[i:i + 512]
            if i and not any(d): b.append(0); continue          # a hole
            b.append(self.block()); self.put(b[-1], d)
        if len(b) == 1: return 1, b[0], 1, len(data)
        n = [self.index(b[i:i + 256]) for i in range(0, len(b), 256)]
        if len(n) == 1: return 2, n[0], self.free - first, len(data)
        return 3, self.index(n), self.free - first, len(data)

    def directory(self, files, root = False, parent = None, name = None):
        n = max(4 if root else 1, (len(files) + 13) // 13)
        blocks = [2, 3, 4, 5] if root else []
        while len(blocks) < n: blocks.append(self.block())
        out = [bytearray(512) for _ in blocks]
        for i, b in enumerate(out):
            struct.pack_into('<HH', b, 0, blocks[i - 1] if i else 0, blocks[i + 1] if i + 1 < n else 0)
        nm = (name or self.name).encode()
        h = (bytes([(0xF0 if root else 0xE0) | len(nm)]) + nm.ljust(15, b'\0')
             + bytes([0 if root else 0x75]) + bytes(7) + date() + bytes([5 if root else 0, 0, 0xC3, 39, 13])
             + struct.pack('<H', len(files))
             + (struct.pack('<HH', 6, self.blocks) if root else struct.pack('<HBB', *parent, 39)))
        out[0][4:43] = h
        for i, f in enumerate(files, 1):
            b, at = divmod(i, 13)
            if 'dir' in f:
                k, c = self.directory(f['dir'], parent = (blocks[b], at + 1), name = f['name'])
                st, kind, aux, size = 0xD, 0x0F, 0, c * 512
            elif f['rsrc'] is not None:                         # two forks
                k, st, kind, aux, size = self.block(), 5, f['type'], f['aux'], 512
                x = bytearray(512); c = 1
                for o, d in ((0, f['data']), (256, f['rsrc'])):
                    t, first, used, size1 = self.fork(d); c += used
                    x[o:o + 8] = struct.pack('<BHHI', t, first, used, size1)[:8]
                x[8:44] = f.get('finfo', bytes(36))
                self.put(k, x)
            else:
                (st, k, c, size), kind, aux = self.fork(f['data']), f['type'], f['aux']
            nm = f['name'].upper().encode()
            assert len(nm) < 16, f['name']
            case = 0x8000 | sum(0x4000 >> j for j, ch in enumerate(f['name']) if ch.islower())
            out[b][4 + at * 39:43 + at * 39] = (bytes([st << 4 | len(nm)]) + nm.ljust(15, b'\0') + bytes([kind])
                + struct.pack('<HH', k, c) + struct.pack('<I', size)[:3] + date() + struct.pack('<H', case)
                + bytes([f.get('access', 0xE3)]) + struct.pack('<H', aux) + date() + struct.pack('<H', blocks[0]))
        for b, d in zip(blocks, out): self.put(b, d)
        return blocks[0], n

class Disk:
    """a volume that is read: walk() gives (path, file()...)"""
    def __init__(self, path):
        d = open(path, 'rb').read()
        self.image = d[struct.unpack_from('<I', d, 24)[0]:] if d[:4] == b'2IMG' else d
    def block(self, n): return self.image[n * 512:n * 512 + 512]
    def fork(self, st, k, size):
        def ix(n): b = self.block(n); return [b[i] | b[i + 256] << 8 for i in range(256)]
        bl = [k] if st == 1 else ix(k) if st == 2 else [x for n in ix(k)[:128] for x in (ix(n) if n else [0] * 256)]
        return b''.join(self.block(b) if b else bytes(512) for b in bl[:(size + 511) // 512])[:size]
    def tree(self, key = 2):
        out, b, first = [], key, 1
        while b:
            d = self.block(b)
            for i in range(first, 13):
                e = d[4 + i * 39:43 + i * 39]; st = e[0] >> 4
                if not st: continue
                name = e[1:1 + (e[0] & 15)].decode()
                k, = struct.unpack_from('<H', e, 17); size = int.from_bytes(e[21:24], 'little')
                if st == 0xD: out.append(dict(name = name, dir = self.tree(k))); continue
                more = dict(access = e[30]); r = None
                if st == 5:
                    x = self.block(k); more['finfo'] = x[8:44]
                    v = [(x[o], struct.unpack_from('<H', x, o + 1)[0], int.from_bytes(x[o + 5:o + 8], 'little')) for o in (0, 256)]
                    data, r = self.fork(*v[0]), self.fork(*v[1])
                else: data = self.fork(st, k, size)
                out.append(file(name, e[16], struct.unpack_from('<H', e, 31)[0], data, r, **more))
            b, first = struct.unpack_from('<H', d, 2)[0], 0
        return out

def load(name): return open(name, 'rb').read()

if __name__ == '__main__':
    os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
    out = sys.argv[1]; langs = sys.argv[2:] or ['en', 'it']
    text = lambda n: load(n).decode('utf-8').encode('mac_roman').replace(b'\n', b'\r')
    where = dict(en = 'English', it = 'Italiano')
    readme = dict(en = 'Read.Me', it = 'Leggimi')
    files = []
    for l in langs:
        d = [file('AWGS.Convert', 0xB3, 0xDB03, load('out/%s/AWGS.CONVERT' % l), load('out/%s/AWGS.CONVERT.r' % l))]
        if os.path.exists('docs/disk_%s.txt' % l): d.append(file(readme.get(l, 'Read.Me'), 0x04, 0, text('docs/disk_%s.txt' % l)))
        files.append(dict(name = where.get(l, l.upper()), dir = d))
    files.append(dict(name = 'Icons', dir = [file('AWGS.Conv.Icons', 0xCA, 0, load('out/%s/AWGS.CONV.ICONS' % langs[0]))]))
    v = Volume('AWGS.CONVERT', 1600, files)
    open(out, 'wb').write(v.image)
    print(out, len(v.image), 'bytes,', 1600 - v.free, 'blocks free')
