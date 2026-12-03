# Kontrak Backend untuk Akun Pelanggan (role `user`)

Dokumen ini sebelumnya berisi daftar kebutuhan backend agar pelanggan dapat login
sendiri. Seluruh kebutuhan tersebut **sudah diterapkan**. Dokumen kini menjadi
rujukan kontrak yang dipakai aplikasi Flutter.

## 1. Model data

| Perubahan | Detail |
| --- | --- |
| `users.role` | `ENUM('admin','mekanik','user')` — `user` = pelanggan bengkel |
| `customers.user_id` | `INT NULL`, `UNIQUE`, FK ke `users.id` `ON DELETE CASCADE` |
| `customers.phone` | boleh `NULL` karena registrasi mandiri hanya mengirim nama, email, password |

Migrasi untuk database yang sudah berjalan:
`backend/database/migrations/001_add_role_user.sql`.

Pelanggan lama yang dibuat admin tetap memiliki `user_id` NULL dan tetap dapat
dikelola admin seperti sebelumnya.

## 2. Registrasi & login

`POST /api/auth/register` — publik, hanya `name`, `email`, `password`
(skema `.strict()`). Backend:

1. menolak `role`, `phone`, atau field lain (`400`),
2. meng-hash password dengan bcrypt,
3. membuat `users` role `user` **dan** baris `customers` yang terhubung di satu
   transaksi,
4. mengembalikan `user`, `token`, dan `customer`.

`POST /api/auth/login` mengembalikan `{ user, token }`. JWT berisi
`{ id, email, role }`.

`GET /api/auth/profile` memvalidasi token dan mengembalikan user terbaru —
dipakai Flutter saat aplikasi dibuka untuk menentukan dashboard.

## 3. Endpoint pelanggan (role `user`)

| Method | Endpoint | Keterangan |
| --- | --- | --- |
| GET | `/api/customers/me` | Profil + daftar kendaraan milik akun |
| PUT | `/api/customers/me` | Ubah nama/telepon/alamat sendiri |
| GET | `/api/vehicles` | Hanya kendaraan milik akun (filter `customer_id` diabaikan) |
| GET | `/api/vehicles/:id` | `403` bila bukan miliknya |
| POST | `/api/vehicles` | `customer_id` diisi server (input klien ditimpa) |
| PUT | `/api/vehicles/:id` | Miliknya saja; `DELETE` tetap admin |
| GET | `/api/service-orders` | Hanya pesanan dari kendaraannya |
| POST | `/api/service-orders/bookings` | Booking baru: `vehicle_id`, `complaint`, `service_date`, foto opsional |
| GET | `/api/service-orders/:id` | `403` bila bukan pesanannya |
| PATCH | `/api/service-orders/:id/status` | Ditolak `403` untuk role `user` |

Booking pelanggan menyimpan `mechanic_id = NULL`, `status = 'menunggu'`,
`cost = 0`. Penugasan mekanik dilakukan admin lewat `PUT /api/service-orders/:id`.

## 4. Batasan

- Satu akun hanya memiliki satu profil pelanggan (UNIQUE `user_id`).
- Akun dan role tidak dapat diubah pelanggan; hanya admin/DB.
- Menghapus pelanggan lewat admin ikut menghapus akun login (`users` role `user`)
  yang terhubung beserta kendaraan dan riwayat servisnya.
- Belum ada endpoint ubah password/foto profil pelanggan.
