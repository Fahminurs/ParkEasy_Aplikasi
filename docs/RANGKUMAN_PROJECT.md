# 📱 ParkEasy — Aplikasi Parkir Pintar Berbasis Flutter

## 📋 Ringkasan Proyek

**ParkEasy** adalah aplikasi mobile berbasis Flutter yang menyediakan solusi parkir pintar dengan fitur pemesanan slot parkir, pembayaran digital, pemantauan slot real-time, dan manajemen kendaraan. Aplikasi ini menggunakan **Supabase** sebagai backend (database PostgreSQL, autentikasi, realtime, storage, dan edge functions) serta **Midtrans** sebagai payment gateway untuk top-up saldo dompet digital.

---

## 🏗️ Arsitektur Aplikasi

### Stack Teknologi

| Komponen | Teknologi |
|---|---|
| **Frontend** | Flutter (Dart) — SDK ^3.11.4 |
| **Backend** | Supabase (PostgreSQL, Auth, Realtime, Storage, Edge Functions) |
| **Payment Gateway** | Midtrans Snap (via WebView) |
| **Background Service** | flutter_background_service + flutter_local_notifications |
| **State Management** | setState (tanpa state management library eksternal) |
| **Design System** | Material 3 — Dark Theme (#0A0E14, #00D4FF, #8A2BE2) |

### Pola Arsitektur

- **Singleton Service Pattern** — `SupabaseService.instance` sebagai centralized service
- **Model-View** — Model class terpisah, UI di screen files
- **RouteAware Pattern** — Custom RouteObserver untuk refresh data otomatis saat navigasi
- **Realtime Subscriptions** — Supabase Realtime channels untuk update live

---

## 📁 Struktur Project

```
park_easy/
├── lib/
│   ├── main.dart                    # Entry point aplikasi
│   ├── route_observer.dart          # Custom RouteObserver
│   ├── models/
│   │   ├── parking_session.dart     # Model sesi parkir
│   │   ├── parking_location_item.dart  # Model lokasi parkir
│   │   ├── parking_history_item.dart   # Model riwayat parkir
│   │   └── registered_vehicle.dart  # Model kendaraan terdaftar
│   ├── screens/
│   │   ├── splash_screen.dart       # Splash screen
│   │   ├── login_screen.dart        # Halaman login
│   │   ├── register_screen.dart     # Registrasi multi-step
│   │   ├── home_screen.dart         # Beranda utama
│   │   ├── parking_locations_screen.dart  # Daftar lokasi parkir
│   │   ├── parking_slots_screen.dart     # Visualisasi slot parkir
│   │   ├── parking_session_detail_screen.dart  # Detail sesi & bayar
│   │   ├── parking_history_screen.dart    # Riwayat parkir
│   │   ├── profile_screen.dart      # Profil pengguna
│   │   ├── top_up_screen.dart       # Top-up saldo
│   │   ├── midtrans_webview_screen.dart  # WebView pembayaran
│   │   ├── vehicles_screen.dart     # Manajemen kendaraan
│   │   ├── add_vehicle_screen.dart  # Tambah kendaraan
│   │   ├── edit_vehicle_screen.dart # Edit kendaraan
│   │   ├── change_vehicle_screen.dart   # Ganti kendaraan aktif
│   │   ├── change_password_screen.dart  # Ubah password
│   │   ├── edit_profile_screen.dart     # Edit profil
│   │   └── forgot_password_screen.dart  # Lupa password
│   ├── services/
│   │   ├── supabase_service.dart         # Service utama Supabase
│   │   └── parking_background_service.dart  # Background timer
│   └── widgets/
│       ├── park_easy_bottom_nav.dart     # Bottom navigation
│       ├── live_duration_text.dart       # Timer durasi parkir
│       ├── skeleton_box.dart             # Skeleton loading
│       └── profile_skeleton.dart         # Skeleton profil
├── supabase/migrations/
│   ├── 20260419120000_booking_pending_nullable_entry.sql
│   ├── 20260419130000_bookings_slot_id_nullable.sql
│   └── 20260419140000_booking_status_enum_pending.sql
├── assets/
│   ├── image/logo_parkeasy.png, Logo.png, google.png
│   ├── image/Foto Profil/user.png
│   └── font/SpaceGrotesk-VariableFont_wght.ttf
└── pubspec.yaml
```

---

## 🔐 Fitur Autentikasi

### Metode Login
1. **Email & Password** — Sign in/up via Supabase Auth
2. **Google Sign-In** — OAuth dengan Google, menggunakan Web Client ID

### Alur Registrasi (3 Step)
1. **Account Security** — Input email, password (dengan strength indicator 4 level), konfirmasi password
2. **Informasi Profil** — Nama lengkap, nomor telepon dengan kode negara (+62, +1, +44)
3. **Finalizing** — Input plat nomor (dengan preview digital), nama kendaraan, deskripsi

### Validasi Registrasi
- Cek kekuatan password (WEAK/FAIR/MEDIUM/STRONG)
- Cek duplikasi plat nomor sebelum membuat akun
- Auto-create profile + wallet di tabel `users` dan `wallets`
- Google Sign-In skip step 1 (langsung ke profil)

### Keamanan
- Cek akun **frozen** (`is_frozen`) saat login — tampilkan dialog dan sign out
- Validasi session expired di splash screen
- Konfirmasi logout dengan dialog

---

## 🏠 Halaman Beranda (HomeScreen)

### Komponen Utama
1. **Top Bar** — Logo ParkEasy + avatar profil (dengan fallback icon person)
2. **Greeting** — "Halo, [nama]" dengan efek neon shadow
3. **Balance Card** — Saldo wallet dengan gradient cyan-to-purple, tombol "Isi Saldo"
4. **Active Vehicle Section** — Kendaraan aktif saat ini, opsi "Ganti Kendaraan"
5. **Live Billing Card** — Estimasi tagihan real-time untuk sesi parkir aktif

### Realtime Features
- **Wallet Channel** — Update saldo otomatis saat ada perubahan di tabel `wallets`
- **Session Channel** — Refresh sesi parkir otomatis saat ada perubahan di tabel `parking_sessions`

### Background Service
- Saat parkir aktif → mulai **foreground service** dengan notifikasi
- Notifikasi diperbarui setiap **1 menit** menampilkan durasi dan estimasi tagihan
- Saat parkir selesai → hentikan background service

---

## 🅿️ Manajemen Parkir

### Status Sesi Parkir
| Status | Deskripsi |
|---|---|
| **pending** | Booking dibuat, belum masuk area parkir |
| **aktif** | Kendaraan sudah masuk (entry_time terisi), durasi berjalan |
| **selesai** | Parkir selesai, pembayaran diproses |
| **batal** | Sesi dibatalkan |

### Alur Parkir
1. User memilih lokasi parkir
2. Sistem membuat sesi dengan status `pending`
3. Saat kendaraan terdeteksi lewat alat → `entry_time` terisi, status jadi `aktif`
4. Timer parkir berjalan, estimasi tagihan dihitung per jam
5. User klik "Selesai Parkir & Bayar" → hitung durasi, potong saldo, insert transaksi

### Perhitungan Biaya
```dart
final hours = (diff.inMinutes / 60.0).ceil();
final actualHours = hours < 1 ? 1 : hours;
final totalCost = actualHours * pricePerHour;
```
- Dibulatkan ke atas per jam
- Minimal 1 jam
- Dipotong dari saldo wallet

---

## 💰 Dompet Digital & Top-Up

### Fitur Wallet
- Saldo disimpan di tabel `wallets` (auto-create saat registrasi)
- Update real-time via Supabase Realtime channel
- Format Rupiah dengan separator titik

### Alur Top-Up (Midtrans)
1. User input nominal (manual atau pilih preset: Rp10rb–Rp500rb)
2. Panggil Edge Function `create-midtrans-token` → dapatkan Snap token
3. Buka **Midtrans Snap** via WebView
4. User melakukan pembayaran di halaman Midtrans
5. Callback URL `parkeasy://topup/` di-intercept → parse result (finish/pending/error)
6. Panggil Edge Function `confirm-topup` → update saldo wallet
7. Tampilkan dialog hasil (sukses/gagal/pending)

---

## 🗺️ Lokasi & Slot Parkir

### Daftar Lokasi (ParkingLocationsScreen)
- Fetch dari tabel `parking_locations` (hanya yang `is_active = true`)
- Search/filter berdasarkan nama atau alamat
- Tampilkan: nama, alamat, harga/jam, indikator ketersediaan slot
- Pull-to-refresh + skeleton loading

### Visualisasi Slot (ParkingSlotsScreen)
- Tampilan grid per zona (ZONA A, ZONA B, dll — diambil dari huruf pertama slot_code)
- 3 status dengan warna:
  - 🟢 **Tersedia** (#00E676) — kotak kosong dengan border glow
  - 🔴 **Ditempati** (#FF453A) — ikon mobil
  - 🟡 **Perbaikan** (#EAB308) — ikon build
- **Realtime subscription** — update status slot secara live
- Statistik: jumlah tersedia, ditempati, perbaikan
- Legend di bagian bawah

---

## 👤 Profil & Pengaturan

### Halaman Profil
- Avatar dengan gradient border + verified badge
- Informasi: nama, email, nomor telepon
- Stats card: jumlah kendaraan terdaftar (tap untuk kelola)
- Menu:
  - **Edit Profil** — Ubah nama, telepon, foto profil (upload ke Supabase Storage bucket `avatars`)
  - **Ubah Password** — Ganti password akun
  - **Keluar** — Logout dengan konfirmasi

### Manajemen Kendaraan (VehiclesScreen)
- Daftar kendaraan dalam grid card
- FAB untuk tambah kendaraan baru
- Edit dan delete per kendaraan
- **Validasi hapus**: Hapus session dengan status 'batal'/'selesai' terlebih dahulu untuk menghindari FK constraint

---

## 🗄️ Database Supabase

### Tabel Utama
| Tabel | Deskripsi |
|---|---|
| `users` | Profil pengguna (user_id, full_name, email, avatar_url, phone, country_code, is_frozen) |
| `wallets` | Dompet digital (wallet_id, user_id, balance) |
| `vehicles` | Kendaraan terdaftar (vehicle_id, user_id, plate_number, vehicle_name, description) |
| `parking_locations` | Lokasi parkir (location_id, name, address, latitude, longitude, price_per_hour, total_slots, is_active) |
| `parking_slots` | Slot parkir per lokasi (slot_id, location_id, slot_code, status) |
| `parking_sessions` | Sesi parkir (session_id, user_id, vehicle_id, location_id, slot_id, status, entry_time, duration_hours, total_price) |
| `transactions` | Riwayat transaksi (transaction_id, wallet_id, session_id, transaction_type, amount, status, description) |

### Enum
- `session_status`: `'pending'`, `'aktif'`, `'selesai'`, `'batal'`

### Migrations
Terdapat 3 migration SQL untuk mendukung fitur booking:
1. **entry_time nullable** — Memungkinkan entry_time NULL untuk status pending
2. **slot_id nullable** — Memungkinkan slot_id NULL
3. **Enum pending** — Menambah nilai 'pending' ke enum session_status

---

## 🔧 Dependencies Utama (pubspec.yaml)

| Package | Versi | Fungsi |
|---|---|---|
| `supabase_flutter` | ^2.8.4 | Backend Supabase (Auth, DB, Realtime, Storage, Functions) |
| `google_sign_in` | ^6.3.0 | Google OAuth Sign-In |
| `webview_flutter` | ^4.10.0 | WebView untuk Midtrans Snap |
| `flutter_local_notifications` | ^18.0.0 | Notifikasi Android |
| `flutter_background_service` | ^5.0.5 | Background service untuk timer parkir |
| `shared_preferences` | ^2.3.5 | SharedPreferences untuk data antar isolate |
| `image_picker` | ^1.2.1 | Pilih foto profil dari galeri/kamera |

---

## 🎨 Tema & Desain

- **Dark theme** dengan warna dasar `#0A0E14` hingga `#10141A`
- **Warna aksen**: Cyan `#00D4FF` (primary), Ungu `#8A2BE2` (secondary)
- **Efek**: Glassmorphism (BackdropFilter blur), gradient buttons, neon shadows
- **Font**: SpaceGrotesk (heading), JetBrains Mono (plat nomor & kode), Inter (default)
- **Skeleton loading**: Animasi shimmer opacity untuk loading state
- **Responsive**: ConstrainedBox maxWidth 420px untuk form

---

## ⚠️ Penanganan Error

Aplikasi memiliki penanganan error yang cukup komprehensif:

1. **Database Errors**:
   - FK constraint (23503) saat hapus kendaraan → hapus session terkait dulu
   - Duplicate plate (23505) → cek existing plates sebelum insert
   - Enum belum ada (22P02) → pesan error dengan instruksi SQL
   - NOT NULL constraint → pesan error migrasi

2. **Auth Errors**:
   - Google Sign-In dibatalkan → pesan "dibatalkan"
   - Session expired → redirect ke login
   - Akun frozen → dialog + sign out

3. **Payment Errors**:
   - Saldo tidak cukup → pesan error + rollback wallet
   - Midtrans gagal → dialog hasil pembayaran
   - Timeout WebView → fallback loading

4. **Network Errors**:
   - Gagal fetch data → pull-to-refresh + pesan error
   - Error state dengan tombol "Coba Lagi"

---

## 📱 Alur Navigasi Aplikasi

```
SplashScreen
    │
    ├── (session null) → LoginScreen
    │       ├── Login Email/Password
    │       ├── Login Google
    │       ├── RegisterScreen (3 step)
    │       └── ForgotPasswordScreen
    │
    └── (session ada) → HomeScreen (index 0)
            │
            ├── [Bottom Nav 1] → ParkingHistoryScreen
            ├── [Bottom Nav 2] → ParkingSlotsScreen
            └── [Bottom Nav 3] → ProfileScreen
                    ├── EditProfileScreen
                    ├── ChangePasswordScreen
                    ├── VehiclesScreen
                    │       ├── AddVehicleScreen
                    │       └── EditVehicleScreen
                    └── Logout → LoginScreen
```

---

## 🚀 Cara Menjalankan

1. Clone repository
2. Jalankan `flutter pub get`
3. Setup Supabase project dengan migration SQL yang tersedia
4. Setup Midtrans (akun sandbox/production)
5. Konfigurasi Google OAuth Client ID di `supabase_service.dart`
6. Jalankan `flutter run`

---

## 📝 Catatan Pengembangan

- Aplikasi masih menggunakan **setState** tanpa state management library (Provider, Riverpod, Bloc, dll)
- Terdapat beberapa **hardcoded values** (email, phone) di screen yang perlu diganti dengan data real dari Supabase
- Midtrans masih menggunakan **Sandbox** environment
- Perlu konfigurasi RLS (Row Level Security) policies di Supabase untuk keamanan data
- Background service hanya berfungsi di **Android** (foreground service)
