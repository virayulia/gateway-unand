# WO-SEPT-DB-2 — langkah sdgs untuk DATABASE YANG SUDAH ADA (demo & produksi)

Konteks: §4.4 RUNBOOK-DEPLOY-SEPTEMBER (CREATE TABLE migrations + seed 14 baris +
migrate) diuji pada DB kosong. Di VM demo DAN produksi Eno, database `sdgs`
SUDAH berisi: tabel `migrations` lengkap (semua migrasi tercatat) + ~35 tabel
pengembangan berisi data nyata. Skenario itu belum pernah diuji dan runbook
akan gagal/salah di sana.

## Tugas
1. Buat prosedur untuk DB yang sudah ada:
   import `sdgs_20260827_SIAP-IMPORT.sql` (15 tabel legacy DROP+CREATE) →
   lalu HANYA migrasi yang mengubah tabel legacy itu (ALTER tb_news
   AUTO_INCREMENT+index, index tb_statistic, dan apa pun yang lain yang
   menyentuh 15 tabel tsb.) dijalankan ulang. Pilih salah satu, yang paling
   aman & teruji:
   (a) `sdgs_after_import_existing.sql` berisi `DELETE FROM migrations WHERE
       migration IN (...)` untuk migrasi yang harus diulang, lalu `php artisan
       migrate --force` menjalankan hanya itu; atau
   (b) `sdgs_after_import_existing.sql` berisi ALTER-nya langsung (idempotent).
2. UJI pada replika kondisi nyata: DB uji = dump produksi kita
   (`sdgs-produksi-20260827.sql.gz` di deploy/project-dev — 59 tabel, migrations
   penuh) → import SIAP-IMPORT → prosedur baru → `migrate` bersih → verifikasi
   tb_news 7 baris + AUTO_INCREMENT, tb_statistic index, tabel pengembangan &
   datanya UTUH (hitung baris beberapa tabel sebelum/sesudah), users RBAC utuh,
   smoke aplikasi 200.
3. Perbarui RUNBOOK-DEPLOY-SEPTEMBER §4.4 dan bagian Eno §6: bedakan jelas
   "DB kosong" vs "DB sudah ada" — yang berlaku untuk demo & produksi adalah
   "sudah ada". Taruh file SQL baru di folder Perbaikan Deployment September.
4. Commit gateway-unand (+ sdgs-center bila ada perubahan).

## DoD
- Bukti uji replika: baris tabel pengembangan sebelum == sesudah; tb_news
  segar 7 baris dengan AUTO_INCREMENT; migrate bersih.
- File SQL baru + runbook diperbarui + commit.
