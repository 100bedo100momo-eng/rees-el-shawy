#!/usr/bin/env python3
"""مصدر الرسومات الـ Vector لريّس الشوي.

بيطلّع:
  - tools/art/art.json                       (للـ Mockups والأدوات)
  - lib/ui/design_system/art/art_data.g.dart (للتطبيق، بيتولّد من هنا)

شغّله من جذر المشروع:  python3 tools/art/art_src.py
الأصناف على لوحة 100x100، والأيقونات على 24x24 بخط واحد سميك (Stroke).
"""
import json, math, os, re

INK = "#0F0B09"
CREAM = "#F3E9D8"
SKIN, SKIN_D, SKIN_L = "#D98A3D", "#A85F22", "#F0B467"
MEAT, MEAT_D = "#B5442C", "#7E2A1C"
FAT = "#F0DDB8"
FISH, FISH_D, FISH_L = "#9DB0AD", "#6F8581", "#D8E0DC"
SHRIMP, SHRIMP_D = "#EE7B4D", "#B84A27"
CORN, CORN_D = "#E5B93A", "#B8891C"
THYME, THYME_D = "#7A8B3A", "#55622A"
AUB, AUB_L = "#4A2F4F", "#7A5680"
TOMATO = "#C0392B"
FOIL, FOIL_D = "#C4BDB1", "#8F887D"
METAL = "#C9C0B0"


def L(d, f=None, s=None, w=3.0):
    return {"d": d, "f": f, "s": s, "w": w}


def outlined(d, f, w=3.0):
    return L(d, f=f, s=INK, w=w)


def thick(p0, p1, color, w, outline=3.0):
    d = f"M{p0[0]:.1f} {p0[1]:.1f} L{p1[0]:.1f} {p1[1]:.1f}"
    return [L(d, s=INK, w=w + outline * 2), L(d, s=color, w=w)]


def thickpath(d, color, w, outline=3.0):
    return [L(d, s=INK, w=w + outline * 2), L(d, s=color, w=w)]


def circle(cx, cy, r):
    k = 0.5523 * r
    return (f"M{cx} {cy-r} C{cx+k:.2f} {cy-r} {cx+r} {cy-k:.2f} {cx+r} {cy} "
            f"C{cx+r} {cy+k:.2f} {cx+k:.2f} {cy+r} {cx} {cy+r} "
            f"C{cx-k:.2f} {cy+r} {cx-r} {cy+k:.2f} {cx-r} {cy} "
            f"C{cx-r} {cy-k:.2f} {cx-k:.2f} {cy-r} {cx} {cy-r}Z")


def shift(d, dx, dy):
    toks = re.findall(r"[MLCQZ]|-?\d+\.?\d*", d)
    out, nums = [], []
    for t in toks:
        if t.isalpha():
            out.append(t)
        else:
            nums.append(float(t))
            out.append(None)
    i = 0
    res = []
    for t in out:
        if t is None:
            v = nums[i] + (dx if i % 2 == 0 else dy)
            res.append(f"{v:.1f}")
            i += 1
        else:
            res.append(t)
    return " ".join(res)


def bez(p0, p1, p2, p3, t):
    u = 1 - t
    x = u**3*p0[0] + 3*u*u*t*p1[0] + 3*u*t*t*p2[0] + t**3*p3[0]
    y = u**3*p0[1] + 3*u*u*t*p1[1] + 3*u*t*t*p2[1] + t**3*p3[1]
    return x, y


items = {}

# ---- فراخ -------------------------------------------------------------
items["whole_chicken"] = (
    thick((34, 70), (23, 88), SKIN, 9) + thick((66, 70), (77, 88), SKIN, 9) + [
        outlined(circle(22, 90, 4.6), CREAM, 2.5), outlined(circle(78, 90, 4.6), CREAM, 2.5),
        outlined("M22 56 C22 38 38 30 50 30 C64 30 78 40 78 56 C78 72 64 82 50 82 C36 82 22 72 22 56Z", SKIN),
        outlined("M27 48 C15 46 11 62 25 67Z", SKIN_D, 2.5),
        outlined("M73 48 C85 46 89 62 75 67Z", SKIN_D, 2.5),
        L("M38 46 C44 41 56 41 62 46", s=SKIN_D, w=3),
        L("M34 60 C38 67 45 70 53 70", s=SKIN_L, w=3),
        L("M60 58 C64 56 66 54 67 51", s=SKIN_L, w=2.5),
    ])
items["half_chicken"] = (
    thick((62, 70), (84, 88), SKIN, 9) + [
        outlined(circle(86, 90, 4.8), CREAM, 2.5),
        outlined("M30 22 C60 14 84 34 80 60 C77 78 58 86 40 84 C26 82 18 68 20 50 C21 38 24 28 30 22Z", SKIN),
        L("M34 36 C48 34 62 40 68 52", s=SKIN_D, w=3),
        L("M30 52 C44 50 58 56 62 68", s=SKIN_D, w=3),
        L("M28 66 C38 66 46 72 48 78", s=SKIN_D, w=3),
        L("M32 30 C26 38 24 46 25 54", s=SKIN_L, w=3),
    ])
items["breast_quarter"] = (
    thick((66, 36), (86, 16), CREAM, 7) + [
        outlined(circle(88, 14, 5), CREAM, 2.5),
        outlined("M16 72 C14 42 38 24 64 30 C82 34 86 56 72 68 C58 80 28 86 16 72Z", SKIN),
        L("M30 66 C28 52 38 40 52 38", s=SKIN_L, w=3),
        L("M42 72 C56 70 66 62 70 54", s=SKIN_D, w=3),
        L("M36 56 C44 52 52 52 58 56", s=SKIN_D, w=3),
    ])
items["leg_quarter"] = (
    thick((58, 62), (80, 82), CREAM, 7) + [
        outlined(circle(86, 87, 5.2), CREAM, 2.5),
        outlined(circle(91, 80, 4), CREAM, 2.5),
        outlined("M16 52 C14 32 34 18 54 24 C72 30 76 50 64 62 C54 72 34 76 26 68 C20 64 16 58 16 52Z", SKIN),
        L("M26 40 C32 32 42 29 50 31", s=SKIN_L, w=3),
        L("M30 58 C40 62 52 60 60 52", s=SKIN_D, w=3),
    ])
items["panee"] = [
    outlined("M12 42 C12 28 28 20 48 20 C72 20 90 30 90 46 C90 62 72 78 50 78 C28 78 12 58 12 42Z", "#E8C28A"),
    L("M28 34 L40 62", s="#7A4A22", w=5), L("M44 28 L56 66", s="#7A4A22", w=5), L("M60 30 L72 62", s="#7A4A22", w=5),
    L("M20 44 C22 36 30 30 38 28", s="#F6DDB0", w=3),
]
items["steak"] = [
    outlined("M10 50 C8 30 28 18 50 20 C74 22 92 36 88 56 C84 76 60 84 40 80 C20 76 11 64 10 50Z", MEAT),
    L("M15 52 C13 34 30 24 50 26 C70 28 83 38 82 54", s=FAT, w=5),
    L("M28 40 L44 66", s="#5B1E12", w=4.5), L("M44 34 L60 70", s="#5B1E12", w=4.5), L("M60 36 L72 62", s="#5B1E12", w=4.5),
    outlined(circle(66, 50, 6.5), CREAM, 2.5),
]
chop = "M12 64 C8 46 28 38 44 46 C60 54 58 80 38 84 C22 86 14 76 12 64Z"
items["lamb_chops"] = (
    thick((33, 52), (28, 16), CREAM, 7) + thick((68, 50), (74, 14), CREAM, 7) + [
        outlined(circle(27, 13, 5), CREAM, 2.5), outlined(circle(75, 11, 5), CREAM, 2.5),
        outlined(chop, MEAT), outlined(shift(chop, 36, -2), MEAT),
        L("M18 62 C18 54 28 48 40 52", s=FAT, w=3.5), L(shift("M18 62 C18 54 28 48 40 52", 36, -2), s=FAT, w=3.5),
    ])

# سيخ قطري
SK0, SK1 = (8, 90), (92, 12)


def along(t):
    return (SK0[0] + (SK1[0]-SK0[0])*t, SK0[1] + (SK1[1]-SK0[1])*t)


def skewer_layers():
    return [L(f"M{SK0[0]} {SK0[1]} L{SK1[0]} {SK1[1]}", s=INK, w=6.5),
            L(f"M{SK0[0]} {SK0[1]} L{SK1[0]} {SK1[1]}", s=METAL, w=3),
            outlined(circle(SK0[0]+1, SK0[1]-1, 4.5), "none_", 0) if False else L(circle(SK0[0], SK0[1], 4.2), s=METAL, w=2.6)]


def cube(t, size, color, ang):
    cx, cy = along(t)
    h = size / 2
    pts = [(-h, -h), (h, -h), (h, h), (-h, h)]
    ca, sa = math.cos(ang), math.sin(ang)
    P = [(cx + x*ca - y*sa, cy + x*sa + y*ca) for x, y in pts]
    return outlined("M" + " L".join(f"{x:.1f} {y:.1f}" for x, y in P) + "Z", color, 3.5)


ANG = math.atan2(SK1[1]-SK0[1], SK1[0]-SK0[0])
items["kebab"] = skewer_layers() + [
    cube(0.24, 19, MEAT, ANG), cube(0.42, 17, THYME, ANG), cube(0.59, 19, MEAT_D, ANG),
    cube(0.75, 16, TOMATO, ANG), cube(0.90, 14, MEAT, ANG)]
ks = skewer_layers()
for a, b in [(0.14, 0.36), (0.40, 0.62), (0.66, 0.88)]:
    ks += thick(along(a), along(b), "#A8572F", 15)
    for tt in (0.25, 0.5, 0.75):
        t = a + (b - a) * tt
        cx, cy = along(t)
        nx, ny = -math.sin(ANG), math.cos(ANG)
        ks.append(L(f"M{cx-nx*5:.1f} {cy-ny*5:.1f} L{cx+nx*5:.1f} {cy+ny*5:.1f}", s="#6F3519", w=2.4))
items["kofta"] = ks
items["tarb"] = [
    L("M10 80 L90 24", s=INK, w=6.5), L("M10 80 L90 24", s=METAL, w=3),
    outlined("M18 52 C16 36 34 26 52 28 C72 30 86 42 82 56 C78 70 58 76 40 72 C26 70 19 62 18 52Z", FAT),
    L("M24 46 C32 38 38 52 46 44 C54 36 60 50 70 42", s="#C99B6B", w=3),
    L("M24 58 C32 50 40 64 48 56 C56 48 62 62 74 54", s="#C99B6B", w=3),
    L("M30 36 C38 32 46 36 52 34", s="#FFF4DC", w=2.5),
]
items["liver"] = [
    outlined("M12 56 C10 36 32 24 56 26 C80 28 92 46 86 62 C80 76 56 80 36 76 C22 72 13 66 12 56Z", "#7B2D26"),
    L("M52 28 C48 42 55 52 52 74", s="#4F1913", w=3),
    L("M24 46 C30 40 38 37 46 37", s="#A04A3A", w=3.5),
    L("M62 40 C70 42 76 48 78 56", s="#A04A3A", w=3),
]
items["lamb_shoulder"] = (
    thick((78, 38), (92, 20), CREAM, 8) + [
        outlined(circle(94, 17, 5.6), CREAM, 2.5),
        outlined("M10 58 C8 36 30 22 54 24 C78 26 90 42 86 60 C82 76 60 84 38 80 C22 76 11 70 10 58Z", "#9A3A22"),
        L("M22 46 C32 36 46 34 58 38", s="#C0603F", w=3.5),
        L("M26 64 C40 70 58 68 72 58", s="#6F2A17", w=4),
        L("M40 48 C46 50 52 50 56 46", s="#6F2A17", w=3),
    ])

# ---- سمك وغيره -----------------------------------------------------------
items["whole_fish"] = [
    outlined("M44 32 L54 18 L66 36Z", FISH_D, 2.5),
    outlined("M8 50 C22 28 54 26 74 42 L92 28 C89 42 89 58 92 72 L74 58 C54 74 22 72 8 50Z", FISH),
    L("M16 55 C32 65 56 67 72 56", s=FISH_L, w=4),
    L("M36 38 C31 46 31 54 36 62", s=FISH_D, w=3),
    L("M46 44 q5 4 0 9", s=FISH_D, w=2.2), L("M56 44 q5 4 0 9", s=FISH_D, w=2.2), L("M66 47 q4 3 0 8", s=FISH_D, w=2.2),
    outlined(circle(23, 47, 4.2), CREAM, 2.2), L(circle(23.6, 47.2, 1.8), f=INK),
]
items["fish_fillet"] = [
    outlined("M8 58 C12 38 46 26 80 38 C94 44 94 60 86 66 C60 78 22 78 8 58Z", "#F0D9C0"),
    L("M12 62 C34 76 64 76 86 65", s=FISH_D, w=5),
    L("M30 48 C36 54 38 58 38 64", s="#D9B796", w=3), L("M46 44 C52 50 54 56 54 66", s="#D9B796", w=3), L("M62 44 C68 50 70 56 70 64", s="#D9B796", w=3),
]
sh = [(70, 28), (90, 40), (84, 72), (58, 74)]
sh2 = [(58, 74), (40, 76), (30, 66), (26, 56)]
shr = thickpath("M70 28 C90 40 84 72 58 74 C40 76 30 66 26 56", SHRIMP, 15)
for t in (0.25, 0.5, 0.75):
    x, y = bez(*sh, t)
    dx, dy = bez(*sh, min(t + 0.01, 1))
    tx, ty = dx - x, dy - y
    n = math.hypot(tx, ty)
    nx, ny = -ty / n, tx / n
    shr.append(L(f"M{x-nx*6:.1f} {y-ny*6:.1f} L{x+nx*6:.1f} {y+ny*6:.1f}", s=SHRIMP_D, w=2.4))
shr += [outlined("M28 58 L10 50 L12 66Z", SHRIMP_D, 2.5),
        L("M72 22 C78 10 90 10 95 15", s=SHRIMP_D, w=2.4), L(circle(74, 27, 2.2), f=INK)]
items["shrimp"] = shr

# كوز دره: شبكة حبّات على كبسولة مائلة
cob = thick((32, 72), (66, 30), CORN, 26)
ca, sa = math.cos(math.atan2(-42, 34)), math.sin(math.atan2(-42, 34))
dots = []
for i in range(7):
    for j in range(4):
        u = -22 + i * 7.2
        v = -8 + j * 5.4
        cx = 49 + u * ca * -1 * -1 - v * sa
        cy = 51 + u * sa + v * ca
        dots.append(L(circle(round(cx, 1), round(cy, 1), 1.8), f=CORN_D))
items["corn"] = ([outlined("M18 92 C14 70 26 56 42 54 C42 70 34 84 18 92Z", THYME, 3),
                  outlined("M18 92 C36 86 52 74 56 60 C46 62 36 70 30 76Z", THYME_D, 3)] + cob + dots[:0] + [
    L(circle(round(49 + (-18 + i * 7.5) * ca * -1 * -1 - ((j - 1.5) * 5.6) * sa, 1),
             round(51 + (-18 + i * 7.5) * sa + ((j - 1.5) * 5.6) * ca, 1), 1.9), f=CORN_D) for i in range(6) for j in range(4)])
items["eggplant"] = [
    outlined("M70 24 C52 24 36 40 30 62 C26 78 34 90 46 88 C62 86 82 64 84 40 C85 32 80 25 70 24Z", AUB),
    L("M62 36 C52 40 44 52 40 66", s=AUB_L, w=3.5),
    outlined("M62 24 C70 18 84 24 90 36 C80 32 72 33 66 36 C62 32 59 28 62 24Z", THYME, 3),
    L("M72 22 L78 8", s=INK, w=7), L("M72 22 L78 8", s=THYME_D, w=3.5),
]
items["potato"] = [
    outlined("M38 30 L44 14 L58 14 L63 30Z", FOIL, 3),
    outlined("M12 62 C10 42 28 28 50 28 C72 28 90 42 88 62 C86 78 66 86 50 86 C32 86 14 78 12 62Z", FOIL),
    L("M30 40 L36 56 L30 72", s=FOIL_D, w=2.6), L("M50 34 L56 50 L50 66 L56 80", s=FOIL_D, w=2.6), L("M70 40 L64 56 L72 72", s=FOIL_D, w=2.6),
    L("M22 52 C24 46 30 42 36 40", s="#E8E2D6", w=3),
]
items["pepper"] = [
    outlined(circle(33, 62, 22), TOMATO),
    outlined("M33 40 L27 31 L33 35 L37 26 L40 36 L48 31 L42 41Z", THYME, 2.5),
    L("M20 56 C22 50 26 46 31 45", s="#E8806F", w=3),
    outlined("M58 42 C70 34 90 42 88 64 C86 82 76 90 70 82 C64 76 70 64 62 56 C56 50 54 46 58 42Z", THYME),
    L("M60 42 L56 28", s=INK, w=7), L("M60 42 L56 28", s=THYME_D, w=3.4),
    L("M78 50 C82 58 82 66 80 74", s="#A3B45A", w=3),
]

# ---- أيقونات 24x24 (Stroke واحد سميك، أطراف مدوّرة) -----------------------
def c24(cx, cy, r):
    return circle(cx, cy, r)


icons = {
    "flame": ["M12 2.8 C13 7 18.4 9.2 18.4 14.4 C18.4 18.2 15.6 21 12 21 C8.4 21 5.6 18.2 5.6 14.6 C5.6 11.4 7.6 10 8.8 7.6 C9.8 9 10.4 9.8 11 10.4 C11.6 8 11.4 5 12 2.8Z"],
    "clock": [c24(12, 12.5, 8.6), "M12 7.6 V12.6 L15.4 14.6"],
    "flip": ["M5 9 C6.4 5.6 9.4 4 12.4 4 C16.4 4 19.4 6.6 19.8 10.2", "M16.4 10.4 L19.8 10.2 L20.6 6.6",
             "M19 15 C17.6 18.4 14.6 20 11.6 20 C7.6 20 4.6 17.4 4.2 13.8", "M7.6 13.6 L4.2 13.8 L3.4 17.4"],
    "thermo": ["M10 14.2 V5.6 C10 4.4 10.9 3.4 12 3.4 C13.1 3.4 14 4.4 14 5.6 V14.2 C15.5 15 16.4 16.4 16.4 18 C16.4 20.4 14.4 21.8 12 21.8 C9.6 21.8 7.6 20.4 7.6 18 C7.6 16.4 8.5 15 10 14.2Z", "M12 9 V17"],
    "history": ["M4.4 5.2 H17.6 C18.7 5.2 19.6 6 19.6 7.2 V19.4 H6.4 C5.3 19.4 4.4 18.6 4.4 17.4Z", "M8.4 10 H15.6", "M8.4 14 H13", "M4.4 5.2 C4.4 3.8 5.4 3 6.8 3 H19.6"],
    "calc": ["M5.4 3.6 H18.6 V20.4 H5.4Z", "M8.4 7.4 H15.6", "M8.4 11.6 H9.4", "M12 11.6 H12.1", "M14.6 11.6 H15.6", "M8.4 15.6 H9.4", "M12 15.6 H12.1", "M14.6 15.6 H15.6"],
    "book": ["M12 6.4 C9.6 4.6 6.4 4.2 3.6 5 V18.6 C6.4 17.8 9.6 18.2 12 20 C14.4 18.2 17.6 17.8 20.4 18.6 V5 C17.6 4.2 14.4 4.6 12 6.4Z", "M12 6.4 V20"],
    "gear": [c24(12, 12, 3.2), "M12 2.8 V5.6", "M12 18.4 V21.2", "M2.8 12 H5.6", "M18.4 12 H21.2", "M5.5 5.5 L7.5 7.5", "M16.5 16.5 L18.5 18.5", "M18.5 5.5 L16.5 7.5", "M7.5 16.5 L5.5 18.5"],
    "plus": ["M12 5 V19", "M5 12 H19"],
    "pause": ["M8.4 5.6 V18.4", "M15.6 5.6 V18.4"],
    "play": ["M7.6 5.2 L18.6 12 L7.6 18.8Z"],
    "check": ["M4.8 12.8 L9.8 17.6 L19.4 6.6"],
    "warn": ["M12 3.6 L21.4 19.8 H2.6Z", "M12 9.8 V14.4", "M12 17.2 H12.1"],
    "wind": ["M3 9 H14 C16.2 9 17.4 7.6 17.4 6.2 C17.4 4.8 16.2 3.8 15 3.8", "M3 14 H18.4 C20.2 14 21.2 15.2 21.2 16.4 C21.2 17.8 20 19 18.6 19", "M3 18.4 H9"],
    "snow": ["M12 2.8 V21.2", "M4 7.4 L20 16.6", "M4 16.6 L20 7.4", "M9.4 4.6 L12 6.8 L14.6 4.6", "M9.4 19.4 L12 17.2 L14.6 19.4"],
    "arrow_next": ["M20 12 H4.6", "M10.4 5.8 L4.2 12 L10.4 18.2"],
    "star": ["M12 3.4 L14.5 9 L20.6 9.6 L16 13.6 L17.4 19.6 L12 16.5 L6.6 19.6 L8 13.6 L3.4 9.6 L9.5 9Z"],
    "bell": ["M6 17.4 C7.4 15.6 7.6 13.4 7.6 10.6 C7.6 7.8 9.4 5.6 12 5.6 C14.6 5.6 16.4 7.8 16.4 10.6 C16.4 13.4 16.6 15.6 18 17.4Z", "M10.2 20.4 C10.8 21.2 13.2 21.2 13.8 20.4", "M12 3 V5.6"],
    "grill": [c24(12, 11, 8.2), "M5.4 8.6 H18.6", "M4.2 12.6 H19.8", "M5.8 16.4 H18.2", "M8 19 L6.4 22", "M16 19 L17.6 22"],
    "bolt": ["M13.4 2.8 L5.6 13.2 H11.4 L10.4 21.2 L18.4 10.4 H12.6Z"],
    "close": ["M6 6 L18 18", "M18 6 L6 18"],
    "plus_min": ["M5 12 H19"],
    "coals": ["M4.6 18 L7.6 12.6 L12.4 14.4 L11.6 19.4Z", "M13 18.4 L15.4 11.8 L20 13.2 L19.2 19Z", "M8.6 11 L11 5.8 L15 8.4 L12.6 12.6Z"],
}

DART_HEADER = """// GENERATED FILE - لا تعدّله يدويًا.
// المصدر: tools/art/art_src.py  (شغّل: python3 tools/art/art_src.py)
// ignore_for_file: lines_longer_than_80_chars

import 'art_types.dart';

"""


def dart_color(h):
    return "null" if h is None else "0xFF" + h.lstrip("#").upper()


def dart_layers(layers, indent="    "):
    out = []
    for l in layers:
        out.append(f"{indent}ArtLayer('{l['d']}', {dart_color(l['f'])}, {dart_color(l['s'])}, {l['w']}),")
    return "\n".join(out)


def build():
    data = {"items": {k: v for k, v in items.items()}, "icons": icons,
            "colors": {"ink": INK}}
    root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    with open(os.path.join(root, "tools/art/art.json"), "w") as f:
        json.dump(data, f, ensure_ascii=False)
    s = DART_HEADER
    s += "const Map<String, List<ArtLayer>> kFoodArt = {\n"
    for k, v in items.items():
        s += f"  '{k}': [\n{dart_layers(v)}\n  ],\n"
    s += "};\n\nconst Map<String, List<String>> kIconPaths = {\n"
    for k, v in icons.items():
        s += f"  '{k}': [\n" + "\n".join(f"    '{p}'," for p in v) + "\n  ],\n"
    s += "};\n"
    with open(os.path.join(root, "lib/ui/design_system/art/art_data.g.dart"), "w") as f:
        f.write(s)
    print("items", len(items), "icons", len(icons))


if __name__ == "__main__":
    build()
