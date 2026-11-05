"""Membuat ikon LabaKu (Play Store + launcher Android) dan gambar fitur.

Jalankan: python tools/buat_ikon.py   (butuh Pillow)
Hasil:
  playstore/ikon-512.png, playstore/gambar-fitur-1024x500.png
  tools/ikon/ic_launcher_foreground.png, ic_launcher_background.png (adaptif 432px)
  tools/ikon/ic_launcher.png (192px, Android lama)
"""
import os

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT_IKON = os.path.join(ROOT, "tools", "ikon")
OUT_TOKO = os.path.join(ROOT, "playstore")
os.makedirs(OUT_IKON, exist_ok=True)

ATAS = (59, 130, 246)    # biru terang
BAWAH = (30, 58, 138)    # biru tua
PUTIH = (255, 255, 255)
TOSKA = (29, 78, 216)
ORANYE = (249, 115, 22)
KUNING = (251, 191, 36)
FONT = "C:/Windows/Fonts/"


def latar(n):
    """Gradasi diagonal biru terang → biru tua."""
    im = Image.new("RGB", (n, n))
    px = im.load()
    for y in range(n):
        for x in range(n):
            t = (x + y) / (2 * n - 2)
            px[x, y] = tuple(int(ATAS[i] + (BAWAH[i] - ATAS[i]) * t) for i in range(3))
    return im


def gambar_depan(n):
    """Tiga batang naik (putih) + koin oranye bertuliskan Rp. Latar transparan."""
    im = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    u = n / 100
    lapis = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(lapis)
    dasar = 76 * u
    for x, tinggi in [(24, 18), (40, 30), (56, 44)]:
        d.rounded_rectangle([x * u, (dasar - tinggi * u), (x + 12) * u, dasar], radius=3 * u, fill=PUTIH)
    # garis tren
    d.line([(26 * u, 50 * u), (42 * u, 40 * u), (52 * u, 44 * u), (72 * u, 24 * u)], fill=KUNING, width=int(4 * u),
           joint="curve")
    d.polygon([(76 * u, 20 * u), (64 * u, 22 * u), (74 * u, 32 * u)], fill=KUNING)
    bay = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    bay.paste((0, 0, 0, 70), (0, 0), lapis.split()[3])
    bay = bay.filter(ImageFilter.GaussianBlur(2.5 * u))
    im.alpha_composite(bay, (int(1.5 * u), int(2.5 * u)))
    im.alpha_composite(lapis)
    # koin Rp
    d = ImageDraw.Draw(im)
    cx, cy, r = 74 * u, 70 * u, 13 * u
    d.ellipse([cx - r - 2.5 * u, cy - r - 2.5 * u, cx + r + 2.5 * u, cy + r + 2.5 * u], fill=PUTIH)
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=ORANYE)
    f = ImageFont.truetype(FONT + "segoeuib.ttf", int(11 * u))
    d.text((cx, cy), "Rp", font=f, fill=PUTIH, anchor="mm")
    return im


def ikon_penuh(n, sudut=0):
    S = 3
    big = latar(n * S).convert("RGBA")
    big.alpha_composite(gambar_depan(n * S))
    out = big.resize((n, n), Image.LANCZOS)
    if sudut:
        m = Image.new("L", (n, n), 0)
        ImageDraw.Draw(m).rounded_rectangle([0, 0, n - 1, n - 1], radius=sudut, fill=255)
        out.putalpha(m)
    return out


# Play Store: kotak penuh (Google yang membulatkan sudut)
ikon_penuh(512).convert("RGB").save(os.path.join(OUT_TOKO, "ikon-512.png"))

# Launcher adaptif: gambar depan diperkecil ke zona aman (66/108)
N = 432
S = 3
fg = gambar_depan(int(N * S * 66 / 108))
kanvas = Image.new("RGBA", (N * S, N * S), (0, 0, 0, 0))
o = (N * S - fg.size[0]) // 2
kanvas.alpha_composite(fg, (o, o))
kanvas.resize((N, N), Image.LANCZOS).save(os.path.join(OUT_IKON, "ic_launcher_foreground.png"))
latar(N).save(os.path.join(OUT_IKON, "ic_launcher_background.png"))
ikon_penuh(192, sudut=40).save(os.path.join(OUT_IKON, "ic_launcher.png"))

# Gambar fitur 1024x500
S = 2
W, H = 1024 * S, 500 * S
g = Image.new("RGB", (W, H))
px = g.load()
for y in range(H):
    for x in range(W):
        t = x / (W - 1) * .7 + y / (H - 1) * .3
        px[x, y] = tuple(int(ATAS[i] + (BAWAH[i] - ATAS[i]) * t) for i in range(3))
g = g.convert("RGBA")
ik = ikon_penuh(280 * S, sudut=62 * S)
bay = Image.new("RGBA", g.size, (0, 0, 0, 0))
ImageDraw.Draw(bay).rounded_rectangle([78 * S, 118 * S, 358 * S, 398 * S], radius=62 * S, fill=(0, 0, 0, 90))
g.alpha_composite(bay.filter(ImageFilter.GaussianBlur(14 * S)))
g.alpha_composite(ik, (70 * S, 108 * S))
d = ImageDraw.Draw(g)
fb = ImageFont.truetype(FONT + "segoeuib.ttf", 92 * S)
fm = ImageFont.truetype(FONT + "segoeui.ttf", 38 * S)
fs = ImageFont.truetype(FONT + "segoeuib.ttf", 25 * S)
d.text((400 * S, 88 * S), "LabaKu", font=fb, fill=PUTIH)
d.text((404 * S, 214 * S), "Catat uang usaha,", font=fm, fill=PUTIH)
d.text((404 * S, 262 * S), "langsung tahu untung", font=fm, fill=KUNING)
x = 404 * S
for t in ["Offline", "Tanpa login", "Tanpa iklan"]:
    tw = d.textlength(t, font=fs)
    d.rounded_rectangle([x, 348 * S, x + tw + 34 * S, 398 * S], radius=25 * S, fill=PUTIH)
    d.text((x + 17 * S, 355 * S), t, font=fs, fill=TOSKA)
    x += tw + 48 * S
g.convert("RGB").resize((1024, 500), Image.LANCZOS).save(os.path.join(OUT_TOKO, "gambar-fitur-1024x500.png"))
print("Ikon & gambar fitur dibuat.")
