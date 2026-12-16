# Pustaka Digital — Flutter Android Client

Pustaka Digital is the Android student client for the **OurLibrary** school library system. It is built with Flutter and talks to the Laravel REST API over `/api/v1`. The app UI is in Indonesian; this README is written primarily in English, with an Indonesian quick reference at the end.

| Item | Value |
|---|---|
| App name | Pustaka Digital |
| Flutter package | `pustaka_digital` |
| Version | `1.0.1+2` |
| Android application ID | `com.pustakadigital.mobile` |
| Production API base URL | `https://api.ourlibrary.my.id/api/v1` |
| Dart SDK constraint | `^3.12.2` |
| State management | `provider` (`MultiProvider` + `ChangeNotifier`) |

## Features

- **Student authentication** — login with NIS and password, persistent session, logout, and automatic handling of `401 Unauthorized`.
- **Staged registration** — NIS lookup, student data form, email address (Gmail) validation, 6-digit OTP verification with resend countdown, then password creation. New accounts can be marked `pending_approval` by the backend.
- **Catalog** — paginated book list from `GET /buku`, category filter from `GET /kategori`, search, book detail, cover images, rating statistics, reviews, and local bookmarks per NIS.
- **Circulation** — booking/reservation, pickup date selection, five loan tabs, +1 day extension request, self-return with photo proof, cancellation of bookings and proof uploads, and post-return rating.
- **Announcements** — latest announcements on the home screen plus a detail bottom sheet.
- **Profile** — student identity and statistics from `GET /profile`, profile update request, password change, saved books, library rules, and WhatsApp contact.
- **Connectivity and offline cache** — connection status badge, offline banners, cached books/loans/announcements in `SharedPreferences`, and manual cache clearing.
- **In-app notifications** — notification center for ready-for-pickup books and loans approaching their due time (less than 5 hours remaining).

## Requirements

- Flutter SDK that satisfies Dart `^3.12.2` (see `pubspec.yaml`).
- Android SDK, an Android emulator, or a physical Android device with USB debugging enabled.
- A running OurLibrary backend. The production API is used by default.
- WhatsApp installed on the device is optional; if it cannot be opened, the app copies the prepared message to the clipboard.

## API Configuration

The base URL is defined in `lib/core/api_client.dart`:

```dart
static const String baseUrl = 'https://api.ourlibrary.my.id/api/v1';
```

The default is production. Override it at run or build time with `--dart-define`:

```bash
# Android emulator -> host machine Laravel server (must include /api/v1)
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1

# Physical device on the same network
flutter run --dart-define=API_BASE_URL=http://192.168.1.100:8000/api/v1

# Production (same as the default)
flutter run --dart-define=API_BASE_URL=https://api.ourlibrary.my.id/api/v1
```

`BASE_URL` is also read as a legacy fallback when `API_BASE_URL` is empty. The value must include the `/api/v1` suffix.

Android configuration in `android/app/src/main/AndroidManifest.xml`:

- `android.permission.INTERNET` is declared.
- `android:usesCleartextTraffic="true"` is enabled so local HTTP development servers can be reached.
- Package visibility queries include `com.whatsapp`, `com.whatsapp.w4b`, `whatsapp://`, and `https://` intents for Android 11+.

All API requests send `Accept: application/json` and `Content-Type: application/json`; authenticated requests also send `Authorization: Bearer <token>`. Requests time out after 15 seconds.

## Getting Started

```bash
# Install dependencies
flutter pub get

# Static analysis
flutter analyze

# Automated tests
flutter test

# Run on the connected emulator/device
flutter run
```

Build an APK:

```bash
flutter build apk --release
# With a custom backend:
flutter build apk --release --dart-define=API_BASE_URL=https://api.ourlibrary.my.id/api/v1
```

Notes:

- `android/app/build.gradle.kts` currently assigns the **debug signing config** to release builds. Create and configure a proper release keystore before distributing a production APK.
- Android uses application ID `com.pustakadigital.mobile`, label `Pustaka Digital`, and Java/Kotlin 17. `minSdk`, `targetSdk`, and `compileSdk` follow the Flutter defaults.

## Project Structure

```text
lib/
├── main.dart                    # MultiProvider setup and MaterialApp entry point
├── core/
│   ├── api_client.dart          # Base URL, JSON GET/POST/PUT, timeout, error handling, 401 hook
│   ├── network_service.dart     # Internet/API probing and connection status
│   ├── offline_cache.dart       # SharedPreferences cache and per-NIS favorites
│   ├── whatsapp_launcher.dart   # Number normalization, template, launch fallbacks, clipboard
│   ├── app_constants.dart       # App name, fallback school name, policy constants
│   └── app_theme.dart           # Material 3 theme and color tokens
├── models/
│   ├── buku.dart                # Book mapping (sampul_url, penulis, kategori, tags, rating)
│   ├── peminjaman.dart          # Loan/reservation mapping and status helpers
│   ├── pengumuman.dart          # Announcement mapping
│   ├── user_profile.dart        # Student profile and status
│   └── kategori.dart / penulis.dart / penerbit.dart
├── providers/
│   ├── auth_provider.dart       # Session, login, staged registration, profile, password
│   ├── buku_provider.dart       # Catalog, pagination, categories, reviews, favorites
│   ├── pinjaman_provider.dart   # Loan polling, booking, return proof, extension, rating
│   ├── pengumuman_provider.dart # Announcements and offline cache
│   ├── config_provider.dart     # GET /config polling and library settings
│   └── riwayat_provider.dart    # NIS-based history helper (RiwayatScreen is unwired)
├── screens/
│   ├── splash_screen.dart
│   ├── login_screen.dart
│   ├── register_screen.dart
│   ├── otp_verification_screen.dart   # OTP + RegistrationPasswordScreen
│   ├── forgot_password_screen.dart
│   ├── reset_password_screen.dart     # Present but not linked from navigation
│   ├── main_navigation.dart           # 4 tabs: Beranda, Katalog, Pinjaman, Profil
│   ├── home_screen.dart
│   ├── katalog_screen.dart
│   ├── detail_buku_screen.dart
│   ├── pinjaman_screen.dart
│   ├── profil_screen.dart
│   └── search_screen.dart / riwayat_screen.dart / daftar_buku_screen.dart
└── widgets/
    ├── api_status_badge.dart
    ├── book_cover_widget.dart
    ├── custom_badge.dart
    ├── pending_approval_banner.dart
    └── pengumuman_section.dart
```

## Screens and User Flows

### Splash and authentication

- **SplashScreen** loads `/config`, animates a progress bar, waits for the stored session check, then routes to `MainNavigation` if logged in or `LoginScreen` otherwise.
- **LoginScreen** accepts NIS and password (8–25 characters), includes a show/hide password toggle, an **Ingat Saya** checkbox (enabled by default), and links to **Lupa Password?** and **Daftar di sini**. Login calls `POST /login` with `{nis, password}` and expects a token plus student data.
- **RegisterScreen** has two steps:
  1. **Data Siswa** — NIS (digits only, minimum 4 digits) is checked with a 500 ms debounce against `/register/check-nis`; a matching record fills the name automatically, while a new NIS can still use a manually entered name.
  2. **Verifikasi Email** — Email format validation (the UI asks for a Gmail address), then `POST /register/start`.
- **OtpVerificationScreen** accepts a 6-digit code and calls `POST /register/verify-staged`. Manual resend is available after a 60-second countdown and calls `POST /register/resend`. After verification, `RegistrationPasswordScreen` validates password length and confirmation, calls `POST /register/complete`, and logs the student in.
- **Pending approval**: when `profile.status == 'pending_approval'`, a banner is shown on the loan/profile screens and the detail screen disables reservation with the message that the account is waiting for admin approval.
- **ForgotPasswordScreen** submits the NIS to `POST /forgot-password` and returns to login after success. `ResetPasswordScreen` supports `token`, `email`, and a new password via `POST /reset-password`, but is not currently reachable from the active login/forgot-password navigation.
- **Logout** clears the in-memory session, `SharedPreferences` session keys, and offline cache, then returns to `LoginScreen`.

### Main tabs

`MainNavigation` keeps four destinations in an `IndexedStack`:

1. **Beranda**
   - Loads announcements, config, catalog, and loans on startup, then refreshes while the app is active (30-second sync timer plus pull-to-refresh).
   - Header shows the library name, an `ApiStatusBadge`, notification bell, and profile shortcut.
   - Shows library service status from `/config` (`Perpustakaan Aktif`, `Pemeliharaan`, `Perpustakaan Tutup`) and offline/no-internet banners.
   - Displays student greeting, announcements, search field (jumps to Katalog), active booking/loan card or near-due warning, category chips, **Rekomendasi Terpopuler** (first 3 books from the current book page), and **Koleksi Terbaru Ditambahkan** (last 4 books of the current page).
   - Prompts for a rating when a returned loan has no rating yet.
   - Notification center lists ready-for-pickup books and loans with less than 5 hours remaining, with shortcuts to the relevant loan tab.

2. **Katalog**
   - Search field and category dropdown populated from `GET /kategori?per_page=50&page=1`.
   - Book grid/list from `GET /buku?per_page=20` with optional `page`, `search`, and `kategori_id` parameters; loads more near the bottom of the scroll view.
   - Responsive layout: list on phones, 2-column grid at widths of 600 px or more.
   - Each card opens `DetailBukuScreen`. The list loads when the catalog is first opened, when the search/category query changes, from the error-view refresh button, and during the home screen's 30-second foreground sync.

3. **Detail Buku**
   - Reads the selected book from the in-memory catalog (`BukuProvider.items`); it does not call `GET /buku/{id}` directly.
   - Shows cover, title, author, rating, tags, stock, and a **Buku Terkait** carousel sourced from the popular books list. Bookmark toggle is stored locally per NIS.
   - Loads `GET /buku/{id}/rating-stats` and `GET /buku/{id}/ulasan` for the tabs **Sinopsis**, **Detail Metadata**, and **Ulasan**.
   - **Reservasi Pinjam** opens a bottom sheet for duration (`1..durasi_peminjaman` from `/config`) and pickup date (today up to 5 days ahead), then calls `POST /peminjaman` with `mode: "booking"`. When the service is not active or the account is pending approval, the button is replaced with an explanatory label; otherwise it is disabled when the book has no available stock.
   - **Tanya Pustakawan** opens WhatsApp.

4. **Pinjaman**
   - Five tabs with counts: **Dalam Pengajuan**, **Siap Diambil**, **Sedang Dipinjam**, **Riwayat Selesai**, and **Denda & Telat**.
   - Loans are polled from `GET /peminjaman` every 3 seconds while the app is in the foreground.
   - Classification:
     - `status_reservasi` `siap_diambil` → Siap Diambil
     - `booking` → Dalam Pengajuan
     - returned, `dibatalkan`, or `expired` → Riwayat Selesai
     - other active loans → Sedang Dipinjam
   - Actions:
     - **Batalkan Pengajuan** — `POST /peminjaman/{id}/batalkan-reservasi`.
     - **+1 Hari** — shown when `bisa_perpanjang` is true; calls `POST /peminjaman/{id}/perpanjang` with `{durasi_hari: 1}`. The dialog displays `durasi_perpanjangan` from `/config`, but the request/provider default is one day.
     - **Kembalikan / Saya Sudah Mengembalikan** — opens photo proof sheet with camera, gallery, or simulation preset; uploads a base64 data URI via `POST /peminjaman/{id}/upload-bukti`, then refetches loans.
     - **Batalkan & Unggah Ulang** — available while proof is pending confirmation; calls `POST /peminjaman/{id}/batalkan-bukti`.
     - **Beri rating / Ubah rating** — available in history for returned loans; calls `POST /peminjaman/{id}/rating`.
   - The **Denda & Telat** tab currently renders a fixed "Status Bebas Denda" panel; the provider keeps `dendaLoans` empty.

5. **Profil**
   - Refreshes `GET /profile` on open; shows verified/pending badge, NIS, class, school, and three statistics (`buku_dibaca`, `buku_aktif`, `denda`).
   - Shows active loan reminder or booking status card, hidden while pending approval.
   - **Buku Favorit & Bookmark** — bottom sheet listing locally bookmarked books; bookmark state is stored per NIS in `SharedPreferences`.
   - **Notifikasi Pengingat Pengembalian** — bottom sheet with reminder toggles. These switches are currently local UI state only; the project does not include a local-notification plugin or background scheduler for OS notifications.
   - **Pengaturan Tema & Akun** — edit profile (`PUT /profile`), change password (`PUT /profile/password`), clear offline cache, and app version footer.
   - **Panduan & Tata Tertib Perpustakaan** — rules using values from `/config` (quota, duration, extension, fine text).
   - **Hubungi Petugas Perpustakaan** — contact sheet with a WhatsApp button.
   - **Keluar Akun** — confirmation dialog followed by logout.

### Unwired screens and providers

The repository contains `SearchScreen`, `RiwayatScreen`, and `DaftarBukuScreen`, plus `RiwayatProvider`, but none of these screens is referenced by the active navigation. Active search is inside `KatalogScreen`, and active history is the **Riwayat Selesai** tab inside `PinjamanScreen`. `BukuProvider.fetchDetail` is also implemented but not used by the active detail screen.

## REST API Endpoints Used

All paths below are relative to the base URL, which already includes `/api/v1`.

| Method | Endpoint | Used by | Purpose / Request notes |
|---|---|---|---|
| `GET` | `/config` | `ConfigProvider`, `NetworkService` | Library settings: `status_layanan`, names, WhatsApp number/template, duration, quota, extension duration. Polled every 3 seconds by `ConfigProvider`. |
| `GET` | `/buku` | `BukuProvider`, `NetworkService` | Catalog list. Active screen sends `per_page=20`, optional `page`, `search`, `kategori_id`. |
| `GET` | `/kategori` | `BukuProvider` | Categories with `per_page=50&page=1`. |
| `GET` | `/buku/{id}` | `BukuProvider.fetchDetail` | Book detail helper; not called by the active detail screen. |
| `GET` | `/buku/{id}/rating-stats` | `BukuProvider` | Rating average and total rating count. |
| `GET` | `/buku/{id}/ulasan` | `BukuProvider` | Review list; cached in memory per book. |
| `GET` | `/pengumuman` | `PengumumanProvider` | Announcement list. |
| `GET` | `/pengumuman/{id}` | `PengumumanProvider` | Announcement detail in bottom sheet. |
| `POST` | `/login` | `AuthProvider` | Body `{nis, password}`; expects `data.token` and `data.siswa` (also accepts `anggota`/`user` fallbacks). |
| `GET` | `/register/check-nis` | `AuthProvider` | Query `nis`; returns matching student data or an error such as `404`. |
| `POST` | `/register/start` | `AuthProvider` | Body `{nama, nis, email}`; expects `data.registration_token`. |
| `POST` | `/register/verify-staged` | `AuthProvider` | Body `{email, otp}`. |
| `POST` | `/register/resend` | `AuthProvider` | Sends `{registration_token}` when available, otherwise `{email}`. |
| `POST` | `/register/complete` | `AuthProvider` | Body `{email, password, password_confirmation}`; expects `data.token` and `data.siswa`. |
| `POST` | `/forgot-password` | `AuthProvider` | Body `{nis}`. |
| `POST` | `/reset-password` | `AuthProvider` | Body `{token, email, password, password_confirmation}`; only reachable through the unwired reset screen. |
| `GET` | `/profile` | `AuthProvider` | Current student profile and statistics. |
| `PUT` | `/profile` | `AuthProvider` | Optional fields `nama`, `nis`, `kelas`, `email`, `telepon`. |
| `PUT` | `/profile/password` | `AuthProvider` | Body `{old_password, password}`. Note: the Laravel API validates `current_password` (`old_password` is not accepted), so this action currently returns a validation error—see Known Caveats. |
| `GET` | `/peminjaman` | `PinjamanProvider` | Student loan list; also polled every 3 seconds. |
| `POST` | `/peminjaman` | `PinjamanProvider` | Body `{buku_id, nis, nama_peminjam, tanggal_ambil, durasi_hari, mode}`. Active UI sends `mode: "booking"` and clamps `durasi_hari` to `1..7`. |
| `POST` | `/peminjaman/{id}/perpanjang` | `PinjamanProvider` | Body `{durasi_hari}`; default `1`. |
| `POST` | `/peminjaman/{id}/upload-bukti` | `PinjamanProvider` | Body `{foto_bukti, catatan}`; `foto_bukti` is a base64 data URI. |
| `POST` | `/peminjaman/{id}/batalkan-bukti` | `PinjamanProvider` | Cancels a pending return proof. |
| `POST` | `/peminjaman/{id}/batalkan-reservasi` | `PinjamanProvider` | Cancels a booking/reservation. |
| `POST` | `/peminjaman/{id}/rating` | `PinjamanProvider` | Body `{rating, komentar?}`; rating is 1–5. |

`RiwayatProvider`, if used, calls `GET /peminjaman?search=<NIS>&per_page=50&page=1`.

## Session, Storage, and Offline Behavior

### Session storage

`AuthProvider` stores the session in `SharedPreferences` using these keys:

- `is_logged_in`
- `student_nis`
- `student_name`
- `student_kelas`
- `student_sekolah`
- `auth_token`

On startup, a saved session is valid only when `is_logged_in` is true and token, NIS, and name exist. Partial legacy sessions are cleared. The app then calls `GET /profile` to refresh the profile; a network failure keeps the offline session, while `401` clears it. The bearer token is kept in memory as `ApiClient.authToken` and is sent with authenticated requests.

When **Ingat Saya** is unchecked, the app clears the persisted login-state/student keys used for auto-restore, so the next app launch starts at login. On a device that previously stored a token, the `auth_token` key is not part of that clearing list; clear app data if a token must be removed. Session data and the token are kept in plain `SharedPreferences`; for stronger protection on rooted/shared devices, consider `flutter_secure_storage`.

### Offline cache

`OfflineCache` stores JSON responses in `SharedPreferences`:

- `offline_cache_books`
- `offline_cache_loans`
- `offline_cache_pengumuman`
- `offline_cache_last_sync`
- `favorites_<nis>` for locally bookmarked book IDs

Behavior:

- **Catalog**: on network failure with no current data, shows the last cached book list and a notice. Failed refreshes keep the currently displayed data. HTTP errors are shown as errors rather than hidden by cache. When a connection check succeeds, `NetworkService` also writes a lightweight `GET /buku?per_page=1` response to the book cache.
- **Loans**: failed refresh keeps existing data; when no data is in memory it loads cached loans.
- **Announcements**: network failure falls back to cached announcements and shows an offline banner; HTTP errors display an error state.
- **Favorites**: always local per NIS; not synced to the server.
- **Clear cache** from the profile menu removes the four `offline_cache_*` keys; favorites are not removed. Logout clears session keys and the same cache keys.

`NetworkService` checks internet access via `dns.google` (fallback `www.gstatic.com/generate_204`) and then requests `${baseUrl}/config` every 15 seconds. Status values are `connected`, `apiOffline`, `noInternet`, and `unknown`; the home screen displays a corresponding warning banner and `ApiStatusBadge` reflects the state.

Active polling intervals:

- `NetworkService`: every 15 seconds.
- `ConfigProvider`: every 3 seconds.
- `PinjamanProvider`: every 3 seconds.
- `HomeScreen` foreground sync: every 30 seconds.
- Polling timers pause when the app is paused/detached and resume on resume.

## WhatsApp Integration

`openLibraryWhatsApp` combines configuration from `GET /config` with the logged-in profile:

- Reads `whatsapp_nomor` and `whatsapp_template`.
- Replaces template placeholders `{nama}`, `{nis}`, and `{kelas}`.
- Treats the default placeholder number `081234567890` as unconfigured and reloads `/config` once before giving up.
- Normalizes Indonesian numbers to international digits: `08...` → `628...`, `8...` → `628...`, and `620...` → `62...`; valid length is 10–15 digits.
- Attempts launch targets in this order:
  1. `https://wa.me/<phone>?text=<encoded message>`
  2. `whatsapp://send?phone=<phone>&text=<encoded message>`
  3. `https://api.whatsapp.com/send?phone=<phone>&text=<encoded message>`
- If all attempts fail, copies the prepared message to the clipboard and shows a snackbar with the normalized number.
- If the number is missing or still the placeholder, shows a snackbar asking the student to contact the library admin.

Android package visibility queries for WhatsApp and WhatsApp Business are declared in the manifest.

## Dependencies

From `pubspec.yaml`:

| Package | Version | Role |
|---|---|---|
| `provider` | `^6.1.5+1` | State management / dependency injection |
| `http` | `^1.6.0` | REST API client |
| `shared_preferences` | `^2.5.6` | Session, offline cache, favorites |
| `intl` | `^0.20.3` | Date/number formatting dependency |
| `url_launcher` | `^6.3.1` | WhatsApp and external URL launch |
| `image_picker` | `^1.1.2` | Camera/gallery selection for return proof |
| `cupertino_icons` | `^1.0.8` | Icon font |

Dev dependencies: `flutter_test` (SDK) and `flutter_lints ^6.0.0`.

## Automated Tests

Run:

```bash
flutter test
flutter analyze
```

Tests use `MockClient` through `ApiClient.testClient` and mocked `SharedPreferences`. Current test files:

- `test/widget_test.dart` — screen smoke tests for splash, login, home, detail, loans, profile, and announcement section states.
- `test/pengumuman_model_test.dart` — announcement date fallback (`diterbitkan_pada` → `created_at`).
- `test/whatsapp_launcher_test.dart`, `test/whatsapp_url_test.dart` — number normalization and `wa.me` / `whatsapp://` URL construction.
- `test/providers/auth_registration_test.dart` — staged registration calls `/register/start`.
- `test/providers/blank_screen_test.dart`, `home_blank_test.dart`, `home_render_test.dart` — empty/error/offline loading behavior and no stuck spinners.
- `test/providers/home_active_loan_test.dart`, `home_ready_pickup_test.dart` — home rendering with active and ready-for-pickup loans.
- `test/providers/loan_classification_test.dart` — bucket classification for booking, ready, active, returned, and canceled loans.
- `test/providers/pinjaman_provider_test.dart` — listener safety after disposal.
- `test/providers/refresh_and_history_test.dart` — refresh behavior and history badges (`Pengajuan Dibatalkan`, `Pengajuan Kedaluwarsa`, `Dikembalikan`).

## Implementation Notes and Known Caveats

- **Change-password payload (confirmed mismatch)**: `AuthProvider.changePassword` sends `old_password` to `PUT /profile/password`, while Laravel's `AuthController::changePassword` requires `current_password`. Password changes from the mobile app therefore fail validation until one side is changed to match the other.
- **Forgot/reset password**: `ForgotPasswordScreen` only requests the reset code by NIS and returns to login. `ResetPasswordScreen` exists but is not linked; a deep link or navigation entry would be needed to complete a reset from inside the app.
- **401 handling**: `ApiClient` invokes `AuthProvider`'s unauthorized hook, which clears the session and resets in-memory state. No global navigation listener currently redirects an already-open `MainNavigation` route to `LoginScreen`; reopening the app lands on login.
- **Extension duration**: the UI dialog reads `durasi_perpanjangan` from `/config`, while the provider request sends `durasi_hari: 1` and the local fallback extends by one day.
- **Fines tab**: `dendaLoans` is not populated by `PinjamanProvider`, so the **Denda & Telat** tab shows the fixed fine-free panel.
- **Return proof**: camera/gallery photos are resized by `image_picker` quality `75` and sent as base64 JPEG data URIs. A simulation preset (1×1 PNG data URI) is available for testing on devices without a camera.
- **Book share button**: the share icon on the book detail screen shows the snackbar `Tautan buku disalin ke clipboard.` but does not call the system clipboard.
- **Reminder settings**: the profile reminder sheet does not persist preferences and does not schedule operating-system notifications; due warnings are shown only while the app is running via the in-app notification center and banners.
- **Release signing**: release builds currently use debug signing; configure a release keystore before publishing.
- **Local HTTP**: cleartext traffic is enabled globally in the Android manifest for development. Production traffic should use HTTPS.

## Catatan Singkat (Bahasa Indonesia)

- **Ringkasan**: aplikasi Android siswa untuk katalog, peminjaman, perpanjangan, pengembalian mandiri dengan foto bukti, rating, pengumuman, dan profil. Login memakai NIS dan password; pendaftaran memakai OTP email.
- **Konfigurasi API**: default ke `https://api.ourlibrary.my.id/api/v1`. Untuk lokal/emulator gunakan `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1` (wajib menyertakan `/api/v1`).
- **Perintah penting**: `flutter pub get`, `flutter analyze`, `flutter test`, `flutter run`, dan `flutter build apk --release`.
- **Penyimpanan lokal**: sesi, token, cache buku/peminjaman/pengumuman, dan favorit disimpan di `SharedPreferences`. Token belum dienkripsi; pertimbangkan `flutter_secure_storage` untuk produksi.
- **Mode offline**: aplikasi menampilkan data terakhir yang tersimpan saat jaringan gagal dan menampilkan banner status koneksi. Cache dapat dibersihkan dari menu Profil.
- **WhatsApp**: tombol **Tanya Pustakawan** memakai nomor dan template dari `/config`; nomor placeholder `081234567890` dianggap belum diatur. Jika WhatsApp gagal dibuka, pesan disalin ke clipboard.
- **Catatan rilis**: build release saat ini masih memakai debug signing; siapkan keystore release sebelum distribusi.
