"""Draws every picture Cat Toy ships (CatToy/Media). Run: python3 tools/draw_art.py. Never edit the .tga files by hand."""
import os, struct, numpy as np
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'CatToy', 'Media')
N, S = 128, 4                       # file size, supersampling
PAD = 1.34                          # frame size = ring diameter x PAD (Ring.lua has the same number)
RATIOS = [0.0104 * (0.25 / 0.0104) ** (i / 29) for i in range(30)]   # thickness / diameter; same formula in Ring.lua

def save(name, rgba):               # 32 bit, not packed, bottom row first
    a = (np.clip(rgba, 0, 1) * 255 + .5).astype(np.uint8)
    h, w = a.shape[:2]
    with open(os.path.join(OUT, name + '.tga'), 'wb') as f:
        f.write(struct.pack('<BBBHHBHHHHBB', 0, 0, 2, 0, 0, 0, 0, 0, w, h, 32, 8))
        f.write(a[::-1, :, [2, 1, 0, 3]].tobytes())

def grid(w, h=None):
    h = h or w
    y, x = np.mgrid[0:h * S, 0:w * S]
    return (x + .5) / S - w / 2, h / 2 - (y + .5) / S      # x right, y up, in file pixels

def down(p):                        # premultiplied average, back to straight colour
    h, w = p.shape[0] // S, p.shape[1] // S
    q = p.reshape(h, S, w, S, 4).mean((1, 3))
    a = q[..., 3:]
    return np.concatenate([np.where(a > 1e-4, q[..., :3] / np.maximum(a, 1e-4), 0), a], -1)

def over(p, cov, rgb, alpha=1):     # paint colour with coverage over a premultiplied picture
    a = (cov * alpha)[..., None]
    return np.concatenate([np.array(rgb) * a, a], -1) + p * (1 - a)

cov = lambda d: np.clip(.5 - d * S, 0, 1)
blank = lambda x: np.zeros(x.shape + (4,))
clear_white = lambda im: np.concatenate([np.where(im[..., 3:] > 1e-4, im[..., :3], 1), im[..., 3:]], -1)

def rings():
    x, y = grid(N)
    r, th = np.hypot(x, y), np.arctan2(x, y) % (2 * np.pi)   # clockwise from the top
    R = N / 2 / PAD; D = 2 * R; o = .021 * D
    for i, q in enumerate(RATIOS):
        t = q * D
        plain = np.abs(r - R) - t / 2
        seg = 2 * np.pi / 16; half = seg * .62 / 2
        dash = np.maximum(plain, (np.abs(th % seg - half) - half) * R)
        for kind, d in (('plain', plain), ('dash', dash)):
            for out in (0, 1):
                p = blank(x)
                if out: p = over(p, cov(d - o), (0, 0, 0), .6)
                im = down(over(p, cov(d), (1, 1, 1)))
                save(f'Rings/{kind}_{i + 1:02d}{"o" if out else ""}', im if out else clear_white(im))
        for out in (0, 1):
            p = blank(x)
            for k, ph, g in ((5, 0, .78), (6, 2, .9), (4, 4, 1)):
                d = np.abs(r - R - .043 * D * np.sin(k * th + ph)) - max(t * .7, .9) / 2
                if out: p = over(p, cov(d - o * .7), (0, 0, 0), .55)
                p = over(p, cov(d), (g, g, g))
            im = down(p)
            save(f'Rings/yarn_{i + 1:02d}{"o" if out else ""}', im if out else clear_white(im))

def bez(p, n=24):
    t = np.linspace(0, 1, n)[:, None]; p = np.array(p, float)
    return (1 - t) ** 3 * p[0] + 3 * (1 - t) ** 2 * t * p[1] + 3 * (1 - t) * t * t * p[2] + t ** 3 * p[3]

def inside(x, y, poly):
    c = np.zeros(x.shape, bool); n = len(poly)
    for i in range(n):
        (x1, y1), (x2, y2) = poly[i], poly[(i + 1) % n]
        if y1 != y2:
            c ^= ((y1 > y) != (y2 > y)) & (x < (x2 - x1) * (y - y1) / (y2 - y1) + x1)
    return c

def line(x, y, a, b, w):
    ax, ay = a; dx, dy = b[0] - ax, b[1] - ay; L = dx * dx + dy * dy or 1
    t = np.clip(((x - ax) * dx + (y - ay) * dy) / L, 0, 1)
    return np.hypot(x - ax - t * dx, y - ay - t * dy) - w / 2

def plume(p, x, y, ox, oy, s):       # a feather hanging down from ox, oy, 40 x s long
    u, v = (oy - y) / s, (x - ox) / s
    poly = np.concatenate([bez([(0, 0), (7, 9), (24, 12), (40, 5)]), bez([(40, 5), (32, -5), (12, -8), (0, 0)])])
    big = (poly - (20, 1)) * 1.07 + (20, 1)
    p = over(p, inside(u, v, big).astype(float), (0, 0, 0), .75)
    p = over(p, inside(u, v, poly).astype(float), (1, 1, 1))
    for a, b in (((-3, -1), (35, 4)), ((11, 1), (15, 7)), ((18, 2), (24, 8)), ((14, 1), (19, -4)), ((22, 2), (28, -2))):
        p = over(p, cov(line(u, v, a, b, 1) * s), (.35, .35, .35), .7)
    return p

def small():
    x, y = grid(N)
    p = blank(x)                     # the string starts in the middle, so turning the picture swings it from there
    p = over(p, cov(line(x, y, (0, 0), (0, -22), 3.6)), (0, 0, 0), .5)
    p = over(p, cov(line(x, y, (0, 0), (0, -22), 2)), (.95, .95, .95))
    save('hang', down(plume(p, x, y, 0, -20, 1.05)))
    x, y = grid(64); r = np.hypot(x, y)
    save('feather', down(plume(blank(x), x, y, 0, 27, 1.35)))
    save('dot', down(over(over(blank(x), cov(r - 29), (0, 0, 0), .75), cov(r - 21), (1, 1, 1))))
    save('soft', down(over(blank(x), cov(r - 28), (1, 1, 1))))
    g = np.clip(1 - r / 31, 0, 1) ** 1.6
    save('glow', clear_white(down(over(blank(x), g, (1, 1, 1)))))
    x, y = grid(32)                  # our own arrow for the settings picture; its tip is 2, 2 from the corner
    tip = np.array([(0, 0), (0, 17), (4.5, 13), (7.5, 20), (10.5, 18.7), (7.6, 12), (13, 12)]) * (1, -1) + (-14, 14)
    d = np.min([line(x, y, tip[i], tip[(i + 1) % 7], 0) for i in range(7)], 0) * np.where(inside(x, y, tip), -1, 1)
    save('pointer', down(over(over(blank(x), cov(d - 1.1), (.05, .04, .04)), cov(d), (.96, .94, .90))))
    x, y = grid(16)
    save('line', clear_white(down(over(blank(x), np.clip((8 - np.abs(y)) / 3, 0, 1), (1, 1, 1)))))
    # boxes with small round corners
    x, y = grid(32)
    q = np.hypot(np.maximum(np.abs(x) - 12, 0), np.maximum(np.abs(y) - 12, 0)) - 4
    save('box', clear_white(down(over(blank(x), cov(q), (1, 1, 1)))))
    save('edge', clear_white(down(over(blank(x), cov(np.abs(q + .5) - .5), (1, 1, 1)))))
    # hills for the preview, tinted in game
    w, h = 256, 64
    x, y = grid(w, h); X, Y = (x + w / 2) / w, (y + h / 2) / h
    for i, f in enumerate((.62 + .11 * np.sin(X * 11) + .05 * np.sin(X * 23 + 1), .40 + .06 * np.sin(X * 6 + 2), .17 + .04 * np.sin(X * 5 + 4))):
        save(f'hill{i + 1}', clear_white(down(over(blank(x), np.clip(.5 - (Y - f) * h * S, 0, 1), (1, 1, 1)))))

def lasers():                        # the shapes of the laser pointer, with and without a white-hot middle
    x, y = grid(64); r = np.hypot(x, y)
    def poly(pts): 
        pts = np.array(pts, float); n = len(pts)
        return np.min([line(x, y, pts[i], pts[(i + 1) % n], 0) for i in range(n)], 0) * np.where(inside(x, y, pts), -1, 1)
    el = lambda cx, cy, a, b: (np.hypot((x - cx) / a, (y - cy) / b) - 1) * min(a, b)
    star = [((24 if i % 2 == 0 else 10.5) * np.sin(i * np.pi / 5), (24 if i % 2 == 0 else 10.5) * np.cos(i * np.pi / 5)) for i in range(10)]
    th = np.linspace(0, 2 * np.pi, 60, endpoint=False)
    heart = np.stack([16 * np.sin(th) ** 3, 13 * np.cos(th) - 5 * np.cos(2 * th) - 2 * np.cos(3 * th) - np.cos(4 * th)], 1) * 1.45 + (0, 3)
    shapes = {
        'dot': r - 22, 'ring': np.abs(r - 20) - 3.4,
        'cross': np.minimum(np.maximum(np.abs(x) - 3, np.abs(y) - 24), np.maximum(np.abs(y) - 3, np.abs(x) - 24)),
        'star': poly(star) - 1.5, 'heart': poly(heart),
        'paw': np.min([el(0, -9, 14, 11), el(-17, 4, 5.5, 7.5), el(-7, 15, 5.5, 8), el(7, 15, 5.5, 8), el(17, 4, 5.5, 7.5)], 0),
        'fish': np.maximum(np.minimum(el(-5, 0, 17, 11), poly([(8, 0), (25, 13), (20, 0), (25, -13)])), 2.6 - np.hypot(x + 14, y - 2)),
        'mouse': np.minimum(np.minimum(el(-2, -3, 17, 11), el(-9, 9, 6.5, 6.5)), np.min([line(x, y, (13 + i * 1.6, -6 + 6 * np.sin(i * .55)), (14.6 + i * 1.6, -6 + 6 * np.sin(i * .55 + .55)), 3) for i in range(9)], 0)),
        'bolt': poly([(5, 26), (-14, -3), (-2, -3), (-6, -26), (14, 5), (2, 5)]),
        'smile': np.maximum(np.maximum(r - 24, 3.6 - np.hypot(np.abs(x) - 9, y - 7)), -(np.maximum(np.abs(np.hypot(x, y + 1) - 13) - 2, y + 4)))}
    for k, d in shapes.items():
        save('Laser/' + k, clear_white(down(over(blank(x), cov(d), (1, 1, 1)))))
    # hot: the middle is solid, its rim half see-through, so the colour burns brightest inside
    for k, d in shapes.items():
        c = cov(d) * np.clip(.45 + -d / 7, 0, 1)
        save('Laser/' + k + '_hot', clear_white(down(over(blank(x), c, (1, 1, 1)))))

def icon():
    x, y = grid(64); r = np.hypot(x + 3, y - 3)
    p = blank(x); wool, dark = (.89, .55, .72), (.10, .07, .06)
    for q, c in ((6.4, dark), (3.6, wool)):                    # the loose thread
        for i in range(24):
            f = lambda k: (-3 + k * 1.35, -21 - 4 * np.sin(k * .42))
            p = over(p, cov(line(x, y, f(i), f(i + 1), q)), c)
    p = over(p, cov(r - 24), dark); p = over(p, cov(r - 22.4), wool)
    ball = cov(r - 22.4)
    for ang, off in ((.6, 0), (2.2, 1)):
        u = (x + 3) * np.cos(ang) + (y - 3) * np.sin(ang); v = -(x + 3) * np.sin(ang) + (y - 3) * np.cos(ang)
        half = (v > -2) if off else (v <= -2)
        for k in range(-3, 4):
            d = np.abs(u - k * 6.6 - 3 * np.cos(v / 14)) - .9
            p = over(p, cov(d) * ball * half, (.62, .30, .46))
    save('icon', down(p))

if __name__ == '__main__':
    os.makedirs(os.path.join(OUT, 'Rings'), exist_ok=True); os.makedirs(os.path.join(OUT, 'Laser'), exist_ok=True)
    lasers(); rings(); small(); icon()
