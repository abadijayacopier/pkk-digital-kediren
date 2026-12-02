# PKK Digital – Desa Kediren (Flutter Android App)

Aplikasi Android native Flutter bergaya **Flutter Healthcare** untuk administrasi **Tim Penggerak PKK Desa Kediren – Pokja IV**, terhubung langsung ke backend produksi `https://pkk-digital-kediren.vercel.app/api/gas` serta dilengkapi **Auto-Update APK otomatis dengan progress bar download**.

Developer: **Supriyanto** · Abadi Jaya · Desa Kediren.

---

## Fitur Utama

1. **Auto-Update APK Otomatis saat Aplikasi Dibuka**
   - Mengecek `version.json` dari GitHub Releases terbaru (dengan fallback ke GitHub Releases API untuk rilis manual).
   - Memilih file APK sesuai arsitektur HP (`arm64-v8a` / `armeabi-v7a`) agar hemat kuota.
   - Menampilkan dialog versi baru, catatan rilis, ukuran file, serta **progress bar real-time (`%`, `MB/MB`, kecepatan unduh)**, tombol **Batal** / **Coba Lagi**.
   - Verifikasi integritas **SHA-256** otomatis sebelum memanggil pemasang APK Android (`FileProvider`) + panduan izin *Install Unknown Apps* (Android 8+).
   - Mendukung pembaruan opsional maupun **Force Update** (`force_update: true` atau tag `[FORCE]` di catatan rilis).

2. **Dashboard Modern Gaya Flutter Healthcare**
   - Ucapan otomatis sesuai waktu lokal (**Selamat Pagi / Siang / Sore / Malam**) untuk pengguna login.
   - `SafetyBanner` status GPS/pembaruan, `MeasurementRowCard`, grafik tren halus (`fl_chart`), distribusi 17 buku Pokja IV, dan riwayat aktivitas terbaru.

3. **CRUD 17 Buku Pokja IV + GPS Aktif & Kartu QR Code**
   - Pengelompokan 4 kategori resmi Pokja IV, pencarian, filter tahun & kategori, pengurutan, paginasi.
   - **Mode Kartu Terintegrasi QR Code** + toggle ke **Mode Tabel Geser Horizontal** + **Scan QR** kamera untuk melompat langsung ke catatan terkait.
   - Formulir dinamis dengan **GPS Lapangan Aktif** (otomatis menyimpan koordinat ke Survei Maps dan opsi sinkron `[GPS: lat, lng]` ke kolom Keterangan).

4. **Survei Maps Terintegrasi (`flutter_map` + OpenStreetMap)**
   - Peta jalan & mode satelit tanpa API Key/billing.
   - Menampilkan lokasi GPS aktif pengguna dan pin semua titik survei Pokja IV.
   - Tekan lama peta atau ketuk **Tambah Survei di Lokasi Ini** untuk mencatat data langsung dari titik koordinat.

5. **Cetak & Ekspor PDF 100% Setara Web PWA**
   - Format kertas **F4 Folio (330×215mm)** atau A4 Landscape, lengkap dengan header multi-baris (`Program Kerja`, `Imunisasi`, `Posyandu ILP`, `Kader`, `Kesehatan Bayi`, `Penyuluhan`, dll.), penomoran otomatis, 17 baris per halaman, dan blok tanda tangan dari Profil Desa.
   - Mendukung Cetak Format Asli, Format Modern, PDF Buku Ini, dan **PDF Gabungan (17 Buku)**.

6. **Pengaturan Lengkap**
   - Profil Desa & Penandatangan, Manajemen Akses & Keamanan, Integrasi Printer & Uji Cetak, Lokasi GPS, Backup Google Drive (Admin) & Ekspor JSON Lokal, Log Aktivitas (Server + Perangkat), Cek Pembaruan APK, dan Tentang Aplikasi.

---

## Setup Signing Keystore (Wajib untuk Auto-Update Produksi)

Agar APK update bisa menimpa aplikasi versi lama di HP Android secara mulus, **semua versi rilis wajib ditandatangani dengan keystore yang sama**.

### 1. Buat Keystore Sekali Saja
```bash
keytool -genkey -v \
  -keystore pkk-digital-release.jks \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias pkkdigital
```
*(Simpan file `pkk-digital-release.jks` dan password-nya di tempat aman; JANGAN di-commit ke Git!)*

### 2. Isi GitHub Secrets untuk Rilis Otomatis (GitHub Actions)
Buka **Repository Settings → Secrets and variables → Actions → New repository secret**, lalu tambahkan 4 secret berikut:
- `ANDROID_KEYSTORE_BASE64`: hasil `base64 -w 0 pkk-digital-release.jks`
- `ANDROID_KEYSTORE_PASSWORD`: password keystore
- `ANDROID_KEY_ALIAS`: `pkkdigital`
- `ANDROID_KEY_PASSWORD`: password key alias

### 3. Cara Merilis Versi Baru (Otomatis Memicu Auto-Update di HP Pengguna)
- **Cara 1 (Push Tag)**:
  1. Naikkan `version:` di `flutter_app/pubspec.yaml` (misal `1.0.1+2`).
  2. Commit & push tag:
     ```bash
     git tag v1.0.1
     git push origin v1.0.1
     ```
- **Cara 2 (Manual dari Tab Actions)**:
  Buka tab **Actions → Build & Release Android APK → Run workflow**, isi versi, build number, catatan rilis, dan centang `force_update` jika wajib update.

### 4. Build Lokal (Opsional)
Buat `flutter_app/android/key.properties`:
```properties
storePassword=PASSWORD_KEYSTORE
keyPassword=PASSWORD_KEY
keyAlias=pkkdigital
storeFile=/path/ke/pkk-digital-release.jks
```
Lalu jalankan:
```bash
chmod +x scripts/build_release_apk.sh
./scripts/build_release_apk.sh 1.0.1 2 "Perbaikan tampilan & optimasi GPS" false
```
