"""Draws the settings window (or the ring) from the addon's own code, to look at the layout without the game."""
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from run import boot, ROOT
from PIL import Image, ImageDraw, ImageFont, ImageChops
Z = 2
def fnt(s):
    for p in ('/usr/share/fonts/truetype/dejavu/DejaVuSansCondensed.ttf', '/usr/share/fonts/truetype/liberation/LiberationSansNarrow-Regular.ttf', '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'):
        if os.path.exists(p): return ImageFont.truetype(p, int(s * Z * .95))
    return ImageFont.load_default(int(s * Z))
def main(setup, out, box):
    L = boot(); g = L.globals()
    L.execute('Event("ADDON_LOADED","CatToy") Event("PLAYER_LOGIN") Event("PLAYER_ENTERING_WORLD")'); L.execute(setup)
    img = Image.new('RGBA', (1920 * Z, 1080 * Z), (70, 96, 100, 255)); P = {'LEFT': (0, .5), 'RIGHT': (1, .5), 'TOP': (.5, 1), 'BOTTOM': (.5, 0), 'CENTER': (.5, .5), 'TOPLEFT': (0, 1), 'TOPRIGHT': (1, 1), 'BOTTOMLEFT': (0, 0), 'BOTTOMRIGHT': (1, 0)}
    memo = {}
    def rect(o):
        k = id(o); k = L.eval('tostring')(o)
        if k in memo: return memo[k]
        if o.parent is None: memo[k] = (0, 0, 1920, 1080); return memo[k]
        w, h = o.w, o.h
        if o.kind == 'font':
            f = fnt(o['_SetFont'][2]); w = w or f.getlength(o.text or '') / Z; h = h or o['_SetFont'][2]
        pts = [o.pts[i + 1] for i in range(len(o.pts))]; xs, ys = {}, {}
        for p in pts:
            r = rect(p[2]); ax, ay = P[p[1]]; bx, by = P[p[3]]
            xs[ax] = r[0] + r[2] * bx + p[4]; ys[ay] = r[1] + r[3] * by + p[5]
        def solve(s, n):
            if len(s) > 1: a, b = min(s), max(s); n = (s[b] - s[a]) / (b - a); return s[a] - a * n, n
            for a in s: return s[a] - a * (n or 0), n or 0
            return 0, n or 0
        x, w = solve(xs, w); y, h = solve(ys, h); memo[k] = (x, y, w, h); return memo[k]
    items = []
    def vis(o):
        while o is not None:
            if not o.shown: return False
            o = o.parent
        return True
    ORD = {'BACKGROUND': 0, 'BORDER': 1, 'ARTWORK': 2, 'OVERLAY': 3}
    ST = {'DIALOG': 5, 'TOOLTIP': 9, 'MEDIUM': 1}
    def strata(o):
        while o is not None:
            if o['_SetFrameStrata']: return ST.get(o['_SetFrameStrata'][1], 1)
            o = o.parent
        return 1
    for i in range(len(g.OBJS)):
        o = g.OBJS[i + 1]
        if o.kind in ('tex', 'font', 'line') and vis(o): items.append(((strata(o.parent), o.parent.level, ORD.get(o.layer, 2), o['sub'] or 0, i), o))
        if o.kind == 'Cooldown' and vis(o) and o.cd: items.append(((strata(o), o.level, 2, 0, i), o))
    def alpha(o):
        a = 1
        while o is not None:
            if o['_SetAlpha']: a *= o['_SetAlpha'][1]
            o = o.parent
        return a
    def clip(o):
        o = o.parent
        while o is not None:
            if o['_SetClipsChildren']: return rect(o)
            o = o.parent
    for _, o in sorted(items, key=lambda t: t[0]):
        layer = Image.new('RGBA', img.size, (0, 0, 0, 0))
        px = lambda x, y: (x * Z, (1080 - y) * Z)
        if o.kind == 'line':
            a, b = o['_SetStartPoint'], o['_SetEndPoint']; ra, rb = rect(a[2]), rect(b[2]); A, B = P[a[1]], P[b[1]]
            c = o['_SetVertexColor']; ImageDraw.Draw(layer).line([px(ra[0] + ra[2] * A[0] + a[3], ra[1] + ra[3] * A[1] + a[4]), px(rb[0] + rb[2] * B[0] + b[3], rb[1] + rb[3] * B[1] + b[4])], fill=tuple(int(c[i] * 255) for i in (1, 2, 3)) + (int(255 * alpha(o)),), width=max(1, int(o['_SetThickness'][1] * Z)))
        else:
            x, y, w, h = rect(o); X, Y = px(x, y + h); W, H = max(1, round(w * Z)), max(1, round(h * Z))
            if o.kind == 'font':
                c = o['_SetTextColor']; f = fnt(o['_SetFont'][2]); j = (o['_SetJustifyH'] or {1: 'LEFT'})[1]; tw = f.getlength(o.text or '')
                if tw > W + 2: print('text wider than its room:', o.text, round(tw / Z), round(w))
                ImageDraw.Draw(layer).text((X + (W - tw) / 2 if j == 'CENTER' else X, Y + H / 2), o.text or '', font=f, anchor='lm', fill=tuple(int(c[i] * 255) for i in (1, 2, 3)))
            else:
                c = o['_SetVertexColor'] or {1: 1, 2: 1, 3: 1}; path = o['_SetTexture'] and o['_SetTexture'][1]
                if o.kind == 'Cooldown': path, c = o['_SetSwipeTexture'][1], o['_SetSwipeColor']
                if path:
                    t = Image.open(os.path.join(ROOT, path.replace('Interface\\AddOns\\', '').replace('\\', '/') + '.tga')).convert('RGBA')
                    if o['_SetTextureSliceMargins']:
                        r = Image.new('RGBA', (W, H)); m = int(o['_SetTextureSliceMargins'][1]); n = t.size[0]; M = min(m * Z // 2, W // 2, H // 2)
                        for (sx, dx) in (((0, m), (0, M)), ((m, n - m), (M, W - M)), ((n - m, n), (W - M, W))):
                            for (sy, dy) in (((0, m), (0, M)), ((m, n - m), (M, H - M)), ((n - m, n), (H - M, H))):
                                if dx[1] > dx[0] and dy[1] > dy[0]: r.paste(t.crop((sx[0], sy[0], sx[1], sy[1])).resize((dx[1] - dx[0], dy[1] - dy[0])), (dx[0], dy[0]))
                        t = r
                    else: t = t.resize((W, H), Image.LANCZOS)
                    if o['_SetRotation']: t = t.rotate(math.degrees(o['_SetRotation'][1]), Image.BICUBIC)
                    if o.kind == 'Cooldown':
                        k = min(1, (g.NOW - o.cd[1]) / o.cd[2]) * 360; mk = Image.new('L', t.size, 0); d = ImageDraw.Draw(mk); B = (-W, -H, 2 * W, 2 * H)
                        d.pieslice(B, -90, -90 + k, fill=255) if o['_SetReverse'][1] else d.pieslice(B, -90 + k, 270, fill=255)
                        t.putalpha(ImageChops.multiply(t.getchannel('A'), mk))
                    r, gg, b, al = t.split(); q = (c[4] if len(c) > 3 else 1) * alpha(o)
                    t = Image.merge('RGBA', (r.point(lambda v: int(v * c[1])), gg.point(lambda v: int(v * c[2])), b.point(lambda v: int(v * c[3])), al.point(lambda v: int(v * q))))
                    layer.paste(t, (round(X), round(Y)))
                elif o['_SetColorTexture']:
                    c = o['_SetColorTexture']; ImageDraw.Draw(layer).rectangle([X, Y, X + W - 1, Y + H - 1], fill=tuple(int(c[i] * 255) for i in (1, 2, 3)) + (255,))
        cl = clip(o)
        if cl:
            m = Image.new('L', img.size, 0); ImageDraw.Draw(m).rectangle([cl[0] * Z, (1080 - cl[1] - cl[3]) * Z, (cl[0] + cl[2]) * Z, (1080 - cl[1]) * Z], fill=255)
            layer.putalpha(ImageChops.multiply(layer.getchannel('A'), m))
        img.alpha_composite(layer)
    img.crop([v * Z for v in box]).convert('RGB').save(out)
if __name__ == '__main__':
    main('MX,MY=100,100 SlashCmdList.CATTOY("") for i=1,95 do Frame(1/60) end', '/tmp/win.png', (540, 270, 1380, 810))
    for i, l in enumerate(('plain', 'thin', 'dash', 'yarn', 'feather', 'dot')):
        main(f'local T=CatToy for _,l in ipairs(T.LOOKS) do if l[1]=="{l}" then T.db.r,T.db.g,T.db.b=unpack(l[3]) end end T.Set("look","{l}") Frame(.01) CAST={{NOW,2.5}} COOL={{NOW,1.5}} Event("UNIT_SPELLCAST_START","player","A") Event("SPELL_UPDATE_COOLDOWN") MX,MY=500,500 for i=1,60 do MX=MX+7 MY=MY+3*math.sin(i/8) Frame(1/60) end', f'/tmp/r{i}.png', (780, 500, 1000, 660))
    s = Image.new('RGB', (1320, 640))
    for i in range(6): s.paste(Image.open(f'/tmp/r{i}.png'), ((i % 3) * 440, (i // 3) * 320))
    s.save('/tmp/rings.png')
