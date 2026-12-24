# Simulasi satu mobil FS01 dan cabang F1 V14

[Kembali ke GRID 08](README.md) · Panduan mode solo untuk MATLAB R2025b

Versi 3 memasang lingkungan GRID 08 pada Explorer dan jendela MATLAB GP. Pemutar HTML solo mempertahankan sirkuit generasi kedua. Foto di bawah berasal dari versi sebelumnya.

FS01 memakai satu motor listrik belakang, diferensial terbuka, reduksi 2,00 dan baterai 230 Ah dari template. Versi ini menghubungkan bodi, livery dan lingkungan sirkuit dari proyek F1 dengan FS01. Rig kemudi F1 V14 tetap berdiri sendiri.

![Render bodi dan lingkungan proyek di Blender](docs/FS01_GrandPrix.png)

*Render Blender dari aset proyek. Kualitas pencahayaan dan tampilan roda berbeda antarperender.*

## Mulai dari visual

Buka [race/GrandPrix.html](race/GrandPrix.html) di peramban lokal dan tekan **Putar**. Halaman berisi satu putaran demo, peta, kecepatan, torsi, SOC, daya, pedal dan sudut roda. Pilih kamera di menu atau tekan **C**. Gunakan spasi untuk jeda, geser waktu atau pilih kecepatan 0,25–4×. Dengan WebGL 2 nonaktif, pemutar menyediakan peta 2D. Berkas diproses secara lokal.

Untuk melihat hasil simulasi sendiri, pilih **Buka CSV** dan ambil `RACE.csv` atau `SMOKE.csv` dari folder hasil. Pertahankan nama file kasus supaya pemutar mengenali lintasannya. Tombol **Demo** memuat ulang contoh numerik. 

## Simulasi di MATLAB

1. Ekstrak ke lokasi baru, misalnya `C:\FS3\`. Biarkan arsip di dalam `source` tetap terkompresi. Versi ini sudah menyertakan koreksi SOC. Hindari menerapkan patch v1 atau menyalin folder `work` lama.
2. Buka sesi MATLAB R2025b baru. Pilih `C:\FS3\FormulaLab` sebagai **Current Folder**. Periksa `which START_FS -all` jika beberapa versi pernah dipasang. Hindari penambahan semua subfolder secara rekursif karena beberapa proyek menggunakan nama model yang sama.
3. Jalankan uji berikut. Pada awal sesi, peluncur membuat salinan kerja sendiri, membangun pustaka, memasang penggerak dan memperbarui diagram.

```matlab
report = START_FS;
report.runs.SMOKE.driveChecks
report.runs.SMOKE.failedChecks
```

Jika uji empat detik lulus, jalankan Hockenheim F dengan pengemudi closed loop dan putar ulang hasilnya.

```matlab
race = START_FS('RACE');
START_FS('REPLAY',race.runs.RACE.csv);
```

Di jendela **FormulaLab | FS01 Grand Prix**, pilih Front 3/4, Chase, Cockpit, Top, Trackside atau Orbit. **C** mengganti kamera. Laju tampilan langsung mengikuti kemampuan komputer dan solver. Penutupan jendela visual tidak meminta simulasi berhenti. Di akhir uji, periksa `race.runs.RACE.observer` untuk jumlah sampel, bingkai dan pesan tampilan.

**Kebutuhan.** Sediakan MATLAB, Simulink, Simscape serta pustaka Multibody, Electrical, Driveline dan Fluids. Template juga merujuk pustaka baterai `batteryecm_lib`. Gunakan `START_FS('CHECK')` untuk melihat lokasi pustaka yang terdeteksi. Pembaruan diagram menguji ketersediaan blok dan lisensi. Python, Node dan Blender bersifat opsional.

## Pilih perintah sesuai tujuan

| Perintah | Hasil |
|---|---|
| `START_FS('WEB_SOLO')` | Membuka pemutar 3D lokal melalui peramban |
| `START_FS('SOLO')` | Memutar demo satu putaran di jendela MATLAB tanpa memulai solver |
| `START_FS('TEST')` | Menguji pembacaan 22 dan 35 kanal, sembilan kondisi gagal, aset dan replay memakai data sintetis tanpa solver |
| `START_FS('CHECK')` | Mencatat versi dan jalur pustaka yang ditemukan |
| `START_FS('BUILD')` | Membuka model hasil konversi setelah pembaruan diagram |
| `report = START_FS;` | SMOKE dari diam selama empat detik. Kontak ban datar dengan latar start Hockenheim |
| `race = START_FS('RACE');` | Hockenheim F 20 detik. Kecepatan awal dari preset sekitar 23 m/s |
| `r = START_FS('HOCKENHEIM');` | Menjalankan preset balapan hingga batas 400 detik atau penghentian lebih dini. Cek sendiri apakah garis akhir terlewati |
| `r = START_FS('ALL');` | SMOKE, ACCEL, BRAKE, COAST, STEP, SLALOM dan SKIDPAD. Urutan berhenti saat pemeriksaan gagal. RACE dijalankan terpisah |
| `r = START_FS('ACCEL');` | Menjalankan satu kasus di atas. Ganti ACCEL dengan nama kasus yang diperlukan |
| `START_FS('REPLAY')` | Memilih CSV v1 atau v2 lewat dialog. Alternatifnya, berikan jalur CSV sebagai argumen kedua |
| `r = START_FS('RECHECK');` | Mengolah ulang SMOKE.mat tepercaya dari FS01 v1 atau v2 dan menyimpan hasil ke folder baru |
| `START_FS('VIEW')` | Membuka dashboard analisis sembilan skenario dan kanal pengukuran |
| `r = START_FS('CORE');` | Uji pembanding empat detik dengan bodi teknik Formula Student dan 22 kanal. Gunakan sesi baru |

## Apa yang berubah

- **Multibody Explorer** memakai bodi yang disesuaikan dengan jarak sumbu fisik FS01 sebesar 1,53 m. Ban, titik suspensi, inersia dan peta penggerak tetap mengikuti model FS01. Hiasan bodi dan objek pemandangan tambahan memiliki massa nol. Roda teknik Explorer tetap mengikuti rakitan template.
- **Jendela Grand Prix** dan pemutar HTML mempertahankan proporsi bodi visual proyek F1 dengan jarak sumbu 3,40 m. Keduanya mengikuti posisi, orientasi, kecepatan putar roda, toe dan camber yang direkam saat tersedia. Gambar memakai jalan datar, tinggi bodi relatif yang dibatasi dan penempatan roda grafis. Ukur jarak bebas fisik pada CAD teknik.
- **SMOKE** memakai profil pedal dan kontak ban datar yang sama dengan uji regresi. Peluncur mengatur kembali gambar World ke area start setelah preset WOT memilih Plane Grid. **RACE** dan **HOCKENHEIM** memakai jalan CRG serta pengemudi bawaan. Uji teknik lain mempertahankan lintasan masing-masing.
- **SOC** keluar dari bus baterai dalam persen. Rekaman MAT mentah tetap asli. CSV menyediakan `soc_pct` dalam persen dan `soc` sebagai fraksi. Angka 80 dan 79,9971 pada log v1 setara dengan 0,8 dan 0,799971. Hasil pemeriksaan lama harus ditinjau melalui RECHECK agar seluruh kanal, termasuk tegangan dan setiap sampel SOC, ikut diperiksa.
- **Pemisahan proyek** dilakukan di `work/FS01_GP`, `work/FS01_Core` dan `work/Hybrid`. Model penggerak tunggal disimpan di `work/FS01_GP/sm_car.slx` setelah pembaruan diagram berhasil. Berkas di `source/GP` adalah masukan peluncur. Mulai sesi berikutnya dari START_FS agar konfigurasi diterapkan.

## Memeriksa hasil

Periksa `report.originalValuesMatched` dengan target 490, `report.runs.SMOKE.driveChecks` dengan target 1 dan `report.runs.SMOKE.visualScene` dengan target CRG Hockenheim F. Perintah RECHECK hanya mengevaluasi rekaman. Nilai `compiled` tetap false saat tidak ada kompilasi. Setiap hasil masuk ke `results/FS01_...` yang baru. Simpan `status.json`, CSV dan MAT untuk perbandingan. Jika eksekusi berhenti karena pengecualian, lihat `ERROR.txt` dan `MATLAB.txt`.

| Gejala | Langkah diagnosis |
|---|---|
| Bodi biru atau grid abu-abu saat SMOKE | Cek `which START_FS -all`, lokasi `report.model`, nilai `report.project` dan `visualScene`. Jalankan dari folder v3 baru. CORE sengaja memakai rakitan teknik |
| Tampilan kosong atau lambat | Coba SOLO dan WEB_SOLO. Atur `viewer.refresh_Hz` ke 10 atau `viewer.live` ke false dalam FS01.json sebelum uji. Putar ulang CSV setelah simulasi |
| `driveChecks = 0` | Baca `failedChecks`, `checks`, `minPack_V` dan `socRange_pct` sebelum mengubah ambang. Jika `duration` gagal, periksa waktu berhenti solver |
| Model atau pustaka lain terdeteksi | Simpan pekerjaan yang sedang terbuka, mulai sesi baru dan periksa `which sm_car -all`. Gunakan CORE di sesi terpisah untuk membedakan masalah model dasar dan tampilan |
| Proses build terputus | Simpan edit lokal dan tutup proyek. Pindahkan salinan kerja terkait ke folder cadangan di luar FormulaLab sebelum membangun ulang |

**Status verifikasi.** Rilis ini diuji melalui pembacaan struktur SLX, penghitungan numerik, logika pemutar dan perenderan OpenGL ES di luar peramban. MATLAB R2025b dan Simscape belum dijalankan pada rilis ini. Uji diagram, pengamatan langsung, solver, replay MATLAB serta pengujian peramban interaktif masih memerlukan lingkungan masing-masing. Lihat [bukti dan batas validasi](docs/VALIDASI.md) dan [cara mereproduksi pengujian](docs/GRAND_PRIX.md).

## Mengulang perhitungan pendamping

Gunakan Python 3.10 atau lebih baru dari dalam folder FormulaLab. Modul yang dipakai berasal dari pustaka standar. Python bersifat opsional untuk alur MATLAB.

```sh
python STUDY.py
python STUDY.py --endurance
python tests/test_package.py
```

Perintah kedua mencakup studi pertama ditambah 22 km kontinu. Hasil masuk ke `results/study_...` sehingga contoh rilis tetap utuh. Untuk pengujian logika dashboard secara terpisah tersedia `node tests/ui.cjs` dengan Node.js modern. Uji ini memakai tiruan elemen halaman.

Untuk membandingkan dua rekaman numerik dengan awal waktu yang sudah diselaraskan, jalankan perintah berikut setelah mengganti kedua nama dengan berkas yang tersedia.

```sh
python STUDY.py --compare simulasi.csv pengukuran.csv
```

Kedua file memerlukan `time_s` yang meningkat ketat dan setidaknya satu kolom angka dengan nama, satuan, tanda serta acuan koordinat yang sama. Gunakan CSV dengan pemisah koma dan titik desimal. Keluarkan kolom teks dan nilai kosong sebelum membandingkan. Interpolasi hanya dilakukan pada rentang waktu yang berimpit. Lihat bias, RMSE dan selisih absolut maksimum di `errors.csv`. Jangan membandingkan dua manuver dengan profil pedal yang berbeda sebagai bukti akurasi.

## F1 V14 dan visualisasi lama

Buka sesi MATLAB terpisah. Mulai dari folder yang sama dengan `START_F1.m`.

| Perintah | Ruang lingkup |
|---|---|
| `r = START_F1;` | Uji ZERO pada rack V14R2C dengan masukan gaya |
| `r = START_F1('SHORT');` | ZERO lalu SHORT hingga ±2 mm |
| `r = START_F1('ALL');` | ZERO, SHORT dan FULL hingga ±4 mm. Langkah berikutnya bergantung pada `reviewPass` |
| `START_F1('HYBRID')` | Cabang tampilan V13 dengan aset V12. Memakai salinan `work/Hybrid` dan konfigurasi historisnya sendiri |

Hasil pengujian rack baru disimpan di `results/F1_...`. Model dan laporan di `F1/V14/04_Results` merupakan titik awal historis, kecuali calon R2C yang dibangun saat dijalankan. Cadangan instalasi V13 tersedia di `F1/Recovery_V13`. Tidak perlu menjalankan installer lama untuk FS01. Utamakan petunjuk di README ini di atas instruksi versi terdahulu dalam subfolder F1.

## Berkas penting

| Lokasi | Isi |
|---|---|
| `FS01.json` | Konfigurasi bersama. Cakupan tiap parameter dijelaskan di [validasi](docs/VALIDASI.md) |
| `engine` | Pembuatan diagram, diferensial, pemeriksaan data, rekaman, skenario dan pengujian rack |
| `source` | Template utuh, ekstraksi tabel asli, startup khusus FS01, STL revisi dan lisensi |
| `lab` | Analisis numerik, pemeriksaan geometri, CAN, perbandingan rekaman dan dashboard |
| `race` dan `tools` | Pemutar lokal, data lintasan, trim visual dan utilitas pembuatan ulang |
| `examples` | Hasil studi yang dapat ditinjau sebelum menjalankan MATLAB |
| `docs` dan `tests` | Bukti uji, asal data, batas penafsiran dan uji ulang |
| `SHA256SUMS.txt` | Sidik jari file rilis sebelum eksekusi pertama. Gunakan `python tests/verify_files.py` untuk memeriksa |

Lihat [sumber dan riwayat revisi](docs/SUMBER.md). Penggunaan template MathWorks serta turunannya tunduk pada [lisensi yang disertakan](source/LICENSE.md), termasuk ketentuan penggunaan bersama produk atau layanan MathWorks.
