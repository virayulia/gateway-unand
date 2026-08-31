# PUSH-REGISTRY-GATEWAY — muat, tag, dan push image `unand-gateway` (WO-GATEWAY)

Status: **image teruji lokal (lihat "Bukti uji lokal" di bawah) — push registry BELUM
dijalankan, menunggu Ardi.** Laptop dev tidak punya rute jaringan ke
`docker-registry.unand.ac.id:8888` — **push HARUS dari VM** (sama seperti dua image
aplikasi sebelumnya), bukan dari laptop ini.

Tar image sudah dibungkus: `%TEMP%\unand-gateway-v1.tar` (~26 MB, `docker save`).

---

## 1. Pindahkan tar ke VM & muat

```bash
# di VM (setelah tar disalin ke sana, mis. scp/MobaXterm):
docker load -i unand-gateway-v1.tar
docker images unand-gateway   # konfirmasi image v1 termuat
```

## 2. Tag untuk registry

```bash
docker tag unand-gateway:v1 docker-registry.unand.ac.id:8888/unand-gateway:v1
docker tag unand-gateway:v1 docker-registry.unand.ac.id:8888/unand-gateway:latest
```

## 3. Push (DARI VM)

```bash
docker push docker-registry.unand.ac.id:8888/unand-gateway:v1
docker push docker-registry.unand.ac.id:8888/unand-gateway:latest
```

**Bila push ditolak** `http: server gave HTTP response to HTTPS client` — sama seperti dua
image sebelumnya: tambahkan `"insecure-registries": ["docker-registry.unand.ac.id:8888"]`
ke konfigurasi Docker daemon di VM tersebut, restart Docker, ulangi.

## 4. Jalankan stack lengkap di VM tujuan

```bash
cd gateway-unand   # struktur folder ini (git clone/pull) harus ada di VM
cp sdgs/.env.example sdgs/.env      # isi nilai sungguhan
cp global/.env.example global/.env  # PENTING: APP_KEY situs induk = kunci produksi LAMA
docker compose -f docker-compose.prod.yml up -d      # server DTI (produksi)
# ATAU, di VM Dev 10.250.30.73:
docker compose -f docker-compose.demo.yml up -d      # menumpang jaringan+MySQL dev yang ada
```

## 5. Seed volume assets sdgs-center (WAJIB sekali di awal deploy)

Temuan produksi 29/8: sdgs-center menyimpan upload CMS (thumbnail berita dst.) di
`public/assets` — volume `sdgs-assets-data` (prod) / `sdgs-assets-data-demo` (demo) baru
ditambahkan compose ini untuk itu (kelalaian compose sebelumnya). Volume baru = **kosong**
saat pertama `up` — wajib diisi dari `assets-sdgs.tar.gz` (disiapkan Ardi/DTI dari server
produksi lama — **belum ada berkasnya di sesi ini**, jangan ditebak/dibuat isinya). Tidak
perlu image apa pun dibangun ulang — ekstrak langsung ke volume lewat container sekali-pakai:

```bash
# Nama volume asli DIPREFIKS nama folder compose project -- verifikasi dulu, JANGAN tebak:
docker volume ls | grep sdgs-assets-data
# Bila project dijalankan dari folder bernama persis "gateway-unand" (default git clone),
# namanya:  gateway-unand_sdgs-assets-data       (prod)
#           gateway-unand_sdgs-assets-data-demo  (demo)

# assets-sdgs.tar.gz ditaruh di folder gateway-unand/ (working dir compose) di VM, lalu:
docker run --rm \
  -v gateway-unand_sdgs-assets-data:/target \
  -v "$(pwd)":/backup:ro \
  alpine sh -c "tar xzf /backup/assets-sdgs.tar.gz -C /target"
# ganti nama volume sesuai hasil `docker volume ls` bila project name berbeda,
# atau tambah suffix -demo utk docker-compose.demo.yml.

# Verifikasi isi (harus ADA file, bukan direktori kosong):
docker run --rm -v gateway-unand_sdgs-assets-data:/check alpine ls -la /check | head -20
```

Tidak perlu restart `app-sdgs` — volume named Docker adalah direktori host biasa; konten yang
ditambahkan lewat container sekali-pakai di atas langsung terlihat oleh container yang sedang
jalan, tanpa restart. `alpine` di atas murni alat ekstraksi sekali-pakai (image publik
generik) — BUKAN salah satu dari 3 image yang dilarang dibangun ulang (gateway/sdgs-center/
global-unand); tidak ada image aplikasi yang disentuh oleh langkah ini.

**WAJIB info manual ke DTI/Eno setelah push** — produksi tidak dapat notifikasi otomatis
dari registry.

---

## Catatan arsitektur & keputusan

**Dua image aplikasi TIDAK dibangun ulang, TIDAK berubah** — `docker-compose.prod.yml`/
`.demo.yml` hanya MEMAKAI (`image:`) `docker-registry.unand.ac.id:8888/sdgs-center:v1` dan
`.../global-unand:v1` yang SUDAH ada, dipush terpisah sebelumnya. Gateway ini murni jalur
masuk bersama (satu port keluar, permintaan Eno) — bukan penggabungan aplikasi.

**Penyimpangan dari draf WO, ditemukan & diperbaiki saat Uji Lokal**: `proxy_set_header
Host $host` (spesifikasi awal) diganti **`Host $http_host`**. `$host` nginx SENGAJA membuang
bagian `:port` dari Host request (perilaku terdokumentasi, bukan bug nginx) — pada port
NON-standar (8090, dipakai baik prod default maupun demo), ini membuat redirect Laravel
pasca-aksi (mis. setelah login) kehilangan port (`http://localhost/...` alih-alih
`http://localhost:8090/...`), yang akan gagal diikuti browser (tak ada apa pun di port 80).
`$http_host` mempertahankan port apa adanya dari klien, aman di kedua skenario (port
standar 80/443 di belakang LB produksi, ATAU port non-standar 8090 demo). Dibuktikan
langsung: redirect login SDGs lewat gateway port 8090 diperiksa SEBELUM (`http://localhost/
sub-sdgs/access/home`, salah) dan SESUDAH (`http://localhost:8090/sub-sdgs/access/home`,
benar) perbaikan.

**Digest dua image aplikasi** — WO menyebut digest acuan `2dc4927f`/`f97fbf15`; digest lokal
yang sebenarnya ada di mesin ini SAAT WO ini dikerjakan: `sdgs-center:v1` =
`sha256:3676348d...`, `global-unand:v1` = `sha256:8677c91b...` (lihat laporan sesi utk ID
lengkap). **Tidak cocok dengan nilai di WO** — sudah diperiksa lewat image ID, RepoDigests,
dan digest layer, tidak ada yg cocok dgn pola manapun. Kedua image TIDAK disentuh/dibangun
ulang sama sekali sesi ini (satu-satunya jaminan yang bisa saya pastikan langsung); mohon
Ardi konfirmasi ulang nilai `2dc4927f`/`f97fbf15` berasal dari mana — kemungkinan dicatat
dari proses/mesin lain (mis. pasca-push nanti, atau build percobaan terpisah).

**Volume `sdgs-assets-data` (patch 29/8, temuan produksi)** — WO-GATEWAY awal hanya memberi
`sdgs-storage-data` (Laravel `storage/`) untuk app-sdgs; luput bahwa sdgs-center juga
menyimpan upload CMS (thumbnail berita dst.) langsung di `public/assets`, path terpisah yang
tidak tercakup `storage/`. Tanpa volume ini, upload CMS hilang tiap kali container app-sdgs
diganti (redeploy/update image). Ditambahkan di kedua compose (`docker-compose.prod.yml` /
`.demo.yml`), TIDAK mengubah image sdgs-center sama sekali — murni penambahan mount volume.
Perlu diseed sekali dari `assets-sdgs.tar.gz` sebelum go-live, lihat §5 di atas.

**Prefix statis tambahan (WO-GATEWAY-STATIC, temuan verifikasi visual demo 31/8)** — selain
`/sub-sdgs` dan `/assets/`, halaman SDGs juga mereferensikan `/gambar/`, `/vendor/`,
`/document/`, `/download/`, `/file/` di ROOT (bukan berprefix `/sub-sdgs`) — kelimanya kini
diarahkan ke `app-sdgs`, header sama persis dengan `/assets/`. Basis: perbandingan isi
`sdgs-center/public/` vs `global-unand`'s public/ — satu-satunya nama folder yang beririsan
adalah `images`, dan **`/images/` SENGAJA TIDAK dialihkan** — berkas yang dipakai SDGs
(icon_sdgs.png, Branding International UNAND.png) juga ada di `global/public/images` dan
terbukti tampil normal lewat `app-global`; mengalihkannya berisiko 404 sebaliknya untuk
halaman global yang memang minta ke sana. Diverifikasi via metode dummy-backend MARKER yang
sama seperti `/assets/`: kelima prefix baru terbukti ke app-sdgs, dan 4 kasus regresi
(`/`, `/sub-sdgs`, `/assets/`, `/images/`) tetap benar setelah perubahan.

---

## Bukti uji lokal (WO-GATEWAY, dijalankan Cowork 29/8)

Stack penuh dijalankan via `docker-compose.prod.yml` (image aplikasi DI-TAG ULANG lokal ke
nama registry-nya semata-mata supaya compose menemukannya tanpa perlu pull -- BUKAN
build ulang, ID image identik sebelum/sesudah tag, dikonfirmasi `docker inspect`) + override
uji (gitignored, tidak ikut commit) yang HANYA mengganti target MySQL & jaringan uji --
`docker-compose.prod.yml` yang di-commit sendiri tidak disentuh. MySQL uji: satu container
sementara berisi DUA database (`sdgs` dari dump lokal developer, `global_2024` dari
`Finalisasi/global_2024_20260827.sql` -- dump yang benar). Semua curl dijalankan dari folder
scratch di luar repo manapun.

| Langkah | Hasil |
|---|---|
| `curl /` (global, lewat gateway) | 200 |
| `curl /sub-sdgs` (SDGs, lewat gateway) | 200 |
| Login SDGs lewat gateway → dashboard | 302 → 200, konten dashboard termuat |
| Upload evidence kecil lewat gateway | 302 (sukses), baris terverifikasi ada di DB, `client_max_body_size 25m` tidak menolak |
| `X-Forwarded-Proto: https` (kedua app) | Asset URL lokal jadi **https**, tanpa jejak `http://` |
| Tanpa header (kedua app) | Asset URL lokal tetap **http** (demo tetap sehat) |
| `docker logs` (gateway + kedua app) | Bersih -- semua request 200/302 wajar, nol error |

**Tidak diuji di sini**: sertifikat HTTPS/LB DTI sungguhan, jaringan `sdgs-center_sdgsnet`
di VM Dev (perlu diverifikasi Ardi langsung di VM sebelum `docker-compose.demo.yml`
dijalankan di sana -- lihat catatan di file itu).
