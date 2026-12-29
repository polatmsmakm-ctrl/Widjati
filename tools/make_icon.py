"""أيقونة التطبيق: شبكة ودجتس بأحجام مختلفة على خلفية ليلية"""
from PIL import Image, ImageDraw, ImageFilter
import math, os
N = 1024; K = 2; W = N * K
def lerp(a, b, t): return tuple(int(x + (y - x) * t) for x, y in zip(a, b))
def grad(w, h, a, b):
    g = Image.new('RGB', (64, 64)); p = g.load()
    for y in range(64):
        for x in range(64): p[x, y] = lerp(a, b, (x + y) / 126)
    return g.resize((w, h), Image.BICUBIC)
img = grad(W, W, (58, 42, 120), (10, 24, 58)).convert('RGBA')
def tile(x, y, w, h, a, b):
    x, y, w, h = [int(v * K) for v in (x, y, w, h)]
    sh = Image.new('RGBA', img.size, (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle((x, y + 16 * K, x + w, y + h + 16 * K), 74 * K, fill=(0, 0, 0, 110))
    img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(20 * K)))
    m = Image.new('L', (w, h), 0); ImageDraw.Draw(m).rounded_rectangle((0, 0, w - 1, h - 1), 74 * K, fill=255)
    img.paste(grad(w, h, a, b), (x, y), m)
tile(170, 170, 322, 322, (255, 214, 130), (240, 150, 70))
tile(532, 170, 322, 322, (120, 226, 200), (22, 134, 120))
tile(170, 532, 684, 322, (250, 250, 255), (214, 222, 250))
d = ImageDraw.Draw(img)
def L(pts, w, c):
    pts = [(x * K, y * K) for x, y in pts]; d.line(pts, fill=c, width=int(w * K), joint='curve')
    for x, y in pts: d.ellipse((x - w * K / 2, y - w * K / 2, x + w * K / 2, y + w * K / 2), fill=c)
ink = (62, 34, 20)
d.ellipse([v * K for v in (236, 236, 426, 426)], outline=ink, width=22 * K)
L([(331, 276), (331, 331), (372, 356)], 22, ink)
cx, cy, r = 693, 331, 92   # هلال
moon = Image.new('L', img.size, 0); md = ImageDraw.Draw(moon)
md.ellipse([(cx - r) * K, (cy - r) * K, (cx + r) * K, (cy + r) * K], fill=255)
md.ellipse([(cx - r + 52) * K, (cy - r - 26) * K, (cx + r + 52) * K, (cy + r - 26) * K], fill=0)
img.paste((255, 255, 255), (0, 0), moon)
for i, (h, c) in enumerate(zip([90, 150, 120, 200, 165], [(143, 170, 240)] * 3 + [(94, 92, 230), (143, 170, 240)])):
    x = 262 + i * 110
    d.rounded_rectangle([x * K, (800 - h) * K, (x + 60) * K, 800 * K], 26 * K, fill=c)
out = 'App/Assets.xcassets/AppIcon.appiconset'; os.makedirs(out, exist_ok=True)
img.convert('RGB').resize((N, N), Image.LANCZOS).save(out + '/icon.png')
open(out + '/Contents.json', 'w').write('{"images":[{"filename":"icon.png","idiom":"universal","platform":"ios","size":"1024x1024"}],"info":{"author":"xcode","version":1}}')
open('App/Assets.xcassets/Contents.json', 'w').write('{"info":{"author":"xcode","version":1}}')
