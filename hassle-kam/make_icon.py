#!/usr/bin/env python3
# X相机图标生成（纯 Python 绘制，无第三方素材）
# 产出：主图标 icon-1024.png（四色 X）+ 备选 AppIcon-Moss/Orange/Noel (@2x 120, @3x 180，60pt 标准尺寸；此前 180/270 尺寸不符导致切换闪退)
# 文件名沿用 HassleKam 工程的备选图标槽位，内容换成哈苏苔绿/柯达黄/法新社蓝。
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


def render(S, body, top, x_colors, dot):
    """x_colors: (左上, 右上, 左下, 右下) 四段 X 的颜色；dot: 右上圆点色。"""
    px = bytearray(S * S * 3)
    th = int(S * 0.16)
    cx, cy = S * 0.5, S * 0.58
    half = S * 0.30          # X 半宽/半高
    bar = S * 0.085          # X 笔画半宽（垂直距离）
    sx, sy, sr = S * 0.84, S * 0.08, S * 0.042
    for y in range(S):
        for x in range(S):
            n = ((x * 73856093) ^ (y * 19349663)) % 11 - 5
            if y < th:
                t = y / max(th, 1)
                r = int(top[0] * (1.12 - 0.42 * t)); g = int(top[1] * (1.12 - 0.42 * t)); b = int(top[2] * (1.12 - 0.42 * t))
                col = (min(255, r), min(255, g), min(255, b))
            else:
                col = (max(0, body[0] + n), max(0, body[1] + n), max(0, body[2] + n))
            # X：两条对角带
            dx, dy = x - cx, y - cy
            if abs(dx) <= half and abs(dy) <= half:
                d1 = abs(dx - dy) / math.sqrt(2)   # 主对角（左上-右下）
                d2 = abs(dx + dy) / math.sqrt(2)   # 副对角（右上-左下）
                if d1 < bar or d2 < bar:
                    if dy < 0:
                        col = x_colors[0] if dx < 0 else x_colors[1]
                    else:
                        col = x_colors[2] if dx < 0 else x_colors[3]
            # 快门钮（顶盖右上）
            d = math.hypot(x - sx, y - sy)
            if d < sr * 1.35:
                col = (150, 148, 140)
            if d < sr:
                col = dot
            i = (y * S + x) * 3
            px[i:i+3] = bytes(col)
    return px


KODAK_Y = (242, 183, 5)
LEICA_R = (227, 6, 19)
HASSEL_G = (107, 120, 98)
AFP_B = (0, 87, 168)
CREAM = (239, 234, 217)

VARIANTS = [
    # (文件名, 机身, 顶盖, X四色, 圆点)
    ("primary", (22, 23, 25), (176, 178, 180), (KODAK_Y, LEICA_R, HASSEL_G, AFP_B), LEICA_R),
    ("AppIcon-Moss", (62, 74, 58), (52, 60, 50), (CREAM, CREAM, CREAM, CREAM), (232, 116, 36)),
    ("AppIcon-Orange", (26, 24, 20), KODAK_Y, (KODAK_Y, KODAK_Y, LEICA_R, LEICA_R), LEICA_R),
    ("AppIcon-Noel", (11, 42, 74), (227, 236, 245), (CREAM, CREAM, (140, 190, 230), (140, 190, 230)), AFP_B),
]

for name, body, top, x_colors, dot in VARIANTS:
    if name == "primary":
        write_png(os.path.join(BASE, 'HassleKam/Assets.xcassets/AppIcon.appiconset/icon-1024.png'),
                  1024, render(1024, body, top, x_colors, dot))
    else:
        for scale, size in ((2, 120), (3, 180)):
            write_png(os.path.join(BASE, f'HassleKam/Icons/{name}@{scale}x.png'),
                      size, render(size, body, top, x_colors, dot))
print('all icons done')
