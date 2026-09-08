# WO-SEPT-FIX-VIRA — 5 temuan Vira di produksi (FEEDBACK #48, 8 Sep)

Produksi global.unand.ac.id sudah memakai sdgs-center:v2 + global-unand:v2 (Eno).
Vira melaporkan 5 hal. Empat di antaranya cacat/konsekuensi kode & prosedur kita
(dikerjakan di sini); satu konfigurasi env sub-alumni (cukup instruksi ke Eno).

## Repo `sdgs-center/` — target image `sdgs-center:v3`

### 1. Link & gambar RELATIF salah resolve di bawah prefix /sub-sdgs
Bukti dari view saat ini:
- `home.blade.php` baris 77/95/113: `href="news/category/{{ $d->id }}"` → di
  `/sub-sdgs` resolve ke `/news/category/1` (root, 404 di produksi).
- `home.blade.php` 71/89/107/122 dan `news/categorylist.blade.php` 17/26/35/40:
  `src="assets/sdgs-knowledge/..."` → di `/sub-sdgs` kebetulan jadi `/assets/...`
  (lolos via gateway), tapi di `/sub-sdgs/news` jadi `/sub-sdgs/assets/...` → 404.
  Ini persis yang Vira lihat: "kode sama, di home muncul, di /news tidak".
Tugas: SAPU SEMUA path relatif di view publik (`resources/views/home/**`) —
href, src, action, url di JS inline — ganti ke helper Laravel (`url()`, `route()`,
`asset()`) sehingga selalu absolut/root-benar. Verifikasi APP_URL/ASSET_URL
produksi (`https://global.unand.ac.id/sub-sdgs`) menghasilkan
`/sub-sdgs/news/category/1` dan gambar `/assets/...` atau `/sub-sdgs/assets/...`
yang keduanya terlayani (gateway sudah meneruskan `/assets/` ke app-sdgs;
`/sub-sdgs/assets/...` harus terlayani statis oleh Apache app-sdgs — cek, dan
kalau perlu tambahkan penanganan di app, BUKAN di gateway).
Uji: buka halaman `/sub-sdgs`, `/sub-sdgs/news`, `/sub-sdgs/news/category/4`,
detail berita — nol gambar rusak, semua link internal berawalan `/sub-sdgs/`.
Tambahkan test Playwright yang mengunci: tidak ada `href`/`src` relatif tanpa
`/` di halaman publik.

### 2. "Berita Terkini/Populer" harus KATEGORI SDGs saja
Fakta dari dump global_2024: tabel `kategoris` id 7 = 'SDGs' (1 WCU, 2 Alumni,
3 Hilirisasi Riset, 4 Kerja Sama, 8 Direktorat). `GlobalNewsService::baseQuery`
saat ini hanya menyaring `JSON_LENGTH(tags) > 0` → berita kategori lain yang
kebetulan bertag SDG ikut tampil. Permintaan Vira: home (terkini + populer)
hanya berita `id_kategori` = kategori 'SDGs'.
Tugas: tambahkan filter kategori pada recent/popular (cari id dari `kategoris`
by nama 'SDGs', cache; fallback env `GLOBAL_NEWS_CATEGORY_ID`). Halaman per-SDG
(bySdgTag) Vira nyatakan SUDAH sesuai — jangan diubah kecuali diperlukan agar
konsisten (putuskan dengan data: hitung berapa berita bertag SDG yang bukan
kategori 7; laporkan angkanya).
Uji terhadap dump global asli: daftar terkini di home hanya kategori 7.

### 3. Menu "Dashboard SDGs" hilang setelah penyegaran DB
Sebab: tb_navbar dari dump Vira (17 baris) tidak memuat baris yang kita tambah
saat pengembangan: `(21,NULL,'Dashboard SDGs','/dashboard','2026-07-12 14:32:59',NULL)`
(ada di dump produksi kita `deploy/project-dev/sdgs-produksi-20260827.sql.gz`).
Tugas: (a) buat `sdgs_after_import_data.sql` idempoten (INSERT ... ON DUPLICATE
KEY / cek dulu) untuk baris ini; (b) AUDIT SISTEMATIS: diff DATA 15 tabel legacy
antara dump produksi kita vs dump Vira — baris apa lagi yang kita tambah/ubah
selama pengembangan (tb_setting? tb_slider? tb_pages? tb_knowledge?) dan
sekarang hilang di produksi. Laporkan daftarnya, masukkan yang memang milik
pengembangan ke skrip yang sama. Jalankan di lokal terhadap DB hasil gladi
resik WO-SEPT-DB-2, verifikasi menu muncul.
Perbarui RUNBOOK-DEPLOY-SEPTEMBER §4.4a + §6: langkah data-fix ini WAJIB
setelah `sdgs_after_import_existing.sql`.

### 4. Build
- Suite penuh hijau; build `sdgs-center:v3`; smoke di container (halaman di
  atas 200 tanpa gambar rusak); `docker save -o "$env:TEMP\sdgs-center-v3.tar"`;
  laporkan ukuran byte + commit.

## Repo `gateway-unand/` — hanya template env (poin 5 Vira)
sub-alumni (dan sub lain) memuat aset dari `/assets/css/...` di root → gateway
mengarahkan `/assets/` ke app-sdgs → 404. Di server lama tiap sub punya
`ASSET_URL=/sub-<nama>` di .env (bukti: snapshot `.env` sub-wcu/sub-sdgs);
`.env.example` sub-* kita dan `handover-sept/global/*.env` TIDAK memuatnya.
Tugas: tambahkan `ASSET_URL=/sub-wcu|/sub-kerjasama|/sub-alumni|/sub-inovasi`
ke 4 `.env.example` + 4 env demo; verifikasi di compose demo lokal bahwa
`/sub-alumni/` memuat CSS dari `/sub-alumni/assets/...`. Commit.

## DoD
- Bukti 4 halaman SDGs tanpa gambar rusak & link berawalan /sub-sdgs/.
- Home hanya kategori SDGs (bukti hitungan).
- Skrip data-fix + laporan audit data legacy.
- Tar v3 + ukuran + commit; env template sub ber-ASSET_URL + commit.
