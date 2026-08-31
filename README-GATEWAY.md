# unand-gateway — satu pintu masuk untuk 2 aplikasi Unand

## Alur

Satu container `gateway` (nginx) menerima SEMUA trafik di satu port publik, lalu meneruskan
berdasar path: `/sub-sdgs/*` → container `app-sdgs` (SDGs Center), path lain (`/*`) →
container `app-global` (situs induk global.unand.ac.id). Beberapa prefix statis ROOT yang
dipakai halaman SDGs (`/assets/`, `/gambar/`, `/vendor/`, `/document/`, `/download/`,
`/file/`) juga diarahkan ke `app-sdgs` — bukan Laravel routing, murni berkas statis di
`public/` app-sdgs yang direferensikan tanpa prefix `/sub-sdgs` (lihat komentar di
`conf/default.conf`). Satu prefix yang SENGAJA tidak dialihkan: `/images/` — dipakai kedua
aplikasi, tetap ke `app-global` (lihat catatan di conf). Kedua aplikasi TETAP dua image dan
dua container terpisah (arsitektur yang sudah disetujui Eno) — gateway ini murni jalur masuk
bersama, bukan penggabungan aplikasi. TLS diterminasi oleh load balancer DTI di depan gateway;
gateway sendiri hanya bicara HTTP polos ke dalam, dan meneruskan header `X-Forwarded-Proto`
apa adanya dari LB supaya kedua aplikasi tahu skema asli permintaan (link/asset yang mereka
buat tetap `https`).

## Menjalankan

**Produksi (server DTI, image dari registry):**
```bash
cd gateway-unand
cp sdgs/.env.example sdgs/.env      # isi nilai sungguhan -- lihat komentar di dalamnya
cp global/.env.example global/.env  # PENTING: APP_KEY situs induk = kunci produksi LAMA, jangan generate baru
docker compose -f docker-compose.prod.yml up -d
docker compose -f docker-compose.prod.yml logs -f   # pastikan bersih, lalu Ctrl-C
```
Port keluar default `8090` (host) — ganti dengan env `GATEWAY_PORT` bila DTI minta port lain:
`GATEWAY_PORT=9000 docker compose -f docker-compose.prod.yml up -d`.

**WAJIB sekali di awal deploy** — seed volume `sdgs-assets-data` (upload CMS sdgs-center,
mis. thumbnail berita) dari `assets-sdgs.tar.gz`, lihat prosedur di PUSH-REGISTRY-GATEWAY.md
§"Seed volume assets sdgs-center". Tanpa ini, upload CMS lama tidak muncul sampai diseed.

**Demo (VM Dev 10.250.30.73, menumpang jaringan+MySQL dev yang sudah ada):**
```bash
cd gateway-unand
docker network ls | grep sdgsnet   # verifikasi nama jaringan -- lihat catatan di file compose
cp sdgs/.env.example sdgs/.env && cp global/.env.example global/.env   # isi nilai
docker compose -f docker-compose.demo.yml up -d
```
Port tetap `8090`. Menggantikan demo lama `sdgs-demo`/`global-demo` di VM — Ardi yang
mematikan stack lama saat gelar demo baru ini (tidak dilakukan otomatis oleh compose ini).
Seed `sdgs-assets-data-demo` juga berlaku di sini — sama, lihat PUSH-REGISTRY-GATEWAY.md.

## Catatan untuk Eno / DTI

- **Domain produksi cukup diarahkan ke satu port** — port gateway ini (`8090` default, bebas
  diganti via `GATEWAY_PORT`, atau petakan ulang saat publish di LB kalian). Tidak perlu
  membuka/meneruskan port aplikasi lain — `app-sdgs` dan `app-global` tidak mem-publish port
  sama sekali, hanya bisa dijangkau lewat gateway.
- **TLS ada di sisi kalian (LB DTI)**, bukan di gateway ini. Gateway menerima HTTP polos dari
  LB dan mempercayai header `X-Forwarded-Proto` yang LB kirim — pastikan LB memang mengirim
  header itu (`https` saat klien asli pakai HTTPS) supaya aplikasi di belakang membuat
  link/asset dengan skema yang benar.
- **Port bebas diganti** kapan pun tanpa membangun ulang image — cukup ubah `GATEWAY_PORT`
  (prod) atau baris `ports:` (demo) lalu `docker compose up -d` ulang.
