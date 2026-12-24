# Panduan verifikasi Grand Prix satu mobil

[GRID 08](../README.md) memakai lingkungan yang lebih padat. Untuk GP di versi 3, jendela MATLAB membaca Circuit.mat dan Explorer memuat GridScenery sesudah penyalinan Road. Geometri dan video v2 yang dibahas di bawah mendokumentasikan konfigurasi awal. HTML solo mempertahankan tampilan v2.

## Data yang ditampilkan

| Tampilan | Sumber gerak | Cara membaca |
|---|---|---|
| Multibody Explorer | Sambungan fisik dan kerangka Simscape | Posisi roda dan sasis memakai geometri FS01. Selubung bodi berwarna sudah disesuaikan ke dimensi FS01 |
| Jendela MATLAB saat SMOKE atau RACE | Cabang baca pada VehBus dan DrvBus, interval 0,05 s | Catatan `observer.frames` menghitung pembaruan yang diserahkan ke perender. Jumlah bingkai yang benar-benar tampak bergantung pada komputer |
| REPLAY dan Buka CSV | Rekaman yang dipilih | Rotasi roda dihitung dengan mengintegralkan kecepatan sudut. CSV lama 22 kanal tidak memiliki toe atau pedal. Pemutar menandai pembacaan yang hilang dengan garis |
| SOLO, Demo dan video v2 | `examples/GrandPrix.csv` dari `lab/gp_lap.py` | Gerak berasal dari simulasi numerik pendamping pada garis tengah 572 titik dari aset proyek |
| Gambar sampul | Render Blender pada lurusan start | Menunjukkan mesh kendaraan dan sirkuit dengan material serta pencahayaan khusus |

Pada versi 2, jendela GP dan HTML memakai 12 kelompok bodi lama ditambah 14 kelompok detail, 9 kelompok komponen untuk setiap roda, 3 kelompok permukaan jalan, 40 kelompok lingkungan dan 12 kelompok marka. Skala bodi, posisi roda grafis, bayangan dan ketinggian visual hanya untuk presentasi. Di Explorer, `source/GP/Body` menyesuaikan 12 STL dengan titik gandar FS01. Tujuh tambahan warna dan 16 kelompok objek sirkuit berasal dari model Hybrid. Sebanyak lima entri sistem visual dalam SLX berbeda dari template sebelum pemasangan motor. Sistem lain berasal dari basis yang sama dengan v1.

Dua permukaan STL jalan bawaan mengandung masing-masing 20 segitiga tanpa luas dengan normal NaN. Versi visual GP merekonstruksi normal dan mempertahankan 91.400 segitiga per berkas. Input CRG untuk kontak ban tetap berasal dari template. Pada SMOKE hanya varian visual World yang dipilih ulang. Kedua varian memberi nilai Ground yang sama ke Obs. Pengaturan pengemudi, pedal dan profil kontak SMOKE berbeda dari RACE.

## Telemetri dan pemisahan data

| Nomor kanal MAT | Isi | Pengolahan untuk tampilan |
|---|---|---|
| 1–6 | Posisi XYZ dalam meter dan roll, pitch, yaw dalam radian | Pose absolut. Gerak vertikal relatif dibatasi pada tampilan presentasi |
| 7–10 | Kecepatan sudut FL, FR, RL, RR dari Whl.n | Integrasi rad/s terhadap waktu |
| 11–14 | Camber lama dari Whl | Dipertahankan untuk kecocokan dengan v1 |
| 15–18 | Empat torsi poros penggerak | Pemeriksaan nol di depan dan pembagian belakang |
| 19–22 | Torsi motor, tegangan, arus dan SOC bus | `soc_pct` menyimpan persen, `soc` membagi dengan 100. Daya bertanda mengikuti sensor |
| 23–24 | World.vx dan World.vy | Kecepatan bidang dalam km/jam |
| 25–32 | Empat toe lalu empat camber dari SuspA1 dan SuspA2 | Derajat dikonversi ke radian, tanda di sisi kiri dibalik mengikuti sm_car_sim_res_get |
| 33–35 | Sudut setir dan dua pedal | Sudut setir disimpan di CSV. Gas dan rem ditampilkan sebagai persentase |

Rekaman MAT mentah dipertahankan. CSV memakai sampel terakhir untuk cap waktu berulang. `fs_case.m` juga menyimpan jarak horizontal dan daya terminal pada GP. Jalur observer hanya membaca data. Keluarannya adalah waktu simulasi yang dicatat untuk diagnosis. Penonaktifan `viewer.live` menghentikan gambar langsung dan tetap menyimpan telemetri.

## Pemeriksaan pada R2025b

Dari folder berisi START_FS.m, jalankan tahapan berikut secara terpisah. Urutan ini memisahkan masalah pembacaan data, grafik dan solver.

1. Jalankan `t = START_FS('TEST');`. Targetnya `t.passed == true`. Uji menggunakan 491 sampel sintetis dalam dua susunan kanal dan mengharuskan sembilan skenario rusak terdeteksi. Durasi, tegangan, rentang SOC dan skala SOC dinilai sendiri-sendiri.
2. Jalankan `START_FS('SOLO')`. Periksa arah roda, tampilan peta, kamera, jeda dan penggeser. Tutup jendela sebelum langkah berikutnya.
3. Jika memiliki hasil v1, pilih `q = START_FS('RECHECK');` lalu pilih SMOKE.mat tepercaya dari folder hasil lama. Bandingkan `q.runs.SMOKE.socStart_pct`, `q.runs.SMOKE.socEnd` dan `q.runs.SMOKE.failedChecks`. Angka ringkas di Command Window lama saja tidak cukup untuk menentukan tegangan minimum dan semua sampel.
4. Jalankan `s = START_FS;`. Targetnya 490 kecocokan nilai, 35 kanal, waktu akhir 4 s dan driveChecks bernilai 1. Saat layar aktif, pastikan `observer.frames` positif dan `observer.issue` kosong. Periksa log jika durasi berhenti lebih awal.
5. Jalankan `r = START_FS('RACE');` sesudah SMOKE lulus. Periksa arah perjalanan, perpindahan koordinat dan putaran roda dari CSV. Bandingkan jendela langsung dengan `START_FS('REPLAY',r.runs.RACE.csv)`. Kecepatan awal, pedal dan parameter numerik berbeda dari demo.
6. Jalankan ALL untuk rangkaian teknik. Batas 400 s pada HOCKENHEIM hanya menentukan waktu maksimum. Periksa lintasan dan penyelesaian putaran secara terpisah.

## Mereproduksi bukti paket

Semua perintah di bawah opsional. Jalankan dari folder FormulaLab sebelum menyunting file. Python 3.10+ dan Node.js 18+ cukup untuk pemeriksaan berkas serta logika.

```sh
python tests/verify_files.py
python tests/test_package.py
python tests/test_grandprix.py
node tests/ui.cjs
node tests/gp.cjs
python lab/gp_lap.py
```

Hasil pengulangan lap masuk ke folder baru dalam `results`. Laporan rilis terdapat di `docs/tests.txt`, `docs/dashboard.txt` dan `docs/render.txt`. Pengujian pemutar merekam pemanggilan WebGL melalui lingkungan uji Node. Pengujian gambar berikutnya menjalankan shader, matriks dan buffer yang direkam melalui OpenGL ES 3 pada EGL tanpa jendela. Pengujian ini tidak mencakup perilaku DOM di peramban nyata.

Untuk membuat ulang video pada Linux, gunakan direktori kerja kosong. Arahkan jalur skrip ke folder FormulaLab. Diperlukan NumPy, Pillow, EGL, OpenGL ES 3, FFmpeg dengan libass dan libx264, serta font DejaVu Sans.

```sh
node /path/to/FormulaLab/tests/gp.cjs gltest clip
python /path/to/FormulaLab/tools/check_gles.py
python /path/to/FormulaLab/tools/check_gles.py --clip
```

Gambar sampul dapat dihitung ulang dari direktori kerja kosong dengan `python /path/to/FormulaLab/tools/export_render.py` lalu `blender -b -P /path/to/FormulaLab/tools/render.py`. Untuk membangun ulang aset GP, gunakan salinan eksperimen terpisah. Jalankan `tools/make_trim.py`, `tools/make_explorer.py`, lalu `tools/build_web.py` dengan NumPy, SciPy dan Matplotlib. Skrip pembuat aset menulis ulang file keluaran. Mulai dari folder tanpa hasil build lama agar file baru ikut dipakai.
