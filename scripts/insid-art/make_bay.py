# INSID artwork: "evening bay" — a wide, lighter sunset scene for the bottom of the app's home screen.
# Palms frame both edges so the sides of a wide window are never empty.
# Every shape is generated here (original drawing, no traced or copied image).
import math, random, sys
sys.path.insert(0, __file__.rsplit("/", 1)[0])
from make_art2 import f, tower          # same towers as the rest of the INSID art
from make_logo3 import palm as palm3    # same palms as the logo

def bay(path, W=1920, H=900):
    rnd = random.Random(11)
    horizon = 600
    o = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}">', "<defs>",
         '''<linearGradient id="sky" x1="0" y1="0" x2="0" y2="1">
  <stop offset="0" stop-color="#3a1a7a"/>
  <stop offset="0.35" stop-color="#8a3aa8"/>
  <stop offset="0.62" stop-color="#e0559e"/>
  <stop offset="0.82" stop-color="#ff8a7a"/>
  <stop offset="1" stop-color="#ffc27a"/>
</linearGradient>
<radialGradient id="sunglow" cx="560" cy="575" r="520" gradientUnits="userSpaceOnUse">
  <stop offset="0" stop-color="#fff1b8" stop-opacity="0.9"/>
  <stop offset="0.25" stop-color="#ffb46e" stop-opacity="0.45"/>
  <stop offset="1" stop-color="#ff7a8a" stop-opacity="0"/>
</radialGradient>
<linearGradient id="sea" x1="0" y1="0" x2="0" y2="1">
  <stop offset="0" stop-color="#ff9a8a"/>
  <stop offset="0.18" stop-color="#c2508f"/>
  <stop offset="0.6" stop-color="#5a2276"/>
  <stop offset="1" stop-color="#22103e"/>
</linearGradient>''', "</defs>"]
    o.append(f'<rect width="{W}" height="{horizon}" fill="url(#sky)"/>')
    o.append(f'<rect width="{W}" height="{horizon}" fill="url(#sunglow)"/>')
    # soft cloud streaks
    for _ in range(30):
        y = rnd.uniform(120, 540)
        x = rnd.uniform(-300, W)
        w = rnd.uniform(260, 900)
        hh = rnd.uniform(4, 14)
        col = "#ffe0ea" if y > 360 else "#d8a8ff"
        o.append(f'<rect x="{f(x)}" y="{f(y)}" width="{f(w)}" height="{f(hh)}" rx="{f(hh / 2)}" fill="{col}" fill-opacity="{rnd.uniform(0.10, 0.30):.2f}"/>')
    # low sun on the left, half behind the horizon haze
    o.append(f'<circle cx="560" cy="{horizon - 18}" r="46" fill="#fff4c8" fill-opacity="0.95"/>')
    # hazy far city, centre-right
    x = W * 0.50
    while x < W * 0.86:
        w = rnd.uniform(28, 70)
        h = rnd.uniform(60, 200) * (1.5 if abs(x - W * 0.66) < 120 else 1)
        o.append(tower(x, horizon, w, h, "#b25a9c", rnd, windows="#ffe6c4", lit=0.10, step=rnd.random() < 0.5))
        x += w + rnd.uniform(3, 14)
    # nearer towers, a little darker
    x = W * 0.57
    while x < W * 0.78:
        w = rnd.uniform(36, 66)
        h = rnd.uniform(140, 300) * (1.3 if abs(x - W * 0.66) < 80 else 1)
        o.append(tower(x, horizon, w, h, "#7e3488", rnd, windows="#ffd9a8", lit=0.22))
        x += w + rnd.uniform(14, 40)
    # low shore buildings
    x = W * 0.18
    while x < W * 0.5:
        w = rnd.uniform(40, 90)
        h = rnd.uniform(10, 34)
        o.append(tower(x, horizon, w, h, "#6a2a80", rnd, lit=0.2, step=False))
        x += w + rnd.uniform(6, 40)
    # sea
    o.append(f'<rect y="{horizon}" width="{W}" height="{H - horizon}" fill="url(#sea)"/>')
    # sun path on the water and light streaks
    for i in range(16):
        y = horizon + 8 + i * (i + 4) * 0.9
        w = 260 - i * 9 + rnd.uniform(-20, 20)
        o.append(f'<rect x="{f(560 - w / 2 + rnd.uniform(-12, 12))}" y="{f(y)}" width="{f(w)}" height="{f(2.2 + i * 0.15)}" rx="1.5" fill="#ffe4b0" fill-opacity="{0.55 - i * 0.03:.2f}"/>')
    for _ in range(40):
        y = rnd.uniform(horizon + 10, H - 60)
        x = rnd.uniform(0, W)
        w = rnd.uniform(40, 220)
        o.append(f'<rect x="{f(x)}" y="{f(y)}" width="{f(w)}" height="2" rx="1" fill="#ffc0d8" fill-opacity="{rnd.uniform(0.08, 0.22):.2f}"/>')
    # palms framing both edges (far ones lighter, near ones dark)
    far, near = "#6a2a80", "#1a0838"
    for (root, top, bend, crown, w) in [((170, horizon + 40), (150, 330), -18, 0.9, 6),
                                         ((330, horizon + 40), (372, 400), 16, 0.75, 5),
                                         ((1690, horizon + 40), (1660, 370), -14, 0.8, 6),
                                         ((1640, horizon + 40), (1600, 430), -10, 0.65, 5)]:
        o.append(palm3(root, top, bend, rnd, far, crown=crown, width=w))
    for (root, top, bend, crown, w) in [((70, H + 20), (150, 250), 60, 1.55, 15),
                                         ((80, H + 20), (-20, 380), -40, 1.3, 12),
                                         ((1850, H + 20), (1760, 220), -70, 1.6, 15),
                                         ((1860, H + 20), (1950, 360), 40, 1.3, 12)]:
        o.append(palm3(root, top, bend, rnd, near, crown=crown, width=w))
    # dark shore bushes at the bottom
    pts = [(0, H)]
    for i in range(0, W + 60, 60):
        pts.append((i, H - 70 - 30 * abs(math.sin(i * 0.013)) - rnd.uniform(0, 26)))
    pts.append((W, H))
    o.append('<path fill="#140728" d="M' + " L".join(f"{f(a)} {f(b)}" for a, b in pts) + ' Z"/>')
    o.append("</svg>")
    open(path, "w").write("\n".join(o))

if __name__ == "__main__":
    bay(sys.argv[1] if len(sys.argv) > 1 else "bay.svg")
