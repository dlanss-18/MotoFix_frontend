# MotoFix — Flutter App

Aplikasi mobile **MotoFix** (Motorcycle Workshop Management System) untuk admin dan
mekanik bengkel, dilengkapi **portal pelanggan mandiri** untuk melihat kendaraan,
booking servis, riwayat, dan profil. Dibangun dengan Flutter/Dart, tema modern
automotive workshop, dan terhubung ke REST API MotoFix (Express.js + MySQL) yang
ada di folder `../backend`.

> Backend memiliki tiga role: `admin`, `mekanik`, dan `user` (pelanggan). Registrasi
> publik selalu membuat role `user` + profil customer otomatis. Setelah login,
> aplikasi membaca role dari respons backend dan membuka dashboard yang sesuai.
> Kontrak endpoint pelanggan ada di
> [Kontrak pelanggan](docs/kebutuhan-backend-customer.md).

- Bahasa UI: Indonesia
- Warna: navy `#101828`, biru `#2563EB`, oranye `#F59E0B`, latar `#F8FAFC`
- Font: Poppins (dibundel di `assets/fonts`, tanpa fetch saat runtime)
- Arsitektur: model–service–provider–screen, null safety, widget reusable

## Fitur

| Layar | Fitur |
| --- | --- |
| Splash | Logo, tagline, animasi loading |
| Login | Validasi, toggle password, loading, pesan error dari backend, JWT disimpan terenkripsi |
| Register | Nama, email, password, konfirmasi; akun otomatis role **user** (pelanggan) + profil customer |
| Dashboard | Sapaan, ringkasan pelanggan/kendaraan/servis aktif/selesai, progres penyelesaian, aksi cepat (admin), servis terbaru |
| Pelanggan | Daftar, pencarian, detail + kendaraan, tambah/ubah/hapus (admin) |
| Kendaraan | Daftar, pencarian, filter pelanggan, detail + riwayat servis, tambah/ubah/hapus, upload foto |
| Pesanan servis | Daftar + filter status, detail, tambah/ubah/hapus (admin), pilih pelanggan → kendaraan → mekanik, keluhan, tanggal, biaya, foto, ubah status |
| Profil | Avatar inisial, nama/email/role, info akun, alamat API, tentang aplikasi, logout dengan konfirmasi |
| Portal pelanggan | Dashboard pelanggan (`/customers/me`), kendaraan sendiri, booking servis, riwayat + status, profil sendiri, logout |

Role mengikuti respons backend (`user.role`):

| Role | Halaman awal |
| --- | --- |
| `admin` | MainShell → dashboard admin (semua data + aksi cepat) |
| `mekanik` | MainShell → dashboard mekanik (tugas saya) |
| `user` | Portal pelanggan mandiri |

Aksi tulis yang hanya untuk admin/pelanggan tertentu disembunyikan dari UI **dan**
tetap divalidasi backend (`403`).

### Portal pelanggan mandiri (role `user`)

Login dengan akun hasil registrasi → aplikasi otomatis membuka portal pelanggan:

- **Beranda** — sapaan, kendaraan utama, jumlah kendaraan, servis aktif/selesai,
  total biaya servis selesai, status servis terbaru, tombol booking.
- **Kendaraan** — daftar, tambah, edit, upload foto (multipart `photo`).
  Kepemilikan kendaraan ditentukan backend dari token, bukan dari input klien.
- **Booking servis** — pilih kendaraan, keluhan, tanggal, foto pendukung. Tidak ada
  pilihan mekanik: `POST /service-orders/bookings` menyimpan `mechanic_id` NULL dan
  bengkel yang menugaskan mekanik.
- **Riwayat** — filter `menunggu`/`dikerjakan`/`selesai`, detail read-only berisi
  kendaraan, keluhan, tanggal, biaya, mekanik, dan foto pekerjaan.
- **Profil** — nama, telepon, alamat lewat `PUT /customers/me`, email akun, logout.

Admin juga dapat membuka portal yang sama dari **Pelanggan → detail pelanggan →
Buka Portal Pelanggan**. Pada mode admin, booking memakai `POST /service-orders`
dan mekanik tetap dipilih admin.

## Struktur Folder

```
mobile/
├── lib/
│   ├── main.dart                     # Provider, lokalisasi id_ID, RootGate
│   ├── config/
│   │   ├── api_config.dart           # Base URL + URL foto
│   │   └── app_theme.dart            # Tema Material 3
│   ├── models/
│   │   ├── user_model.dart           # UserModel + MechanicModel
│   │   ├── customer_model.dart
│   │   ├── vehicle_model.dart
│   │   └── service_order_model.dart  # + enum status backend
│   ├── services/
│   │   ├── api_service.dart          # HTTP, JWT, envelope, multipart, error
│   │   ├── auth_service.dart
│   │   ├── customer_service.dart
│   │   ├── vehicle_service.dart
│   │   ├── service_order_service.dart
│   │   └── token_storage.dart        # Token JWT terenkripsi + cadangan
│   ├── providers/
│   │   └── auth_provider.dart        # Sesi, token, profil, 401 → login
│   ├── screens/
│   │   ├── splash/  auth/  dashboard/  customers/  vehicles/
│   │   ├── service_orders/  profile/
│   │   ├── customer/                 # Portal pelanggan (admin & mandiri)
│   │   └── main_shell.dart           # Bottom navigation 5 menu
│   ├── widgets/                      # Button, field, loading, empty, card,
│   │                                 # badge, tile, foto, stat, info row
│   └── utils/                        # Warna, validasi, format, dialog, foto
├── docs/
│   └── kebutuhan-backend-customer.md # Kontrak endpoint pelanggan (role user)
├── assets/fonts/                     # Poppins Regular/Medium/SemiBold/Bold
├── test/
│   ├── widget_test.dart              # Empty state & status badge
│   ├── app_smoke_test.dart           # Login admin + dashboard + tab (HTTP mock)
│   ├── customer_portal_test.dart     # Portal pelanggan tidak bocor antar pelanggan
│   └── role_navigation_test.dart     # Login role user → portal pelanggan
├── android/  web/
└── pubspec.yaml
```

## Prasyarat

- Flutter stable (diuji dengan Flutter 3.44.7 / Dart 3.12.2)
- Backend MotoFix berjalan di `http://localhost:3000`
- Database `motofix_db` sudah dibuat dan admin sudah di-seed
  (`../backend/database/schema.sql`)

## 1. Instalasi

```bash
cd mobile
flutter pub get
```

## 2. Konfigurasi Alamat API

Konfigurasi terpusat ada di `lib/config/api_config.dart`.

Default aplikasi mengarah ke backend yang sudah di-deploy:

```text
https://motofix-backend-pi.vercel.app/api
```

Override hanya untuk development lokal:

```bash
# Chrome / desktop
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:3000/api

# Android emulator
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api

# HP fisik (contoh IP komputer 192.168.1.10)
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:3000/api
```

> Jangan memakai `localhost` dari emulator Android — gunakan `10.0.2.2`.
> Backend lokal harus mendengarkan di `0.0.0.0`/IP LAN dan firewall mengizinkan
> port 3000 agar HP fisik bisa terhubung.

Manifest Android sudah berisi izin `INTERNET` dan `usesCleartextTraffic="true"` untuk
development HTTP lokal.

## 3. Menjalankan Backend

```bash
cd ../backend
npm run dev
```

Pastikan `GET http://localhost:3000/api/health` mengembalikan `200` dan
`{"database":"connected"}`. Seed admin (jika belum):

```sql
-- lihat ../backend/database/schema.sql
-- admin@motofix.local / admin123
```

## 4. Menjalankan Aplikasi

```bash
cd mobile
flutter run -d chrome --no-web-resources-cdn   # web
flutter run                                  # emulator/perangkat Android
```

> `--no-web-resources-cdn` wajib dipakai di lingkungan ini. Tanpa flag tersebut
> Flutter memuat `canvaskit.js` dari CDN Google; bila CDN diblokir/lambat,
> halaman tampil putih dan console browser berisi error
> `Failed to fetch dynamically imported module ... canvaskit.js`.
> Dengan flag itu, aset web disajikan dari `build/web` lokal.

Alur uji cepat:

1. Halaman login meminta pilihan jenis akun (**Admin / Mekanik / Pelanggan**);
   role yang salah ditolak server (`403`). Pilih **Admin** + kredensial admin →
   dashboard menampilkan statistik dari data nyata.
2. Tambah pelanggan → tambah kendaraan (upload foto) → buat pesanan servis
   (pilih pelanggan, kendaraan, mekanik).
3. Logout, login mekanik → hanya melihat pesanan yang ditugaskan; buka detail →
   **Perbarui status servis** + foto.
4. Login admin → buka detail servis → ubah status menjadi `selesai` dan isi biaya.
5. Logout → **Daftar** → pilih **Pelanggan** (nama, email, password) → otomatis
   masuk portal pelanggan: tambah kendaraan, booking servis, pantau status &
   riwayat, edit profil, lalu logout. Pilihan **Admin/Mekanik** menampilkan field
   **Kode undangan staf** dan hanya berhasil bila cocok dengan
   `STAFF_INVITE_CODE` di `backend/.env`.
6. Login admin → buka **Pelanggan → pelanggan → Buka Portal Pelanggan** untuk
   melihat data pelanggan hasil registrasi tadi, lalu tugaskan mekanik pada
   booking yang dibuat pelanggan.

## 5. Kontrak API yang Dipakai

Base: `{API_BASE_URL}` (sudah termasuk `/api`). Semua respons memakai envelope
`{ success, message, data }`.

| Method | Endpoint | Dipakai di |
| --- | --- | --- |
| POST | `/auth/login` | Login |
| POST | `/auth/register` | Register |
| GET | `/auth/profile` | Restore sesi, profil |
| GET | `/auth/mechanics` | Dropdown mekanik (admin) |
| GET/POST | `/customers` | Daftar/pencarian, tambah (admin) |
| GET/PUT/DELETE | `/customers/:id` | Detail, ubah, hapus (admin; detail juga mekanik) |
| GET/PUT | `/customers/me` | Profil pelanggan sendiri (role `user`) |
| GET/POST | `/vehicles` | Daftar/filter, tambah + foto (user: hanya miliknya) |
| GET/PUT/DELETE | `/vehicles/:id` | Detail + riwayat, ubah (user: miliknya), hapus (admin) |
| GET/POST | `/service-orders` | Daftar/filter, buat (admin) |
| POST | `/service-orders/bookings` | Booking pelanggan tanpa mekanik (role `user`) |
| GET/PUT/DELETE | `/service-orders/:id` | Detail, ubah, hapus |
| PATCH | `/service-orders/:id/status` | Ubah status + foto pekerjaan (admin/mekanik) |

Catatan penting yang **mengikuti backend**, bukan asumsi:

- **Register hanya mengirim `name`, `email`, `password`.** Skema backend memakai
  `.strict()`, sehingga field tambahan seperti `phone` atau `role` menghasilkan
  `400`. Backend selalu membuat akun role `user` + baris `customers` yang
  terhubung; email harus unik.
- **Backend adalah sumber kebenaran role.** Setelah login, Flutter memakai
  `user.role` untuk memilih dashboard; token divalidasi lewat `/auth/profile`
  setiap aplikasi dibuka dan saat kedaluwarsa pengguna dikembalikan ke login.
- **Data pelanggan dibatasi server.** Role `user` hanya bisa membaca/mengubah
  profil, kendaraan, booking, dan riwayat miliknya; akses ke data pelanggan lain
  ditolak `403` walaupun URL/navigasi diubah.
- **Tidak ada endpoint statistik/dashboard.** Angka dashboard dihitung dari hasil
  `GET /customers`, `GET /vehicles`, dan `GET /service-orders` (bukan data dummy).
- **Status servis**: `menunggu`, `dikerjakan`, `selesai` (enum backend).
- **Biaya** hanya dapat diubah admin. Mekanik yang mengirim `cost` mendapat `403`.
- **Upload**: field bernama `photo`, JPG/JPEG/PNG, maksimal 2 MB. Klien memvalidasi
  ukuran/format dan mengirim MIME `image/jpeg` atau `image/png` (backend menolak
  `application/octet-stream`). Backend menyimpan URL Cloudinary absolut pada
  `photo`; helper `ApiConfig.photoUrl` juga masih menangani path lama `/uploads/...`.
- **Mekanik** hanya menerima pesanan yang ditugaskan kepadanya dari backend.
- **Edit/hapus pelanggan, hapus kendaraan, pembuatan pesanan admin, dan biaya**
  hanya admin. Pelanggan boleh mengubah kendaraan sendiri tetapi tidak
  menghapusnya (riwayat servis ikut terhapus).
- **Foto profil belum tersedia di backend**, sehingga profil memakai avatar inisial.
  Tidak ada upload foto profil palsu.
- **Email pelanggan** diambil dari akun `users` yang terhubung (`customers.user_id`).
  Pelanggan yang didaftarkan admin tanpa akun menampilkan "Belum terhubung ke akun".
- **Booking pelanggan tidak memilih mekanik**; endpoint `POST /service-orders/bookings`
  menyimpan `mechanic_id` NULL dan admin yang menugaskan mekanik.

### Penanganan error

`ApiService` memetakan `200/201` sebagai sukses dan menampilkan pesan backend untuk
`400/401/403/404/409/500`. Respons `401` (token kedaluwarsa/tidak valid) otomatis
menghapus sesi, menutup halaman, dan kembali ke login. Kegagalan jaringan/timeout
menampilkan pesan yang menyebutkan alamat API aktif.

## 6. Hak Akses

| Kemampuan | Admin | Mekanik | User (pelanggan) |
| --- | --- | --- | --- |
| Dashboard | ✅ (semua data) | ✅ (pesanan miliknya) | ✅ (data miliknya) |
| Lihat pelanggan & kendaraan | ✅ | ✅ | ❌ (hanya miliknya) |
| Tambah/ubah/hapus pelanggan | ✅ | ❌ | ❌ |
| Tambah kendaraan | ✅ (semua pelanggan) | ❌ | ✅ (miliknya) |
| Ubah kendaraan | ✅ | ❌ | ✅ (miliknya) |
| Hapus kendaraan | ✅ | ❌ | ❌ |
| Lihat pesanan servis | ✅ semua | ✅ miliknya | ✅ miliknya |
| Buat booking servis | ✅ (pilih mekanik) | ❌ | ✅ (tanpa mekanik) |
| Ubah/hapus pesanan | ✅ | ❌ | ❌ |
| Ubah status + foto pekerjaan | ✅ | ✅ (pesanan miliknya) | ❌ |
| Ubah biaya servis | ✅ | ❌ | ❌ |
| Profil sendiri | – | – | ✅ (`/customers/me`) |
| Daftar akun | Seed DB | Dibuat admin/DB | Registrasi publik |

Pembatasan di UI hanya untuk kenyamanan; backend tetap memvalidasi setiap request
(termasuk kepemilikan data, bukan hanya role).

## 7. Verifikasi yang Sudah Dijalankan

```bash
flutter analyze             # No issues found
flutter test                # 5 test lulus (termasuk routing role & portal)
flutter build web --release # output build/web
```

Verifikasi kontrak API pada backend Express + MySQL yang berjalan (24 Nov 2026):

- `POST /auth/register` → `201` dengan role `user` + profil customer otomatis;
  payload berisi `role: admin` ditolak `400`.
- `POST /auth/login` role `user` → token JWT berisi `{ id, email, role }`.
- `GET/PUT /customers/me` → profil sendiri; `GET /customers` sebagai user `403`.
- `POST /vehicles` tanpa `customer_id` → `201` dengan pemilik = pelanggan akun;
  `customer_id` lain yang dikirim diabaikan server.
- `GET /vehicles/:id` milik pelanggan lain → `403`; `PUT` juga `403`.
- `POST /service-orders/bookings` → `201`, `mechanic_id` NULL, status `menunggu`;
  booking kendaraan pelanggan lain `403`.
- `GET /service-orders` role `user` hanya berisi pesanannya; `PATCH .../status`
  sebagai user `403`.
- Regresi admin/mekanik: daftar pelanggan, kendaraan + foto, pesanan + mekanik,
  dan `GET /auth/mechanics` tetap berjalan.

Sebelumnya lapisan service admin/mekanik juga diuji end-to-end terhadap backend
nyata (CRUD pelanggan, kendaraan + upload foto, pembuatan servis, update status +
foto, penolakan biaya oleh mekanik `403`, penyelesaian + biaya oleh admin,
filter/pencarian, `400/401/404`).

## 8. Build

```bash
flutter build apk --release     # butuh Android SDK + signing config
flutter build web --release     # output: build/web
```

Untuk rilis, ganti `usesCleartextTraffic` dengan HTTPS dan batasi `CORS_ORIGIN` di
backend.

## 9. Troubleshooting

| Masalah | Solusi |
| --- | --- |
| "Tidak dapat terhubung ke server" | Jalankan backend, cek `API_BASE_URL`, cek firewall |
| Emulator Android gagal konek | Gunakan `http://10.0.2.2:3000/api`, bukan `localhost` |
| Web diblokir CORS | Set `CORS_ORIGIN=*` (dev) atau origin web di `.env` backend |
| Login admin gagal | Seed `admin@motofix.local` / `admin123` dari `database/schema.sql` |
| Register `400` | Hanya `name`, `email`, `password` yang dikirim; password ≥ 6 karakter |
| Upload `400` | Pastikan file JPG/JPEG/PNG ≤ 2 MB dan field bernama `photo` |
| Login pelanggan gagal simpan sesi di web | Buka lewat `https://` atau `localhost` (syarat WebCrypto); penyimpanan cadangan dipakai bila tidak tersedia |
| `401` setelah lama idle | Token kedaluwarsa; aplikasi otomatis kembali ke login |
| `403` saat menyimpan | Aksi tersebut hanya untuk admin / bukan pesanan Anda |
| Nomor polisi `409` | Nomor polisi unik; gunakan nomor lain |

## 10. Batasan yang Disengaja

- Tidak ada endpoint dashboard/statistik, jadi agregasi dilakukan di klien.
- Tidak ada manajemen akun mekanik (tambah/hapus/nonaktif) di backend; akun mekanik
  dibuat langsung di tabel `users` atau dengan mengubah role akun yang ada.
- Tidak ada notifikasi push, pembayaran, atau inventori suku cadang — backend belum
  menyediakannya.
- Pelanggan tidak dapat mengganti email/password dari portal; email mengikuti akun
  dan password belum punya endpoint ubah.
- Tidak ada unggah foto profil; avatar tetap inisial.
- Data pesanan pelanggan sudah difilter backend (`c.id` milik akun), bukan lagi
  difilter di klien.
