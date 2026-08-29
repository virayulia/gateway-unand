# WO-GATEWAY — container gateway satu-pintu (/ → global, /sub-sdgs → sdgs) + push registry

Status: **URGEN** | Dibuat: 29 Agu 2026 | Sumber: permintaan Eno (DTI) via WA 29/8 10:02–11:01:
domain produksi hanya bisa menunjuk SATU port; minta "1 port keluar" dan reverse proxy ada di
sisi kita, di-push ke registry. Arsitektur 2 aplikasi = 2 container SUDAH DISETUJUI Eno;
gateway ini pelengkapnya, BUKAN penggabungan aplikasi.

## Yang dibangun — folder baru `gateway-unand/` (root SDGs), git init

1. **Image `unand-gateway`** — `nginx:alpine`, config di-COPY (bukan volume):
   - `map $http_x_forwarded_proto $fwd_proto { "" $scheme; default $http_x_forwarded_proto; }`
     → header X-Forwarded-Proto DITERUSKAN bila sudah ada (TLS diterminasi LB DTI di depan),
     fallback $scheme bila akses langsung (demo dev via http://IP:port). JANGAN hardcode "https"
     — itu merusak demo http, dan jangan pakai $scheme polos — itu merusak produksi di belakang LB.
   - `server { listen 80; client_max_body_size 25m;` (evidence SDGs sampai ~20M lewat gateway ini!)
   - `location /sub-sdgs { proxy_pass http://app-sdgs:80; }` — TANPA rewrite (app memang hidup di /sub-sdgs)
   - `location / { proxy_pass http://app-global:80; }`
   - proxy_set_header: Host $host · X-Real-IP · X-Forwarded-For · X-Forwarded-Proto $fwd_proto
   - `proxy_read_timeout 120s` (export Excel besar), akses log ke stdout.
2. **`docker-compose.prod.yml`** (untuk Eno): 3 service —
   `gateway` (image registry, `"${GATEWAY_PORT:-8090}:80"`, satu-satunya yang publish port) ·
   `app-sdgs` (image `docker-registry.unand.ac.id:8888/sdgs-center:v1`, .env via volume ro,
   volume storage, TANPA ports, `extra_hosts: host.docker.internal:host-gateway`, DB_HOST=host.docker.internal) ·
   `app-global` (image global-unand:v1, .env + 3 volume konten, TANPA ports, extra_hosts sama).
3. **`docker-compose.demo.yml`** (untuk VM Dev 10.250.30.73): sama, tapi network eksternal
   `sdgs-center_sdgsnet` (verifikasi nama via `docker network ls`) dan DB_HOST=db — menumpang
   MySQL container dev yang ada. Port gateway demo: **8090**.
4. **README-GATEWAY.md**: diagram alur 1 paragraf + perintah jalankan + catatan untuk Eno
   (domain → port gateway; TLS di LB mereka; port bebas diganti).

## Uji lokal (WAJIB sebelum diserahkan)
Full stack via compose demo di laptop (MySQL uji lokal): `curl /` = halaman global 200 ·
`curl /sub-sdgs` = halaman SDGs 200 · login SDGs LEWAT GATEWAY (bukan port langsung) sampai
dashboard · satu upload evidence kecil lewat gateway (uji client_max_body_size) · kirim request
ber-header `X-Forwarded-Proto: https` → periksa HTML respon memuat asset URL https (bukti
passthrough + TrustProxies bekerja) · tanpa header → URL http (demo tetap sehat).

## Serah
Bungkus image: `docker save -o %TEMP%\unand-gateway-v1.tar unand-gateway:v1` + PUSH-REGISTRY-GATEWAY.md
(tag `docker-registry.unand.ac.id:8888/unand-gateway:v1` + `:latest`; push DARI VM seperti dua
image sebelumnya — laptop tidak punya rute ke registry). Compose + README ikut ke ~/handover/gateway/.
JANGAN push git/ registry sendiri; berhenti setelah uji lokal hijau + tar siap — lapor ke Ardi.

## Batasan
Dua image aplikasi TIDAK dibangun ulang dan TIDAK berubah (digest tetap 2dc4927f/f97fbf15) —
yang baru HANYA gateway. Jangan tergoda menyatukan aplikasi. Demo lama sdgs-demo/global-demo
di VM akan digantikan stack ini (dimatikan oleh Ardi saat gelar demo baru).
