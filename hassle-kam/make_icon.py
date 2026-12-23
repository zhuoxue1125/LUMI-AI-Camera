#!/usr/bin/env python3
# zcam 图标生成（纯标准库自绘，无第三方素材、无字母 X）
# 各品牌相机元素：机身剪影 + 顶盖拨盘 + 镜头光圈叶片 + 品牌色点缀。
# 产出：主图标 icon-1024.png + 备选 AppIcon-* (@2x 120, @3x 180)。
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


def mix(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def shade(c, f):
    return tuple(max(0, min(255, int(v * f))) for v in c)


def rrect(x, y, x0, y0, x1, y1, r):
    """圆角矩形内判定（归一化坐标）。"""
    cx = min(max(x, x0 + r), x1 - r)
    cy = min(max(y, y0 + r), y1 - r)
    return (x - cx) ** 2 + (y - cy) ** 2 <= r * r if (x < x0 + r or x > x1 - r or y < y0 + r or y > y1 - r) else (x0 <= x <= x1 and y0 <= y <= y1)


def render(S, spec):
    bg_top, bg_bot = spec['bg']
    body, top_plate, accent, ring = spec['body'], spec['top'], spec['accent'], spec['ring']
    px = bytearray(S * S * 3)
    for py in range(S):
        v = py / S
        for pxx in range(S):
            u = pxx / S
            # 背景：纵向渐变 + 中心微光晕 + 细颗粒
            col = mix(bg_top, bg_bot, v)
            glow = max(0.0, 1 - math.hypot(u - 0.5, v - 0.46) * 1.9)
            col = mix(col, shade(col, 1.35), glow * 0.35)
            n = ((pxx * 73856093) ^ (py * 19349663)) % 7 - 3
            col = tuple(max(0, min(255, c + n)) for c in col)

            # 机身剪影
            bx0, by0, bx1, by1 = 0.13, 0.30, 0.87, 0.76
            if spec.get('square'):
                bx0, bx1, by0, by1 = 0.17, 0.83, 0.26, 0.80
            if rrect(u, v, bx0, by0, bx1, by1, 0.055):
                # 皮革纹理
                tex = ((pxx * 31) ^ (py * 57)) % 9 - 4
                col = tuple(max(0, min(255, c + tex)) for c in body)
                # 顶盖
                if v < by0 + 0.115:
                    col = mix(top_plate, shade(top_plate, 0.72), (v - by0) / 0.115)
                # 底边高光线
                if v > by1 - 0.012:
                    col = shade(body, 1.5)
                # 品牌色饰条
                if spec.get('stripe') and by0 + 0.115 < v < by0 + 0.15:
                    col = accent
            # 取景器小窗（顶盖左）
            if rrect(u, v, bx0 + 0.045, by0 + 0.028, bx0 + 0.17, by0 + 0.088, 0.018):
                col = (18, 22, 30)
                if u < bx0 + 0.085 and v < by0 + 0.055:
                    col = (90, 130, 170)
            # 快门拨盘（顶盖右）：圆钮 + 刻痕
            dx, dy = u - (bx1 - 0.105), v - (by0 + 0.058)
            d = math.hypot(dx, dy)
            if d < 0.052:
                col = shade(top_plate, 0.55)
            if d < 0.040:
                ang = math.atan2(dy, dx)
                col = shade(top_plate, 1.12 if math.sin(ang * 12) > 0 else 0.82)
            if d < 0.016:
                col = accent
            # 品牌圆点（徕卡红点位 / 通用徽标点）
            if spec.get('dot'):
                dd = math.hypot(u - (bx1 - 0.075), v - (by0 + 0.20))
                if dd < 0.045:
                    col = accent
                if dd < 0.045 and v < by0 + 0.185:
                    col = shade(accent, 1.25)
            # 法新社取景框四角
            if spec.get('brackets'):
                arm, th = 0.11, 0.016
                for cx, cy, sx, sy in ((0.10, 0.16, 1, 1), (0.90, 0.16, -1, 1),
                                       (0.10, 0.86, 1, -1), (0.90, 0.86, -1, -1)):
                    in_h = abs(v - cy) < th / 2 and (u - cx) * sx > -th and (u - cx) * sx < arm
                    in_v = abs(u - cx) < th / 2 and (v - cy) * sy > -th and (v - cy) * sy < arm
                    if in_h or in_v:
                        col = (235, 242, 250)
            # 镜头：同心环 + 光圈叶片 + 玻璃高光
            lx = spec.get('lens_x', 0.5)
            ly = 0.545 if not spec.get('square') else 0.545
            lr = spec.get('lens_r', 0.185)
            dx, dy = u - lx, v - ly
            d = math.hypot(dx, dy)
            if d < lr:
                col = (16, 16, 18)
            if d < lr * 0.94:
                ang = math.atan2(dy, dx)
                knurl = 1.18 if math.sin(ang * 36) > 0 else 0.78
                col = shade(ring, knurl * (0.85 + 0.3 * (1 - d / lr)))
            if d < lr * 0.78:
                col = (24, 25, 28)
            if d < lr * 0.70:
                col = shade(accent, 0.9)
            if d < lr * 0.64:
                # 光圈叶片：六边形孔 + 叶片明暗
                ang = math.atan2(dy, dx)
                blade = 0.5 + 0.5 * math.sin(ang * 6 + d / lr * 2.2)
                col = mix((10, 14, 22), (38, 58, 86), blade * 0.75)
                # 玻璃镀膜色晕
                coat = max(0.0, 1 - math.hypot(dx + lr * 0.28, dy + lr * 0.30) / (lr * 0.85))
                col = mix(col, spec.get('coat', (70, 110, 170)), coat * 0.55)
            # 六边形光圈孔
            if d < lr * 0.34:
                ang = abs((math.atan2(dy, dx) % (math.pi / 3)) - math.pi / 6)
                if d * math.cos(ang) < lr * 0.30:
                    col = (5, 6, 9)
            # 镜面高光点
            hd = math.hypot(u - (lx - lr * 0.34), v - (ly - lr * 0.38))
            if hd < lr * 0.13:
                col = mix(col, (255, 255, 255), 0.85 * (1 - hd / (lr * 0.13)))
            # 底部刻字线（抽象铭牌）
            if 0.825 < v < 0.838 and 0.36 < u < 0.64:
                col = mix(col, accent, 0.75)
            i = (py * S + pxx) * 3
            px[i:i+3] = bytes(col)
    return px


def downsample(px, S, T):
    if S == T:
        return px
    out = bytearray(T * T * 3)
    f = S // T
    for y in range(T):
        for x in range(T):
            r = g = b = 0
            for yy in range(y * f, (y + 1) * f):
                base = yy * S * 3
                for xx in range(x * f, (x + 1) * f):
                    i = base + xx * 3
                    r += px[i]; g += px[i + 1]; b += px[i + 2]
            j = (y * T + x) * 3
            n = f * f
            out[j], out[j + 1], out[j + 2] = r // n, g // n, b // n
    return out


SPECS = {
    # zcam 主图标：曜黑机身 + 银顶盖 + 金圈镜头
    'primary': dict(bg=((38, 40, 46), (10, 11, 14)), body=(26, 27, 31),
                    top=(196, 198, 202), accent=(242, 140, 40), ring=(150, 152, 158),
                    coat=(80, 120, 190)),
    # 哈苏：苔绿方机身 + 橙快门
    'AppIcon-Moss': dict(bg=((52, 64, 48), (24, 32, 22)), body=(40, 48, 38),
                         top=(120, 128, 112), accent=(232, 116, 36), ring=(170, 172, 164),
                         square=True, coat=(90, 140, 120)),
    # 柯达：黄底黑机身红饰条
    'AppIcon-Orange': dict(bg=((250, 196, 20), (232, 150, 8)), body=(24, 22, 20),
                           top=(242, 183, 5), accent=(227, 24, 55), ring=(210, 180, 90),
                           stripe=True, coat=(120, 90, 160)),
    # 法新社：午夜蓝 + 取景框四角
    'AppIcon-Noel': dict(bg=((16, 48, 96), (6, 20, 44)), body=(18, 30, 52),
                         top=(210, 222, 236), accent=(227, 6, 19), ring=(150, 180, 215),
                         brackets=True, coat=(80, 150, 220)),
    # 理光：哑光黑小机身 + 绿环，镜头偏左
    'AppIcon-Noir': dict(bg=((30, 31, 34), (8, 9, 11)), body=(18, 19, 21),
                         top=(52, 54, 58), accent=(64, 170, 110), ring=(90, 92, 96),
                         lens_x=0.46, lens_r=0.165, coat=(60, 150, 120)),
    # 富士：银顶黑身 + 红拨盘
    'AppIcon-Ivory': dict(bg=((238, 234, 222), (205, 198, 182)), body=(28, 28, 30),
                          top=(214, 216, 220), accent=(230, 0, 18), ring=(170, 172, 176),
                          coat=(90, 120, 180)),
    # 徕卡：黑机身银顶 + 红点
    'AppIcon-Rouge': dict(bg=((44, 44, 48), (14, 14, 16)), body=(20, 20, 22),
                          top=(205, 207, 210), accent=(227, 6, 19), ring=(160, 162, 166),
                          dot=True, coat=(100, 110, 170)),
    # 松下：石墨青 + 青环
    'AppIcon-Pana': dict(bg=((20, 52, 58), (8, 24, 30)), body=(22, 34, 38),
                         top=(96, 140, 148), accent=(40, 200, 210), ring=(120, 170, 178),
                         coat=(50, 180, 200)),
}

for name, spec in SPECS.items():
    if name == 'primary':
        write_png(os.path.join(BASE, 'HassleKam/Assets.xcassets/AppIcon.appiconset/icon-1024.png'),
                  1024, render(1024, spec))
    else:
        big = render(720, spec)
        for scale, size in ((2, 120), (3, 180)):
            write_png(os.path.join(BASE, f'HassleKam/Icons/{name}@{scale}x.png'),
                      size, downsample(big, 720, size))
print('all icons done')
