# WO-GATEWAY-STATIC — Routing prefix statis tambahan milik SDGs

Repo: `gateway-unand/` (HEAD saat ini 65f54b5). Konteks: verifikasi visual demo
(10.250.30.73:8090/sub-sdgs) menemukan `/gambar/slider/sgds.jpg` masih 404 karena
halaman SDGs mereferensikan beberapa prefix ROOT selain `/assets/`, dan gateway
mengarahkannya ke app-global.

## Tugas

### 1. conf/default.conf — tambah routing ke app-sdgs
Prefix berikut diarahkan ke `http://app-sdgs:80` dengan header persis sama seperti
blok `location /assets/` yang sudah ada (Host $http_host, X-Forwarded-Proto $fwd_proto, dst.):

- `/gambar/`
- `/vendor/`
- `/document/`
- `/download/`
- `/file/`

Dasar (sudah diverifikasi dari `sdgs-center/public/` dan grep views):
- sdgs public/ punya: assets, document, download, file, gambar, images, vendor
- global public/ punya: api, dokumen, hot, images, template, thumbnail
- Satu-satunya irisan = `images`. **JANGAN alihkan `/images/`** — file yang dipakai
  SDGs (icon_sdgs.png, Branding International UNAND.png) terbukti ada juga di
  global/public/images dan tampil normal. Tulis catatan ini sebagai komentar di conf.

### 2. Rebuild + verifikasi routing
- Build ulang image `unand-gateway:v1`.
- Verifikasi dengan metode dummy-backend MARKER yang sama seperti WO sebelumnya:
  untuk TIAP prefix baru (`/gambar/x`, `/vendor/x`, `/document/x`, `/download/x`,
  `/file/x`) pastikan jatuh ke marker app-sdgs; regresi: `/` -> app-global,
  `/sub-sdgs` -> app-sdgs, `/assets/x` -> app-sdgs, `/images/x` -> app-global.
- `docker save -o "$env:TEMP\unand-gateway-v1.tar" unand-gateway:v1` (timpa yang lama).
  Laporkan ukuran byte tar baru.

### 3. Commit
- Commit conf + (bila perlu) update PUSH-REGISTRY-GATEWAY.md yang menyebut daftar location.
- Jangan sentuh image aplikasi (sdgs-center / global-unand).

## Definition of Done
- 5 prefix baru terbukti ke app-sdgs via MARKER, 4 regresi tetap benar.
- Tar baru di %TEMP% dengan ukuran dilaporkan.
- Commit hash dilaporkan.
