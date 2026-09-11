# RUNBOOK-DEPLOY-SEPTEMBER — satu siklus deploy trilogi September (WO-SEPT-DEPLOY)

Menggabungkan hasil WO-SEPT-GLOBAL (`global-unand:v2`→`v3`, 5 app 1 container), WO-SEPT-BERITA-2
(`sdgs-center:v2`→`v3`, baca berita dari DB global), WO-SEPT-DB (6 database siap-import),
WO-SEPT-DB-2 (prosedur "DB sudah ada"), WO-SEPT-LAYER (layer image dipecah), WO-SEPT-FIX-VIRA
(5 temuan produksi 8 Sep — target `sdgs-center:v3`), dan WO-SEPT-API-VIRA (11 Sep — perbaikan
Vira sub-inovasi/sub-kerjasama, API eksternal mati → DB global langsung, target
`global-unand:v3`) jadi **satu** siklus deploy. Gateway (`unand-gateway`) **TIDAK berubah** —
tetap `:v1`, tidak perlu di-load/push/tag ulang di sini (sudah ada di VM sejak WO-GATEWAY).

Dua audiens dokumen ini: **Bagian A** (§1–§5) untuk Ardi di **VM Dev demo (10.250.30.73)**;
**Bagian B** (§6) untuk **Eno/DTI** di server produksi — instruksi terpisah, TANPA kredensial
literal (Eno pakai kredensialnya sendiri).

**Sebelum mulai — WAJIB dibaca:**
- Semua kredensial demo di bawah (`sdgs_app`, `global_app`, `wcu_app`, `kerjasama_app`,
  `alumni_app`, `inovasi_app`) = kredensial **DEV/DEMO**, bukan produksi (sudah terpakai
  sejak insiden demo 29/8, FEEDBACK-LOG #46 — literal sesuai `RUNBOOK-DB-SEPTEMBER.md`).
- `global/*.env` di paket `handover-sept/` py `APP_KEY` **PLACEHOLDER** — Ardi WAJIB isi
  APP_KEY produksi lama (dipegang Ardi/DTI) sebelum §5, atau app induk/4 sub tidak bisa
  membaca sesi/data terenkripsi lama. `sdgs/.env` SUDAH py APP_KEY asli (digenerate baru,
  aman — sdgs-center tak mewarisi data terenkripsi lama).
- Ganti `$VM` (§1) sesuai user+IP SSH VM Dev yang Ardi pakai — satu-satunya nilai yang
  genuinely tidak diketahui dari sesi kerja ini (SSH milik Ardi).
- **§4.4 (WO-SEPT-DB-2, 4 Sep) py DUA jalur — cek dulu, jangan asumsikan.** `sdgs` di VM
  demo DAN produksi Eno **SUDAH ADA** (migrations lengkap + data pengembangan nyata),
  kemungkinan besar §4.4a yang berlaku (skrip baru `sdgs_after_import_existing.sql`), BUKAN
  §4.4b (`seed_migrations_pre_alter.sql`, jalur lama, hanya utk DB benar2 kosong). Salah
  pilih jalur = migration `add_performance_indexes` bisa gagal "Duplicate key name" pada
  tabel pengembangan yang tak seharusnya disentuh.

---

## §1. Manifest transfer — nama berkas & ukuran byte persis

| # | Berkas | Byte | Sumber (laptop dev) |
|---|---|---:|---|
| 1 | `global-unand-v3.tar` | 1.631.151.616 | `%TEMP%\global-unand-v3.tar` |
| 2 | `sdgs-center-v3.tar` | 342.193.152 | `%TEMP%\sdgs-center-v3.tar` |
| 3 | `sdgs_20260827_SIAP-IMPORT.sql.gz` | 143.796 | `Deployment\Perbaikan Deployment September\` |
| 4 | `global_2024_20260827.sql.gz` | 18.217.584 | `Deployment\Perbaikan Deployment September\` |
| 5 | `wcu_20260902.sql.gz` | 315.923 | `Deployment\Perbaikan Deployment September\` |
| 6 | `kerjasama_20260902.sql.gz` | 351.231 | `Deployment\Perbaikan Deployment September\` |
| 7 | `alumni_20260902.sql.gz` | 21.729.817 | `Deployment\Perbaikan Deployment September\` |
| 8 | `inovasi_20260902.sql.gz` | 40.277 | `Deployment\Perbaikan Deployment September\` |
| 9 | `seed_migrations_pre_alter.sql` | 2.079 | `Deployment\Perbaikan Deployment September\` |
| 10 | `sdgs_after_import_existing.sql` | 5.418 | `Deployment\Perbaikan Deployment September\` |
| 11 | `sdgs_after_import_data.sql` | 3.454 | `Deployment\Perbaikan Deployment September\` |
| 12 | `sdgs/.env` (demo) | 816 | `gateway-unand\handover-sept\sdgs\.env` |
| 13 | `global/global.env` (demo) | 929 | `gateway-unand\handover-sept\global\global.env` |
| 14 | `global/sub-wcu.env` (demo) | 780 | `gateway-unand\handover-sept\global\sub-wcu.env` |
| 15 | `global/sub-kerjasama.env` (demo) | 818 | `gateway-unand\handover-sept\global\sub-kerjasama.env` |
| 16 | `global/sub-alumni.env` (demo) | 1.250 | `gateway-unand\handover-sept\global\sub-alumni.env` |
| 17 | `global/sub-inovasi.env` (demo) | 802 | `gateway-unand\handover-sept\global\sub-inovasi.env` |
| 18 | `docker-compose.prod.yml` | 4.806 | `gateway-unand\docker-compose.prod.yml` |
| 19 | `docker-compose.demo.yml` | 4.495 | `gateway-unand\docker-compose.demo.yml` |

Total transfer ≈ **2,02 GB** (didominasi 2 tar image, #1+#2 = 99,3% dari total).
`docker-compose.prod.yml` (#18) disertakan dalam paket yang sama untuk kenyamanan Eno §6 —
Bagian A (Ardi/demo) hanya memakai #19.

**WO-SEPT-FIX-VIRA (#3, 8 Sep, susulan)**: `sdgs_after_import_data.sql` (#11) BARU, WAJIB —
dijalankan SETELAH `sdgs_after_import_existing.sql` (§4.4a). Memulihkan 1 baris `tb_navbar`
("Dashboard SDGs") yang hilang akibat reset SIAP-IMPORT (menu dashboard hilang dari situs
publik pasca-penyegaran DB, temuan Vira). Audit sistematis 15 tabel legacy (data, bukan
skema) tidak menemukan baris lain yang perlu dipulihkan — lihat komentar kepala berkas.

**WO-SEPT-API-VIRA (11 Sep, susulan)**: `global-unand` naik ke `:v3` (#1, byte baru di atas) —
perbaikan Vira mengganti API eksternal `berita-unand.mediatamaweb.co.id` (mati, 500) di
sub-inovasi & sub-kerjasama dengan `GlobalNewsService` baca DB `global_2024` langsung (pola
sama sdgs-center), difilter per kategori situs induk masing-masing ("Hilirisasi Riset"/"Kerja
Sama"). **Env baru WAJIB**: `sub-inovasi.env` & `sub-kerjasama.env` (di `handover-sept/global/`
dan `.env.example` template repo) bertambah `DB_GLOBAL_HOST/PORT/DATABASE/USERNAME/PASSWORD`
(kredensial `global_app` yang SUDAH ADA di server, bukan akun baru) — compose §5 & Eno §6 JUGA
bertambah `DB_GLOBAL_HOST` proses-lebar di `environment:` app-global (pola sama `DB_HOST`).
**Bug tersembunyi ditemukan+diperbaiki saat smoke** (di luar isi perbaikan Vira, tapi
memblokir hasil yang diminta WO): `sub-kerjasama/composer.json` py entri autoload `"files":
["app/Helpers/tglindo.php"]` (helper `TglJam()`, dipakai tampilan tanggal berita) tersalah
taruh di blok `autoload-dev` (hanya termuat kalau composer install TANPA `--no-dev`) alih-alih
`autoload` biasa — image produksi kita SELALU pakai `--no-dev`, jadi helper itu TIDAK PERNAH
termuat di sini (masker sebelumnya: request selalu keburu gagal di panggilan API mati SEBELUM
sampai baris render tanggal). Dipindah ke blok yang benar. `sub-wcu` py gejala identik di
`composer.json`-nya (belum diperbaiki — di luar cakupan WO ini, viewnya kebetulan tak memanggil
helper itu sehingga tak termanifestasi sbg bug nyata saat ini).

**WO-SEPT-DB-2 (4 Sep, susulan)**: `sdgs_after_import_existing.sql` (#10) BARU, WAJIB —
database `sdgs` di VM demo DAN produksi Eno **SUDAH ADA** (migrations lengkap + puluhan tabel
pengembangan berisi data nyata), BUKAN kosong seperti diasumsikan §4.4 versi sebelumnya.
`seed_migrations_pre_alter.sql` (#9) TETAP disertakan hanya untuk skenario cadangan "DB
kosong" (lihat §4.4 di bawah) — TIDAK dipakai pada langkah yang sesungguhnya berlaku di sini.

---

## §2. (a) PowerShell — satu perintah scp untuk SEMUA berkas

Jalankan dari laptop dev (folder mana pun, path di bawah sudah absolut). Ganti `$VM` dulu:

```powershell
$VM = "USER@10.250.30.73"   # <-- GANTI: user SSH Ardi di VM Dev

ssh $VM "mkdir -p /tmp/sept-deploy/sdgs /tmp/sept-deploy/global"

scp `
  "$env:TEMP\global-unand-v3.tar" `
  "$env:TEMP\sdgs-center-v3.tar" `
  "C:\Users\asmul\Documents\Claude Projects\SDGs\Deployment\Perbaikan Deployment September\sdgs_20260827_SIAP-IMPORT.sql.gz" `
  "C:\Users\asmul\Documents\Claude Projects\SDGs\Deployment\Perbaikan Deployment September\global_2024_20260827.sql.gz" `
  "C:\Users\asmul\Documents\Claude Projects\SDGs\Deployment\Perbaikan Deployment September\wcu_20260902.sql.gz" `
  "C:\Users\asmul\Documents\Claude Projects\SDGs\Deployment\Perbaikan Deployment September\kerjasama_20260902.sql.gz" `
  "C:\Users\asmul\Documents\Claude Projects\SDGs\Deployment\Perbaikan Deployment September\alumni_20260902.sql.gz" `
  "C:\Users\asmul\Documents\Claude Projects\SDGs\Deployment\Perbaikan Deployment September\inovasi_20260902.sql.gz" `
  "C:\Users\asmul\Documents\Claude Projects\SDGs\Deployment\Perbaikan Deployment September\seed_migrations_pre_alter.sql" `
  "C:\Users\asmul\Documents\Claude Projects\SDGs\Deployment\Perbaikan Deployment September\sdgs_after_import_existing.sql" `
  "C:\Users\asmul\Documents\Claude Projects\SDGs\Deployment\Perbaikan Deployment September\sdgs_after_import_data.sql" `
  "C:\Users\asmul\Documents\Claude Projects\SDGs\gateway-unand\docker-compose.demo.yml" `
  "$VM`:/tmp/sept-deploy/"

scp "C:\Users\asmul\Documents\Claude Projects\SDGs\gateway-unand\handover-sept\sdgs\.env" "$VM`:/tmp/sept-deploy/sdgs/.env"
scp "C:\Users\asmul\Documents\Claude Projects\SDGs\gateway-unand\handover-sept\global\global.env" "$VM`:/tmp/sept-deploy/global/global.env"
scp "C:\Users\asmul\Documents\Claude Projects\SDGs\gateway-unand\handover-sept\global\sub-wcu.env" "$VM`:/tmp/sept-deploy/global/sub-wcu.env"
scp "C:\Users\asmul\Documents\Claude Projects\SDGs\gateway-unand\handover-sept\global\sub-kerjasama.env" "$VM`:/tmp/sept-deploy/global/sub-kerjasama.env"
scp "C:\Users\asmul\Documents\Claude Projects\SDGs\gateway-unand\handover-sept\global\sub-alumni.env" "$VM`:/tmp/sept-deploy/global/sub-alumni.env"
scp "C:\Users\asmul\Documents\Claude Projects\SDGs\gateway-unand\handover-sept\global\sub-inovasi.env" "$VM`:/tmp/sept-deploy/global/sub-inovasi.env"
```

(Dipecah jadi 3 panggilan `scp` murni krn 6 berkas `.env` demo perlu mendarat di 2
sub-folder berbeda `sdgs/`/`global/` — bukan bisa satu baris scp datar seperti 9 berkas
pertama. Tetap "satu siklus" paste-ready, cukup jalankan berurutan.)

## §2. (b) VM GATE — verifikasi ukuran SEBELUM lanjut

**Jangan lanjut ke §3 kalau ada satu pun ukuran yang tidak cocok** — indikasi transfer
terputus (terutama 2 tar besar, #1/#2).

```bash
ssh $VM   # atau langsung di sesi VM yang sudah terbuka
cd /tmp/sept-deploy
ls -lh global-unand-v3.tar sdgs-center-v3.tar \
       sdgs_20260827_SIAP-IMPORT.sql.gz global_2024_20260827.sql.gz \
       wcu_20260902.sql.gz kerjasama_20260902.sql.gz alumni_20260902.sql.gz inovasi_20260902.sql.gz \
       seed_migrations_pre_alter.sql sdgs_after_import_existing.sql sdgs_after_import_data.sql \
       docker-compose.demo.yml \
       sdgs/.env global/global.env global/sub-wcu.env global/sub-kerjasama.env \
       global/sub-alumni.env global/sub-inovasi.env
```

Cocokkan dengan tabel §1 (`ls -lh` membulatkan ke unit terdekat — 1,6G / 342M / dst., bukan
byte persis; kalau ragu pakai `ls -l` tanpa `-h` untuk byte eksak).

---

## §3. (c) VM — docker load, tag, push, verifikasi registry

**WO-SEPT-LAYER (3 Sep, susulan)**: percobaan push `global-unand:v2` SEBELUMNYA gagal HTTP
500 berulang — registry DTI py batas ukuran per-layer (~371–765 MB). Tar di §1 SUDAH
dibangun ulang dengan layer `COPY`/`RUN` dipecah (tak ada lagi > 300 MB kecuali 1 layer
bawaan base image `php:8.2-apache`, 366 MB, di luar kendali kita tapi di bawah 371 MB yang
sudah pernah lolos) — isi/perilaku aplikasi tidak berubah, push seharusnya lolos sekarang.
Detail lengkap: `PUSH-REGISTRY-GLOBAL.md` bagian "Batas ukuran per-layer registry DTI".

```bash
cd /tmp/sept-deploy

docker load -i global-unand-v3.tar
docker load -i sdgs-center-v3.tar
```

**Catatan tag — VERIFIKASI, jangan asumsikan simetris:** `sdgs-center-v3.tar` sudah berisi
KEDUA tag registry (`:v3` DAN `:latest`, dibangun sekaligus 1 `docker build`) — cukup
diverifikasi, TANPA `docker tag` tambahan. `global-unand-v3.tar` HANYA berisi tag bare
`global-unand:v3` (pola sama v2, lihat WO-SEPT-LAYER) — WAJIB di-tag ulang ke nama registry dulu.

```bash
docker images docker-registry.unand.ac.id:8888/sdgs-center   # harus tampil v3 & latest, ID sama
docker images global-unand                                    # cek image ID bare :v3

docker tag global-unand:v3 docker-registry.unand.ac.id:8888/global-unand:v3
docker tag global-unand:v3 docker-registry.unand.ac.id:8888/global-unand:latest

docker push docker-registry.unand.ac.id:8888/global-unand:v3
docker push docker-registry.unand.ac.id:8888/global-unand:latest
docker push docker-registry.unand.ac.id:8888/sdgs-center:v3
docker push docker-registry.unand.ac.id:8888/sdgs-center:latest
```

**Bila push ditolak** `http: server gave HTTP response to HTTPS client` — sama seperti image
sebelumnya: tambahkan `"insecure-registries": ["docker-registry.unand.ac.id:8888"]` ke
`daemon.json`, restart Docker, ulangi.

Verifikasi registry (bukti push benar2 sampai, bukan cuma "command sukses" lokal):

```bash
curl -s http://docker-registry.unand.ac.id:8888/v2/sdgs-center/tags/list
curl -s http://docker-registry.unand.ac.id:8888/v2/global-unand/tags/list
```

Harus tampil `"tags":[...,"v2","latest",...]` di keduanya (urutan array tidak signifikan).

---

## §4. (d) VM — BACKUP DULU, baru database

### §4.1 Backup (WAJIB sebelum menyentuh apa pun di bawah)

`sdgs` dan `global_2024` **sudah py data demo sejak 29/8** — 4 database sub (`wcu`/
`kerjasama`/`alumni`/`inovasi`) belum pernah ada, tidak ada yang perlu dibackup untuk itu.

```bash
mkdir -p ~/backup-sept
mysqldump -h sdgs-test-mysql -u sdgs_app -p'sdgs_app_pass' sdgs > ~/backup-sept/sdgs_pre-sept_$(date +%Y%m%d).sql
mysqldump -h sdgs-test-mysql -u global_app -p'global_app_pass' global_2024 > ~/backup-sept/global_2024_pre-sept_$(date +%Y%m%d).sql
ls -lh ~/backup-sept/
```

Kedua berkas WAJIB tidak-kosong (`ls -lh` > 0 byte) sebelum lanjut.

### §4.2 Buat 4 database + user baru + grant lintas-DB

```bash
mysql -h sdgs-test-mysql -uroot -p <<'SQL'
CREATE DATABASE IF NOT EXISTS wcu CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE DATABASE IF NOT EXISTS kerjasama CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE DATABASE IF NOT EXISTS alumni CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE DATABASE IF NOT EXISTS inovasi CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

CREATE USER IF NOT EXISTS 'wcu_app'@'%' IDENTIFIED BY 'wcu_app_pass';
CREATE USER IF NOT EXISTS 'kerjasama_app'@'%' IDENTIFIED BY 'kerjasama_app_pass';
CREATE USER IF NOT EXISTS 'alumni_app'@'%' IDENTIFIED BY 'alumni_app_pass';
CREATE USER IF NOT EXISTS 'inovasi_app'@'%' IDENTIFIED BY 'inovasi_app_pass';

GRANT ALL PRIVILEGES ON wcu.* TO 'wcu_app'@'%';
GRANT ALL PRIVILEGES ON kerjasama.* TO 'kerjasama_app'@'%';
GRANT ALL PRIVILEGES ON alumni.* TO 'alumni_app'@'%';
GRANT ALL PRIVILEGES ON inovasi.* TO 'inovasi_app'@'%';

-- WO-SEPT-DEPLOY (WO-SEPT-BERITA-2): sdgs-center v2 baca tabel `news` di global_2024 lewat
-- koneksi KEDUA read-only -- sdgs_app belum pernah diberi akses ke database ini.
GRANT SELECT ON global_2024.* TO 'sdgs_app'@'%';

FLUSH PRIVILEGES;
SQL
```

*(`sdgs`/`global_2024` + user `sdgs_app`/`global_app` sendiri sudah ada sejak 29/8 — tidak
dibuat ulang di sini.)*

### §4.3 Ekstrak + import 5 dump apa adanya (wcu/kerjasama/alumni/inovasi/global)

```bash
cd /tmp/sept-deploy
gzip -dk sdgs_20260827_SIAP-IMPORT.sql.gz
gzip -dk global_2024_20260827.sql.gz
gzip -dk wcu_20260902.sql.gz
gzip -dk kerjasama_20260902.sql.gz
gzip -dk alumni_20260902.sql.gz
gzip -dk inovasi_20260902.sql.gz

mysql -h sdgs-test-mysql -u global_app -p'global_app_pass' global_2024 < global_2024_20260827.sql
mysql -h sdgs-test-mysql -u wcu_app -p'wcu_app_pass' wcu < wcu_20260902.sql
mysql -h sdgs-test-mysql -u kerjasama_app -p'kerjasama_app_pass' kerjasama < kerjasama_20260902.sql
mysql -h sdgs-test-mysql -u alumni_app -p'alumni_app_pass' alumni < alumni_20260902.sql
mysql -h sdgs-test-mysql -u inovasi_app -p'inovasi_app_pass' inovasi < inovasi_20260902.sql
```

### §4.4 sdgs — DUA skenario, PILIH SATU sesuai keadaan `sdgs` di server tujuan

**WO-SEPT-DB-2 (4 Sep, susulan penting):** §4.4 versi sebelumnya (single-path
import→seed-migrations→migrate) DIUJI hanya thd DB **kosong** (gladi resik WO-SEPT-DB). VM
demo DAN produksi Eno TERNYATA py `sdgs` yang **SUDAH ADA** — tabel `migrations` LENGKAP
(semua migrasi tercatat sudah jalan) + puluhan tabel pengembangan berisi data nyata (student
data, evidence, dst). Prosedur DB-kosong akan SALAH di sana: `CREATE TABLE migrations` gagal
(sudah ada) atau, kalau dilewati, `migrations` tetap mencatat 2 migration legacy "sudah
jalan" padahal SIAP-IMPORT baru saja mengembalikan `tb_news`/`tb_statistic` ke bentuk SEBELUM
keduanya diterapkan — `migrate` biasa TIDAK akan menyentuhnya lagi (bukan pending),
AUTO_INCREMENT & index hilang diam-diam.

**Cek dulu, lalu pilih:**

```bash
mysql -h sdgs-test-mysql -uroot -p -e "SELECT COUNT(*) FROM sdgs.migrations;"
```

Hasil **> 0** → §4.4a (DB sudah ada — **inilah kasus VM demo & produksi Eno, kemungkinan besar
ini yang berlaku**). Hasil **error "table doesn't exist" / 0** → §4.4b (DB kosong — jalur
lama, hanya cadangan/referensi, kemungkinan besar TIDAK berlaku di sini).

#### §4.4a — DB SUDAH ADA (berlaku untuk demo & produksi Eno)

Import SIAP-IMPORT (reset 15 tabel legacy) lalu **dua skrip idempoten** yang menerapkan ULANG
apa yang hilang akibat reset itu — TANPA menyentuh tabel `migrations` maupun tabel
pengembangan sama sekali:

```bash
mysql -h sdgs-test-mysql -u sdgs_app -p'sdgs_app_pass' sdgs < sdgs_20260827_SIAP-IMPORT.sql
mysql -h sdgs-test-mysql -u sdgs_app -p'sdgs_app_pass' sdgs < sdgs_after_import_existing.sql
mysql -h sdgs-test-mysql -u sdgs_app -p'sdgs_app_pass' sdgs < sdgs_after_import_data.sql
```

**Kenapa skrip SQL langsung, bukan "hapus baris `migrations` lalu `migrate` ulang"** (opsi
lain yang dipertimbangkan WO ini): migration `add_performance_indexes` yang mencakup
`tb_news_ispublish_index` JUGA mengindeks `activities`/`community_services` (2 tabel
pengembangan, TIDAK direset SIAP-IMPORT, indexnya SUDAH ada) — replay penuh migration itu
GAGAL "Duplicate key name" pada keduanya (ditemukan LANGSUNG lewat uji replika sesi ini,
bukan diasumsikan). `sdgs_after_import_existing.sql` (perbaikan SKEMA — AUTO_INCREMENT
`tb_news.news_id` + index `tb_news_ispublish_index`/`tb_statistic_date_index`, mengurus FK
`news_sdg_news_id_foreign` dilepas-pasang ulang) dan `sdgs_after_import_data.sql` (perbaikan
DATA — WO-SEPT-FIX-VIRA #3, FEEDBACK #48: 1 baris `tb_navbar` "Dashboard SDGs" yang hilang,
satu-satunya temuan dari audit sistematis 15 tabel legacy) keduanya idempoten penuh (aman
dijalankan ulang / thd DB yang kebetulan sudah benar — diverifikasi 2x run berturut tanpa
error/duplikasi). Detail & bukti uji lengkap: komentar di kepala tiap berkas, laporan sesi
WO-SEPT-DB-2 (skema) dan WO-SEPT-FIX-VIRA (data + audit lengkap 15 tabel).

`php artisan migrate --force` dijalankan setelahnya sbg **bukti bersih** (bukan langkah yang
menerapkan perbaikan — itu sudah selesai di atas) — harus keluar persis `Nothing to migrate.`
Kalau ada migration LAIN yang genuinely pending (di luar 2 yang sudah ditangani), migrate akan
menerapkannya secara normal di sini juga.

```bash
docker run --rm --network sdgs-center_sdgsnet \
  --entrypoint php \
  -v /tmp/sept-deploy/sdgs/.env:/var/www/html/.env:ro \
  docker-registry.unand.ac.id:8888/sdgs-center:v3 \
  artisan migrate --force
```

(Lihat catatan `--entrypoint php` WAJIB di bawah — sama untuk kedua skenario.)

Verifikasi cepat (jalankan SEBELUM & SESUDAH utk buktikan tabel pengembangan tak tersentuh):

```bash
mysql -h sdgs-test-mysql -u sdgs_app -p'sdgs_app_pass' sdgs -e "
SELECT 'tb_news' t, COUNT(*) c FROM tb_news
UNION ALL SELECT 'student_data', COUNT(*) FROM student_data
UNION ALL SELECT 'evidences', COUNT(*) FROM evidences
UNION ALL SELECT 'users', COUNT(*) FROM users"
mysql -h sdgs-test-mysql -u sdgs_app -p'sdgs_app_pass' sdgs -e "SHOW CREATE TABLE tb_news\G" | grep -i "AUTO_INCREMENT\|ispublish_index"
```

Harus: `tb_news` 7 baris + `AUTO_INCREMENT` + `tb_news_ispublish_index` ada; `student_data`/
`evidences`/`users` = angka SAMA PERSIS dgn sebelum §4.4a dijalankan (baris tabel
pengembangan TIDAK BOLEH berubah sama sekali).

#### §4.4b — DB kosong (cadangan/referensi — kemungkinan besar TIDAK berlaku di sini)

Hanya relevan bila §4.4's cek di atas menunjukkan `migrations` benar2 belum ada/kosong (mis.
instalasi baru dari nol yang belum pernah di-migrate sama sekali):

```bash
mysql -h sdgs-test-mysql -u sdgs_app -p'sdgs_app_pass' sdgs < sdgs_20260827_SIAP-IMPORT.sql

mysql -h sdgs-test-mysql -u sdgs_app -p'sdgs_app_pass' sdgs <<'SQL'
CREATE TABLE `migrations` (
  `id` int unsigned NOT NULL AUTO_INCREMENT,
  `migration` varchar(255) NOT NULL,
  `batch` int NOT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
SQL
mysql -h sdgs-test-mysql -u sdgs_app -p'sdgs_app_pass' sdgs < seed_migrations_pre_alter.sql
```

**JANGAN urutkan ulang / lewati langkah seed migrations** — `migrations` kosong memicu
fast-path Laravel "load stored schema" yang MENGHAPUS data yang baru diimpor (bukti empiris
gladi resik WO-SEPT-DB, lihat `RUNBOOK-DB-SEPTEMBER.md` §1). Lanjutkan dgn `php artisan
migrate --force` (perintah sama seperti §4.4a di bawah) — di sini migrate BENAR-BENAR
menerapkan migration (bukan sekadar bukti bersih), termasuk seluruh riwayat sejak 2019 hingga
fix `create_news_tags_table` WO-SEPT-DB.

---

**Penting — `--entrypoint php` WAJIB (berlaku §4.4a maupun §4.4b), bukan sekadar menambahkan
argumen:** ENTRYPOINT image ini (`src/entrypoint.sh`) HARDCODE `exec supervisord` di baris
terakhirnya (TIDAK `exec "$@"`) — argumen apa pun yang ditambahkan setelah nama image (`php
artisan migrate --force` polos tanpa `--entrypoint`) akan **DIABAIKAN DIAM-DIAM**, container
tetap boot supervisord+apache penuh seolah command biasa, migrate TIDAK PERNAH benar2 jalan
(diverifikasi langsung dari isi `entrypoint.sh`, bukan diasumsikan). `--entrypoint php`
melewati skrip itu sepenuhnya. `docker run --rm` (BUKAN `docker exec` ke container compose
yang mungkin belum/masih image v1 tergantung urutan §5) memastikan migration jalan dengan
kode v2 terlepas dari kapan `docker compose up` di §5 benar2 dieksekusi. Aman TANPA mount
volume `storage-data` (sengaja tidak dipasang) karena skeleton `storage/framework/cache/data`
bawaan image (dibuat saat `docker build`) tetap utuh selama tidak ada volume yang menimpanya.

---

## §5. (e) VM — pasang compose + env, jalankan, verifikasi

```bash
mkdir -p ~/handover/gateway/sdgs ~/handover/gateway/global
cp /tmp/sept-deploy/docker-compose.demo.yml ~/handover/gateway/
cp /tmp/sept-deploy/sdgs/.env ~/handover/gateway/sdgs/.env
cp /tmp/sept-deploy/global/global.env ~/handover/gateway/global/global.env
cp /tmp/sept-deploy/global/sub-wcu.env ~/handover/gateway/global/sub-wcu.env
cp /tmp/sept-deploy/global/sub-kerjasama.env ~/handover/gateway/global/sub-kerjasama.env
cp /tmp/sept-deploy/global/sub-alumni.env ~/handover/gateway/global/sub-alumni.env
cp /tmp/sept-deploy/global/sub-inovasi.env ~/handover/gateway/global/sub-inovasi.env

# *** INGAT peringatan di puncak dokumen ini: isi APP_KEY produksi lama di KELIMA
# berkas global/*.env SEBELUM up -- placeholder GANTI-DENGAN-APP_KEY-LAMA-... di tiap
# berkas masih ada persis di titik ini. ***
nano ~/handover/gateway/global/global.env         # + sub-wcu/sub-kerjasama/sub-alumni/sub-inovasi.env

cd ~/handover/gateway
docker network ls | grep sdgsnet   # WAJIB ADA sdgs-center_sdgsnet -- kalau nama beda, edit
                                    # docker-compose.demo.yml bagian networks: name: dulu
docker compose -f docker-compose.demo.yml up -d --force-recreate
docker compose -f docker-compose.demo.yml logs --tail=100
```

`docker logs` harus bersih (tanpa baris error/exception saat 5 app + gateway boot).

### Verifikasi curl (semua lewat gateway, port demo 8090)

```bash
curl -s -o /dev/null -w "/                    -> %{http_code}\n" http://localhost:8090/
curl -s -o /dev/null -w "/sub-wcu             -> %{http_code}\n" http://localhost:8090/sub-wcu
curl -s -o /dev/null -w "/sub-alumni          -> %{http_code}\n" http://localhost:8090/sub-alumni
curl -s -o /dev/null -w "/sub-sdgs            -> %{http_code}\n" http://localhost:8090/sub-sdgs
curl -s -o /dev/null -w "thumbnail berita     -> %{http_code}\n" http://localhost:8090/thumbnail/1787303450.png
curl -s -o /dev/null -w "/assets/...          -> %{http_code}\n" http://localhost:8090/assets/images/unand.png
curl -s -o /dev/null -w "/vendor/...          -> %{http_code}\n" http://localhost:8090/vendor/fontawesome/css/all.min.css
```

Semua harus **200**. `thumbnail berita` memakai nama file nyata (`1787303450.png`, artikel id
455 di `global_2024_20260827.sql`, diverifikasi ada saat WO-SEPT-BERITA-2) — bukti langsung
sdgs-center v2 BENAR membaca `news` dari `global_2024` lewat koneksi kedua DAN gateway
meneruskan `/thumbnail/...` ke app-global dengan benar (dua lapis sekaligus terbukti oleh
satu curl ini). `/assets/...` dan `/vendor/...` memakai path yang sudah diverifikasi persis
saat WO-GATEWAY/WO-GATEWAY-STATIC (ukuran asli 231.131 & 103.009 byte).

Kalau `/sub-sdgs` 200 tapi bagian "Berita Terkini" kosong/beda dari dugaan — cek
`docker compose logs app-sdgs-demo` untuk baris `GlobalNewsService: koneksi/query ke DB
global gagal` (degradasi anggun, BUKAN 500 — tapi berarti `DB_GLOBAL_*`/grant §4.2 belum
benar).

---

## §6. Instruksi untuk Eno (produksi DTI) — TERPISAH, tanpa kredensial literal

Pola identik §1–§5, tiga beda kunci:

1. **Kredensial**: Eno pakai kredensial MySQL produksi miliknya sendiri untuk kelima database
   (`sdgs`, `global_2024`, `wcu`, `kerjasama`, `alumni`, `inovasi`) — BUKAN
   `sdgs_app`/`sdgs_app_pass` dkk. di atas (itu eksplisit dev/demo, FEEDBACK-LOG #46 sudah
   pernah bocor via WA/chat tim internal, JANGAN dipakai di produksi).
2. **Berkas `.env`**: Eno isi sendiri dari template di repo ini —
   `sdgs/.env.example` dan `global/global.env.example` + `global/sub-{wcu,kerjasama,alumni,
   inovasi}.env.example` — SEMUA `APP_KEY` app induk/4 sub WAJIB nilai produksi LAMA
   (dipegang Eno/DTI), sdgs-center boleh generate baru (`php artisan key:generate --show`).
   **WO-SEPT-API-VIRA**: `sub-inovasi.env.example`/`sub-kerjasama.env.example` sekarang JUGA
   py blok `DB_GLOBAL_HOST/PORT/DATABASE/USERNAME/PASSWORD` (kredensial akun `global_app`
   produksi Eno sendiri, BUKAN akun sama dgn demo) — WAJIB diisi, dipakai `GlobalNewsService`
   kedua sub itu baca DB global langsung (pengganti API eksternal mati).
3. **Compose**: `docker-compose.prod.yml` (bukan `.demo.yml`) — `host.docker.internal`
   (bukan container `db`), TANPA `networks: sdgsnet` (bukan menumpang jaringan VM Dev).
   `environment:` app-global sudah py `DB_GLOBAL_HOST: host.docker.internal` proses-lebar
   (tak perlu diisi manual, sudah di compose).

Langkah:
1. `docker pull docker-registry.unand.ac.id:8888/sdgs-center:v3` +
   `docker pull docker-registry.unand.ac.id:8888/global-unand:v3` (image sudah dipush Ardi
   di §3 — Eno TARIK, tidak perlu load tar manual kecuali registry produksi terpisah dari
   yang dipush Ardi, konfirmasi dulu).
2. **BACKUP DULU** `sdgs` & database global produksi (mysqldump, pola sama §4.1) sebelum
   menyentuh apa pun.
3. **GRANT SELECT** user sdgs produksi pada database global produksi (pola sama §4.2, ganti
   nama user/DB sesuai skema produksi DTI). **WO-SEPT-API-VIRA**: akun `global_app` produksi
   yang dipakai sub-inovasi/sub-kerjasama (langkah 2 di atas) BUTUH grant yang SAMA
   (SELECT saja, read-only) — satu akun, dipakai 3 aplikasi (sdgs-center + 2 sub ini).
4. Import 6 dump (pola sama §4.3–§4.4). **`sdgs` produksi HAMPIR PASTI "DB sudah ada"**
   (§4.4a) — cek dulu (`SELECT COUNT(*) FROM sdgs.migrations` thd kredensial produksi Eno
   sendiri): kalau > 0, pakai §4.4a — urutan LENGKAP: SIAP-IMPORT →
   `sdgs_after_import_existing.sql` → `sdgs_after_import_data.sql` (WO-SEPT-FIX-VIRA, WAJIB,
   memulihkan menu "Dashboard SDGs") — **BUKAN** `seed_migrations_pre_alter.sql` — berkas itu
   §4.4b, cadangan DB-kosong yang kemungkinan besar TIDAK berlaku di server produksi yang
   sudah lama jalan. `php artisan migrate --force` via `docker run --rm` sekali-pakai
   (**BUKAN** docker exec ke container yang sedang jalan) baik §4.4a (bukti bersih, harus
   `Nothing to migrate.`) maupun §4.4b (menerapkan migration sungguhan).
5. Taruh `docker-compose.prod.yml` + `sdgs/.env` + `global/*.env` (5 berkas, APP_KEY produksi
   lama terisi) di lokasi kerja Eno di server, `docker compose -f docker-compose.prod.yml up
   -d --force-recreate`.
6. Curl verifikasi (pola sama §5, ganti `localhost:8090` dengan domain/port produksi
   sesungguhnya — TLS diterminasi LB DTI di depan gateway, lihat `conf/default.conf`).

**WAJIB info manual ke tim lain setelah selesai** — tidak ada notifikasi otomatis dari
registry maupun dari deploy ini.
