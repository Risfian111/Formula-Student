# FormulaLab FS01 V6 | Hasil uji 23 Desember 2026

**Kendaraan utama** adalah Formula Student EV FS01 dengan satu motor belakang dan diferensial terbuka. Tabel motor dan kapasitas 230 Ah tetap mengikuti sumber R2025b. F1 V14 dipertahankan terpisah. Hasil berikut berasal dari simulasi perangkat lunak dengan parameter studi.

## Pilihan strategi

Untuk #01 Aksa, A* dengan MPC memakai energi paling rendah pada keempat kondisi. A* tanpa MPC selalu mencatat waktu tercepat. Keduanya memiliki tujuan berbeda. Jika sasaran studi adalah konsumsi energi, pakai RACE. Untuk waktu tercepat pada konfigurasi yang diuji, pakai ATTACK. Untuk mengukur dampak pemilihan jalur A*, bandingkan RACE dengan REACTIVE karena keduanya memakai MPC yang sama.

| Kondisi dua lap | A* + MPC | Reaktif + MPC | A* tanpa MPC |
|---|---:|---:|---:|
| Standar, P6, 52 °C | 505,64 s · 1.519,89 Wh | 503,17 s · 1.530,74 Wh | 483,42 s · 1.747,83 Wh |
| Grid terbalik, P3 | 501,61 s · 1.538,16 Wh | 503,56 s · 1.540,38 Wh | 480,62 s · 1.741,46 Wh |
| Zona basah, P6 | 514,91 s · 1.478,73 Wh | 512,63 s · 1.485,42 Wh | 491,82 s · 1.696,83 Wh |
| Ban awal 35 °C, P6 | 510,28 s · 1.509,88 Wh | 506,80 s · 1.529,92 Wh | 489,03 s · 1.740,71 Wh |

Buka [dasbor interaktif](../reference/Study.html), [data 12 sesi](../reference/study/matrix.csv) atau [selisih per kondisi](../reference/study/deltas.csv). Setiap kombinasi dijalankan sekali. Hasil tidak mengukur ketidakpastian atau peluang menang. Posisi pit tetap mengikuti nomor mobil ketika urutan start dibalik. Suhu awal ban juga berlaku untuk ban pengganti setelah servis.

- 12 sesi × 8 mobil, dua lap di setiap sesi. Semua peserta finis. Ada 507.240 baris telemetri. Tidak ditemukan kontak antarmobil pada langkah kendali 20 ms.
- Dijkstra memeriksa 10.358 pencarian A* pada graf yang sama, termasuk kasus tanpa rute layak. Kedua algoritma memberi biaya optimum dan status ketersediaan rute yang sama. Risiko dinamis tetap bergantung pada prediksi trafik.
- Jarak proyeksi minimum pada sumbu pemisah di 12 sesi sebesar 1,752 m. Pemeriksaan memakai selubung studi 3,18 × 1,52 m. Jarak ini tidak memberikan jarak bebas CAD.
- Sesi standar memuat 41.968 baris dan 1.284 rencana A*. Penghitungan independen pada CSV menemukan sisa ruang minimum 1,729 m dari sudut selubung ke tepi jalan. Puncak di zona terbatas pit sebesar 38,51 km/jam dari batas studi 39,60 km/jam.
- Waktu kerja Python pada kolom p95_ms diukur selama beberapa proses berjalan bersamaan. Sebagian langkah lebih lama dari 20 ms. Hasil ini belum mendukung klaim operasi waktu nyata atau HIL.
- Energi dan SOC di garis finis diinterpolasi di antara dua sampel terdekat. Kolom track_passes dan pit_passes membedakan perubahan urutan di lintasan dan saat salah satu mobil berada pada fase pit.

## Pemeriksaan yang dijalankan

| Pemeriksaan | Hasil dan bukti |
|---|---|
| Sumber kendaraan | 490 nilai pada 19 tabel dan parameter diperiksa terhadap template. Torsi puncak tabel 200 Nm, rasio 2,00, kapasitas 230 Ah |
| Uji V6 dan proyek dasar | [26 uji V6](tests2.log) dan [27 uji dasar](base.log) lulus, termasuk sensor beku, jam salah, berkas terpotong, status CAN rusak dan pemisahan data kalibrasi |
| Protokol numerik | [Penghubung](../reference/PIPE/feedback_check.json) membaca 48 kanal aktif selama 1.252 sampel. Pergeseran buatan 0,45 m ditolak oleh pemeriksaan posisi |
| HYBRID dengan kendaraan pengganti | [35 masukan](../reference/HYBRID_PROBE/hybrid_check.json), tunda satu langkah 20 ms, 251 waktu yang dicocokkan terhadap log. Belum memakai sm_car sesungguhnya |
| Penggerak | Penyimpangan depan 5 Nm dan beda belakang 12 Nm ditolak, termasuk gangguan singkat yang tidak tampak pada rekaman 10 Hz |
| Geometri dan kontak | [252 konfigurasi](../reference/engineering/engineering.json) dengan residual maksimum di bawah 1e-10 m, 630 kondisi gaya ban, 9.141 titik lintasan |
| Tampilan | [Chromium WebGL 2](browser6b.log) menguji 10 kamera, 8 pilihan mobil, pit, ekspor CSV, A*, tampilan ponsel dan dasbor baterai. [Dasbor strategi](study_ui.log) menguji semua kombinasi dan unduhan CSV |

Folder INJECTION dan TORQUE_FAULT sengaja memuat hasil gagal. Uji dianggap berhasil hanya jika kesalahan dikenali di kanal yang tepat. Lihat [ringkasan delapan tahap](../reference/lab.json).

## Data digital twin

Perangkat lunak menerima DAQ, CAN sinkron dan kelompok CAN dengan toleransi waktu terbatas. Pada contoh DAQ sintetis, 1.684 dari 1.701 sampel dapat digunakan. Dua sampel pemanasan dan 15 sampel hilang dikeluarkan. Jeda terpanjang 0,32 detik. Waktu bersama yang diintegrasikan 33,64 detik. Konsumsi 59,224 Wh/km dibanding acuan 59,156 Wh/km. Lihat [hasil DAQ](../reference/DAQ/twin.json) dan [hasil CAN](../reference/CAN/twin.json).

Studi kalibrasi menggunakan 646 sampel slalom dan 1.699 sampel skidpad terpisah. RMSE tegangan pada sesi kedua berubah dari 0,08477 V menjadi 0,08492 V. Pengali R0 dan bias tersimpan dalam frozen.json untuk evaluasi. Keduanya tidak diterapkan ke tabel asli. File ratios_V5.csv merupakan arsip perhitungan rasio versi sebelumnya. Gunakan GEARS untuk menjalankan ulang.

## Langkah verifikasi di MATLAB dan kendaraan

1. Jalankan `q = START_V6('QUALIFY');` dalam sesi MATLAB R2025b baru. Periksa qualification.json serta backends.csv. Kompilasi dan eksekusi SL, LITE, MB, SOLO, serta HYBRID belum dijalankan di lingkungan pembuat paket.
2. Periksa arah kemudi dan sudut roda terhadap pengukuran rack. Pada +17 mm, selisih belok aktual dari kinematika studi 2,70° dan ideal 5,79°. Koordinat sambungan dipertahankan sampai ada bukti slip, gaya dan lintasan dari mobil.
3. Masukkan data independen dengan [format masukan](../inputs/README.md). Validasi sensor, permukaan jalan, temperatur dan energi terhadap mobil fisik belum tersedia.
4. Ekspor Unreal.csv sudah diperiksa di sisi Python termasuk satuan dan refleksi sumbu. Penyusunan aktor, pemasangan roda dan pengujian impor dalam Unreal Engine memerlukan proyek Unreal tujuan.


[Hasil pemeriksaan sintaks MATLAB](matlab_syntax.txt) hanya mencakup analisis statis. Untuk memeriksa ulang, gunakan perintah di [panduan](../README.md).
