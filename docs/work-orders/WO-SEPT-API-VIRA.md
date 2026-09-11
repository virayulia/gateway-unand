# WO-SEPT-API-VIRA — terapkan perbaikan API berita Vira (sub-inovasi & sub-kerjasama) + cek .env sub-alumni

Sumber dari klien: `PerbaikanApiBerita/` (root folder SDGs) — berisi file pengganti/
tambahan + instruksi dari Vira untuk sub-inovasi dan sub-kerjasama (perbaikan
pemanggilan API berita-unand.mediatamaweb.co.id yang selama ini 500), dan `.env`
sub-alumni versi Vira (berisi konfigurasi mail & Mailchimp).

Konteks: produksi global.unand.ac.id = stack VM Dev (~/handover/gateway,
docker-compose.demo.yml) memakai global-unand:v2 dari repo `global-unand/` kita.
Vira tidak memegang source terbaru; kita yang memegang. Perubahan ini milik
klien — tugas kita menerapkan apa adanya, bukan mendesain ulang.

## Tugas — repo `global-unand/` → image `global-unand:v3`
1. Baca instruksi Vira di folder itu. Buat daftar: file mana diganti, mana
   ditambah, di sub mana. Terapkan PERSIS sesuai instruksinya ke
   `sub-inovasi/` dan `sub-kerjasama/`. Sebelum menimpa, `git diff` tiap file
   yang diganti dan laporkan ringkasannya (agar perubahan lain di source
   terbaru tidak hilang — kekhawatiran Vira). Kalau ada konflik nyata
   (file tujuan berbeda dari yang Vira asumsikan), JANGAN tebak: laporkan
   dan berhenti di file itu.
2. Kalau perubahan Vira membutuhkan variabel `.env` baru (mis. URL/API key),
   catat nama variabelnya (tanpa nilai) untuk ditambahkan ke env di VM.
3. Build `global-unand:v3` (aturan layer < 300 MB tetap berlaku — pola
   WO-SEPT-LAYER), smoke via container dengan DB lokal: `/sub-inovasi/` dan
   `/sub-kerjasama/` harus 200 (sebelumnya 500), plus regresi `/`, `/sub-wcu/`,
   `/sub-alumni/` 200. Kalau API vendor masih tidak bisa dihubungi dari lokal,
   laporkan status yang dihasilkan dan alasannya — jangan menyatakan lolos.
4. `docker save -o "$env:TEMP\global-unand-v3.tar"`, laporkan byte. Commit.
5. Perbarui compose demo+prod di gateway-unand ke `global-unand:v3`. Commit.

## Tugas — .env sub-alumni (jangan commit nilai rahasia)
6. Bandingkan `.env` sub-alumni dari Vira dengan `gateway-unand/handover-sept/
   global/sub-alumni.env` dan `.env.example`-nya: laporkan KUNCI yang ada di
   versi Vira tapi tidak ada di kita (mail, Mailchimp, dll.) dan sebaliknya.
   Hasilkan `sub-alumni.env` gabungan untuk VM: nilai DB/APP_URL/ASSET_URL
   milik kita + kunci mail/Mailchimp dari Vira. Simpan HANYA di
   `handover-sept/` (gitignored). Nilai rahasia tidak boleh muncul di laporan
   maupun di commit.

## DoD
- Daftar file diterapkan + ringkasan diff; smoke bukti; tar v3 + byte + commit.
- Laporan perbandingan kunci .env sub-alumni + file gabungan siap-scp.
