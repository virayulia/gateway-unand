# WO-SEPT-DEPLOY — paket deploy September dalam SATU siklus

Repo: `gateway-unand/` (compose) + folder `Deployment/Perbaikan Deployment September/`.
Prasyarat: WO-SEPT-GLOBAL (tar global-unand-v2), WO-SEPT-BERITA-2 (tar
sdgs-center-v2), WO-SEPT-DB (dump .gz + SIAP-IMPORT + seed + runbook) selesai.

## Tugas
1. Perbarui `docker-compose.demo.yml` dan `docker-compose.prod.yml` di
   gateway-unand agar sesuai image baru: app-global v2 (bind-mount .env per
   app: global + 4 sub, volume upload per sub sesuai WO-SEPT-GLOBAL), app-sdgs
   v2 (env tambahan DB_GLOBAL_*). Gateway image TIDAK berubah (tetap v1).
   Siapkan 5 file .env demo (kredensial dev literal yang sudah dipakai
   sdgs_app/global_app + 4 kredensial sub dari RUNBOOK-DB) di
   `handover-sept/` siap-scp; untuk Eno cukup .env.example.
2. Grant lintas-DB: user sdgs_app butuh SELECT pada global_2024. Tambahkan ke
   runbook DB (demo: literal; Eno: pakai kredensialnya sendiri).
3. Buat `RUNBOOK-DEPLOY-SEPTEMBER.md` — SATU dokumen, urut, paste-ready,
   tanpa placeholder pada blok yang dijalankan Ardi:
   (a) PowerShell: satu perintah scp untuk SEMUA berkas (2 tar, 6 .gz,
       SIAP-IMPORT, seed, 5 .env demo, 2 compose) ke /tmp VM;
   (b) VM GATE: ls -lh dengan ukuran yang diharapkan per berkas;
   (c) VM: docker load 2 tar, tag v2 + latest, push 4 tag, curl tags/list;
   (d) VM: BACKUP DULU db sdgs & global produksi-demo (mysqldump ke
       ~/backup-sept/), baru runbook DB (create db/user/grant, import 6 dump,
       urutan sdgs: import -> seed migrations -> migrate via container);
   (e) VM: taruh compose+env di ~/handover/gateway, up -d --force-recreate,
       daftar curl verifikasi (/, /sub-wcu, /sub-alumni, /sub-sdgs, thumbnail
       berita, /assets/..., /vendor/...);
   (f) bagian terpisah "Instruksi untuk Eno" (pull 2 image v2, compose baru,
       .env per app, import DB dengan backup dulu, grant lintas-DB).
4. Manifest transfer: tabel nama berkas + ukuran byte persis.
5. Commit gateway-unand.

## DoD
- Runbook lengkap + manifest; compose diverifikasi `docker compose config`
  valid untuk demo dan prod.
