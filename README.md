# Inventory API — AWS Track A (EC2 + RDS MySQL)

Repositori ini berisi implementasi layanan **Manajemen Inventaris (REST API)** yang di-deploy di **AWS** (`ap-southeast-2` / Sydney) menggunakan **Track A (Amazon EC2 + Amazon RDS MySQL)**.

## Gambaran Umum & Trade-offs
Aplikasi ini digunakan untuk mencatat, memantau, memperbarui, dan menghapus data barang inventaris secara terstruktur dan persisten.

### Alasan Pemilihan Layanan (Trade-offs)
- **Amazon EC2 vs Serverless (Lambda):** EC2 dipilih karena memberikan kontrol penuh terhadap runtime Node.js, environment variable, manajemen proses (PM2), serta memudahkan pengujian *failure & recovery* di tingkat OS/server, dengan trade-off perlu mengelola OS dan uptime instance secara manual.
- **Amazon RDS MySQL vs Database Lokal di EC2:** RDS memisahkan lapisan penyimpanan dari lapisan komputasi sehingga data tetap persisten meskipun instance EC2 di-restart atau diganti, serta menyediakan isolasi jaringan via Security Group (`db-sg`) dengan trade-off biaya/kuota resource yang harus dimatikan setelah pengujian.

## Arsitektur Sistem (As-Built)

```mermaid
flowchart LR
    Client["User / API Client (curl / Postman)"] -->|HTTP :3000| EC2["Amazon EC2 (Node.js + Express + PM2)<br/>Security Group: app-sg"]
    EC2 -->|MySQL :3306| RDS["Amazon RDS MySQL (inventory_db)<br/>Security Group: db-sg (Private)"]
```

### Daftar Layanan AWS yang Digunakan
1. **Amazon VPC (`ap-southeast-2`, `vpc-049d49fca0709adeb`):** Jaringan virtual tempat EC2 dan RDS berjalan. *(Region `ap-southeast-2` / Sydney dipilih karena region `us-east-1` dibatasi oleh kebijakan SCP akun organisasi).*
2. **Amazon EC2 (`inventory-api-ec2`, `t3.micro`, Amazon Linux 2023):** Server aplikasi backend Node.js/Express yang dijalankan dengan PM2 (Public IP: `3.25.152.112`).
3. **Amazon RDS for MySQL (`inventory-db`, `db.t3.micro`, Private Access):** Database relasional terkelola (`Publicly accessible: No`) untuk menyimpan tabel `inventory_items`.
4. **AWS Security Groups (`app-sg` & `db-sg`):** Firewall virtual; `app-sg` membuka port `22` (SSH dari IP admin) dan `3000` (API publik), sedangkan `db-sg` hanya membuka port `3306` dari `app-sg`.

## Entitas Data: `inventory_items`

| Field | Tipe Data | Keterangan | Contoh |
| :--- | :--- | :--- | :--- |
| `id` | `INT` (Auto Increment) | Identifier unik tiap item | `1` |
| `sku` | `VARCHAR(64)` (Unique) | Kode barang inventaris | `INV-001` |
| `name` | `VARCHAR(255)` | Nama barang atau aset | `Laptop ThinkPad` |
| `quantity` | `INT` | Jumlah stok barang (`>= 0`) | `10` |
| `status` | `ENUM` | `AVAILABLE`, `IN_USE`, atau `MAINTENANCE` | `AVAILABLE` |
| `updated_at` | `TIMESTAMP` | Waktu pembaruan terakhir | `2026-12-08T06:00:00Z` |

## Daftar Endpoint API

| Method | Endpoint | Deskripsi |
| :--- | :--- | :--- |
| `GET` | `/` | Informasi status layanan API |
| `GET` | `/health` | Health check koneksi ke database MySQL (`SELECT 1`) |
| `POST` | `/items` | Menambahkan item inventaris baru |
| `GET` | `/items` | Mengambil seluruh daftar item inventaris |
| `GET` | `/items/:id` | Mengambil detail satu item berdasarkan `id` |
| `PUT` | `/items/:id` | Memperbarui data item (`sku`, `name`, `quantity`, `status`) |
| `DELETE` | `/items/:id` | Menghapus item berdasarkan `id` |

*(Catatan: Jika `API_KEY` diisi pada `.env`, seluruh endpoint `/items` memerlukan header `x-api-key`.)*

## Langkah Deployment & Cleanup
Panduan lengkap step-by-step dari pembuatan Security Group, RDS, EC2, inisialisasi database (`npm run db:init`), pengujian (`scripts/test-api.sh`), hingga cleanup resource tersedia di [DEPLOYMENT.md](DEPLOYMENT.md).

## Catatan Pengelolaan Resource AWS
Untuk menghindari pemborosan biaya/kuota akun AWS, **hentikan dan hapus** instance EC2 (*Terminate*) serta database RDS (*Delete*) segera setelah pengambilan bukti pengujian dan rekaman video selesai.

## Penulis
- **Nama:** `Josiah Hermes`
- **NIU:** `543958`
