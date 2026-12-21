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

# ---- v1.4.5 极简备选图标（世界级审美：留白/抽象相机元素，2x 超采样抗锯齿）----
def _seg_dist(px, py, x1, y1, x2, y2):
    dx, dy = x2 - x1, y2 - y1
    t = max(0.0, min(1.0, ((px - x1) * dx + (py - y1) * dy) / (dx * dx + dy * dy)))
    return math.hypot(px - (x1 + t * dx), py - (y1 + t * dy))

def render_minimal(S, kind):
    SS = 2; N = S * SS
    def col_at(x, y):
        u, v = x / N, y / N
        dx, dy = u - 0.5, v - 0.5
        r = math.hypot(dx, dy)
        if kind == 'Noir':
            bg = (12, 12, 14)
            if abs(r - 0.117) < 0.011: return (240, 238, 232)
            if _seg_dist(u, v, 0.293, 0.293, 0.707, 0.707) < 0.013 or _seg_dist(u, v, 0.707, 0.293, 0.293, 0.707) < 0.013:
                return (201, 162, 39)
            return bg
        if kind == 'Ivory':
            if r < 0.041: return (200, 30, 35)
            for rr, w in [(0.293, 0.015), (0.21, 0.009), (0.127, 0.007)]:
                if abs(r - rr) < w: return (22, 22, 24)
            return (242, 238, 228)
        if kind == 'Moss':
            if abs(r - 0.303) < 0.013: return CREAM
            for i in range(6):
                a = math.radians(i * 60 + 18)
                x1, y1 = 0.5 + 0.146 * math.cos(a), 0.5 + 0.146 * math.sin(a)
                a2 = a + math.radians(115)
                x2, y2 = 0.5 + 0.293 * math.cos(a2), 0.5 + 0.293 * math.sin(a2)
                if _seg_dist(u, v, x1, y1, x2, y2) < 0.011: return CREAM
            return (52, 66, 48)
        if kind == 'Orange':
            if r < 0.053: return (200, 30, 35)
            if _seg_dist(u, v, 0.313, 0.313, 0.687, 0.687) < 0.043 or _seg_dist(u, v, 0.687, 0.313, 0.313, 0.687) < 0.043:
                return (20, 18, 12)
            return KODAK_Y
        if kind == 'Noel':
            if r < 0.045: return KODAK_Y
            m, L, w = 0.244, 0.186, 0.017
            for cx, cy, sx, sy in [(m, m, 1, 1), (1 - m, m, -1, 1), (m, 1 - m, 1, -1), (1 - m, 1 - m, -1, -1)]:
                if _seg_dist(u, v, cx, cy, cx + sx * L, cy) < w or _seg_dist(u, v, cx, cy, cx, cy + sy * L) < w:
                    return (245, 246, 248)
            return (10, 34, 66)
        # Rouge
        if r < 0.057: return (18, 18, 20)
        if abs(r - 0.186) < 0.010: return (255, 255, 255)
        if r < 0.303: return (205, 25, 32)
        return (248, 248, 246)
    px = bytearray(S * S * 3)
    for y in range(S):
        for x in range(S):
            acc = [0, 0, 0]
            for oy in range(SS):
                for ox in range(SS):
                    c = col_at(x * SS + ox, y * SS + oy)
                    acc[0] += c[0]; acc[1] += c[1]; acc[2] += c[2]
            i = (y * S + x) * 3
            px[i:i+3] = bytes(a // (SS * SS) for a in acc)
    return px

for kind in ['Noir', 'Ivory', 'Moss', 'Orange', 'Noel', 'Rouge']:
    for scale, size in ((2, 120), (3, 180)):
        write_png(os.path.join(BASE, f'HassleKam/Icons/AppIcon-{kind}@{scale}x.png'),
                  size, render_minimal(size, kind))
print('minimal icons done')
