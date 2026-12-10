# INSID artwork, second edition — every shape is generated here (original drawings, no traced images).
#   logo.svg      app / site icon: round striped sun with two palms
#   skyline.svg   wide scene: sunset over a bay, towers, palms (hero of the app and the site)
#   street.svg    tall scene: pastel art-deco street with palms (sign-in screens, phones)
# Only plain paths and gradients, so Qt's SVG renderer draws them the same as browsers.
import math, random, sys

def f(x):
    return f"{x:.1f}"

# ---------------------------------------------------------------- palms
def frond(cx, cy, ang, length, width, droop, rnd, serr=11):
    """One palm leaf: an arching centre line, a smooth crescent outline with fine leaflet notches."""
    n = 64
    pts_c = []
    for i in range(n + 1):
        t = i / n
        x = cx + math.cos(ang) * length * t
        y = cy + math.sin(ang) * length * t + droop * length * t * t
        pts_c.append((x, y))
    left, right = [], []
    for i, (x, y) in enumerate(pts_c):
        t = i / n
        j = min(i, n - 1)
        dx, dy = pts_c[j + 1][0] - pts_c[j][0], pts_c[j + 1][1] - pts_c[j][1]
        L = math.hypot(dx, dy) or 1
        nx, ny = -dy / L, dx / L
        w = width * (math.sin(math.pi * t) ** 0.65)
        notch = 1.0 if i % 2 else 0.86            # fine leaflet tips along the edge
        sag = w * 0.55                             # leaflets hang down a little
        left.append((x + nx * w * notch, y + ny * w * notch + sag * t))
        right.append((x - nx * w * notch * 0.8, y - ny * w * notch * 0.8 + sag * t))
    pts = left + right[::-1]
    return "M" + " L".join(f"{f(a)} {f(b)}" for a, b in pts) + " Z"

def palm(x, y, h, lean, rnd, fronds=9, size=1.0, color="#1d0b35", droop=1.05, wide=0.075):
    """Palm rooted at (x, y): tapered curved trunk with rings, crown of drooping fronds."""
    out = []
    # trunk: centre line bends with `lean`
    n = 30
    cl = []
    for i in range(n + 1):
        t = i / n
        cl.append((x + lean * h * (t ** 1.6), y - h * t))
    L, R = [], []
    for i, (px, py) in enumerate(cl):
        t = i / n
        w = (h * 0.035 * size) * (1.0 - 0.55 * t) + 1.2
        # slight bulges = trunk rings
        w *= 1 + 0.06 * math.sin(t * 60)
        L.append((px - w, py))
        R.append((px + w, py))
    pts = L + R[::-1]
    out.append(f'<path fill="{color}" d="M' + " L".join(f"{f(a)} {f(b)}" for a, b in pts) + ' Z"/>')
    tx, ty = cl[-1]
    base_len = h * 0.42 * size
    for k in range(fronds):
        a = -math.pi * 1.05 + (math.pi * 1.1) * (k / (fronds - 1)) + rnd.uniform(-0.08, 0.08)
        up = math.sin(a) < -0.8
        ln = base_len * (0.6 if up else rnd.uniform(0.95, 1.15))
        out.append(f'<path fill="{color}" d="{frond(tx, ty, a, ln, ln * wide, droop + rnd.uniform(-0.1, 0.25), rnd)}"/>')
    # a couple of hanging old leaves
    for a in (math.pi * 0.62, math.pi * 0.36):
        out.append(f'<path fill="{color}" d="{frond(tx, ty, a, base_len * 0.55, base_len * 0.05, 0.3, rnd)}"/>')
    # coconuts
    for dx in (-4, 3, 0):
        out.append(f'<circle cx="{f(tx + dx * size)}" cy="{f(ty + 5 * size)}" r="{f(4.2 * size)}" fill="{color}"/>')
    return "\n".join(out)

# ---------------------------------------------------------------- striped sun
def striped_sun(cx, cy, r, grad_id, cut_from=0.05, bars=9, bg=None):
    """Circle filled with a gradient; below `cut_from` it is cut into bands with widening gaps."""
    def band(y1, y2):
        def half(yy):
            d = r * r - (yy - cy) ** 2
            return math.sqrt(max(d, 0.0))
        ys = [y1 + (y2 - y1) * k / 64 for k in range(65)]
        left = [(cx - half(y), y) for y in ys]
        right = [(cx + half(y), y) for y in reversed(ys)]
        return '<path fill="url(#%s)" d="M%s Z"/>' % (grad_id, " L".join(f"{f(a)} {f(b)}" for a, b in left + right))
    top, start, bottom = cy - r, cy + r * cut_from, cy + r
    out = [band(top, start)]
    step = (bottom - start) / bars
    for i in range(bars):
        gap = step * (0.10 + 0.45 * i / max(bars - 1, 1))
        y1 = start + step * i + gap
        y2 = start + step * (i + 1)
        if y2 - y1 > 0.8:
            out.append(band(y1, y2))
    return "\n".join(out)

# ---------------------------------------------------------------- logo
def logo(path):
    rnd = random.Random(21)
    S = 512
    bg = "#1b0a33"
    o = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {S} {S}" width="{S}" height="{S}">', "<defs>",
         '''<linearGradient id="lsun" gradientUnits="userSpaceOnUse" x1="0" y1="74" x2="0" y2="426">
  <stop offset="0" stop-color="#4fe3e8"/>
  <stop offset="0.30" stop-color="#b447e0"/>
  <stop offset="0.52" stop-color="#ff3d9a"/>
  <stop offset="0.78" stop-color="#ff8a4c"/>
  <stop offset="1" stop-color="#ffd25a"/>
</linearGradient>
<linearGradient id="lbg" x1="0" y1="0" x2="0" y2="1">
  <stop offset="0" stop-color="#2a0f4f"/>
  <stop offset="1" stop-color="#140726"/>
</linearGradient>''', "</defs>"]
    o.append(f'<rect width="{S}" height="{S}" rx="112" fill="url(#lbg)"/>')
    cx, cy, r = 256, 250, 176
    o.append(striped_sun(cx, cy, r, "lsun", cut_from=0.06, bars=6))
    o.append(palm(214, 426, 262, 0.14, rnd, fronds=9, size=1.35, color="#170730", droop=0.55, wide=0.085))
    o.append(palm(322, 426, 180, -0.22, rnd, fronds=8, size=1.15, color="#170730", droop=0.6, wide=0.085))
    # little island the palms grow on
    o.append('<path fill="#170730" d="M120 440 Q256 400 392 440 L392 452 L120 452 Z"/>')
    o.append(f'<rect width="{S}" height="{S}" rx="112" fill="none" stroke="#ffffff" stroke-opacity="0.08" stroke-width="4"/>')
    o.append("</svg>")
    # rounded corners: everything outside the badge is cut with a mask-free trick — redraw corners in transparent?
    open(path, "w").write("\n".join(o))

# ---------------------------------------------------------------- skyline
def tower(x, base, w, h, color, rnd, windows="#ffd9a0", lit=0.35, step=True):
    o = [f'<rect x="{f(x)}" y="{f(base - h)}" width="{f(w)}" height="{f(h)}" fill="{color}"/>']
    if step and w > 40:   # art-deco setbacks
        sw = w * 0.7
        o.append(f'<rect x="{f(x + (w - sw) / 2)}" y="{f(base - h - h * 0.08)}" width="{f(sw)}" height="{f(h * 0.08 + 1)}" fill="{color}"/>')
        sw2 = w * 0.38
        o.append(f'<rect x="{f(x + (w - sw2) / 2)}" y="{f(base - h - h * 0.14)}" width="{f(sw2)}" height="{f(h * 0.06 + 1)}" fill="{color}"/>')
        o.append(f'<rect x="{f(x + w / 2 - 1.2)}" y="{f(base - h - h * 0.24)}" width="2.4" height="{f(h * 0.1)}" fill="{color}"/>')
    cols = max(2, int(w / 9))
    rows = int(h / 12)
    for rr in range(1, rows):
        for c in range(cols):
            if rnd.random() < lit:
                wx = x + 4 + c * (w - 8) / cols
                wy = base - h + rr * 12
                o.append(f'<rect x="{f(wx)}" y="{f(wy)}" width="3.2" height="5" fill="{windows}" fill-opacity="{rnd.uniform(0.35, 0.95):.2f}"/>')
    return "\n".join(o)

def skyline(path, W=1600, H=1000):
    rnd = random.Random(5)
    horizon = 700
    o = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}">', "<defs>",
         f'''<linearGradient id="sky" x1="0" y1="0" x2="0" y2="1">
  <stop offset="0" stop-color="#2b1263"/>
  <stop offset="0.28" stop-color="#6b2a9a"/>
  <stop offset="0.52" stop-color="#d43f9a"/>
  <stop offset="0.66" stop-color="#ff6a7a"/>
  <stop offset="0.72" stop-color="#ffa067"/>
</linearGradient>
<linearGradient id="sun" gradientUnits="userSpaceOnUse" x1="0" y1="430" x2="0" y2="700">
  <stop offset="0" stop-color="#fff3b0"/>
  <stop offset="0.5" stop-color="#ffc066"/>
  <stop offset="1" stop-color="#ff5f86"/>
</linearGradient>
<linearGradient id="sea" x1="0" y1="0" x2="0" y2="1">
  <stop offset="0" stop-color="#b8407f"/>
  <stop offset="0.25" stop-color="#6a2275"/>
  <stop offset="1" stop-color="#1a0a30"/>
</linearGradient>
<radialGradient id="glow" cx="{W*0.62}" cy="640" r="620" gradientUnits="userSpaceOnUse">
  <stop offset="0" stop-color="#ffb56b" stop-opacity="0.65"/>
  <stop offset="0.45" stop-color="#ff5c8a" stop-opacity="0.22"/>
  <stop offset="1" stop-color="#ff5c8a" stop-opacity="0"/>
</radialGradient>''', "</defs>"]
    o.append(f'<rect width="{W}" height="{horizon}" fill="url(#sky)"/>')
    o.append(f'<rect width="{W}" height="{horizon}" fill="url(#glow)"/>')
    # thin cloud streaks
    for _ in range(26):
        y = rnd.uniform(140, 560)
        x = rnd.uniform(-200, W)
        w = rnd.uniform(220, 760)
        hh = rnd.uniform(3, 11)
        col = "#ffd0e0" if y > 380 else "#c48af0"
        o.append(f'<rect x="{f(x)}" y="{f(y)}" width="{f(w)}" height="{f(hh)}" rx="{f(hh/2)}" fill="{col}" fill-opacity="{rnd.uniform(0.10, 0.28):.2f}"/>')
    # sun, low on the left of centre
    scx, scy, sr = W * 0.62, 600, 175
    o.append(striped_sun(scx, scy, sr, "sun", cut_from=-0.05, bars=7))
    # far skyline (hazy)
    x = W * 0.40
    while x < W * 0.99:
        w = rnd.uniform(26, 60)
        h = rnd.uniform(40, 150) * (0.5 if x < W * 0.55 else 1)
        o.append(tower(x, horizon, w, h, "#b3508f", rnd, windows="#ffe0b8", lit=0.12, step=rnd.random() < 0.4))
        x += w + rnd.uniform(2, 10)
    # main towers (downtown on the right)
    x = W * 0.72
    while x < W * 0.97:
        w = rnd.uniform(34, 78)
        h = rnd.uniform(150, 330) * (1.25 if abs(x - W * 0.84) < 100 else 1)
        o.append(tower(x, horizon, w, h, "#5e1f6e", rnd, lit=0.3))
        x += w + rnd.uniform(6, 26)
    # low buildings left
    x = 0
    while x < W * 0.6:
        w = rnd.uniform(40, 90)
        h = rnd.uniform(12, 40)
        o.append(tower(x, horizon, w, h, "#4a1863", rnd, lit=0.25, step=False))
        x += w + rnd.uniform(4, 30)
    # sea with sun glints and reflections
    o.append(f'<rect y="{horizon}" width="{W}" height="{H - horizon}" fill="url(#sea)"/>')
    for i in range(20):
        y = horizon + 8 + i * i * 0.9 + i * 6
        w = sr * 2 * (1 - i / 26) * rnd.uniform(0.7, 1.05)
        o.append(f'<rect x="{f(scx - w / 2 + rnd.uniform(-20, 20))}" y="{f(y)}" width="{f(w)}" height="{f(2 + i * 0.25)}" rx="2" fill="#ffc27a" fill-opacity="{0.85 - i * 0.035:.2f}"/>')
    for i in range(40):
        y = horizon + rnd.uniform(10, 240)
        x = rnd.uniform(W * 0.55, W)
        o.append(f'<rect x="{f(x)}" y="{f(y)}" width="{f(rnd.uniform(10, 60))}" height="2" fill="#ff9ccf" fill-opacity="{rnd.uniform(0.08, 0.3):.2f}"/>')
    # birds
    for (bx, by, s) in [(W * 0.52, 330, 1.0), (W * 0.55, 310, 0.8), (W * 0.57, 348, 0.7)]:
        o.append(f'<path d="M{f(bx - 14*s)} {f(by)} Q{f(bx - 6*s)} {f(by - 8*s)} {f(bx)} {f(by)} Q{f(bx + 6*s)} {f(by - 8*s)} {f(bx + 14*s)} {f(by)}" fill="none" stroke="#2b0f45" stroke-width="{f(2.6*s)}" stroke-linecap="round"/>')
    # shore and bushes in front
    shore = [(0, H), (0, 860)]
    for i in range(0, W + 40, 40):
        shore.append((i, 870 + 25 * math.sin(i / 160) + rnd.uniform(-8, 8)))
    shore.append((W, H))
    o.append('<path fill="#170826" d="M' + " L".join(f"{f(a)} {f(b)}" for a, b in shore) + ' Z"/>')
    for _ in range(26):
        bx = rnd.uniform(0, W)
        by = 880 + rnd.uniform(-10, 30)
        rr = rnd.uniform(20, 55)
        o.append(f'<ellipse cx="{f(bx)}" cy="{f(by)}" rx="{f(rr*1.4)}" ry="{f(rr)}" fill="#170826"/>')
    # palms: a group on the left, a big pair on the right, a few far ones
    for (px, ph, lean, sz, col) in [
        (W * 0.665, 200, 0.05, 0.6, "#3a1452"), (W * 0.70, 170, -0.08, 0.55, "#3a1452"),
        (W * 0.30, 120, 0.04, 0.5, "#3a1452"),
        (W * -0.01, 560, 0.12, 0.95, "#170826"),
        (W * 0.86, 560, -0.20, 1.0, "#170826"), (W * 0.93, 720, 0.06, 1.12, "#170826"),
        (W * 0.995, 440, -0.10, 0.85, "#170826"),
    ]:
        base = 900 if col == "#170826" else horizon + 4
        o.append(palm(px, base, ph, lean, rnd, fronds=9, size=sz, color=col))
    o.append("</svg>")
    open(path, "w").write("\n".join(o))

# ---------------------------------------------------------------- pastel street
def street(path, W=1000, H=1600):
    rnd = random.Random(11)
    o = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}">', "<defs>",
         '''<linearGradient id="psky" x1="0" y1="0" x2="0" y2="1">
  <stop offset="0" stop-color="#7a55c9"/>
  <stop offset="0.25" stop-color="#d77ad8"/>
  <stop offset="0.48" stop-color="#ffa7b7"/>
  <stop offset="0.70" stop-color="#ffc47a"/>
  <stop offset="1" stop-color="#ffe2a8"/>
</linearGradient>
<linearGradient id="bld" x1="0" y1="0" x2="1" y2="0">
  <stop offset="0" stop-color="#c9b9ff"/>
  <stop offset="1" stop-color="#9f8af0"/>
</linearGradient>
<linearGradient id="bld2" x1="0" y1="0" x2="1" y2="0">
  <stop offset="0" stop-color="#f2e6ff"/>
  <stop offset="1" stop-color="#c8b4f5"/>
</linearGradient>''', "</defs>"]
    o.append(f'<rect width="{W}" height="{H}" fill="url(#psky)"/>')
    for _ in range(14):
        y = rnd.uniform(150, 900)
        o.append(f'<rect x="{f(rnd.uniform(-200, W))}" y="{f(y)}" width="{f(rnd.uniform(200, 600))}" height="{f(rnd.uniform(4, 14))}" rx="7" fill="#ffffff" fill-opacity="{rnd.uniform(0.10, 0.25):.2f}"/>')
    # art-deco blocks with rounded corners, bands of windows
    def block(x, top, w, fill, bands=True, sign=None):
        g = [f'<rect x="{f(x)}" y="{f(top)}" width="{f(w)}" height="{f(H - top)}" fill="url(#{fill})"/>']
        g.append(f'<rect x="{f(x + w * 0.15)}" y="{f(top - 26)}" width="{f(w * 0.7)}" height="30" fill="url(#{fill})"/>')
        g.append(f'<rect x="{f(x + w * 0.35)}" y="{f(top - 46)}" width="{f(w * 0.3)}" height="24" fill="url(#{fill})"/>')
        if bands:
            y = top + 40
            while y < H - 60:
                g.append(f'<rect x="{f(x + 14)}" y="{f(y)}" width="{f(w - 28)}" height="16" fill="#7c63c9" fill-opacity="0.45"/>')
                g.append(f'<rect x="{f(x)}" y="{f(y + 26)}" width="{f(w)}" height="3" fill="#ffffff" fill-opacity="0.5"/>')
                y += 58
        if sign:
            sx = x + w - 34
            g.append(f'<rect x="{f(sx)}" y="{f(top + 80)}" width="26" height="260" rx="6" fill="#ff8fb0"/>')
            for i, ch in enumerate(sign):
                g.append(f'<text x="{f(sx + 13)}" y="{f(top + 112 + i * 36)}" font-family="Arial, sans-serif" font-weight="700" font-size="24" text-anchor="middle" fill="#fff7fb">{ch}</text>')
        return "\n".join(g)
    o.append(block(560, 820, 260, "bld"))
    o.append(block(760, 640, 260, "bld2", sign="PALMA"))
    o.append(block(-40, 1080, 230, "bld2"))
    # street and sidewalk
    o.append(f'<rect y="{H - 140}" width="{W}" height="140" fill="#b08ae0"/>')
    o.append(f'<rect y="{H - 150}" width="{W}" height="12" fill="#e8d9ff"/>')
    # birds
    for (bx, by, s) in [(660, 430, 1.4), (710, 405, 1.0), (735, 445, 0.8)]:
        o.append(f'<path d="M{f(bx - 14*s)} {f(by)} Q{f(bx - 6*s)} {f(by - 8*s)} {f(bx)} {f(by)} Q{f(bx + 6*s)} {f(by - 8*s)} {f(bx + 14*s)} {f(by)}" fill="none" stroke="#6b3fa6" stroke-width="{f(2.8*s)}" stroke-linecap="round"/>')
    # palms
    o.append(palm(420, H - 130, 1050, 0.08, rnd, fronds=10, size=1.5, color="#5b2f8f"))
    o.append(palm(120, H - 130, 760, -0.05, rnd, fronds=9, size=1.2, color="#6b3fa6"))
    o.append("</svg>")
    open(path, "w").write("\n".join(o))

if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    logo(f"{out}/logo.svg")
    skyline(f"{out}/skyline.svg")
    street(f"{out}/street.svg")
