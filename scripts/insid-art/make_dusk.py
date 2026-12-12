# INSID artwork: "dusk" — a soft pastel evening sky framed by palm silhouettes.
# Used behind the app's home screen and the "game is starting / closing" screens.
# Every shape is generated here (original drawing, no traced or copied image).
import math, random, sys
sys.path.insert(0, __file__.rsplit("/", 1)[0])
from make_art2 import f
from make_logo3 import palm as palm3


def dusk(path, W=1920, H=1080):
    rnd = random.Random(23)
    o = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}">', "<defs>",
         '''<linearGradient id="sky" x1="0" y1="0" x2="0.25" y2="1">
  <stop offset="0" stop-color="#5f5aa8"/>
  <stop offset="0.38" stop-color="#9a78b8"/>
  <stop offset="0.66" stop-color="#d98fb2"/>
  <stop offset="0.86" stop-color="#f3a99a"/>
  <stop offset="1" stop-color="#f8c79a"/>
</linearGradient>
<radialGradient id="glow" cx="1120" cy="1010" r="760" gradientUnits="userSpaceOnUse">
  <stop offset="0" stop-color="#ffe2b0" stop-opacity="0.85"/>
  <stop offset="0.45" stop-color="#ffb59a" stop-opacity="0.35"/>
  <stop offset="1" stop-color="#ff9ab0" stop-opacity="0"/>
</radialGradient>
<linearGradient id="haze" x1="0" y1="0" x2="0" y2="1">
  <stop offset="0" stop-color="#ffffff" stop-opacity="0"/>
  <stop offset="1" stop-color="#ffe9d6" stop-opacity="0.35"/>
</linearGradient>''', "</defs>"]
    o.append(f'<rect width="{W}" height="{H}" fill="url(#sky)"/>')
    o.append(f'<rect width="{W}" height="{H}" fill="url(#glow)"/>')
    # long thin clouds, brighter near the horizon
    for _ in range(46):
        y = rnd.uniform(90, H - 120)
        x = rnd.uniform(-400, W)
        w = rnd.uniform(240, 980)
        h = rnd.uniform(3, 12)
        warm = y / H
        col = "#ffe3d2" if warm > 0.55 else "#e9d3ff"
        op = 0.06 + 0.22 * warm * rnd.random()
        o.append(f'<rect x="{f(x)}" y="{f(y)}" width="{f(w)}" height="{f(h)}" rx="{f(h / 2)}" fill="{col}" fill-opacity="{op:.2f}"/>')
    o.append(f'<rect y="{H * 0.55:.0f}" width="{W}" height="{H * 0.45:.0f}" fill="url(#haze)"/>')
    # a few gulls
    for (bx, by, s) in [(1180, 640, 1.0), (1236, 612, 0.8), (1290, 668, 0.9), (1080, 700, 0.6)]:
        o.append(f'<path d="M{f(bx - 16 * s)} {f(by)} Q{f(bx - 7 * s)} {f(by - 9 * s)} {f(bx)} {f(by)} '
                 f'Q{f(bx + 7 * s)} {f(by - 9 * s)} {f(bx + 16 * s)} {f(by)}" fill="none" stroke="#7a4a86" '
                 f'stroke-opacity="0.65" stroke-width="{f(2.6 * s)}" stroke-linecap="round"/>')
    # far palms (light, hazy), then near palms (deeper plum) leaning in from both edges
    far = '<g opacity="0.45">'
    far += palm3((420, H + 40), (470, 560), 30, rnd, "#8a5596", crown=1.05, width=9)
    far += palm3((1560, H + 40), (1500, 600), -26, rnd, "#8a5596", crown=1.0, width=9)
    far += "</g>"
    o.append(far)
    near = '<g opacity="0.92">'
    near += palm3((60, H + 60), (230, 170), 120, rnd, "#5b2f66", crown=2.3, width=22)
    near += palm3((-40, H + 60), (60, 470), 40, rnd, "#5b2f66", crown=1.7, width=17)
    near += palm3((1880, H + 60), (1700, 120), -140, rnd, "#5b2f66", crown=2.4, width=23)
    near += "</g>"
    o.append(near)
    o.append("</svg>")
    open(path, "w").write("\n".join(o))


if __name__ == "__main__":
    dusk(sys.argv[1] if len(sys.argv) > 1 else "dusk.svg")
