# LabaKu — Catat Keuangan Usaha & Laba Rugi

Aplikasi Android (Flutter) untuk pelaku usaha mikro: catat uang masuk/keluar, saldo per dompet,
dan laporan laba rugi otomatis. **Offline, tanpa akun, tanpa iklan.** Data di sqflite (HP saja).

- applicationId: `id.labaku.app`
- Produk langganan Play Console: `labaku_bulanan` (Rp15.000/bulan), `labaku_tahunan` (Rp129.000/tahun)
- Kode peninjau Play (App access): `LK-5R8T-1105` (di `lib/pro.dart`, buka Pro 30 hari)
- Coba Pro gratis 7 hari di dalam aplikasi (tanpa kartu, sekali per pemasangan)

## 1. Fitur

| Gratis (selamanya) | Pro |
|---|---|
| Catat masuk / keluar / pindah dana tanpa batas | Laporan tahunan + rincian per bulan |
| 17 kategori bawaan (ubah nama gratis) | Grafik tren laba 6/12 bulan |
| Laba rugi bulanan: pendapatan − HPP − biaya operasional | Laporan laba rugi PDF (untuk KUR/koperasi) |
| Pisah uang pribadi, modal & pinjaman (tidak dihitung laba) | Ekspor transaksi ke Excel (CSV) |
| Banding laba dengan bulan lalu | Dompet tanpa batas (gratis 2) |
| Riwayat, cari, filter per jenis & dompet | Kategori sendiri |
| Cadangan & pulihkan file + pengingat cadangan 7 harian | |
| PIN, sembunyikan saldo, pengingat harian | |
| Kutipan harian (usaha, menabung, keuangan) + bagikan ke WA | Bagikan kutipan tanpa tulisan "dari aplikasi LabaKu" |
| Daftarkan usaha di gembalausaha.online (opsional) | |

Janji: data tidak pernah dikunci — tanpa Pro semua catatan tetap bisa dilihat, ditambah, dicadangkan.

### 1a. Keluhan pesaing → jawaban LabaKu (riset Play Store 5 Nov 2026)

| Keluhan di ulasan | Aplikasi | Jawaban LabaKu |
|---|---|---|
| Data hilang setelah uninstall / ganti HP | BukuWarung (5jt+, ★3,2) | Pengingat cadangan tiap 7 hari di beranda + pulihkan 1 ketukan |
| Aplikasi crash, data input hilang setelah bayar langganan | Catatan Keuangan Usaha UMKM (Ogestudio) | Simpan per transaksi, tanpa iklan yang mengganggu |
| Tombol tertutup navigasi Android | BukuWarung | Tombol di dalam body + SafeArea (pola BonKu) |
| App berubah jadi agen PPOB/EDC, fitur catat terpinggirkan | BukuWarung | Fokus satu hal: catat & laba rugi |
| Wajib login / online | BukuWarung, Akuntansiku (cloud) | Tanpa akun, jalan offline |
| Laporan membingungkan istilah akuntansi | Akuntansiku, Kledo | Bahasa sehari-hari: "Modal barang", "Ambil untuk pribadi" |

## 2. Struktur kode

```
lib/
  main.dart            mulai aplikasi, layar awal / PIN / Rumah
  db.dart              tabel dompet, kategori, transaksi + hitung saldo & laba rugi
  pro.dart             langganan Google Play + masa coba 7 hari
  pengaturan.dart      SharedPreferences
  cadangan.dart        cadangan JSON, pulihkan, ekspor CSV
  laporan_pdf.dart     PDF laba rugi
  notif.dart           pengingat harian
  layar/               mulai, rumah (tab), beranda, riwayat, laporan, form_transaksi,
                       dompet_layar, kategori_layar, pengaturan_layar, pro_layar, kunci_pin
tools/siapkan_android.py   menyiapkan android/ di GitHub Actions (signing, desugaring, ikon)
tools/buat_ikon.py         ikon launcher + Play Store + gambar fitur
```

Laba rugi ditentukan oleh **kelompok** kategori: `pendapatan`, `hpp`, `operasional`, `nonlaba`.

## 3. Build (sama seperti BonKu)

1. Buat repo GitHub `asz619/labaku`, push branch `main`.
2. Isi secret `KEYSTORE_PASSWORD` dan `KEY_ALIAS` (mis. `labaku`), jalankan workflow **Buat kunci tanda tangan** sekali,
   unduh artifact `kunci-labaku`, simpan `upload.jks` baik-baik, tempel isi `.txt` ke secret `KEYSTORE_BASE64`.
3. Tiap push ke `main` → workflow **Build LabaKu** menghasilkan APK (coba di HP) & AAB (Play Store).
   Version code otomatis = 100 + nomor build.

Kode belum pernah dikompilasi — bila build gagal, kirim log Actions-nya.

## 3a. Sambungan ke gembalausaha.online

Aplikasi tetap berjalan penuh tanpa internet. Web hanya untuk dua hal:

1. **Kutipan harian** — ±200 kutipan bawaan ada di `lib/kutipan_bawaan.dart`. Sehari sekali aplikasi
   mengambil `GET /labaku/api/kutipan.php`; kutipan dari admin ikut digilir, kutipan bertanggal
   tampil tepat di tanggalnya. Kutipan hari ini dikunci sepanjang hari (`lib/web.dart`).
2. **Daftar usaha (opsional, atas izin)** — bila pengguna mencentang "Daftarkan usaha saya"
   (layar awal atau Pengaturan), aplikasi mengirim `POST /labaku/api/daftar.php`
   berisi kode acak pemasangan + nama, jenis, kota. Dimatikan → `POST /labaku/api/hapus.php`
   (dicoba ulang otomatis bila sedang offline). Rincian transaksi & saldo TIDAK pernah dikirim.
3. **Ringkasan laba ke admin (opsional, izin terpisah, default mati)** — Profil usaha ›
   "Kirim ringkasan laba bulanan ke admin LabaKu": total pendapatan, biaya, laba, jumlah transaksi
   per bulan (6 bulan terakhir) ikut dalam `daftar.php`, disimpan di tabel `labaku_laba`.
   Hanya tampil di Admin › Usaha terdaftar (+ CSV); `info.php` tidak pernah membacanya.
   Izin dimatikan → server menghapus semua ringkasan usaha itu. Kasir tidak mengirim.

### Pemasangan di hosting (cPanel)

Folder `server/labaku/` terpisah total dari Pengawalan (tidak menyentuh tabel & kode CodeIgniter).

1. cPanel › MySQL Databases: buat database baru (mis. `uqfoctte_labaku`) + user, beri semua hak.
2. phpMyAdmin › pilih database itu › Import `server/labaku/sql/labaku_pasang.sql` (aman diulang).
3. File Manager: unggah folder `labaku` ke folder yang sama dengan `index.php` Pengawalan
   (yang melayani gembalausaha.online), sehingga alamatnya `https://gembalausaha.online/labaku/`.
   File yang benar-benar ada dilayani langsung; aturan rewrite CodeIgniter tidak terpengaruh.
4. Salin `config.contoh.php` → `config.php`, isi data database.
   Di hosting ini web root Pengawalan adalah `public_html/website_6b234ceb/public/` → folder
   `labaku` harus berada di dalam `public/`.
5. Buka `https://gembalausaha.online/labaku/admin/`, buat sandi, tempel hash ke `config.php`.
6. Cek `https://gembalausaha.online/labaku/api/kutipan.php` menampilkan `{"kutipan":[...]}`.
7. Database yang dipasang sebelum fitur laba: import sekali `sql/labaku_laba.sql`.
8. Isi kutipan awal (300 kutipan): import `sql/labaku_kutipan_isi.sql` (aman diulang).
9. Kebijakan privasi: `labaku/privasi.html` → https://gembalausaha.online/labaku/privasi.html
   (sudah dipasang di Pengaturan aplikasi; tempel URL yang sama di Play Console › Kebijakan aplikasi).
   Perbarui halaman ini setiap ada fitur baru yang mengirim data.

### Info Usaha (tab Info, gratis)

- Profil usaha (Pengaturan › Profil usaha & Info LabaKu): nama, jenis, provinsi (daftar 38), kota,
  deskripsi, WA. Dikirim ke `api/daftar.php`. Izin terpisah: **tampil di Info** dan **tampilkan WA**.
- Tab Info memanggil `GET api/info.php`: jumlah usaha, jenis terbanyak, sebaran provinsi/kota,
  daftar kartu (saring provinsi/jenis/cari). Statistik menghitung semua usaha terdaftar tanpa nama;
  daftar hanya usaha yang mengizinkan tampil.
- Kota dirapikan otomatis ("Kab. Bogor" / "Kota Bogor" → "Bogor") agar pemetaan tidak terpecah.
- **Moderasi (kebijakan Play: konten buatan pengguna):** tiap kartu punya tombol Laporkan
  (`api/laporkan.php`). 3 pelapor berbeda → kartu otomatis disembunyikan. Admin › Usaha terdaftar:
  kotak "Dilaporkan pengguna" (Aman, tampilkan / Sembunyikan) dan tombol sembunyikan per usaha.
- Database lama (sudah impor sebelum fitur ini): jalankan sekali `sql/labaku_ubah_info.sql`.

### Pakai di banyak HP (Pro)

`POST /labaku/api/sinkron.php` (aksi: buat, gabung, pulih, undang, perangkat, cabut, keluar, dorong, tarik).

- Pemilik (harus Pro) menekan **Pengaturan › Pakai di banyak HP › Saya pemilik**. Seluruh data HP itu dikirim
  ke server, dan pemilik mendapat **kode pemulihan** (wajib disimpan, untuk masuk lagi bila HP hilang).
- Pemilik membuat **kode undangan** 8 huruf (berlaku 24 jam, sekali pakai) untuk *kasir* atau *pemilik* lain.
  HP baru: layar awal › "Saya kasir / punya kode undangan", atau Pengaturan › Pakai di banyak HP › Gabung.
  Data lama di HP yang bergabung DIGANTI data usaha.
- Kasir: tanpa tab Laporan, tanpa saldo/laba, tidak bisa mengubah dompet & kategori (juga ditolak di server).
- Semua HP tetap mencatat offline; kirim & ambil otomatis tiap 2 menit, saat dibuka, dan 3 detik setelah mencatat.
  Bila dua HP mengubah transaksi yang sama, yang terakhir sampai di server yang dipakai.
- Pro pemilik berlaku untuk seluruh HP usaha. Bila langganan pemilik berhenti, server memberi tenggang 3 hari
  lalu sinkron berhenti (data di tiap HP tetap ada).
- Status Pro dilaporkan oleh aplikasi pemilik (belum diverifikasi ke Google Play di server).

Admin: tab **Kutipan harian** (tambah banyak sekaligus, satu baris satu kutipan, opsional tanggal)
dan tab **Usaha terdaftar** (jumlah, per jenis, unduh CSV).

## 4. Sebelum rilis

- [ ] Buat situs Google Sites kebijakan privasi LabaKu, isi `kebijakanPrivasi` di `lib/layar/pengaturan_layar.dart`
- [ ] Play Console: buat app, produk langganan `labaku_bulanan` & `labaku_tahunan`
- [ ] Data safety: **mengumpulkan** "Info pribadi › Info lainnya" (nama usaha, jenis, kota) dan
      "Info keuangan › Info keuangan lainnya" (catatan transaksi, hanya bila memakai banyak HP) —
      opsional, tidak dibagikan ke pihak ketiga, dienkripsi saat dikirim (HTTPS).
      Permintaan hapus data: lewat email pengembang (tulis di kebijakan privasi).
      Profil Info Usaha (nama, kota, WA) **dibagikan ke pengguna lain** atas izin → centang "dibagikan"
      untuk data itu, dan isi deklarasi konten buatan pengguna (UGC) di Play Console.
      Kebijakan privasi Google Sites wajib menyebut hal ini.
- [x] Pasang `server/labaku` di hosting (bagian 3a)
- [ ] Data Safety: "Info keuangan — dikumpulkan, opsional, tidak dibagikan" (ringkasan laba ke admin)
- [ ] App access: kode `LK-5R8T-1105`
- [ ] Screenshot 1080×1920 (5 buah) + gambar fitur (`playstore/`)

## 5. Peta jalan

1. Foto nota/struk pada transaksi
2. Transaksi berulang (sewa, gaji bulanan)
3. Cadangan otomatis Google Drive (pakai ulang `drive.dart` BonKu)
4. Banyak usaha dalam satu aplikasi (Pro)
5. Stok sederhana + HPP otomatis per produk
6. Target penjualan bulanan & anggaran biaya
