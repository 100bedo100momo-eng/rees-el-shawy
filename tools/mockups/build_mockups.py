#!/usr/bin/env python3
"""Mockup مرسوم لشاشتين (الرئيسية + الشوي الحي) بنفس الرسومات والألوان
والأرقام والخطوط الحقيقية للتطبيق (tools/art/art.json + assets/fonts).

مش لقطة شاشة من Flutter (مفيش SDK في بيئة العمل)، لكنه نسخة مطابقة لقيم الـ Painters.

  python3 tools/mockups/build_mockups.py   # بيكتب SVG في docs/mockups
  NODE_PATH=<node_modules> node tools/mockups/render.js in.svg out.png 2
"""
import json, math, os, subprocess, sys, random

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
ART = json.load(open(os.path.join(ROOT, "tools/art/art.json")))
OUT = os.path.join(ROOT, "docs", "mockups")
os.makedirs(OUT, exist_ok=True)

# ---------- الألوان ----------
CHAR, SURF, SURF_HI = "#1A1512", "#262019", "#302820"
ASH, CREAM, EMBER, GLOW = "#8C8277", "#F3E9D8", "#E8561C", "#FF8A3D"
TOMATO, THYME, INK, LINE = "#C0392B", "#7A8B3A", "#0F0B09", "#3B3229"
RAW, BROWNED = "#D9776A", "#7A3B16"

F_DISP, F_BODY, F_BODY_M, F_MONO = "Lalezar", "IBM Plex Sans Arabic", "IBM Plex Sans Arabic Medium", "IBM Plex Mono"


def hex2rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i+2], 16) for i in (0, 2, 4))


def lerp(a, b, t):
    t = max(0.0, min(1.0, t))
    ra, rb = hex2rgb(a), hex2rgb(b)
    return "#%02X%02X%02X" % tuple(round(x + (y - x) * t) for x, y in zip(ra, rb))


# ---------- قياس النصوص ----------
_mcache = {}


def tw(text, font, size, weight=400):
    k = (text, font, size, weight)
    if k not in _mcache:
        env = dict(os.environ)
        env.setdefault("NODE_PATH", "/tmp/work/node_modules")
        r = subprocess.run(["node", os.path.join(ROOT, "tools/mockups/measure.js")],
                           input=json.dumps([{"font": font, "size": size, "weight": weight, "text": text}]),
                           capture_output=True, text=True, env=env)
        _mcache[k] = json.loads(r.stdout)[0]
    return _mcache[k]


# مقاييس الخطوط لحساب الـ baseline زي Flutter
METRICS = {F_DISP: (1.0, 0.3), F_BODY: (1.025, 0.275), F_BODY_M: (1.025, 0.275), F_MONO: (1.025, 0.275)}
try:
    from fontTools.ttLib import TTFont
    for fam, fn in [(F_DISP, "Lalezar-Regular"), (F_BODY, "IBMPlexSansArabic-Regular"),
                    (F_BODY_M, "IBMPlexSansArabic-Medium"), (F_MONO, "IBMPlexMono-Bold")]:
        t = TTFont(os.path.join(ROOT, "assets/fonts", fn + ".ttf"))
        u = t["head"].unitsPerEm
        METRICS[fam] = (t["hhea"].ascent / u, -t["hhea"].descent / u)
except Exception:
    pass


def baseline(top, size, height, font):
    asc, desc = METRICS[font]
    line = height * size
    return top + (line - (asc + desc) * size) / 2 + asc * size


class Svg:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.defs, self.body = [], []
        self.n = 0

    def uid(self, p="i"):
        self.n += 1
        return f"{p}{self.n}"

    def add(self, s):
        self.body.append(s)

    def text(self, x, top, s, font, size, fill, height=1.2, anchor="end", weight=400, opacity=1, rot=None):
        y = baseline(top, size, height, font)
        tr = f' transform="rotate({rot[0]} {rot[1]} {rot[2]})"' if rot else ""
        s = s.replace("&", "&amp;")
        rtl = ' direction="rtl"' if any("\u0600" <= ch <= "\u06ff" for ch in s) else ""
        self.add(f'<text{rtl} x="{x:.1f}" y="{y:.1f}" font-family="{font}" font-size="{size}" font-weight="{weight}" '
                 f'fill="{fill}" fill-opacity="{opacity}" text-anchor="{anchor}"{tr}>{s}</text>')

    def render(self):
        return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{self.w}" height="{self.h}" viewBox="0 0 {self.w} {self.h}">'
                f'<defs>{"".join(self.defs)}</defs>{"".join(self.body)}</svg>')


def path_layers(svg, layers, x, y, size, vb=100.0):
    s = size / vb
    g = f'<g transform="translate({x:.1f} {y:.1f}) scale({s:.4f})" stroke-linecap="round" stroke-linejoin="round">'
    for l in layers:
        g += (f'<path d="{l["d"]}" fill="{l["f"] or "none"}" stroke="{l["s"] or "none"}" stroke-width="{l["w"]}"/>')
    svg.add(g + "</g>")


def food(svg, name, x, y, size):
    path_layers(svg, ART["items"][name], x, y, size)


def icon(svg, name, x, y, size, color, sw=2.4):
    s = size / 24.0
    g = (f'<g transform="translate({x:.1f} {y:.1f}) scale({s:.4f})" fill="none" stroke="{color}" '
         f'stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round">')
    for d in ART["icons"][name]:
        g += f'<path d="{d}"/>'
    svg.add(g + "</g>")


# ---------- عناصر التصميم ----------
def ticket_pts(x, y, w, h, cut, top_right):
    c, s = cut, cut * 0.55
    l, r, t, b = x, x + w, y, y + h
    if top_right:
        return [(l + s, t), (r - c, t), (r, t + c), (r, b - s), (r - s, b), (l + s, b), (l, b - s), (l, t + s)]
    return [(l + c, t), (r - s, t), (r, t + s), (r, b - s), (r - s, b), (l + s, b), (l, b - c), (l, t + c)]


def poly(pts):
    return "M" + " L".join(f"{a:.1f} {b:.1f}" for a, b in pts) + "Z"


def panel(svg, x, y, w, h, fill=SURF, edge=LINE, cut=16, cut_start=True, tilt=0, edge_w=2):
    # RTL: cutStart => أعلى-يمين
    g_open = f'<g transform="rotate({tilt} {x+w/2:.1f} {y+h/2:.1f})">' if tilt else ""
    outer = poly(ticket_pts(x, y, w, h, cut, cut_start))
    inner = poly(ticket_pts(x + edge_w / 2, y + edge_w / 2, w - edge_w, h - edge_w, cut, cut_start))
    svg.add(g_open + f'<path d="{outer}" fill="{fill}"/><path d="{inner}" fill="none" stroke="{edge}" stroke-width="{edge_w}" stroke-linejoin="round"/>')
    return (lambda: svg.add("</g>")) if tilt else (lambda: None)


def button(svg, x, y, w, label, icon_name=None, kind="primary", h=60, size=20, icon_only=False, pressed=False):
    bg = {"primary": EMBER, "secondary": SURF_HI, "ghost": "none", "danger": TOMATO}[kind]
    fg = CREAM
    depth = 5
    # RTL: topStart(18)=يمين، topEnd(10)=يسار، bottomStart(10)=يمين، bottomEnd(18)=يسار
    tl, tr, br, bl = 10, 18, 10, 18
    def rr(dy):
        return (f"M{x+tl} {y+dy} H{x+w-tr} Q{x+w} {y+dy} {x+w} {y+dy+tr} V{y+dy+h-br} Q{x+w} {y+dy+h} {x+w-br} {y+dy+h} "
                f"H{x+bl} Q{x} {y+dy+h} {x} {y+dy+h-bl} V{y+dy+tl} Q{x} {y+dy} {x+tl} {y+dy}Z")
    if kind != "ghost":
        svg.add(f'<path d="{rr(depth)}" fill="#000" fill-opacity="0.55"/>')
    stroke = f' stroke="{LINE}" stroke-width="2"' if kind == "ghost" else ""
    svg.add(f'<path d="{rr(0)}" fill="{bg}"{stroke}/>')
    cy = y + h / 2
    if icon_only:
        icon(svg, icon_name, x + w / 2 - 14, cy - 14, 28, fg, 2.6)
        return
    t_w = tw(label, F_DISP, size)
    total = t_w + (28 + 8 if icon_name else 0)
    right = x + w / 2 + total / 2
    if icon_name:
        icon(svg, icon_name, right - 28, cy - 14, 28, fg, 2.6)
        right -= 36
    svg.text(right, cy - size * 1.2 / 2, label, F_DISP, size, fg, height=1.2, anchor="end")


def stamp(svg, cx, cy, text, color, angle):
    w = tw(text, F_BODY, 14, 700) + 24
    h = 14 * 1.2 + 10 + 4.4
    svg.add(f'<g transform="rotate({angle} {cx:.1f} {cy:.1f})">'
            f'<rect x="{cx-w/2:.1f}" y="{cy-h/2:.1f}" width="{w:.1f}" height="{h:.1f}" rx="6" fill="none" stroke="{color}" stroke-width="2.2"/>')
    svg.text(cx + w / 2 - 12, cy - 14 * 1.2 / 2, text, F_BODY, 14, color, height=1.2, weight=700)
    svg.add("</g>")


def arabesque(svg, x, y, w, h, color):
    cy = y + h / 2
    r = h * 0.36
    gap = 46.0
    n = int(w // gap)
    start = x + (w - (n - 1) * gap) / 2
    seg = x
    for i in range(0, n, 2):
        cx = start + i * gap
        for dy in (-2.5, 2.5):
            svg.add(f'<line x1="{seg:.1f}" y1="{cy+dy:.1f}" x2="{max(seg, cx-r*1.5):.1f}" y2="{cy+dy:.1f}" stroke="{color}" stroke-opacity="0.28" stroke-width="1.6" stroke-linecap="round"/>') if False else None
        seg = cx + r * 1.5
    # الدالة دي معرّفة تحت بشكل كامل
    return


def arabesque2(svg, x, y, w, h, color):
    cy = y + h / 2
    r = h * 0.36
    gap = 46.0
    n = int(w // gap)
    start = x + (w - (n - 1) * gap) / 2
    seg = x
    for i in range(0, n, 2):
        cx = start + i * gap
        for dy in (-2.5, 2.5):
            svg.add(f'<line x1="{seg:.1f}" y1="{cy+dy:.1f}" x2="{max(seg, cx-r*1.5):.1f}" y2="{cy+dy:.1f}" stroke="{color}" stroke-opacity="0.28" stroke-width="1.6" stroke-linecap="round"/>')
        seg = cx + r * 1.5
    for dy in (-2.5, 2.5):
        svg.add(f'<line x1="{seg:.1f}" y1="{cy+dy:.1f}" x2="{x+w:.1f}" y2="{cy+dy:.1f}" stroke="{color}" stroke-opacity="0.28" stroke-width="1.6" stroke-linecap="round"/>')
    for i in range(n):
        cx = start + i * gap
        if i % 2 == 0:
            for rot in (0, math.pi / 4):
                pts = []
                for k in range(4):
                    a = rot + k * math.pi / 2 + math.pi / 4
                    pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
                svg.add(f'<path d="{poly(pts)}" fill="none" stroke="{color}" stroke-opacity="0.7" stroke-width="1.6" stroke-linejoin="round"/>')
        else:
            pts = [(cx, cy - r * .6), (cx + r * .6, cy), (cx, cy + r * .6), (cx - r * .6, cy)]
            svg.add(f'<path d="{poly(pts)}" fill="{color}" fill-opacity="0.75"/>')


# ---------- الشوّاية (نفس منطق GrillPainter) ----------
def hsh(i):
    return (i * 2654435761) & 0xFFFFFFFF


def h01(i, salt):
    return (hsh(i * 31 + salt) % 100000) / 100000.0


def coal_unit(i):
    return ((0.5 + 0.7548776662466927 * (i + 1)) % 1.0, (0.5 + 0.5698402909980532 * (i + 1)) % 1.0)


def grill_round(svg, cx, cy, d, heat, pulse, two_zone=True, coal_count=40, ash=0.6, angle=0):
    r = d / 2
    uid = svg.uid("g")
    breathe = 1.0 + 0.05 * math.sin(pulse * 2 * math.pi)
    g = f'<g transform="rotate({angle} {cx} {cy})">'
    svg.defs.append(f'<filter id="{uid}b" x="-30%" y="-30%" width="160%" height="160%"><feGaussianBlur stdDeviation="10"/></filter>')
    g += f'<circle cx="{cx}" cy="{cy+6}" r="{r}" fill="#000" fill-opacity="0.4" filter="url(#{uid}b)"/>'
    g += f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="#14100D"/>'
    g += f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="#4A3F34" stroke-width="{d*0.06:.2f}"/>'
    g += f'<circle cx="{cx}" cy="{cy}" r="{r-d*0.03:.2f}" fill="none" stroke="#000" stroke-opacity="0.33" stroke-width="1.5"/>'
    ir = r - d * 0.07
    inner_l, inner_t, inner_w = cx - ir, cy - ir, 2 * ir
    svg.defs.append(f'<clipPath id="{uid}c"><circle cx="{cx}" cy="{cy}" r="{ir:.2f}"/></clipPath>')
    if two_zone:
        cl, ct, cw, ch = inner_l + inner_w - inner_w * 0.56, inner_t, inner_w * 0.56, inner_w
    else:
        cl, ct, cw, ch = inner_l, inner_t, inner_w, inner_w
    gx, gy = cl + cw / 2, ct + ch / 2
    ga = max(0, min(0.85, (0.18 + 0.5 * heat) * breathe))
    svg.defs.append(f'<radialGradient id="{uid}r" gradientUnits="userSpaceOnUse" cx="{gx:.1f}" cy="{gy:.1f}" r="{max(cw,ch)*0.62:.1f}">'
                    f'<stop offset="0" stop-color="{GLOW}" stop-opacity="{ga:.3f}"/><stop offset="1" stop-color="{EMBER}" stop-opacity="0"/></radialGradient>')
    g += f'<g clip-path="url(#{uid}c)"><rect x="{inner_l:.1f}" y="{inner_t:.1f}" width="{inner_w:.1f}" height="{inner_w:.1f}" fill="url(#{uid}r)"/>'
    for i in range(coal_count):
        ux, uy = coal_unit(i)
        if not two_zone:
            rr_ = math.sqrt(ux) * 0.9
            th = uy * 2 * math.pi
            px, py = gx + math.cos(th) * rr_ * cw / 2, gy + math.sin(th) * rr_ * ch / 2
        else:
            k = 0.18
            mx, my = cw * k + 4, ch * k + 4
            px, py = cl + mx + ux * (cw - 2 * mx), ct + my + uy * (ch - 2 * my)
        sz = d * (0.036 + 0.026 * h01(i, 1))
        hot = (h01(i, 2) * 0.6 + 0.4) * heat
        shimmer = 0.85 + 0.15 * math.sin(pulse * 2 * math.pi + i)
        tt = max(0.0, min(1.0, hot * shimmer))
        col = lerp("#2B221C", EMBER, tt / 0.55) if tt < 0.55 else lerp(EMBER, GLOW, (tt - 0.55) / 0.45)
        col = lerp(col, "#8C8277", ash * h01(i, 3) * 0.55 * (1 - hot))
        pts = []
        for kk in range(6):
            a = kk / 6 * 2 * math.pi + h01(i, 10 + kk) * 0.5
            rr2 = sz * (0.7 + 0.5 * h01(i, 20 + kk))
            pts.append((px + math.cos(a) * rr2, py + math.sin(a) * rr2 * 0.85))
        g += f'<path d="{poly(pts)}" fill="{col}"/>'
        if tt > 0.45:
            inner = [(px + (qx - px) * 0.5, py + (qy - py) * 0.5) for qx, qy in pts]
            g += f'<path d="{poly(inner)}" fill="{GLOW}" fill-opacity="{max(0.0, min(0.9, tt - 0.3)):.2f}"/>'
        g += f'<path d="{poly(pts)}" fill="none" stroke="{INK}" stroke-width="1" stroke-linejoin="round"/>'
    g += "</g>"
    step = d * 0.075
    gw = max(2.0, d * 0.012)
    g += f'<g clip-path="url(#{uid}c)" stroke="#0B0806" stroke-opacity="0.78" stroke-width="{gw:.2f}" stroke-linecap="round">'
    y = inner_t + step / 2
    while y < inner_t + inner_w:
        g += f'<line x1="{inner_l:.1f}" y1="{y:.1f}" x2="{inner_l+inner_w:.1f}" y2="{y:.1f}"/>'
        y += step
    g += "</g>"
    g += f'<circle cx="{cx}" cy="{cy}" r="{r-1}" fill="none" stroke="#fff" stroke-opacity="0.08" stroke-width="1.2"/></g>'
    svg.add(g)


def smoke(svg, x, y, w, h, t=0.3, puffs=9):
    for i in range(puffs):
        phase = (t + i / puffs) % 1.0
        seed = ((i * 7919) % 13) / 13.0
        px = x + w * (0.28 + 0.44 * seed) + math.sin((phase * 2 + seed) * math.pi) * w * 0.07
        py = y + h * (1.0 - phase)
        r = w * (0.05 + 0.10 * phase)
        a = max(0, math.sin(phase * math.pi)) * 0.24
        fid = svg.uid("s")
        svg.defs.append(f'<filter id="{fid}" x="-100%" y="-100%" width="300%" height="300%"><feGaussianBlur stdDeviation="{r*0.7:.2f}"/></filter>')
        svg.add(f'<circle cx="{px:.1f}" cy="{py:.1f}" r="{r:.1f}" fill="#BFB3A3" fill-opacity="{a:.3f}" filter="url(#{fid})"/>')


def background(svg, w, h, glow=1.0, seed=7):
    svg.add(f'<rect width="{w}" height="{h}" fill="{CHAR}"/>')
    gid = svg.uid("bg")
    svg.defs.append(f'<radialGradient id="{gid}" gradientUnits="userSpaceOnUse" cx="{w*0.65:.0f}" cy="{h*1.125:.0f}" r="{max(w,h)*1.1:.0f}">'
                    f'<stop offset="0" stop-color="{EMBER}" stop-opacity="{0.22*glow:.3f}"/><stop offset="1" stop-color="{EMBER}" stop-opacity="0"/></radialGradient>')
    svg.add(f'<rect width="{w}" height="{h}" fill="url(#{gid})"/>')
    rnd = random.Random(seed)
    n = int(w * h * 0.0016)
    dots = "".join(f'<circle cx="{rnd.random()*w:.1f}" cy="{rnd.random()*h:.1f}" r="0.65"/>' for _ in range(n))
    svg.add(f'<g fill="#fff" fill-opacity="0.08">{dots}</g>')
    dots = "".join(f'<circle cx="{rnd.random()*w:.1f}" cy="{rnd.random()*h:.1f}" r="0.9"/>' for _ in range(n // 2))
    svg.add(f'<g fill="#000" fill-opacity="0.09">{dots}</g>')


def status_bar(svg, w):
    svg.text(28, 14, "9:41", F_BODY, 15, CREAM, anchor="start", weight=700)
    # بطارية + شبكة
    svg.add(f'<rect x="{w-52}" y="18" width="24" height="11" rx="3" fill="none" stroke="{CREAM}" stroke-opacity="0.8" stroke-width="1.4"/>'
            f'<rect x="{w-50}" y="20" width="17" height="7" rx="1.5" fill="{CREAM}" fill-opacity="0.85"/>'
            f'<rect x="{w-27}" y="21.5" width="2" height="4" rx="1" fill="{CREAM}" fill-opacity="0.8"/>')
    for i, hh in enumerate((4, 6.5, 9, 11.5)):
        svg.add(f'<rect x="{w-86+i*5.5}" y="{29-hh}" width="3.4" height="{hh}" rx="1" fill="{CREAM}" fill-opacity="0.85"/>')


def home_indicator(svg, w, h):
    svg.add(f'<rect x="{w/2-67}" y="{h-13}" width="134" height="5" rx="2.5" fill="{CREAM}" fill-opacity="0.55"/>')


def phone_frame(inner_w, inner_h, build):
    pad = 22
    svg = Svg(inner_w + pad * 2, inner_h + pad * 2)
    svg.add(f'<rect width="{svg.w}" height="{svg.h}" fill="#0A0807"/>')
    scr = Svg(inner_w, inner_h)
    build(scr)
    clip = "screenclip"
    svg.defs.append(f'<clipPath id="{clip}"><rect x="{pad}" y="{pad}" width="{inner_w}" height="{inner_h}" rx="44"/></clipPath>')
    svg.defs.extend(scr.defs)
    svg.add(f'<rect x="{pad-6}" y="{pad-6}" width="{inner_w+12}" height="{inner_h+12}" rx="50" fill="#1b1613" stroke="#3a3028" stroke-width="2"/>')
    svg.add(f'<g clip-path="url(#{clip})"><g transform="translate({pad} {pad})">{"".join(scr.body)}</g></g>')
    return svg


# ====================== الشاشة الرئيسية ======================
def build_home(svg, full=False):
    W = 390
    background(svg, W, svg.h)
    status_bar(svg, W)
    # شريط علوي
    top = 44 + 8
    svg.text(370, top + 8, "ريّس الشوي", F_DISP, 38, CREAM, height=1.0)
    svg.add(f'<rect x="284" y="{top+51}" width="86" height="5" rx="2.5" fill="{EMBER}" transform="rotate(-1.7 327 {top+53})"/>')
    icon(svg, "gear", 34, top + 17, 30, ASH, 2.4)

    # البطل
    hy = 44 + 8 + 64
    svg.add(f'<circle cx="269" cy="{hy+18+131}" r="131" fill="{EMBER}" fill-opacity="0.9"/>')
    svg.add(f'<circle cx="269" cy="{hy+30+119}" r="118.5" fill="none" stroke="{GLOW}" stroke-opacity="0.55" stroke-width="3"/>')
    grill_round(svg, 210, hy + 40 + 6 + 132, 264, heat=0.703, pulse=0.12, angle=-4.0)
    smoke(svg, 150, hy - 6, 170, 150, t=0.3)
    stamp(svg, 20 + 50, hy + 22 + 17, "حرارة عالية", CREAM, 4)
    cw = tw("1.5 كجم فحم", F_BODY, 14, 700) + 24
    stamp(svg, 364 - cw / 2, hy + 316 - 8 - 17, "1.5 كجم فحم", GLOW, -3)

    y = hy + 316 + 6
    svg.text(370, y, "يا هلا يا ريّس!", F_DISP, 36, GLOW, height=1.1)
    y += 36 * 1.1
    svg.text(370, y, "النهارده هنشوي إيه؟", F_DISP, 30, CREAM, height=1.1)
    y += 30 * 1.1 + 6
    svg.text(370, y, "ولّع الفحم وسيب الحسابات علينا.", F_BODY, 16, ASH, height=1.45)
    y += 16 * 1.45 + 18
    button(svg, 20, y, 350, "ابدأ الشوي", "flame", "primary", h=68, size=28)
    y += 68 + 5 + 14
    arabesque2(svg, 20, y, 350, 18, ASH)
    y += 18 + 14

    # الكروت (تذاكر مش كروت بيضا)
    def tile(x, ty, w, ic, title, sub, fill, tilt, cut_start):
        h = 114
        close = panel(svg, x, ty, w, h, fill=fill, cut=14, cut_start=cut_start, tilt=tilt)
        icon(svg, ic, x + w - 2 - 14 - 30, ty + 2 + 14, 30, GLOW, 2.6)
        svg.text(x + w - 16, ty + 2 + 14 + 84 - 22 - 24 * 1.0 - 2 + 0, title, F_DISP, 24, CREAM, height=1.0)
        svg.text(x + w - 16, ty + 2 + 14 + 84 - 15, sub, F_BODY, 12.5, ASH, height=1.2)
        close()

    wA, wB = 338 * 3 / 5, 338 * 2 / 5
    tile(370 - wA, y, wA, "grill", "شوّايتي", "مستديرة 57 سم", SURF_HI, -0.6, True)
    tile(20, y + 10, wB, "history", "السجل", "كل شوية وتقييمها", SURF, 0.7, False)
    y2 = y + 124 + 12
    tile(370 - wB, y2, wB, "calc", "الحاسبة", "كام كيلو تجيب؟", SURF, 0.5, True)
    tile(20, y2 + 8, wA, "book", "النصايح", "تتبيلة وعلامات استواء", SURF_HI, -0.5, False)
    y3 = y2 + 122 + 16
    # آخر شوية
    food(svg, "steak", 370 - 56 - 50 + 0 - 0, y3, 50) if False else None
    for k, nme in enumerate(("whole_chicken", "kofta", "steak")):
        food(svg, nme, 370 - 50 - k * 28, y3, 50)
    svg.text(370 - 104 - 10, y3 + 3, "آخر شوية", F_DISP, 20, CREAM, height=1.1)
    svg.text(370 - 104 - 10, y3 + 3 + 22, "فرخة + كفتة + ستيك · 4 نجوم · امبارح", F_BODY, 13.5, ASH, height=1.3)
    y4 = y3 + 52 + 18
    svg.add(f'<line x1="20" y1="{y4+1}" x2="370" y2="{y4+1}" stroke="{LINE}" stroke-width="2"/>'
            f'<line x1="20" y1="{y4+54}" x2="370" y2="{y4+54}" stroke="{LINE}" stroke-width="2"/>')
    icon(svg, "warn", 370 - 12 - 24, y4 + 15, 24, TOMATO, 2.4)
    svg.text(370 - 12 - 24 - 10, y4 + 9, "الشوي بره البيت بس. أول أكسيد الكربون خطر.", F_BODY, 13.5, ASH, height=1.35)
    if not full:
        home_indicator(svg, W, svg.h)
    return y4 + 60


# ====================== شاشة الشوي الحي ======================
def ring(svg, cx, cy, size, fraction, urgent, label, digits, label_col, digit_col, arc_col, done=False, pulse=0.25):
    r = size / 2 - 15
    stroke = r * 0.13
    if urgent:
        fid = svg.uid("rg")
        svg.defs.append(f'<filter id="{fid}" x="-40%" y="-40%" width="180%" height="180%"><feGaussianBlur stdDeviation="12"/></filter>')
        a = 0.25 + 0.35 * (0.5 + 0.5 * math.sin(pulse * 2 * math.pi))
        svg.add(f'<circle cx="{cx}" cy="{cy}" r="{r:.1f}" fill="none" stroke="{GLOW}" stroke-width="{stroke*1.8:.1f}" stroke-opacity="{a:.2f}" filter="url(#{fid})"/>')
    svg.add(f'<circle cx="{cx}" cy="{cy}" r="{r:.1f}" fill="none" stroke="#3A3028" stroke-width="{stroke:.2f}"/>')
    for i in range(60):
        a = i / 60 * 2 * math.pi - math.pi / 2
        ln = 8.0 if i % 5 == 0 else 4.0
        p1 = (cx + math.cos(a) * (r + stroke / 2 + 3), cy + math.sin(a) * (r + stroke / 2 + 3))
        p2 = (cx + math.cos(a) * (r + stroke / 2 + 3 + ln), cy + math.sin(a) * (r + stroke / 2 + 3 + ln))
        svg.add(f'<line x1="{p1[0]:.1f}" y1="{p1[1]:.1f}" x2="{p2[0]:.1f}" y2="{p2[1]:.1f}" stroke="{ASH}" stroke-opacity="0.55" stroke-width="2" stroke-linecap="round"/>')
    f = max(0, min(1, fraction))
    col = GLOW if urgent else arc_col
    if f >= 0.999:
        svg.add(f'<circle cx="{cx}" cy="{cy}" r="{r:.1f}" fill="none" stroke="{col}" stroke-width="{stroke:.2f}"/>')
    elif f > 0:
        th = 2 * math.pi * f
        ex, ey = cx - r * math.sin(th), cy - r * math.cos(th)
        large = 1 if f > 0.5 else 0
        svg.add(f'<path d="M{cx} {cy-r:.1f} A{r:.1f} {r:.1f} 0 {large} 0 {ex:.1f} {ey:.1f}" fill="none" stroke="{col}" stroke-width="{stroke:.2f}" stroke-linecap="round"/>')
    # المحتوى
    lab_h = 14 * 1.45
    dig_h = 34
    if done:
        icon(svg, "check", cx - 22, cy - 22 + 8, 44, THYME, 3.4)
        svg.text(cx, cy - 22 - 24 + 8, label, F_BODY, 14, label_col, height=1.45, anchor="middle", weight=700)
    else:
        tot = lab_h + 4 + dig_h
        top = cy - tot / 2
        svg.text(cx, top, label, F_BODY, 14, label_col, height=1.45, anchor="middle", weight=700)
        dw = tw(digits, F_MONO, 34, 700)
        fs = 34 * min(1.0, 106 / dw)
        svg.text(cx, top + lab_h + 4 + (34 - fs) / 2, digits, F_MONO, round(fs, 1), digit_col, height=1.0, anchor="middle", weight=700)


def flip_indicator(svg, x, y, w, faces, active, done, rotation, flip_due, pulse=0.5):
    cx, cy = x + w / 2, y + w * 0.40
    r = w * 0.27

    def fcol(i):
        if i == active:
            return lerp(EMBER, GLOW, pulse if flip_due else 0.35)
        if i in done:
            return BROWNED
        return RAW
    coal_y = y + w * 0.86
    fid = svg.uid("fi")
    svg.defs.append(f'<filter id="{fid}" x="-30%" y="-100%" width="160%" height="300%"><feGaussianBlur stdDeviation="5"/></filter>')
    svg.add(f'<rect x="{x+w*0.08:.1f}" y="{coal_y-4:.1f}" width="{w*0.84:.1f}" height="12" rx="6" fill="{EMBER}" fill-opacity="{0.5+0.3*pulse:.2f}" filter="url(#{fid})"/>')
    svg.add(f'<line x1="{x+w*0.06:.1f}" y1="{y+w*0.755:.1f}" x2="{x+w*0.94:.1f}" y2="{y+w*0.755:.1f}" stroke="#C9C0B0" stroke-width="3" stroke-linecap="round"/>')
    if faces == 4:
        g = f'<g transform="translate({cx:.1f} {cy:.1f}) rotate({-rotation*90:.1f})">'
        for k in range(4):
            a0 = math.pi / 2 + k * math.pi / 2 - math.pi / 4 + 0.03
            a1 = a0 + math.pi / 2 - 0.06
            p0 = (r * math.cos(a0), r * math.sin(a0))
            p1 = (r * math.cos(a1), r * math.sin(a1))
            g += f'<path d="M{p0[0]:.2f} {p0[1]:.2f} A{r:.2f} {r:.2f} 0 0 1 {p1[0]:.2f} {p1[1]:.2f}" fill="none" stroke="{fcol(k)}" stroke-width="{r*0.62:.2f}"/>'
        g += f'<circle r="{r+r*0.31:.2f}" fill="none" stroke="{INK}" stroke-width="3"/><circle r="{r-r*0.31:.2f}" fill="none" stroke="{INK}" stroke-width="3"/></g>'
        svg.add(g)
    else:
        sw, sh = r * 2.1, r * 0.95
        cid = svg.uid("sl")
        svg.defs.append(f'<clipPath id="{cid}"><rect x="{-sw/2:.2f}" y="{-sh/2:.2f}" width="{sw:.2f}" height="{sh:.2f}" rx="{sh*0.4:.2f}"/></clipPath>')
        g = f'<g transform="translate({cx:.1f} {cy:.1f}) rotate({rotation*180:.1f})"><g clip-path="url(#{cid})">'
        g += f'<rect x="{-sw/2:.2f}" y="0" width="{sw:.2f}" height="{sh/2:.2f}" fill="{fcol(0)}"/>'
        g += f'<rect x="{-sw/2:.2f}" y="{-sh/2:.2f}" width="{sw:.2f}" height="{sh/2:.2f}" fill="{fcol(1)}"/></g>'
        g += f'<rect x="{-sw/2:.2f}" y="{-sh/2:.2f}" width="{sw:.2f}" height="{sh:.2f}" rx="{sh*0.4:.2f}" fill="none" stroke="{INK}" stroke-width="3"/></g>'
        svg.add(g)
    ar = r + r * 0.62
    a0, a1 = -math.pi * 0.85, -math.pi * 0.15
    p0 = (cx + ar * math.cos(a0), cy + ar * math.sin(a0))
    p1 = (cx + ar * math.cos(a1), cy + ar * math.sin(a1))
    col = GLOW if flip_due else CREAM
    op = 1 if flip_due else 0.7
    sw_ = 4 if flip_due else 3
    svg.add(f'<g fill="none" stroke="{col}" stroke-opacity="{op}" stroke-width="{sw_}" stroke-linecap="round" stroke-linejoin="round">'
            f'<path d="M{p0[0]:.1f} {p0[1]:.1f} A{ar:.1f} {ar:.1f} 0 0 1 {p1[0]:.1f} {p1[1]:.1f}"/>'
            f'<path d="M{p1[0]-8:.1f} {p1[1]-1:.1f} L{p1[0]:.1f} {p1[1]:.1f} L{p1[0]-2:.1f} {p1[1]-9:.1f}"/></g>')


def skewer(svg, x, y, w, h, progress):
    # يتملي من اليمين (RTL): نرسم في LTR ثم نعكس
    cy = h / 2
    body_h = h * 0.62
    g = f'<g transform="translate({x+w:.1f} {y:.1f}) scale(-1 1)">'
    g += f'<line x1="2" y1="{cy}" x2="{w-8}" y2="{cy}" stroke="#C9C0B0" stroke-width="3" stroke-linecap="round"/>'
    g += f'<circle cx="{w-6}" cy="{cy}" r="4" fill="none" stroke="#C9C0B0" stroke-width="2.2"/>'
    g += f'<path d="M0 {cy} L9 {cy-3.5} L9 {cy+3.5}Z" fill="#C9C0B0"/>'
    bx, by, bw = 14, cy - body_h / 2, w - 36
    rad = body_h / 2.4
    cid = svg.uid("sk")
    svg.defs.append(f'<clipPath id="{cid}"><rect x="{bx}" y="{by:.1f}" width="{bw}" height="{body_h:.1f}" rx="{rad:.1f}"/></clipPath>')
    g += f'<rect x="{bx}" y="{by:.1f}" width="{bw}" height="{body_h:.1f}" rx="{rad:.1f}" fill="#3A3028"/>'
    p = max(0, min(1, progress))
    if p > 0:
        fw = bw * p
        cooked = lerp(RAW, BROWNED, p)
        gid = svg.uid("sg")
        svg.defs.append(f'<linearGradient id="{gid}" gradientUnits="userSpaceOnUse" x1="{bx}" y1="0" x2="{bx+fw:.1f}" y2="0"><stop offset="0" stop-color="{BROWNED}"/><stop offset="1" stop-color="{cooked}"/></linearGradient>')
        g += f'<g clip-path="url(#{cid})"><rect x="{bx}" y="{by:.1f}" width="{fw:.1f}" height="{body_h:.1f}" fill="url(#{gid})"/>'
        xx = bx + 10
        while xx < bx + fw - 4:
            g += f'<line x1="{xx:.1f}" y1="{by+5:.1f}" x2="{xx-5:.1f}" y2="{by+body_h-5:.1f}" stroke="#000" stroke-opacity="0.28" stroke-width="3" stroke-linecap="round"/>'
            xx += 16
        rid = svg.uid("sr")
        svg.defs.append(f'<radialGradient id="{rid}" gradientUnits="userSpaceOnUse" cx="{bx+fw:.1f}" cy="{cy}" r="{body_h*0.6:.1f}"><stop offset="0" stop-color="{GLOW}" stop-opacity="0.35"/><stop offset="1" stop-color="{GLOW}" stop-opacity="0"/></radialGradient>')
        g += f'<circle cx="{bx+fw:.1f}" cy="{cy}" r="{body_h*0.55:.1f}" fill="url(#{rid})"/></g>'
    g += f'<rect x="{bx}" y="{by:.1f}" width="{bw}" height="{body_h:.1f}" rx="{rad:.1f}" fill="none" stroke="{INK}" stroke-width="2.5"/>'
    svg.add(g + "</g>")


def coal_bar(svg, x, y, w, h, fraction, pulse=0.2):
    n = 12
    sw = w / n
    lit = fraction * n
    import math as m
    for i in range(n):
        ii = n - 1 - i  # RTL مرآة
        cx = x + sw * i + sw / 2
        # الاتجاه RTL: أول قطعة (i=0) على اليمين
        cx = x + w - (sw * i + sw / 2)
        cy = y + h / 2 + (-1.5 if i % 2 == 0 else 1.5)
        r = sw * 0.42
        on = i + 1 <= m.ceil(lit)
        partial = max(0.2, min(1.0, lit - m.floor(lit))) if (i + 1 == m.ceil(lit)) else 1.0
        base = lerp("#3A2A20", GLOW, partial * (0.8 + 0.2 * m.sin(pulse * 2 * m.pi + i))) if on else "#4A423A"
        pts = []
        for k in range(6):
            a = k / 6 * 2 * m.pi + i * 0.7
            rr = r * (0.8 + 0.25 * ((i * 7 + k * 13) % 5) / 5)
            pts.append((cx + m.cos(a) * rr, cy + m.sin(a) * rr * 0.9))
        if on:
            fid = svg.uid("cb")
            svg.defs.append(f'<filter id="{fid}" x="-60%" y="-60%" width="220%" height="220%"><feGaussianBlur stdDeviation="4"/></filter>')
            svg.add(f'<path d="{poly(pts)}" fill="{EMBER}" fill-opacity="0.35" filter="url(#{fid})"/>')
        svg.add(f'<path d="{poly(pts)}" fill="{base}" stroke="{INK}" stroke-width="1.6" stroke-linejoin="round"/>')


class Card:
    def __init__(self, kind, name, art, zone, count=1, stage="", next_text="", faces=2, active=0, done=(), progress=0,
                 ring=None, buttons=True, fatty=False, rest_hint="", main_btn="قلبت", due=False, stage_lines=()):
        self.__dict__.update(locals())


def live_card(svg, x, y, w, c):
    cooking = c.kind in ("cooking", "due")
    resting = c.kind == "resting"
    urgent = c.kind == "due"
    pad_t, pad_b = 14, 10
    header_h = 46 if cooking else 40
    ring_h = 154
    next_h = 20 if cooking else 0
    btn_h = 65 if cooking else 0
    fatty_h = 42 if (cooking and c.fatty and c.zone == "direct") else 0
    h = 2 + pad_t + header_h + 10 + ring_h + 8 + next_h + 6 + 30 + 10 + btn_h + fatty_h + pad_b + 2
    fill = lerp(SURF, EMBER, 0.15) if urgent else SURF
    edge = GLOW if urgent else (THYME if resting else LINE)
    panel(svg, x, y, w, h, fill=fill, edge=edge, cut=16, cut_start=True)
    L, R = x + 2 + 14, x + w - 2 - 14
    cy0 = y + 2 + pad_t
    # الهيدر: رسمة + اسم + منطقة
    food(svg, c.art, R - 40, cy0 + (header_h - 40) / 2, 40)
    name = c.name + (f"  ×{c.count}" if c.count > 1 else "")
    nx = R - 40 - 10
    if cooking:
        svg.text(nx, cy0, name, F_DISP, 24, CREAM, height=1.1)
        direct = c.zone == "direct"
        zc = GLOW if direct else ASH
        zy = cy0 + 26.4 + 2
        icon(svg, "flame" if direct else "coals", nx - 16, zy, 16, zc, 2.2)
        svg.text(nx - 20, zy - 1, "فوق الجمر" if direct else "جنب الجمر", F_BODY_M, 13, zc, height=1.45)
    else:
        svg.text(nx, cy0 + (40 - 26.4) / 2, name, F_DISP, 24, CREAM, height=1.1)
    ry = cy0 + header_h + 10
    # الحلقة
    rcx, rcy = R - 77, ry + 77
    r = c.ring
    ring(svg, rcx, rcy, 154, r["fraction"], urgent, r["label"], r.get("digits", ""),
         GLOW if urgent else (ASH if not resting and not r.get("done") else ASH), r.get("digit_col", CREAM),
         THYME if (resting or r.get("done")) else EMBER, done=r.get("done", False))
    # العمود الجانبي
    colR = R - 154 - 12
    stage_lines = c.stage_lines
    blk_h = (72 + 6 if cooking else 0) + len(stage_lines) * 17 * 1.25
    ty = ry + (154 - blk_h) / 2
    if cooking:
        flip_indicator(svg, colR - 72, ty, 72, c.faces, c.active, set(c.done), 0 if c.faces == 2 else c.active, urgent)
        ty += 78
    for ln in stage_lines:
        svg.text(colR, ty, ln, F_BODY, 17, CREAM, height=1.25, weight=700)
        ty += 17 * 1.25
    yy = ry + 154 + 8
    if cooking:
        icon(svg, "arrow_next", R - 18, yy + 1, 18, ASH, 2.4)
        svg.text(R - 24, yy, c.next_text, F_BODY_M, 14, ASH, height=1.45)
        yy += 20
    yy += 6
    skewer(svg, L, yy, R - L, 30, c.progress)
    yy += 30 + 10
    if cooking:
        total = R - L
        main_w = (total - 16 - 64) * 4 / 7
        plus_w = (total - 16 - 64) * 3 / 7
        button(svg, R - main_w, yy, main_w, c.main_btn, "flip", "primary" if urgent else "secondary", h=60, size=20)
        button(svg, R - main_w - 8 - plus_w, yy, plus_w, "دقيقة", "plus", "secondary", h=60, size=16)
        button(svg, L, yy, 64, "", "pause", "ghost", h=60, icon_only=True)
        yy += 65
    if fatty_h:
        icon(svg, "warn", R - 20, yy + 8, 20, GLOW, 2.4)
        svg.text(R - 26, yy + 4, "قطعة دهنية فوق الجمر: لو اللهب علي، انقلها لجنب", F_BODY, 12.5, ASH, height=1.35)
        svg.text(R - 26, yy + 4 + 12.5 * 1.35, "أو رشّ شوية ميّه.", F_BODY, 12.5, ASH, height=1.35)
    return h


def build_live(svg, full=False):
    W = 390
    background(svg, W, svg.h)
    status_bar(svg, W)
    # الهيدر
    top = 44 + 4
    svg.add(f'<g transform="translate({390-8-56+14+28} 0) scale(-1 1)">')  # رجوع (مرآة RTL)
    icon(svg, "arrow_next", 0, top + 14, 28, CREAM, 2.8)
    svg.add('</g>')
    svg.text(326, top + 10, "الشوي شغّال", F_DISP, 30, CREAM, height=1.1)
    stamp(svg, 16 + 62, top + 28, "التقديم 8:30", GLOW, 2.5)
    py = top + 56 + 6
    panel(svg, 8, py, 366, 76, fill=SURF, edge=LINE, cut=12, cut_start=False)
    icon(svg, "flame", 374 - 2 - 14 - 24, py + 2 + 10, 24, GLOW, 2.4)
    coal_bar(svg, 8 + 2 + 14, py + 2 + 10, 366 - 4 - 28 - 32, 26, 0.62)
    ty = py + 2 + 10 + 26 + 6
    rx = 374 - 2 - 14
    svg.text(rx, ty, "رمادي كامل", F_BODY, 14, CREAM, height=1.45, weight=700)
    wv = tw("رمادي كامل", F_BODY, 14, 700)
    svg.text(rx - wv - 8, ty, "·", F_BODY, 14, ASH, height=1.45)
    svg.text(rx - wv - 8 - 8 - 8, ty, "الفحم باقي 37 د", F_BODY_M, 14, ASH, height=1.45)
    svg.text(8 + 2 + 14, ty, "الكل يخلص بعد 14 د", F_BODY_M, 14, ASH, height=1.45, anchor="start")
    y = py + 76 + 6
    arabesque2(svg, 16, y, 358, 16, ASH)
    y += 16 + 8 + 8

    cards = [
        Card("due", "ستيك", "steak", "direct", stage_lines=["الوش الأول"], next_text="بعد كده: قلّب على الوش التاني",
             faces=2, active=0, done=(), progress=0.4375, fatty=True,
             ring=dict(fraction=0, label="قلّب!", digits="+00:12", digit_col=GLOW)),
        Card("cooking", "كفتة", "kofta", "direct", count=3, stage_lines=["الناحية", "التانية"], next_text="بعد كده: قلّب على الناحية التالتة",
             faces=4, active=1, done=(0,), progress=0.36, fatty=True,
             ring=dict(fraction=0.56, label="باقي", digits="01:41", digit_col=CREAM)),
        Card("resting", "فرخة كاملة", "whole_chicken", "indirect", stage_lines=["سيبها ترتاح", "ومتقطّعهاش."], progress=1.0,
             ring=dict(fraction=0.76, label="راحة", digits="09:34", digit_col=THYME)),
    ]
    for i, c in enumerate(cards):
        if not full and i == 2:
            continue
        h = live_card(svg, 16, y, 358, c)
        y += h + 14
    if not full:
        # زر الطوارئ مثبّت تحت
        by = svg.h - 34 - 73 + 5
        svg.add(f'<rect x="0" y="{by-14}" width="390" height="{svg.h-by+14}" fill="{CHAR}" fill-opacity="0.0"/>')
        grad = svg.uid("fd")
        svg.defs.append(f'<linearGradient id="{grad}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{CHAR}" stop-opacity="0"/><stop offset="0.35" stop-color="{CHAR}" stop-opacity="1"/></linearGradient>')
        svg.add(f'<rect x="0" y="{by-28}" width="390" height="{svg.h-by+28}" fill="url(#{grad})"/>')
        button(svg, 16, by, 358, "طوارئ", "bolt", "secondary", h=60, size=20)
        home_indicator(svg, W, svg.h)
    else:
        button(svg, 16, y + 4, 358, "طوارئ", "bolt", "secondary", h=60, size=20)
        y += 80
    return y


if __name__ == "__main__":
    H = 844
    phone = lambda fn, h=H, full=False: phone_frame(390, h, lambda s: fn(s, full))
    # الشاشة الرئيسية (viewport)
    for name, fn, full in [("home", build_home, False), ("live", build_live, False)]:
        s = phone_frame(390, H, lambda scr, fn=fn, full=full: (setattr(scr, "h", H), fn(scr, full)))
        open(os.path.join(OUT, f"{name}.svg"), "w").write(s.render())
    # نسخ طويلة (كل المحتوى)
    for name, fn, hh in [("home_full", build_home, 1010), ("live_full", build_live, 1130)]:
        s = phone_frame(390, hh, lambda scr, fn=fn, hh=hh: (setattr(scr, "h", hh), fn(scr, True)))
        open(os.path.join(OUT, f"{name}.svg"), "w").write(s.render())
    print("svg written")
