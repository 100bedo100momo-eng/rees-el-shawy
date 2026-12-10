"""يبني docs/mockups/index.html — ملف واحد مستقل (خطوط base64 + SVG مضمّن)، شغّال من غير نت."""
import base64, re, pathlib
root = pathlib.Path(__file__).resolve().parents[2]
fonts = root / "assets/fonts"
def b64(n): return base64.b64encode((fonts / n).read_bytes()).decode()
faces = [
    ("Lalezar", 400, "Lalezar-Regular.ttf"),
    ("IBM Plex Sans Arabic", 400, "IBMPlexSansArabic-Regular.ttf"),
    ("IBM Plex Sans Arabic", 500, "IBMPlexSansArabic-Medium.ttf"),
    ("IBM Plex Sans Arabic", 700, "IBMPlexSansArabic-Bold.ttf"),
    ("IBM Plex Sans Arabic Medium", 400, "IBMPlexSansArabic-Medium.ttf"),
    ("IBM Plex Mono", 700, "IBMPlexMono-Bold.ttf"),
]
css_fonts = "\n".join(
    f"@font-face{{font-family:'{f}';font-weight:{w};src:url(data:font/ttf;base64,{b64(n)}) format('truetype')}}"
    for f, w, n in faces)

def inline(name):
    s = (root / f"docs/mockups/{name}.svg").read_text()
    ids = set(re.findall(r'id="([^"]+)"', s))
    for i in ids:
        s = s.replace(f'id="{i}"', f'id="{name}_{i}"').replace(f"url(#{i})", f"url(#{name}_{i})").replace(f'href="#{i}"', f'href="#{name}_{i}"')
    s = re.sub(r'<svg ', '<svg role="img" ', s, count=1)
    return s

screens = {n: inline(n) for n in ["home", "live", "home_full", "live_full"]}
html = f"""<!doctype html>
<html lang="ar" dir="rtl"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>ريّس الشوي — موكاب للموافقة</title>
<style>
{css_fonts}
:root{{--bg:#0d0a08;--ink:#F3E9D8;--ember:#E8561C;--ash:#8C8277}}
*{{box-sizing:border-box}}
body{{margin:0;background:radial-gradient(1200px 600px at 70% -10%,#2a1a10,#0d0a08 60%);color:var(--ink);
  font-family:'IBM Plex Sans Arabic',sans-serif;min-height:100vh}}
header{{padding:28px 24px 8px;text-align:center}}
h1{{font-family:Lalezar;font-weight:400;font-size:40px;margin:0}}
p.sub{{color:var(--ash);margin:4px 0 0}}
nav{{display:flex;gap:10px;justify-content:center;margin:20px 0;flex-wrap:wrap}}
button{{font:inherit;font-family:Lalezar;font-size:20px;color:var(--ink);background:#262019;border:2px solid #3a3128;
  border-radius:14px 14px 14px 4px;padding:10px 22px;cursor:pointer;box-shadow:0 4px 0 #0d0a08}}
button[aria-pressed=true]{{background:var(--ember);border-color:var(--ember);color:#fff}}
button:active{{transform:translateY(3px);box-shadow:0 1px 0 #0d0a08}}
.stage{{display:flex;justify-content:center;padding:0 12px 48px}}
.phone{{display:none;max-width:434px;width:100%}}
.phone.on{{display:block;animation:in .26s ease-out}}
.phone svg{{width:100%;height:auto;display:block;filter:drop-shadow(0 30px 40px rgba(0,0,0,.6))}}
@keyframes in{{from{{opacity:0;transform:translateY(8px)}}to{{opacity:1;transform:none}}}}
footer{{text-align:center;color:var(--ash);font-size:14px;padding:0 24px 40px}}
</style></head><body>
<header><h1>ريّس الشوي</h1><p class="sub">موكاب للموافقة — الشاشة الرئيسية وشاشة الشوي الشغّال</p></header>
<nav>
 <button data-s="home" aria-pressed="true">الرئيسية</button>
 <button data-s="live" aria-pressed="false">الشوي شغّال</button>
 <button id="full" aria-pressed="false">الشاشة كاملة (سكرول)</button>
</nav>
<div class="stage">
 <div class="phone on" id="home">{screens['home']}</div>
 <div class="phone" id="live">{screens['live']}</div>
 <div class="phone" id="home_full">{screens['home_full']}</div>
 <div class="phone" id="live_full">{screens['live_full']}</div>
</div>
<footer>الرسم ده مبني من نفس بيانات الفيكتور اللي بيرسمها Flutter (tools/art/art_src.py)، والمقاسات من نفس كود الشاشات.</footer>
<script>
let cur='home',full=false;
const show=()=>{{document.querySelectorAll('.phone').forEach(e=>e.classList.remove('on'));
 document.getElementById(cur+(full?'_full':'')).classList.add('on');
 document.querySelectorAll('nav button[data-s]').forEach(b=>b.setAttribute('aria-pressed',b.dataset.s===cur))}};
document.querySelectorAll('nav button[data-s]').forEach(b=>b.onclick=()=>{{cur=b.dataset.s;show()}});
document.getElementById('full').onclick=e=>{{full=!full;e.target.setAttribute('aria-pressed',full);show()}};
</script></body></html>"""
(root / "docs/mockups/index.html").write_text(html)
print("html", len(html)//1024, "KB")
