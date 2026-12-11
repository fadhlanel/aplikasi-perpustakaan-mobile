<!--
  ============================================================
  CATATAN UNTUK DESAINER / LAYOUT
  ============================================================
  Dokumen ini disusun dengan struktur flat Markdown agar mudah
  di-convert ke PDF, Canva, Figma, atau website landing page.

  Elemen yang bisa diolah visual:
  - Heading H1 sebagai cover/halaman utama
  - Emoji/icon sebagai ikon bab
  - Tabel sebagai kartu informasi / cheat sheet
  - Blockquote > [!TIP]/> [!NOTE]/> [!WARNING] sebagai callout berwarna
  - Kode inline sebagai label tombol atau status
  - Placeholder [Gambar: ...] sebagai slot screenshot/ilustrasi
  ============================================================
-->

# 📘 Manual Book — Pustaka Digital

**Aplikasi Perpustakaan Sekolah Berbasis Mobile & Web**

> SMK Negeri 6 Jember  
> Versi Dokumen: 1.2  
> Tanggal: 5 Desember 2026

---

<!-- Design: Halaman cover dengan gradient navy (#0D1E3A → #0A1B3D), ikon buku neon cyan, dan identitas sekolah. -->

## Daftar Isi

1. [Pendahuluan](#1-pendahuluan)
2. [Gambaran Sistem](#2-gambaran-sistem)
3. [Panduan Aplikasi Mobile (Siswa/Anggota)](#3-panduan-aplikasi-mobile-siswaanggota)
4. [Panduan Admin Website](#4-panduan-admin-website)
5. [Integrasi WhatsApp Pustakawan](#5-integrasi-whatsapp-pustakawan)
6. [Referensi API](#6-referensi-api)
7. [Deployment & Instalasi Ringkas](#7-deployment--instalasi-ringkas)
8. [FAQ & Troubleshooting](#8-faq--troubleshooting)
9. [Lampiran](#9-lampiran)

---

## 1. Pendahuluan

### 1.1 Tujuan Dokumen

Manual Book ini disusun sebagai panduan lengkap penggunaan **Pustaka Digital**, yaitu sistem informasi perpustakaan sekolah yang terdiri dari:

- **Aplikasi Mobile Android** (Flutter) untuk siswa/anggota perpustakaan.
- **Website Admin** (Laravel) untuk pustakawan/admin mengelola data dan transaksi.

Dokumen ini dapat langsung dijadikan bahan desain manual book, booklet, atau landing page dokumentasi.

### 1.2 Target Pembaca

| Peran | Aplikasi yang Digunakan | Tujuan Baca |
|---|---|---|
| **Siswa/Anggota** | Mobile Android | Memahami cara login, mencari buku, meminjam, memperpanjang, dan menghubungi pustakawan. |
| **Pustakawan/Admin** | Website Admin | Mengelola katalog buku, master data, alur peminjaman, pengumuman, dan pengaturan. |
| **Tim IT / Developer** | Mobile + Web + API | Instalasi, konfigurasi, deployment, dan integrasi. |

### 1.3 Fitur Utama

- [x] Login siswa dengan **NIS + PIN**.
- [x] Katalog buku lengkap dengan pencarian dan filter kategori.
- [x] Detail buku: sinopsis, metadata, stok, lokasi rak, dan ulasan.
- [x] Peminjaman online dengan alur status: **Dalam Pengajuan → Siap Diambil → Sedang Dipinjam → Riwayat Selesai**.
- [x] Perpanjangan masa pinjam sesuai kebijakan.
- [x] Notifikasi dan banner pengingat tenggat.
- [x] Tombol **Hubungi Pustakawan via WhatsApp** otomatis.
- [x] Manajemen buku, kategori, penulis, penerbit, dan anggota oleh admin.
- [x] Import/Export CSV buku dan Export PDF label buku.
- [x] Auto-crop sampul buku ke rasio 2:3 portrait.

---

## 2. Gambaran Sistem

### 2.1 Arsitektur

```
┌─────────────────┐      REST API       ┌──────────────────────────────┐
│  Aplikasi       │  ◄──────────────►   │  Backend Laravel             │
│  Mobile Flutter │                     │  (MySQL/MariaDB + Railway)   │
│                 │                     │                              │
│  • Siswa/Anggota│                     │  • Admin Panel (Web)         │
│  • Katalog      │                     │  • API Mobile                │
│  • Peminjaman   │                     │  • Manajemen Data & Laporan  │
└─────────────────┘                     └──────────────────────────────┘
```

<!-- Design: Gunakan diagram arsitektur sederhana dengan 2 kotak besar dan ikon masing-masing. -->

### 2.2 Peran Pengguna

| Peran | Hak Akses |
|---|---|
| **Siswa/Anggota** | Melihat katalog, mencari buku, mengajukan peminjaman, memperpanjang, mengubah profil (dengan persetujuan), dan menghubungi pustakawan. |
| **Pustakawan/Admin** | Mengelola seluruh data master, memproses peminjaman & pengembalian, mengatur kebijakan, WhatsApp admin, dan pengumuman. |

### 2.3 Alur Sistem Secara Umum

```mermaid
flowchart LR
    A[Siswa Login] --> B[Cari Buku]
    B --> C[Ajukan Peminjaman]
    C --> D[Admin Siapkan & Serahkan Buku]
    D --> E[Siswa Meminjam & Bisa Perpanjang]
    E --> F[Admin Konfirmasi Pengembalian]
    F --> G[Riwayat Selesai]
```

<!-- Design: Gunakan flowchart horizontal dengan warna step-by-step. -->

---

## 3. Panduan Aplikasi Mobile (Siswa/Anggota)

> [!NOTE]
> Aplikasi ini dirancang mengikuti 6 layar prototype Figma secara presisi.

### 3.1 Instalasi & Login

#### Instalasi APK

1. Dapatkan file APK dari hasil build release: `app-release.apk`.
2. Izinkan instalasi dari sumber tidak dikenal di perangkat Android.
3. Buka aplikasi **Pustaka Digital**.

#### Halaman Splash

[Gambar: Splash Screen dengan logo buku neon cyan, nama aplikasi, dan progress bar]

- Menampilkan logo **Pustaka Digital**.
- Status loading: *"Menghubungkan basis data perpustakaan..."*.
- Footer identitas sekolah: **SMK Negeri 6 Jember**.

#### Halaman Login

[Gambar: Login Screen dengan banner perpustakaan, form NIS & PIN, dan tombol Masuk]

| Komponen | Penjelasan |
|---|---|
| **NIS / Nomor Anggota** | Masukkan NIS yang terdaftar, contoh: `2122.10.490`. |
| **PIN** | Masukkan PIN, default bisa `1234` untuk akun dummy. Tekan ikon mata untuk menampilkan/sembunyikan PIN. |
| **Ingat Saya** | Menyimpan data login agar tidak perlu login berulang kali. |
| **Lupa PIN / Butuh Bantuan?** | Mengarahkan ke halaman bantuan atau WhatsApp pustakawan. |
| **Tombol Masuk** | Setelah valid, masuk ke halaman **Beranda**. |

> [!TIP]
> Jika login gagal, pastikan koneksi internet aktif dan NIS/PIN benar. Hubungi pustakawan jika lupa PIN.

---

### 3.2 Beranda (Home)

[Gambar: Beranda dengan header, kartu sapaan, pencarian, kategori, rekomendasi, dan koleksi terbaru]

| Area | Fungsi |
|---|---|
| **Header** | Logo aplikasi, ikon lonceng notifikasi, dan avatar profil. |
| **Kartu Sapaan** | Menyapa siswa: *"Hai, Muhammad Irsyadul I."* dengan badge **Anggota Aktif** dan info NIS + kelas. |
| **Status Peminjaman** | Kartu gradient navy menampilkan buku aktif, countdown jatuh tempo, progress bar sisa hari, dan tombol perpanjangan. |
| **Bar Pencarian** | Cari buku berdasarkan judul, ISBN, penulis, atau penerbit. |
| **Filter Kategori** | Chip kategori dinamis dari API (misal: RPL, Akuntansi, Bahasa Inggris). Tap chip untuk filter. |
| **Rekomendasi Terpopuler** | Carousel horizontal Top 10 buku populer. |
| **Koleksi Terbaru** | Grid 2 kolom buku yang baru ditambahkan. |

#### Navigasi Bawah

| Tab | Ikon | Fungsi |
|---|---|---|
| **Beranda** | 🏠 | Halaman utama & ringkasan. |
| **Katalog** | 📚 | Daftar buku lengkap dengan pencarian. |
| **Pinjaman** | 📋 | Riwayat dan status peminjaman. |
| **Profil** | 👤 | Data siswa, statistik, pengaturan, WhatsApp. |

---

### 3.3 Katalog & Pencarian

[Gambar: Katalog Screen dengan search bar, filter chip, dan grid buku]

1. **Cari buku** ketik di kolom pencarian.
2. **Filter kategori** dengan mengetuk chip kategori.
3. **Scroll ke bawah** untuk memuat lebih banyak buku (pagination).
4. **Tap cover buku** untuk masuk ke halaman **Detail Buku**.

> [!TIP]
> Gunakan filter kategori untuk mempercepat pencarian buku pelajaran sesuai jurusan.

---

### 3.4 Detail Buku

[Gambar: Detail Buku dengan cover hero, metadata, stok, lokasi rak, tab sinopsis, dan bottom bar]

| Komponen | Penjelasan |
|---|---|
| **Cover Hero** | Cover buku besar dengan efek elevasi 3D. Jika cover belum tersedia, muncul placeholder gradien. |
| **Judul & Penulis** | Judul lengkap dan nama penulis dengan ikon toga. |
| **Rating** | Rating sivitas, contoh: `4.8 • 128 ulasan`. |
| **Tag Metadata** | Kategori, bahasa, tahun terbit, kode DDC. |
| **Kartu Ketersediaan** | Warna hijau mint dengan info stok tersedia dan progress bar. |
| **Kartu Lokasi Rak** | Informasi penempatan fisik buku di perpustakaan, dengan tombol **Peta**. |
| **Tab Sinopsis / Detail / Ulasan** | Geser untuk membaca sinopsis, detail metadata, atau ulasan. |
| **Checklist Keunggulan** | 4 poin keunggulan buku dalam bentuk pill. |
| **Rekomendasi Terkait** | Buku lain di rak/kategori yang sama. |

#### Bottom Bar Aksi

| Tombol | Fungsi |
|---|---|
| **Tanya Pustakawan** | Membuka WhatsApp ke nomor pustakawan dengan template pesan otomatis. |
| **Reservasi Pinjam** | Mengajukan peminjaman/reservasi buku. |

> [!WARNING]
> Tombol **Reservasi Pinjam** akan aktif jika stok tersedia dan kuota peminjaman siswa masih mencukupi (maksimal 3 buku aktif).

---

### 3.5 Peminjaman & Perpanjangan

[Gambar: Pinjaman Saya dengan filter status dan kartu transaksi]

#### Filter Status

| Status | Arti |
|---|---|
| **Dalam Pengajuan** | Reservasi sudah diajukan, menunggu admin menyiapkan buku. |
| **Siap Diambil** | Buku sudah disiapkan, siswa bisa mengambil di perpustakaan. |
| **Sedang Dipinjam** | Buku sedang dipinjam, ditampilkan countdown jatuh tempo. |
| **Riwayat Selesai** | Buku sudah dikembalikan. |
| **Denda & Telat** | Peminjaman melewati jatuh tempo. |

#### Kebijakan Peminjaman

| Aturan | Keterangan |
|---|---|
| **Durasi Pinjam** | 1–7 hari kalender (default sesuai pengaturan admin). |
| **Kuota Aktif** | Maksimal 3 buku per siswa. |
| **Perpanjangan** | Maksimal 1 kali, menambah durasi sesuai kebijakan (default +1 hari, total ≤ 7 hari). Tidak bisa diperpanjang jika sudah telat atau belum status `Sedang Dipinjam`. |

#### Cara Mengajukan Perpanjangan

1. Buka tab **Pinjaman**.
2. Pilih filter **Sedang Dipinjam**.
3. Tap kartu peminjaman aktif.
4. Tekan tombol **Ajukan Perpanjangan Waktu**.
5. Konfirmasi pada dialog yang muncul.
6. Tunggu konfirmasi admin / sistem.

> [!NOTE]
> Buku fisik baru dianggap dipinjam setelah admin menekan tombol **Serahkan Buku** di panel admin.

---

### 3.6 Profil Siswa

[Gambar: Profil Siswa dengan kartu identitas, statistik, menu aktivitas, dan tombol keluar]

| Area | Fungsi |
|---|---|
| **Kartu Profil** | Foto/avatar, nama lengkap, NIS, kelas, asal sekolah, badge **Terverifikasi**, dan penghargaan **Peminjam Teladan**. |
| **Statistik** | *12 Buku Pernah Dibaca*, *1 Buku Sedang Aktif*, *0 Denda & Sanksi*. |
| **Banner Tenggat** | Pengingat jika ada buku yang akan jatuh tempo. |
| **Menu Aktivitas & Preferensi** | Edit profil (dengan persetujuan admin), ganti PIN, dsb. |
| **Menu Pusat Bantuan & Pengaturan** | **Hubungi Pustakawan via WhatsApp**, pusat bantuan, dan keluar akun. |
| **Tombol Keluar Akun** | Logout dan menghapus sesi lokal setelah konfirmasi. |

---

## 4. Panduan Admin Website

### 4.1 Login Admin

1. Buka browser dan akses: `https://rest-api-perpustakaan-production.up.railway.app/admin`
2. Masukkan **Email** dan **Password** admin.
3. Klik **Login**.

[Gambar: Halaman login admin panel]

### 4.2 Dashboard Admin

[Gambar: Dashboard dengan ringkasan jumlah buku, anggota, peminjaman aktif, dan notifikasi]

| Widget | Fungsi |
|---|---|
| **Total Buku** | Jumlah seluruh katalog buku. |
| **Total Anggota** | Jumlah siswa terdaftar. |
| **Peminjaman Aktif** | Buku yang sedang dipinjam. |
| **Pengajuan Baru** | Reservasi yang menunggu disiapkan. |
| **Notifikasi Banner** | Peringatan buku dengan data master kosong (kategori/penulis/penerbit hilang). |

### 4.3 Manajemen Buku

[Gambar: Halaman daftar buku admin dengan tombol tambah, edit, hapus, import, export]

#### CRUD Buku

| Aksi | Langkah |
|---|---|
| **Tambah Buku** | Klik **Tambah Buku** → isi judul, ISBN, kategori, penulis, penerbit, tahun, stok → upload sampul → simpan. |
| **Edit Buku** | Klik ikon edit pada baris buku → ubah data → simpan. |
| **Hapus Buku** | Klik ikon hapus → konfirmasi. |
| **Upload Sampul** | Otomatis di-crop ke rasio **2:3 portrait** (300×450 px, JPEG quality 80). |

#### Import & Export

| Fitur | Fungsi |
|---|---|
| **Import CSV** | Upload file CSV untuk menambah banyak buku sekaligus. Tersedia preview validasi sebelum proses. |
| **Export CSV** | Unduh seluruh data buku dalam format CSV. |
| **Export PDF Label** | Cetak label/kode label buku dalam format PDF. |

> [!TIP]
> Gunakan preview import CSV untuk memastikan tidak ada baris yang error sebelum diproses ke database.

### 4.4 Manajemen Master Data

| Menu | Deskripsi |
|---|---|
| **Kategori** | Mengelola klasifikasi buku (Dewey atau kustom). |
| **Penulis** | Mengelola data pengarang buku. |
| **Penerbit** | Mengelola data penerbit. |
| **Anggota** | Mengelola data siswa, NIS, PIN, dan profil. |

#### Hapus Master Data & Reassign Buku

1. Saat kategori/penulis/penerbit dihapus, buku terkait akan menjadi **Buku Lainnya** (FK = NULL).
2. Banner merah muncul: *"X Buku data {type}-nya kosong, perbaiki datanya segera!"*
3. Klik **Perbaiki sekarang** atau menuju ke `/admin/master/{type}/reassign`.
4. Pilih opsi:
   - **Bulk**: Pindahkan semua buku lainnya ke master baru sekaligus.
   - **Per-item**: Pindahkan tiap buku satu per satu.

[Gambar: Halaman reassign buku lainnya]

### 4.5 Alur Peminjaman (Admin)

```mermaid
flowchart LR
    A[Booking<br/>Dalam Pengajuan] -->|Admin klik Siapkan Buku| B[Siap Diambil]
    B -->|Siswa ambil<br/>Admin klik Serahkan Buku| C[Sedang Dipinjam]
    C -->|Siswa kembalikan<br/>Admin klik Konfirmasi Kembali| D[Dikembalikan]
```

<!-- Design: Flowchart vertikal atau horizontal dengan warna status. -->

#### Tombol Aksi di Panel Admin

| Tombol | Fungsi |
|---|---|
| **Siapkan Buku** | Ubah status reservasi dari `booking` menjadi `siap_diambil`. |
| **Serahkan Buku** | Ubah status menjadi `dipinjam` dan set tanggal pinjam + jatuh tempo. |
| **Konfirmasi Kembali** | Mencatat pengembalian buku dan mengubah status menjadi `dikembalikan`. |
| **Batalkan Reservasi** | Membatalkan pengajuan sebelum buku diambil, stok kembali. |

> [!WARNING]
> Tombol **Siapkan Buku** akan ditolak jika sudah lewat tanggal ambil yang dijadwalkan.

### 4.6 Pengaturan Sistem

Menu: **Pengaturan Sistem**

| Pengaturan | Deskripsi |
|---|---|
| **Nama Sekolah** | Nama institusi, contoh: `SMK Negeri 6 Jember`. |
| **Nama Perpustakaan** | Nama brand perpustakaan. |
| **Durasi Peminjaman** | Default lama pinjam dalam hari (default 7). |
| **Batas Buku** | Maksimal buku aktif per siswa (default 3). |
| **Durasi Perpanjangan** | Lama tambahan perpanjangan dalam hari (default 1). |
| **Nomor WhatsApp** | Nomor admin/pustakawan, contoh: `087873387908`. |
| **Template WhatsApp** | Pesan template dengan placeholder `{nama}`, `{nis}`, `{kelas}`. |

### 4.7 Pengumuman

Admin dapat membuat, mengubah, dan menghapus pengumuman yang ditampilkan di aplikasi mobile.

---

## 5. Integrasi WhatsApp Pustakawan

### 5.1 Cara Kerja

Aplikasi mobile membaca konfigurasi dari API:

```json
{
  "whatsapp_nomor": "087873387908",
  "whatsapp_template": "Halo Pustakawan, saya {nama} (NIS: {nis}) ingin bertanya perihal layanan perpustakaan."
}
```

Saat tombol WhatsApp ditekan:

1. Nomor dinormalisasi dari format lokal `08...` / `+62...` ke internasional `628...`.
2. Template diisi dengan data siswa.
3. Aplikasi mencoba membuka WhatsApp dengan urutan:
   - `https://wa.me/<nomor>?text=<pesan>` (universal link resmi WhatsApp)
   - `whatsapp://send?phone=<nomor>&text=<pesan>` (fallback)
   - `https://api.whatsapp.com/send?phone=<nomor>&text=<pesan>` (fallback browser)
4. Jika semua gagal, pesan disalin ke clipboard dan muncul snackbar notifikasi.

### 5.2 Placeholder Template

| Placeholder | Akan Diganti Dengan |
|---|---|
| `{nama}` | Nama lengkap siswa |
| `{nis}` | Nomor Induk Siswa |
| `{kelas}` | Kelas siswa |

> [!TIP]
> Pastikan nomor WhatsApp admin aktif dan terpasang di perangkat siswa agar tombol langsung membuka chat.

---

## 6. Referensi API

### 6.1 Base URL

| Environment | URL |
|---|---|
| Lokal (Emulator) | `http://10.0.2.2:8000/api/v1` |
| Lokal (HP Fisik) | `http://<IP-LAN>:8000/api/v1` |
| Production | `https://rest-api-perpustakaan-production.up.railway.app/api/v1` |

### 6.2 Endpoint Utama

#### Autentikasi & Profil

| Method | Endpoint | Keterangan |
|---|---|---|
| POST | `/login` | Login siswa (NIS + PIN) |
| GET | `/profile` | Profil siswa login |
| PUT | `/profile` | Ajukan perubahan profil |
| PUT | `/profile/pin` | Ganti PIN |

#### Buku & Katalog

| Method | Endpoint | Keterangan |
|---|---|---|
| GET | `/buku` | Daftar buku (pagination + search + filter kategori) |
| GET | `/buku/{id}` | Detail buku |
| GET | `/buku/{id}/sampul` | Download sampul buku |
| GET | `/kategori` | Daftar kategori |

#### Peminjaman

| Method | Endpoint | Keterangan |
|---|---|---|
| GET | `/peminjaman` | Daftar peminjaman siswa |
| POST | `/peminjaman` | Ajukan peminjaman/reservasi |
| POST | `/peminjaman/{id}/perpanjang` | Perpanjang peminjaman |
| POST | `/peminjaman/{id}/batalkan-reservasi` | Batalkan reservasi |

#### Konfigurasi & Pengumuman

| Method | Endpoint | Keterangan |
|---|---|---|
| GET | `/config` | Konfigurasi publik (WhatsApp, durasi, kuota) |
| GET | `/pengumuman` | Daftar pengumuman |

### 6.3 Format Respons

**Sukses:**

```json
{
  "success": true,
  "message": "Daftar buku perpustakaan.",
  "data": [],
  "meta": {
    "current_page": 1,
    "per_page": 10,
    "total": 0,
    "last_page": 1
  }
}
```

**Gagal:**

```json
{
  "success": false,
  "message": "Data tidak ditemukan."
}
```

---

## 7. Deployment & Instalasi Ringkas

### 7.1 Menjalankan Backend Lokal

```bash
cd Website/rest-api-perpustakaan
composer install
cp .env.example .env
# Sesuaikan database di .env
php artisan key:generate
php artisan migrate --seed
php artisan serve
```

### 7.2 Menjalankan Aplikasi Mobile

```bash
cd Anodor
flutter pub get
flutter test
flutter analyze
flutter run
```

### 7.3 Build APK Release

```bash
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`

### 7.4 Deployment Production (Railway)

1. Push repository backend ke GitHub.
2. Deploy di Railway dengan Dockerfile.
3. Tambahkan plugin MySQL.
4. Atur environment variables (`APP_KEY`, `DB_*`, `ADMIN_EMAIL`, `ADMIN_PASSWORD`).
5. Jalankan migrasi otomatis via entrypoint.
6. Update base URL di aplikasi Flutter ke production.
7. Build dan distribusikan APK.

---

## 8. FAQ & Troubleshooting

### Aplikasi Mobile

#### Login gagal / "Connection refused"

> Pastikan backend Laravel running dan base URL di `lib/core/api_client.dart` sesuai. Emulator Android gunakan `10.0.2.2`, bukan `localhost`.

#### Sampul buku tidak muncul (404)

> Cek endpoint `/api/v1/buku/{id}/sampul` accessible. Di production, pastikan symlink storage aktif: `storage/app/public` → `public/storage`.

#### Tombol WhatsApp tidak membuka WhatsApp

> Pastikan WhatsApp terpasang di perangkat. Pastikan nomor admin di Pengaturan Sistem sudah benar. Format nomor `08...`, `628...`, atau `+62...` akan otomatis dinormalisasi.

#### Tidak bisa meminjam buku

> Cek stok tersedia dan kuota peminjaman aktif (maks 3 buku). Pastikan tidak ada peminjaman yang telat.

### Admin Website

#### Error 500 setelah deploy

> Pastikan `APP_KEY` terisi dan `DB_CONNECTION=mariadb` sesuai dengan Railway MySQL.

#### Migrasi database gagal

> Pastikan menggunakan MySQL/MariaDB, bukan PostgreSQL, karena migration memakai `enum()` dan `->after()`.

#### Buku lainnya muncul setelah hapus kategori

> Gunakan menu **Reassign Buku Lainnya** untuk memindahkan buku ke kategori/penulis/penerbit baru.

---

## 9. Lampiran

### 9.1 Glosarium

| Istilah | Penjelasan |
|---|---|
| **NIS** | Nomor Induk Siswa |
| **PIN** | Personal Identification Number untuk login siswa |
| **DDC** | Dewey Decimal Classification |
| **FK** | Foreign Key (kunci asing di database) |
| **CRUD** | Create, Read, Update, Delete |
| **CSV** | Comma Separated Values |

### 9.2 Kontak & Dukungan

| Kanal | Informasi |
|---|---|
| **WhatsApp Pustakawan** | 087873387908 |
| **Production API** | https://rest-api-perpustakaan-production.up.railway.app |
| **Sekolah** | SMK Negeri 6 Jember |

### 9.3 Catatan Rilis

| Versi | Tanggal | Perubahan |
|---|---|---|
| 1.0 | — | Rilis awal sistem perpustakaan digital |
| 1.1 | — | Penambahan auto-crop sampul, CSV import/export, reassign master |
| 1.2 | 5 Des 2026 | Perbaikan integrasi WhatsApp, penambahan package visibility Android 11+ |

---

<!-- Design: Halaman penutup dengan slogan, QR code production URL, dan identitas sekolah. -->

> **"Akses Presensi & Katalog Cerdas"**
>
> *Pustaka Digital — Meminjam buku jadi lebih mudah.*
