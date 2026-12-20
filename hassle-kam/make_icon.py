#!/usr/bin/env python3
# HassleKam 图标生成（纯 Python 绘制，无第三方素材）
# 产出：主图标 icon-1024.png + 备选图标 AppIcon-Moss/Orange/Noel (@2x 180, @3x 270)
import zlib, struct, math, os

BASE = os.path.dirname(os.path.abspath(__file__))


def write_png(path, S, px):
    raw = b''.join(b'\x00' + bytes(px[y*S*3:(y+1)*S*3]) for y in range(S))
    def chunk(t, data):
        c = struct.pack('>I', len(data)) + t + data
        return c + struct.pack('>I', zlib.crc32(t + data) & 0xffffffff)
    png = (b'\x89PNG\r\n\x1a\n'
           + chunk(b'IHDR', struct.pack('>IIBBBBB', S, S, 8, 2, 0, 0, 0))
           + chunk(b'IDAT', zlib.compress(raw, 6))
           + chunk(b'IEND', b''))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    open(path, 'wb').write(png)
    print('icon written', path, len(png))


def render(S, body, top, accent, dots=False):
    px = bytearray(S * S * 3)
    def setp(x, y, r, g, b):
        if 0 <= x < S and 0 <= y < S:
            i = (y * S + x) * 3
            px[i:i+3] = bytes((r, g, b))
    def blend(x, y, r, g, b, a):
        if 0 <= x < S and 0 <= y < S:
            i = (y * S + x) * 3
            px[i] = int(px[i] * (1 - a) + r * a)
            px[i+1] = int(px[i+1] * (1 - a) + g * a)
            px[i+2] = int(px[i+2] * (1 - a) + b * a)
    # 机身底色 + 蒙皮噪点
    for y in range(S):
        for x in range(S):
            n = ((x * 73856093) ^ (y * 19349663)) % 13 - 6
            setp(x, y, max(0, body[0] + n), max(0, body[1] + n), max(0, body[2] + n))
    # 顶盖条（银色/深色金属渐变）
    th = int(S * 0.16)
    for y in range(th):
        t = y / max(th, 1)
        r = int(top[0] * (1.15 - 0.45 * t)); g = int(top[1] * (1.15 - 0.45 * t)); b = int(top[2] * (1.15 - 0.45 * t))
        for x in range(S):
            setp(x, y, min(255, r), min(255, g), min(255, b))
    # 顶盖下沿刻线
    for x in range(S):
        setp(x, th, 10, 10, 10); setp(x, th + 1, 90, 90, 88)
    cx, cy = S // 2, int(S * 0.58)
    # 镜头外圈（金属环 + 黑圈 + 玻璃）
    for y in range(S):
        for x in range(S):
            d = math.hypot(x - cx, y - cy)
            if d < S * 0.335:
                setp(x, y, 28, 28, 30)
            if S * 0.315 < d < S * 0.335:
                setp(x, y, 176, 172, 160)
            if d < S * 0.27:
                setp(x, y, 12, 14, 18)
            if d < S * 0.185:
                # 玻璃径向渐变（深蓝绿）
                t = d / (S * 0.185)
                setp(x, y, int(16 + 26 * (1 - t)), int(42 + 60 * (1 - t)), int(52 + 66 * (1 - t)))
            if d < S * 0.085:
                setp(x, y, 6, 10, 14)
    # 玻璃高光
    hx, hy = cx - int(S * 0.09), cy - int(S * 0.10)
    for y in range(S):
        for x in range(S):
            d = math.hypot(x - hx, y - hy)
            if d < S * 0.055:
                blend(x, y, 220, 240, 245, 0.55 * (1 - d / (S * 0.055)))
    # 光圈叶片线
    for i in range(6):
        a = math.radians(i * 60 + 15); a2 = math.radians(i * 60 + 78)
        x1, y1 = cx + S * 0.26 * math.cos(a), cy + S * 0.26 * math.sin(a)
        x2, y2 = cx + S * 0.10 * math.cos(a2), cy + S * 0.10 * math.sin(a2)
        for t in range(201):
            x = x1 + (x2 - x1) * t / 200; y = y1 + (y2 - y1) * t / 200
            w = max(2, S // 170)
            for dy in range(-w, w + 1):
                for dx in range(-w, w + 1):
                    if dx * dx + dy * dy <= w * w:
                        blend(int(x) + dx, int(y) + dy, 200, 205, 200, 0.8)
    # 快门钮（右上，accent 色圆 + 金属环）
    sx, sy, sr = int(S * 0.82), int(S * 0.08), int(S * 0.045)
    for y in range(S):
        for x in range(S):
            d = math.hypot(x - sx, y - sy)
            if d < sr * 1.35:
                setp(x, y, 150, 148, 140)
            if d < sr:
                setp(x, y, accent[0], accent[1], accent[2])
    # H 标识（左上刻字，像素绘制）
    hx0, hy0, hw, hh, t = int(S * 0.09), int(S * 0.045), int(S * 0.075), int(S * 0.075), max(3, S // 90)
    for y in range(hy0, hy0 + hh):
        for x in range(hx0, hx0 + hw):
            if x < hx0 + t or x > hx0 + hw - t or abs(y - (hy0 + hh // 2)) < t // 2:
                setp(x, y, 235, 233, 226)
    if dots:  # 圣诞限定：红绿金小圆点
        cols = [(196, 48, 49), (46, 125, 72), (212, 175, 55)]
        for i in range(14):
            ang = i / 14 * 2 * math.pi
            dx, dy = cx + int(S * 0.42 * math.cos(ang)), cy + int(S * 0.42 * math.sin(ang))
            r = int(S * 0.022)
            for y in range(dy - r, dy + r):
                for x in range(dx - r, dx + r):
                    if math.hypot(x - dx, y - dy) < r:
                        c = cols[i % 3]
                        setp(x, y, c[0], c[1], c[2])
    return px


VARIANTS = [
    # (文件名, 机身, 顶盖, 快门色, 圆点)
    ("primary", (24, 26, 25), (168, 166, 158), (232, 116, 36), False),
    ("AppIcon-Moss", (62, 74, 58), (52, 60, 50), (232, 116, 36), False),
    ("AppIcon-Orange", (30, 28, 27), (196, 96, 32), (245, 240, 230), False),
    ("AppIcon-Noel", (20, 30, 26), (140, 30, 34), (212, 175, 55), True),
]

for name, body, top, accent, dots in VARIANTS:
    if name == "primary":
        write_png(os.path.join(BASE, 'HassleKam/Assets.xcassets/AppIcon.appiconset/icon-1024.png'),
                  1024, render(1024, body, top, accent, dots))
    else:
        for scale, size in ((2, 180), (3, 270)):
            write_png(os.path.join(BASE, f'HassleKam/Icons/{name}@{scale}x.png'),
                      size, render(size, body, top, accent, dots))
print('all icons done')
