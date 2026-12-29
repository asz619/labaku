"""Bingkai screenshot ASLI dari HP menjadi 1080x1920 untuk Play Store.

Jalankan: python tools/bingkai_screenshot.py beranda.jpg catat.jpg riwayat.jpg laporan.jpg info.jpg
Hasil: playstore/screenshot/01..05.png. Isi layar tidak diubah; hanya bilah status & navigasi HP
dipotong, dan daftar usaha pengguna lain di tab Info tidak diikutkan.
Koordinat potong untuk gambar selebar 923 px (diskalakan otomatis).
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "playstore", "screenshot")
W, H = 1080, 1920
F = "C:/Windows/Fonts/"
ISI = [("Catat uang usaha", "Tanpa akun, jalan offline, tanpa iklan", 95, 1885),
       ("Catat dengan cepat", "Pilih kategori, isi jumlah, simpan", 95, 1885),
       ("Riwayat rapi per hari", "Uang masuk dan keluar langsung terlihat", 95, 1885),
       ("Tahu untung atau rugi", "Laba rugi bulanan, bahasa sehari-hari", 95, 1885),
       ("Info Usaha", "Lihat ragam usaha pengguna LabaKu", 95, 1380)]


def bingkai(path, judul, sub, atas, bawah):
    s = Image.open(path).convert("RGB")
    k = s.width / 923
    s = s.crop((0, round(atas * k), s.width, round(bawah * k)))
    g = Image.new("RGB", (1, 2))
    g.putpixel((0, 0), (29, 78, 216))
    g.putpixel((0, 1), (30, 58, 138))
    im = g.resize((W, H), Image.BILINEAR)
    d = ImageDraw.Draw(im)
    d.text((W / 2, 115), judul, font=ImageFont.truetype(F + "segoeuib.ttf", 72), fill="white", anchor="mm")
    d.text((W / 2, 200), sub, font=ImageFont.truetype(F + "segoeui.ttf", 40), fill=(219, 234, 254), anchor="mm")
    y0, maks_h = 280, H - 280 - 50
    f = min(940 / s.width, maks_h / s.height)
    s = s.resize((round(s.width * f), round(s.height * f)), Image.LANCZOS)
    x, y, b = (W - s.width) // 2, y0 + (maks_h - s.height) // 2, 12
    d.rounded_rectangle([x - b, y - b, x + s.width + b, y + s.height + b], radius=52, fill=(15, 23, 42))
    m = Image.new("L", s.size, 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, s.width - 1, s.height - 1], radius=40, fill=255)
    im.paste(s, (x, y), m)
    return im


if len(sys.argv) != 6:
    sys.exit(__doc__)
os.makedirs(OUT, exist_ok=True)
for i, (p, isi) in enumerate(zip(sys.argv[1:], ISI), 1):
    bingkai(p, *isi).save(os.path.join(OUT, f"0{i}.png"))
