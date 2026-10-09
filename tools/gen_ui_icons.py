# Small UI icons for the master window, drawn rather than sourced: two 24x24
# RGBA glyphs in plain white, so the dark theme can show them as-is.
# Pure stdlib - same minimal PNG writer as tools/gen_forge_assets.py.
import zlib, struct, os, math

OUT = "assets/ui"
W = H = 24
INK = (235, 238, 242)


class Img:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.px = [[0, 0, 0, 0] for _ in range(w * h)]

    def blend(self, x, y, c, a):
        if not (0 <= x < self.w and 0 <= y < self.h) or a <= 0:
            return
        a = min(255, int(a))
        d = self.px[y * self.w + x]
        f = a / 255.0
        for i in range(3):
            d[i] = int(round(c[i] * f + d[i] * (1 - f)))
        d[3] = max(d[3], a)

    def rect(self, x0, y0, x1, y1, c, a=255):
        for y in range(int(y0), int(y1)):
            for x in range(int(x0), int(x1)):
                self.blend(x, y, c, a)

    def disc(self, cx, cy, r, c, a=255):
        for y in range(int(cy - r) - 1, int(cy + r) + 2):
            for x in range(int(cx - r) - 1, int(cx + r) + 2):
                d = math.hypot(x + 0.5 - cx, y + 0.5 - cy)
                if d <= r:
                    self.blend(x, y, c, a * min(1.0, r - d + 0.5))

    def ring(self, cx, cy, rx, ry, width, c, a=255):
        for y in range(self.h):
            for x in range(self.w):
                dx = (x + 0.5 - cx) / rx
                dy = (y + 0.5 - cy) / ry
                d = math.hypot(dx, dy)
                edge = abs(d - 1.0) * min(rx, ry)
                if edge <= width * 0.5:
                    self.blend(x, y, c, a * min(1.0, width * 0.5 - edge + 0.5))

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
        with open(path, "wb") as f:
            f.write(png)
        print("  ", path)


os.makedirs(OUT, exist_ok=True)

# Eye: which map the players are looking at.
eye = Img(W, H)
eye.ring(12, 12, 10.5, 6.0, 2.0, INK)
eye.disc(12, 12, 3.4, INK)
eye.save("icon_eye.png")

# Grid with a centre mark: line the map image up with the grid.
grid = Img(W, H)
for x in (3, 10.5, 18):          # vertical rules
    grid.rect(x, 3, x + 1.5, 21, INK, 210)
for y in (3, 10.5, 18):          # horizontal rules
    grid.rect(3, y, 21, y + 1.5, INK, 210)
grid.disc(11.25, 11.25, 3.2, INK)
grid.save("icon_align.png")
print("done")
