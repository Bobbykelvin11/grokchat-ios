import math, struct, zlib

S = 1024
px = bytearray()

def star(x, y):
    # concave 4-point star (astroid-like), centered, in [-1,1]
    ax, ay = abs(x), abs(y)
    return (ax ** 0.55 + ay ** 0.55) <= 1.0

for y in range(S):
    for x in range(S):
        u = (x + 0.5) / S * 2 - 1
        v = (y + 0.5) / S * 2 - 1
        # background: soft vertical gradient
        t = (v + 1) / 2
        r = int(18 + 10 * (1 - t))
        g = int(18 + 10 * (1 - t))
        b = int(23 + 12 * (1 - t))
        # radial glow behind the mark
        d = math.sqrt(u * u + v * v)
        glow = max(0.0, 1.0 - d / 0.85) ** 2 * 26
        r = min(255, int(r + glow)); g = min(255, int(g + glow)); b = min(255, int(b + glow))
        # star, slightly inset
        sx, sy = u / 0.62, (v - 0.01) / 0.62
        if star(sx, sy):
            r, g, b = 246, 246, 250
        px += bytes((r, g, b))

def chunk(tag, data):
    return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

raw = bytearray()
for y in range(S):
    raw.append(0)
    raw += px[y * S * 3:(y + 1) * S * 3]

png = b"\x89PNG\r\n\x1a\n"
png += chunk(b"IHDR", struct.pack(">IIBBBBB", S, S, 8, 2, 0, 0, 0))
png += chunk(b"IDAT", zlib.compress(bytes(raw), 9))
png += chunk(b"IEND", b"")
open("GrokChat/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png", "wb").write(png)
print("icon bytes:", len(png))
