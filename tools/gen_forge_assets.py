# Placeholder asset library for Map Forge: flat shapes with an identifying letter.
# Pure stdlib (no PIL): minimal RGBA PNG writer + 5x7 bitmap font.
import zlib, struct, os, math, random

OUT = "assets/forge"

FONT = {
 "T": ["11111","00100","00100","00100","00100","00100","00100"],
 "P": ["11110","10001","10001","11110","10000","10000","10000"],
 "M": ["10001","11011","10101","10101","10001","10001","10001"],
 "R": ["11110","10001","10001","11110","10100","10010","10001"],
 "B": ["11110","10001","10001","11110","10001","10001","11110"],
 "G": ["01110","10001","10000","10111","10001","10001","01110"],
 "W": ["10001","10001","10001","10101","10101","11011","10001"],
 "S": ["01111","10000","10000","01110","00001","00001","11110"],
 "D": ["11110","10001","10001","10001","10001","10001","11110"],
 "H": ["10001","10001","10001","11111","10001","10001","10001"],
}

class Img:
    def __init__(self, w, h, rgba=(0, 0, 0, 0)):
        self.w, self.h = w, h
        self.px = [list(rgba) for _ in range(w * h)]

    def blend(self, x, y, c):
        if not (0 <= x < self.w and 0 <= y < self.h):
            return
        r, g, b, a = c
        if a == 0:
            return
        d = self.px[y * self.w + x]
        if a == 255:
            d[:] = [r, g, b, 255]
            return
        f = a / 255.0
        na = d[3] + (255 - d[3]) * f
        for i, s in enumerate((r, g, b)):
            d[i] = int(round(s * f + d[i] * (1 - f)))
        d[3] = int(round(na))

    def circle(self, cx, cy, rad, c):
        for y in range(int(cy - rad) - 1, int(cy + rad) + 2):
            for x in range(int(cx - rad) - 1, int(cx + rad) + 2):
                d = math.hypot(x + 0.5 - cx, y + 0.5 - cy)
                if d <= rad:
                    cov = min(1.0, rad - d)  # cheap antialiasing on the last pixel
                    self.blend(x, y, (c[0], c[1], c[2], int(c[3] * cov)))

    def tri(self, p0, p1, p2, c):
        xs = [p0[0], p1[0], p2[0]]
        ys = [p0[1], p1[1], p2[1]]
        def side(a, b, p):
            return (b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0])
        for y in range(int(min(ys)), int(max(ys)) + 1):
            for x in range(int(min(xs)), int(max(xs)) + 1):
                p = (x + 0.5, y + 0.5)
                d1, d2, d3 = side(p0, p1, p), side(p1, p2, p), side(p2, p0, p)
                if not ((d1 < 0 or d2 < 0 or d3 < 0) and (d1 > 0 or d2 > 0 or d3 > 0)):
                    self.blend(x, y, c)

    def rect(self, x0, y0, x1, y1, c):
        for y in range(int(y0), int(y1)):
            for x in range(int(x0), int(x1)):
                self.blend(x, y, c)

    def letter(self, ch, cx, cy, px, c):
        rows = FONT[ch]
        w, h = 5 * px, 7 * px
        ox, oy = cx - w // 2, cy - h // 2
        for ry, row in enumerate(rows):
            for rx, v in enumerate(row):
                if v == "1":
                    self.rect(ox + rx * px, oy + ry * px, ox + (rx + 1) * px, oy + (ry + 1) * px, c)

    def noise(self, amount, seed, alpha=26):
        rnd = random.Random(seed)
        for i in range(self.w * self.h):
            if self.px[i][3] == 0:
                continue
            d = rnd.randint(-amount, amount)
            for k in range(3):
                self.px[i][k] = max(0, min(255, self.px[i][k] + d))
        return self

    def save(self, name):
        raw = bytearray()
        for y in range(self.h):
            raw.append(0)
            for x in range(self.w):
                raw.extend(bytes(self.px[y * self.w + x]))
        def chunk(tag, data):
            return (struct.pack(">I", len(data)) + tag + data
                    + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF))
        png = (b"\x89PNG\r\n\x1a\n"
               + chunk(b"IHDR", struct.pack(">IIBBBBB", self.w, self.h, 8, 6, 0, 0, 0))
               + chunk(b"IDAT", zlib.compress(bytes(raw), 9))
               + chunk(b"IEND", b""))
        path = os.path.join(OUT, name)
        if os.path.exists(path):
            # Never overwrite real artwork that replaced a placeholder.
            print("   skip (exists)", path)
            return
        with open(path, "wb") as f:
            f.write(png)
        print("  ", path, self.w, "x", self.h)


def tile(name, color, letter, seed):
    """Ground tile: flat colour, subtle grain, faint letter watermark for identification."""
    im = Img(128, 128, color + (255,))
    im.noise(10, seed)
    im.letter(letter, 64, 64, 6, (255, 255, 255, 11))
    im.save(name)


def stamp_blob(name, size, color, dark, letter, squash=1.0):
    im = Img(size, size)
    r = size * 0.40
    im.circle(size / 2, size / 2 / squash + size * (1 - 1 / squash) / 2, r + 2, dark + (255,))
    im.circle(size / 2, size / 2 / squash + size * (1 - 1 / squash) / 2, r, color + (255,))
    im.letter(letter, size // 2, size // 2, max(2, size // 22), (255, 255, 255, 235))
    im.save(name)


def stamp_tri(name, size, color, dark, letter, cap=None):
    im = Img(size, size)
    apex = (size / 2, size * 0.08)
    bl = (size * 0.06, size * 0.94)
    br = (size * 0.94, size * 0.94)
    im.tri((apex[0], apex[1] - 3), (bl[0] - 3, bl[1] + 3), (br[0] + 3, br[1] + 3), dark + (255,))
    im.tri(apex, bl, br, color + (255,))
    if cap:
        im.tri(apex, (size * 0.34, size * 0.40), (size * 0.66, size * 0.40), cap + (255,))
    im.letter(letter, size // 2, int(size * 0.68), max(2, size // 20), (255, 255, 255, 235))
    im.save(name)


os.makedirs(OUT, exist_ok=True)
print("tiles:")
tile("tile_grass.png",    (104, 142,  72), "G", 1)
tile("tile_forest.png",   ( 62,  96,  56), "T", 2)
tile("tile_water.png",    ( 62, 106, 150), "W", 3)
tile("tile_sand.png",     (198, 176, 122), "S", 4)
tile("tile_rock.png",     (126, 126, 130), "R", 5)
tile("tile_dirt.png",     (140, 112,  82), "D", 6)
tile("tile_highland.png", (150, 140, 110), "H", 7)
print("stamps:")
stamp_blob("stamp_tree.png",  96,  (72, 128, 62), (40, 74, 38), "T")
stamp_tri ("stamp_pine.png",  96,  (54, 104, 62), (32, 66, 40), "P")
stamp_tri ("stamp_mountain.png", 192, (132, 130, 128), (86, 84, 84), "M", cap=(238, 240, 244))
stamp_blob("stamp_rock.png",  72,  (140, 140, 144), (92, 92, 96), "R", squash=1.25)
stamp_blob("stamp_bush.png",  56,  (94, 142, 76), (56, 88, 48), "B")
print("done")
