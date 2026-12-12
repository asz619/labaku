"""Screenshot CONTOH untuk Store listing (sementara, sebelum screenshot asli dari HP).

Jalankan: python tools/buat_screenshot_contoh.py   (butuh Pillow, font Segoe UI Windows)
Hasil: playstore/screenshot-contoh/01..05.png (1080x1920)
Gambar ini tiruan sederhana tampilan LabaKu dengan data contoh; ganti dengan screenshot asli.
"""
import os

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "playstore", "screenshot-contoh")
os.makedirs(OUT, exist_ok=True)

W, H = 1080, 1920
BIRU = (29, 78, 216)
BIRU_TUA = (30, 58, 138)
BIRU_MUDA = (219, 234, 254)
HIJAU = (22, 163, 74)
MERAH = (220, 38, 38)
ORANYE = (249, 115, 22)
PUTIH = (255, 255, 255)
LATAR = (246, 248, 252)
TEKS = (17, 24, 39)
ABU = (107, 114, 128)
GARIS = (229, 231, 235)
F = "C:/Windows/Fonts/"


def font(n, tebal=False):
    return ImageFont.truetype(F + ("segoeuib.ttf" if tebal else "segoeui.ttf"), n)


def kanvas(judul, sub):
    """Latar gradasi + judul promosi di atas + 'layar HP' putih di bawah. Kembalikan (im, d, x0, y0, lebar)."""
    im = Image.new("RGB", (W, H))
    px = im.load()
    for y in range(H):
        t = y / H
        c = tuple(int(BIRU[i] + (BIRU_TUA[i] - BIRU[i]) * t) for i in range(3))
        for x in range(W):
            px[x, y] = c
    d = ImageDraw.Draw(im)
    d.text((W / 2, 150), judul, font=font(76, True), fill=PUTIH, anchor="mm")
    d.text((W / 2, 245), sub, font=font(40), fill=(219, 234, 254), anchor="mm")
    # bingkai HP
    x0, y0, x1 = 90, 360, W - 90
    d.rounded_rectangle([x0 - 14, y0 - 14, x1 + 14, H + 60], radius=70, fill=(15, 23, 42))
    d.rounded_rectangle([x0, y0, x1, H + 60], radius=58, fill=LATAR)
    return im, d, x0, y0, x1 - x0


def appbar(d, x0, y0, w, judul):
    d.rounded_rectangle([x0, y0, x0 + w, y0 + 150], radius=58, fill=BIRU)
    d.rectangle([x0, y0 + 90, x0 + w, y0 + 150], fill=BIRU)
    d.text((x0 + 50, y0 + 95), judul, font=font(44, True), fill=PUTIH, anchor="lm")
    return y0 + 150


def kartu(d, x, y, w, h, isi=PUTIH):
    d.rounded_rectangle([x, y, x + w, y + h], radius=28, fill=isi, outline=GARIS, width=2)


def baris_trx(d, x, y, w, nama, kat, jumlah, masuk):
    warna = HIJAU if masuk else MERAH
    d.ellipse([x, y + 8, x + 70, y + 78], fill=(220, 252, 231) if masuk else (254, 226, 226))
    d.text((x + 35, y + 43), "↓" if masuk else "↑", font=font(40, True), fill=warna, anchor="mm")
    d.text((x + 95, y + 22), nama, font=font(34, True), fill=TEKS, anchor="lm")
    d.text((x + 95, y + 64), kat, font=font(28), fill=ABU, anchor="lm")
    d.text((x + w, y + 43), ("+" if masuk else "−") + jumlah, font=font(34, True), fill=warna, anchor="rm")


def layar_beranda():
    im, d, x0, y0, w = kanvas("Catat uang usaha", "Tanpa akun, jalan offline, tanpa iklan")
    y = appbar(d, x0, y0, w, "Warung Bu Sari")
    p = x0 + 40
    lw = w - 80
    # kartu saldo
    d.rounded_rectangle([p, y + 30, p + lw, y + 300], radius=32, fill=BIRU_TUA)
    d.text((p + 40, y + 80), "Total saldo usaha", font=font(30), fill=(191, 219, 254), anchor="lm")
    d.text((p + 40, y + 160), "Rp 8.450.000", font=font(70, True), fill=PUTIH, anchor="lm")
    d.text((p + 40, y + 245), "Tunai: Rp 2.150.000   •   BRI: Rp 6.300.000", font=font(28), fill=(191, 219, 254),
           anchor="lm")
    # tombol masuk / keluar
    by = y + 340
    bw = (lw - 30) // 2
    d.rounded_rectangle([p, by, p + bw, by + 120], radius=30, fill=HIJAU)
    d.text((p + bw / 2, by + 60), "+  Uang Masuk", font=font(38, True), fill=PUTIH, anchor="mm")
    d.rounded_rectangle([p + bw + 30, by, p + lw, by + 120], radius=30, fill=MERAH)
    d.text((p + bw + 30 + bw / 2, by + 60), "−  Uang Keluar", font=font(38, True), fill=PUTIH, anchor="mm")
    # laba bulan ini
    ky = by + 160
    kartu(d, p, ky, lw, 200)
    d.text((p + 40, ky + 55), "Laba Desember", font=font(32, True), fill=TEKS, anchor="lm")
    d.text((p + 40, ky + 130), "Rp 3.275.000", font=font(56, True), fill=HIJAU, anchor="lm")
    d.text((p + lw - 40, ky + 130), "▲ 18% dari Nov", font=font(30, True), fill=HIJAU, anchor="rm")
    # transaksi terbaru
    ty = ky + 240
    d.text((p, ty + 20), "Transaksi terbaru", font=font(34, True), fill=TEKS, anchor="lm")
    kartu(d, p, ty + 60, lw, 520)
    data = [("Penjualan harian", "Penjualan • Tunai", "1.250.000", True),
            ("Belanja beras & minyak", "Modal barang • Tunai", "640.000", False),
            ("Pesanan nasi kotak", "Penjualan • BRI", "900.000", True),
            ("Listrik bulan ini", "Biaya operasional • BRI", "215.000", False),
            ("Gaji karyawan", "Gaji • Tunai", "1.500.000", False)]
    for i, r in enumerate(data):
        baris_trx(d, p + 30, ty + 80 + i * 100, lw - 60, *r)
    return im


def layar_form():
    im, d, x0, y0, w = kanvas("Catat dalam hitungan detik", "Masuk, keluar, atau pindah dana")
    y = appbar(d, x0, y0, w, "Uang Masuk")
    p = x0 + 40
    lw = w - 80
    d.text((p, y + 60), "Jumlah", font=font(30), fill=ABU, anchor="lm")
    kartu(d, p, y + 90, lw, 150)
    d.text((p + 40, y + 165), "Rp 1.250.000", font=font(64, True), fill=HIJAU, anchor="lm")
    d.text((p, y + 300), "Kategori", font=font(30), fill=ABU, anchor="lm")
    chips = [("Penjualan", True), ("Jasa", False), ("Pesanan", False), ("Lain-lain", False),
             ("Tambahan modal", False), ("Pinjaman", False)]
    cx, cy = p, y + 340
    for t, aktif in chips:
        tw = d.textlength(t, font=font(32)) + 70
        if cx + tw > p + lw:
            cx, cy = p, cy + 100
        d.rounded_rectangle([cx, cy, cx + tw, cy + 80], radius=40, fill=BIRU_MUDA if aktif else PUTIH,
                            outline=BIRU if aktif else GARIS, width=3)
        d.text((cx + tw / 2, cy + 40), t, font=font(32, aktif),
               fill=BIRU if aktif else TEKS, anchor="mm")
        cx += tw + 20
    fy = cy + 140
    for lab, isi in [("Dompet", "Tunai"), ("Tanggal", "Sabtu, 12 Des 2026"), ("Catatan", "Penjualan harian")]:
        d.text((p, fy), lab, font=font(30), fill=ABU, anchor="lm")
        kartu(d, p, fy + 30, lw, 110)
        d.text((p + 40, fy + 85), isi, font=font(36), fill=TEKS, anchor="lm")
        fy += 190
    d.rounded_rectangle([p, fy + 30, p + lw, fy + 160], radius=34, fill=BIRU)
    d.text((p + lw / 2, fy + 95), "Simpan", font=font(42, True), fill=PUTIH, anchor="mm")
    return im


def layar_laporan():
    im, d, x0, y0, w = kanvas("Tahu laba sebenarnya", "Laba rugi bulanan, bahasa sehari-hari")
    y = appbar(d, x0, y0, w, "Laporan • Desember 2026")
    p = x0 + 40
    lw = w - 80
    kartu(d, p, y + 40, lw, 260, isi=(240, 253, 244))
    d.text((p + 40, y + 100), "Laba bersih", font=font(34, True), fill=TEKS, anchor="lm")
    d.text((p + 40, y + 190), "Rp 3.275.000", font=font(78, True), fill=HIJAU, anchor="lm")
    d.text((p + 40, y + 265), "Naik Rp 498.000 dari bulan lalu", font=font(30), fill=HIJAU, anchor="lm")
    ry = y + 340
    kartu(d, p, ry, lw, 760)
    rows = [("Pendapatan", "Rp 14.820.000", TEKS, True),
            ("  Penjualan", "Rp 12.300.000", ABU, False),
            ("  Pesanan", "Rp 2.520.000", ABU, False),
            ("Modal barang (HPP)", "− Rp 7.480.000", MERAH, True),
            ("Laba kotor", "Rp 7.340.000", TEKS, True),
            ("Biaya operasional", "− Rp 4.065.000", MERAH, True),
            ("  Gaji", "Rp 3.000.000", ABU, False),
            ("  Sewa & listrik", "Rp 1.065.000", ABU, False)]
    for i, (a, b, c, tebal) in enumerate(rows):
        yy = ry + 60 + i * 88
        d.text((p + 40, yy), a, font=font(34, tebal), fill=TEKS if tebal else ABU, anchor="lm")
        d.text((p + lw - 40, yy), b, font=font(34, tebal), fill=c, anchor="rm")
        if tebal and i:
            d.line([p + 30, yy - 44, p + lw - 30, yy - 44], fill=GARIS, width=2)
    by = ry + 800
    d.rounded_rectangle([p, by, p + lw, by + 120], radius=30, outline=BIRU, width=4, fill=PUTIH)
    d.text((p + lw / 2, by + 60), "Unduh laporan PDF (untuk KUR)", font=font(36, True), fill=BIRU, anchor="mm")
    return im


def layar_grafik():
    im, d, x0, y0, w = kanvas("Lihat tren laba", "Grafik 12 bulan & laporan tahunan (Pro)")
    y = appbar(d, x0, y0, w, "Tren laba 2026")
    p = x0 + 40
    lw = w - 80
    kartu(d, p, y + 40, lw, 820)
    nilai = [1.2, 1.5, 1.1, 1.9, 2.2, 2.0, 2.4, 2.1, 2.6, 2.5, 2.8, 3.3]
    bulan = "JFMAMJJASOND"
    gx, gy, gh = p + 60, y + 760, 600
    bw = (lw - 120) / 12
    d.text((p + 40, y + 100), "Laba per bulan (juta Rp)", font=font(32, True), fill=TEKS, anchor="lm")
    for i, v in enumerate(nilai):
        h = v / 3.5 * gh
        warna = ORANYE if i == 11 else BIRU
        d.rounded_rectangle([gx + i * bw + 8, gy - h, gx + (i + 1) * bw - 8, gy], radius=10, fill=warna)
        d.text((gx + i * bw + bw / 2, gy + 35), bulan[i], font=font(28), fill=ABU, anchor="mm")
    d.text((gx + 11 * bw + bw / 2, gy - nilai[11] / 3.5 * gh - 30), "3,3", font=font(28, True), fill=ORANYE,
           anchor="mm")
    sy = y + 900
    bw2 = (lw - 30) // 2
    for i, (a, b, c) in enumerate([("Laba setahun", "Rp 25,6 jt", HIJAU), ("Bulan terbaik", "Desember", BIRU)]):
        xx = p + i * (bw2 + 30)
        kartu(d, xx, sy, bw2, 200)
        d.text((xx + 35, sy + 60), a, font=font(30), fill=ABU, anchor="lm")
        d.text((xx + 35, sy + 135), b, font=font(48, True), fill=c, anchor="lm")
    ey = sy + 240
    kartu(d, p, ey, lw, 130)
    d.text((p + 40, ey + 65), "Ekspor ke Excel (CSV)", font=font(36, True), fill=TEKS, anchor="lm")
    d.text((p + lw - 40, ey + 65), "›", font=font(50, True), fill=ABU, anchor="rm")
    return im


def layar_info():
    im, d, x0, y0, w = kanvas("Info Usaha", "Kenali sesama pelaku usaha di wilayah Anda")
    y = appbar(d, x0, y0, w, "Info LabaKu")
    p = x0 + 40
    lw = w - 80
    bw2 = (lw - 30) // 2
    for i, (a, b) in enumerate([("Usaha terdaftar", "1.248"), ("Baru 30 hari", "+86")]):
        xx = p + i * (bw2 + 30)
        kartu(d, xx, y + 40, bw2, 180)
        d.text((xx + 35, y + 95), a, font=font(30), fill=ABU, anchor="lm")
        d.text((xx + 35, y + 165), b, font=font(56, True), fill=BIRU, anchor="lm")
    usaha = [("Warung Bu Sari", "Warung makan • Sleman, DIY", "Nasi rames & pesanan nasi kotak."),
             ("Bengkel Maju Jaya", "Bengkel • Bekasi, Jawa Barat", "Servis motor & ganti oli."),
             ("Jahit Rapi Ani", "Penjahit • Medan, Sumatera Utara", "Seragam sekolah & kebaya."),
             ("Kopi Teras Pak Dul", "Kedai kopi • Makassar, Sulsel", "Kopi susu gula aren.")]
    uy = y + 270
    for n, j, ket in usaha:
        kartu(d, p, uy, lw, 220)
        d.ellipse([p + 30, uy + 40, p + 130, uy + 140], fill=BIRU_MUDA)
        d.text((p + 80, uy + 90), n[0], font=font(48, True), fill=BIRU, anchor="mm")
        d.text((p + 160, uy + 60), n, font=font(36, True), fill=TEKS, anchor="lm")
        d.text((p + 160, uy + 108), j, font=font(28), fill=ABU, anchor="lm")
        d.text((p + 160, uy + 160), ket, font=font(28), fill=TEKS, anchor="lm")
        d.rounded_rectangle([p + lw - 150, uy + 40, p + lw - 30, uy + 100], radius=30, fill=HIJAU)
        d.text((p + lw - 90, uy + 70), "WA", font=font(30, True), fill=PUTIH, anchor="mm")
        uy += 250
    return im


for i, f in enumerate([layar_beranda, layar_form, layar_laporan, layar_grafik, layar_info], 1):
    f().save(os.path.join(OUT, f"0{i}.png"))
print("selesai:", OUT)
