# Deployment Guide — AWS Track A (EC2 + RDS MySQL)

Dokumen ini berisi langkah lengkap deployment, pengujian, dan cleanup aplikasi **Inventory API** di **AWS Learner Lab** (`us-east-1`) menggunakan **Amazon EC2** dan **Amazon RDS MySQL**.

## 1. Prasyarat di AWS Learner Lab
- Sesi **AWS Learner Lab** aktif (region **`us-east-1`**).
- Gunakan **1 VPC yang sama** untuk EC2 dan RDS (pakai `Lab VPC` jika tersedia dengan Public + Private Subnet, atau `Default VPC` jika tidak ada).
- Buat dua **Security Group**:
  - **`app-sg` (EC2):**
    - Inbound: `SSH (22)` dari `My IP`, dan `Custom TCP (3000)` dari `0.0.0.0/0`.
    - Outbound: All traffic.
  - **`db-sg` (RDS):**
    - Inbound: `MySQL/Aurora (3306)` dengan **Source = `app-sg`** (bukan `0.0.0.0/0`).

## 2. Menyiapkan Amazon RDS MySQL
1. Buka **RDS > Create database** -> **Standard create** -> **MySQL** -> Template **Free tier**.
2. Isi konfigurasi utama:
   - DB instance identifier: `inventory-db`
   - Master username: `admin` (buat & catat password)
   - Instance class: `db.t3.micro` (atau `db.t4g.micro`)
3. Bagian **Connectivity**:
   - VPC: pilih VPC yang sama dengan EC2.
   - Public access: **No**.
   - VPC security group: **`db-sg`**.
4. Bagian **Additional configuration**:
   - Initial database name: `inventory_db`.
5. Klik **Create database** dan tunggu hingga status menjadi **Available**, lalu salin **Endpoint** (`DB_HOST`).

## 3. Menyiapkan & Menjalankan Aplikasi di Amazon EC2
1. Buka **EC2 > Launch instance**:
   - Name: `inventory-api-ec2`
   - AMI: **Amazon Linux 2023**
   - Instance type: `t2.micro` / `t3.micro`
   - Key pair: pilih `vockey` atau buat key pair baru (`.pem`)
   - Network settings: VPC yang sama, Auto-assign public IP **Enable**, Security Group **`app-sg`**.
2. SSH ke EC2 lalu install Node.js 20, Git, dan PM2:
   ```bash
   sudo dnf update -y
   sudo dnf install -y git nodejs20 npm
   sudo npm install -g pm2
   ```
3. Clone repositori dan install dependensi:
   ```bash
   git clone https://github.com/JosiahHermes/cloud-inventory-ec2-rds.git
   cd cloud-inventory-ec2-rds
   npm install
   ```
4. Buat file `.env` dari `.env.example` dan isi kredensial RDS:
   ```bash
   cp .env.example .env
   nano .env
   ```
5. Inisialisasi tabel database tanpa perlu install `mysql` client:
   ```bash
   npm run db:init
   ```
6. Jalankan aplikasi dengan PM2 agar otomatis pulih (*auto-recover*) jika crash atau EC2 reboot:
   ```bash
   pm2 start src/app.js --name inventory-api
   pm2 save
   pm2 startup
   ```
   *(Jalankan perintah `sudo ...` yang dicetak oleh `pm2 startup`)*

## 4. Verifikasi & Pengujian (Dari Terminal Mac/Laptop)
1. **Uji Fungsional CRUD & Validasi:**
   ```bash
   bash scripts/test-api.sh http://<EC2-PUBLIC-IP>:3000
   ```
2. **Uji Keamanan (Isolasi Port Database):**
   ```bash
   nc -zv -G 5 <RDS-ENDPOINT> 3306
   ```
   *(Harus gagal / timeout karena port 3306 hanya dibuka untuk `app-sg`)*
3. **Uji Persistensi:**
   - Tambahkan data via `POST /items`, lalu reboot EC2 dari AWS Console (`Instance state > Reboot instance`).
   - Setelah EC2 aktif kembali, panggil `GET http://<EC2-PUBLIC-IP>:3000/items` dan pastikan data tetap ada.
4. **Uji Kegagalan & Pemulihan (Failure/Recovery):**
   - Matikan proses di EC2 (`pm2 stop inventory-api`), cek `GET /health` gagal, lalu nyalakan lagi (`pm2 start inventory-api`) dan cek `GET /health` kembali `{"status":"ok","database":"connected"}`.

## 5. Cleanup Resource AWS (Wajib Setelah Selesai!)
1. **EC2:** Instances > pilih `inventory-api-ec2` > **Instance state > Terminate instance**.
2. **RDS:** Databases > pilih `inventory-db` > **Actions > Delete** (hapus centang *Create final snapshot* dan *Retain automated backups* agar langsung bersih).
3. Pastikan tidak ada instance EC2 atau RDS yang masih berstatus *Running* / *Available*.
