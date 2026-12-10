# INSID logo, third edition: a round striped sunset with two palms growing apart from one root.
# Every shape is computed here (original drawing, no traced or copied image).
# Plain paths and gradients only, so browsers, rsvg and Qt draw it the same.
import math, random, sys

def f(x):
    return f"{x:.1f}"

def poly(pts):
    return "M" + " L".join(f"{f(a)} {f(b)}" for a, b in pts) + " Z"

# ------------------------------------------------------------------ palm leaf
def leaf(x0, y0, ang, length, droop, rnd, color, density=14, span=0.17):
    """A feather palm leaf: a curved midrib with narrow pointed leaflets on both sides,
    the leaflets sweep towards the tip and get shorter near it."""
    n = 48
    rib = []
    for i in range(n + 1):
        t = i / n
        x = x0 + math.cos(ang) * length * t
        y = y0 + math.sin(ang) * length * t + droop * length * t * t
        rib.append((x, y))
    out = []
    # midrib as a thin tapered strip
    L, R = [], []
    for i, (x, y) in enumerate(rib):
        j = min(i, n - 1)
        dx, dy = rib[j + 1][0] - rib[j][0], rib[j + 1][1] - rib[j][1]
        d = math.hypot(dx, dy) or 1
        nx, ny = -dy / d, dx / d
        w = length * 0.022 * (1 - i / n) + 0.6
        L.append((x + nx * w, y + ny * w)); R.append((x - nx * w, y - ny * w))
    out.append(poly(L + R[::-1]))
    # leaflets
    for k in range(1, density + 1):
        t = 0.08 + 0.9 * k / (density + 1)
        i = int(t * n)
        x, y = rib[i]
        dx, dy = rib[i + 1][0] - x, rib[i + 1][1] - y
        d = math.hypot(dx, dy) or 1
        ux, uy = dx / d, dy / d             # along the rib
        nx, ny = -uy, ux                    # across the rib
        ll = length * span * (math.sin(math.pi * min(t * 1.15, 1)) ** 0.7 + 0.25) * rnd.uniform(0.9, 1.08)
        for side in (1, -1):
            # leaflet direction: out to the side, swept to the tip, sagging down a little
            vx = nx * side * 0.72 + ux * 0.7
            vy = ny * side * 0.72 + uy * 0.7 + 0.3
            vl = math.hypot(vx, vy); vx /= vl; vy /= vl
            base_w = length * 0.05
            tipx, tipy = x + vx * ll, y + vy * ll
            midx, midy = x + vx * ll * 0.45, y + vy * ll * 0.45
            # slightly curved, pointed leaflet
            pts = [(x - ux * base_w, y - uy * base_w),
                   (midx - ux * base_w * 0.55 + vy * 0.8, midy - uy * base_w * 0.55),
                   (tipx, tipy),
                   (midx + ux * base_w * 0.35, midy + uy * base_w * 0.35),
                   (x + ux * base_w, y + uy * base_w)]
            out.append(poly(pts))
    return "".join(f'<path fill="{color}" d="{p}"/>' for p in out)

def palm(root, top, bend, rnd, color, crown=1.0, width=9.0):
    """Trunk from root to top, bowed sideways by `bend`; crown of leaves at the top."""
    (x0, y0), (x1, y1) = root, top
    n = 40
    cl = []
    for i in range(n + 1):
        t = i / n
        # quadratic bow
        cx = (x0 + x1) / 2 + bend
        cy = (y0 + y1) / 2
        x = (1 - t) ** 2 * x0 + 2 * (1 - t) * t * cx + t * t * x1
        y = (1 - t) ** 2 * y0 + 2 * (1 - t) * t * cy + t * t * y1
        cl.append((x, y))
    L, R = [], []
    for i, (x, y) in enumerate(cl):
        t = i / n
        j = min(i, n - 1)
        dx, dy = cl[j + 1][0] - cl[j][0], cl[j + 1][1] - cl[j][1]
        d = math.hypot(dx, dy) or 1
        nx, ny = -dy / d, dx / d
        w = width * (1 - 0.45 * t)
        L.append((x + nx * w, y + ny * w)); R.append((x - nx * w, y - ny * w))
    out = [f'<path fill="{color}" d="{poly(L + R[::-1])}"/>']
    tx, ty = cl[-1]
    # leaves: a fan over the top, the side ones drooping
    angles = [-3.0, -2.62, -2.15, -1.62, -1.08, -0.6, -0.16]
    for a in angles:
        a += rnd.uniform(-0.06, 0.06)
        side = abs(math.cos(a))
        ln = 132 * crown * (0.55 + 0.6 * side) * rnd.uniform(0.94, 1.06)
        droop = 0.22 + 0.62 * side
        out.append(leaf(tx, ty, a, ln, droop, rnd, color))
    # two shorter leaves hanging down
    for a in (2.15, 0.95):
        out.append(leaf(tx, ty, a, 62 * crown, 0.35, rnd, color, density=9))
    out.append(f'<circle cx="{f(tx)}" cy="{f(ty + 4)}" r="{f(7 * crown)}" fill="{color}"/>')
    return "".join(out)

# ------------------------------------------------------------------ striped sun
def sun(cx, cy, r, grad, solid_until=-0.05, bands=11):
    def band(y1, y2):
        def half(yy):
            return math.sqrt(max(r * r - (yy - cy) ** 2, 0.0))
        ys = [y1 + (y2 - y1) * k / 48 for k in range(49)]
        left = [(cx - half(y), y) for y in ys]
        right = [(cx + half(y), y) for y in reversed(ys)]
        return f'<path fill="url(#{grad})" d="{poly(left + right)}"/>'
    top, start, bottom = cy - r, cy + r * solid_until, cy + r
    out = [band(top, start)]
    step = (bottom - start) / bands
    for i in range(bands):
        gap = step * (0.14 + 0.38 * i / (bands - 1))
        y1, y2 = start + step * i + gap, start + step * (i + 1)
        if y2 - y1 > 0.8:
            out.append(band(y1, y2))
    return "".join(out)

def logo(path, size=512, badge=True):
    rnd = random.Random(7)
    S = 512
    ink = "#1a0838"
    o = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {S} {S}" width="{size}" height="{size}">', "<defs>",
         '<linearGradient id="g" gradientUnits="userSpaceOnUse" x1="0" y1="78" x2="0" y2="430">'
         '<stop offset="0" stop-color="#2f8cff"/><stop offset="0.27" stop-color="#9b4dff"/>'
         '<stop offset="0.48" stop-color="#ff2fc0"/><stop offset="0.66" stop-color="#ff6f7a"/>'
         '<stop offset="0.84" stop-color="#ffa23a"/><stop offset="1" stop-color="#ffd23a"/></linearGradient>'
         '<linearGradient id="bg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2b0c52"/>'
         '<stop offset="1" stop-color="#170634"/></linearGradient>'
         f'<clipPath id="c"><rect width="{S}" height="{S}" rx="112"/></clipPath>',
         "</defs>"]
    if badge:
        o.append('<g clip-path="url(#c)">')
        o.append(f'<rect width="{S}" height="{S}" fill="url(#bg)"/>')
        # faint scan lines behind the sun
        for i in range(9):
            y = 40 + i * 30
            o.append(f'<rect x="0" y="{y}" width="{S}" height="{8 + i * 0.6:.1f}" fill="#ffffff" fill-opacity="0.035"/>')
    o.append(sun(256, 254, 178, "g"))
    # two palms from one root, leaning apart (the right one taller)
    o.append(palm((236, 452), (178, 236), -14, rnd, ink, crown=0.82, width=8.5))
    o.append(palm((244, 452), (330, 168), 26, rnd, ink, crown=1.0, width=10))
    if badge:
        o.append("</g>")
        o.append(f'<rect x="2" y="2" width="{S - 4}" height="{S - 4}" rx="110" fill="none" stroke="#ffffff" stroke-opacity="0.08" stroke-width="4"/>')
    o.append("</svg>")
    open(path, "w").write("".join(o))

if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "logo3.svg"
    logo(out)
    logo(out.replace(".svg", "-mark.svg"), badge=False)
