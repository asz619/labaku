# Isian Play Console › App content — LabaKu

Jawaban siap salin untuk tiap bagian "Let us know about the content of your app".
Dasarnya: kode aplikasi + `server/labaku/privasi.html`. Bila fitur berubah, perbarui juga di sini.

---

## 1. Set privacy policy

**Privacy policy URL:**
```
https://gembalausaha.online/labaku/privasi.html
```
(Sudah tayang, sama dengan yang dibuka dari Pengaturan › Kebijakan privasi di aplikasi.)

---

## 2. Sign in details (App access)

Pilih: **All or some functionality in my app is restricted**

LabaKu tidak memakai login/akun. Yang dibatasi hanya fitur **Pro** (berlangganan). Beri peninjau kode:

- **Name:** `Kode akses Pro untuk peninjau`
- **Username / email:** *(kosongkan, atau tulis `-` bila wajib)*
- **Password:** *(kosongkan, atau tulis `-` bila wajib)*
- **Any other information required to access your app:**
```
LabaKu does not use accounts or sign-in. All core bookkeeping features are free.
Pro features (yearly report, charts, PDF/Excel export, unlimited wallets & categories) require a subscription.
To unlock Pro for 30 days without paying:
1. Open the app and complete the short setup (enter any business name).
2. Tap the gear icon (Pengaturan / Settings).
3. Tap "LabaKu Pro".
4. Tap "Punya kode akses?" (Have an access code?).
5. Enter: LK-5R8T-1105
A 7-day free Pro trial is also available inside the app without a card.
```
- Centang **"No other information is required..."** hanya bila ada pilihan itu; jangan centang "requires sign-in".

---

## 3. Ads

**Does your app contain ads?** → **No, my app does not contain ads**

---

## 4. Content rating (kuesioner IARC)

- **Email:** email pengembang Anda
- **Category:** **All other app types** (Utility, Productivity, Communication, or Other)

Jawaban kuesioner:

| Pertanyaan | Jawaban |
|---|---|
| Violence / kekerasan | No |
| Fear / horor | No |
| Sexuality / nudity | No |
| Language / kata kasar | No |
| Controlled substances (narkoba, alkohol, rokok) | No |
| Crude humor | No |
| Gambling / simulated gambling | No |
| **Users can interact or exchange content** | **Yes** — profil usaha (nama, kota, deskripsi, WhatsApp) bisa dilihat pengguna lain di tab Info bila pemilik mengizinkan |
| Shares user's current physical location with other users | **No** (hanya kota/provinsi yang dipilih manual, bukan GPS) |
| Allows users to purchase digital goods | **Yes** (langganan LabaKu Pro) |
| Unrestricted internet / web browser | No |
| Is the app a "news" app / contains news | No |

Perkiraan hasil: **Rating 3+ / SEMUA UMUR** dengan keterangan *Users Interact*, *In-App Purchases*.

---

## 5. Target audience and content

- **Target age groups:** centang **18 and over** saja
  (aplikasi pembukuan usaha; kebijakan privasi menyatakan tidak ditujukan untuk anak).
- **Could your store listing unintentionally appeal to children?** → **No**
- Karena tanpa usia di bawah 13, tidak perlu ikut program Families.

---

## 6. Data safety

### Ringkasan awal
| Pertanyaan | Jawaban |
|---|---|
| Does your app collect or share any of the required user data types? | **Yes** |
| Is all of the user data collected by your app encrypted in transit? | **Yes** (HTTPS) |
| Do you provide a way for users to request that their data is deleted? | **Yes** — di aplikasi (Profil usaha › berhenti mendaftar; Sinkron › "Hapus data usaha dari server") dan lewat email |
| (Bila ditanya) Account creation | **My app does not allow users to create an account** |
| Delete data URL (bila diminta) | `https://gembalausaha.online/labaku/privasi.html` (bagian penghapusan data) |

### Jenis data yang dicentang

**A. Personal info › Name** — *tidak dicentang* (yang dikirim nama **usaha**, bukan nama orang).
→ Masukkan nama usaha, jenis, kota/provinsi, deskripsi ke:

**Personal info › Other info**
- Collected: **Yes** · Shared: **Yes** (tampil ke pengguna lain di tab Info, hanya bila pemilik menyalakan "Tampilkan di Info")
- Processed ephemerally: **No**
- Required or optional: **Optional** (pengguna bisa memilih)
- Purpose: **App functionality** (direktori Info Usaha), **Analytics** *tidak* — cukup App functionality

**Personal info › Phone number** (nomor WhatsApp usaha)
- Collected: **Yes** · Shared: **Yes** (hanya bila pemilik menyalakan tampil WA)
- Optional · Purpose: **App functionality**

**Financial info › Other financial info** (catatan transaksi saat sinkron banyak HP; ringkasan laba bulanan ke admin)
- Collected: **Yes** · Shared: **No** (hanya disimpan di server pengembang, tidak ke pengguna lain/pihak ketiga)
- Optional · Purpose: **App functionality** (sinkron antar HP), **Analytics** (ringkasan laba agregat untuk admin — hanya bila pemilik mengizinkan)

**Financial info › Purchase history** — *tidak dicentang*: pembayaran langganan diproses Google Play, pengembang tidak menyimpannya.

**App activity / Device or other IDs** — *tidak dicentang*. ID pemasangan acak (bukan ID perangkat/iklan) hanya dipakai untuk mengenali kiriman profil yang sama; bila Play meminta, masukkan ke **Device or other IDs**, Collected Yes, Shared No, Optional, App functionality.

**Location, Contacts, Photos, Messages, Health, Audio, Files, Calendar, Web browsing** — **tidak dikumpulkan**.

> Catatan "Shared" menurut Google: data yang ditampilkan ke pengguna lain atas pilihan pengguna sendiri
> boleh dianggap *tidak dibagikan* ("user-initiated sharing"). Namun lebih aman mencentang *Shared* untuk profil Info + WA
> agar sesuai kebijakan privasi kita. Keduanya diterima.

---

## 7. Government apps

**Is your app developed by or on behalf of a government?** → **No**

---

## 8. Financial features

Pilih: **My app doesn't provide any financial features** (atau "None of the above").

LabaKu hanya **pencatatan/pembukuan** — tidak memegang uang, tidak memberi pinjaman, tidak memproses pembayaran,
tidak ada kripto/investasi/rekening bank. Bila ada opsi *"Personal finance / budgeting tools"* yang bukan layanan berizin,
boleh dicentang itu; jangan pilih Loans, Banking, Payments, Crypto, atau Insurance.

---

## Bagian lain yang biasanya muncul di bawahnya

- **News apps:** No
- **Health apps:** My app does not have any health features
- **COVID-19 contact tracing:** No
- **User-generated content (UGC):** jika ditanya, **Yes** — profil usaha publik. Fitur moderasi yang sudah ada:
  tombol **Laporkan** di setiap kartu usaha, admin bisa menyembunyikan usaha yang dilaporkan, pemilik bisa menghapus profilnya.
- **Advertising ID:** **No** (tidak memakai ID iklan)
