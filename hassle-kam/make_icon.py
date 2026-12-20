import zlib, struct, math
S = 1024
px = bytearray(S * S * 3)
def setp(x, y, r, g, b):
    if 0 <= x < S and 0 <= y < S:
        i = (y * S + x) * 3
        px[i:i+3] = bytes((r, g, b))
for y in range(S):
    for x in range(S):
        setp(x, y, 18, 20, 19)
cx = cy = S // 2
for y in range(S):
    for x in range(S):
        d = math.hypot(x - cx, y - cy)
        if 317 < d < 343:
            setp(x, y, 210, 180, 120)
for i in range(6):
    a = math.radians(i * 60 + 15); a2 = math.radians(i * 60 + 75)
    x1, y1 = cx + 300 * math.cos(a), cy + 300 * math.sin(a)
    x2, y2 = cx + 130 * math.cos(a2), cy + 130 * math.sin(a2)
    for t in range(401):
        x = x1 + (x2 - x1) * t / 400; y = y1 + (y2 - y1) * t / 400
        for dy in range(-11, 12):
            for dx in range(-11, 12):
                if dx*dx + dy*dy <= 121:
                    setp(int(x) + dx, int(y) + dy, 230, 230, 225)
raw = b''.join(b'\x00' + bytes(px[y*S*3:(y+1)*S*3]) for y in range(S))
def chunk(t, data):
    c = struct.pack('>I', len(data)) + t + data
    return c + struct.pack('>I', zlib.crc32(t + data) & 0xffffffff)
png = (b'\x89PNG\r\n\x1a\n'
       + chunk(b'IHDR', struct.pack('>IIBBBBB', S, S, 8, 2, 0, 0, 0))
       + chunk(b'IDAT', zlib.compress(raw, 6))
       + chunk(b'IEND', b''))
import os
_out = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'HassleKam/Assets.xcassets/AppIcon.appiconset/icon-1024.png')
open(_out, 'wb').write(png)
print('icon written', len(png))
