# Formula Student · FormulaLab FS01 V6

**MATLAB R2025b · Simulink · Simscape Multibody · Python 3.10+**

Delapan mobil listrik berlomba di Hockenheim F sepanjang 4.570,38 m. Aksa (#01) memakai A* untuk memilih jalur dan Dijkstra untuk memeriksa biaya rutenya. Tujuh pengemudi lain memakai profil yang berbeda. Model FS01 menggunakan satu motor belakang, diferensial terbuka dan baterai 230 Ah sesuai tabel template.

[Petunjuk V6](V6/README.md) · [Hasil pengujian](V6/docs/HASIL_UJI.md) · [Telemetri lengkap 12 sesi](Telemetry/README.md) · [Format data sensor](V6/inputs/README.md)

![Delapan mobil di lintasan Hockenheim F pada visualisasi Grid 08](docs/FS01_Grid08.png)

*Visualisasi Grid 08 dari proyek dasar. Untuk meninjau balapan V6, buka file lokal `V6/Grid06.html`.*

## Mulai dari klon baru

```sh
git clone https://github.com/Risfian111/Formula-Student.git
cd Formula-Student
```

Gunakan direktori yang memuat `START_V6.m` sebagai **Current Folder** di MATLAB. Biarkan `source/FS_R2025b.zip` dalam bentuk ZIP. Hindari `addpath(genpath(...))` karena beberapa versi model memakai nama yang sama.

```matlab
rehash
which START_V6 -all
v = START_V6('VERIFY');
cek = START_V6('CHECK');
if cek.readySL
    r = START_V6('START','SL');
    disp(r.checks)
end
```

| Tujuan | Perintah atau file |
|---|---|
| Melihat ulang balapan, studi strategi atau dasbor baterai | Buka `V6/Grid06.html`, `V6/reference/Study.html` atau `V6/reference/DAQ/Twin.html` secara lokal di Edge atau Chrome |
| Menguji start 25 detik menggunakan Python | `START_V6('START','PY')` dari MATLAB |
| Membuat model Simulink dua lap | `b = START_V6('BUILD','SL');` lalu klik **Run** |
| Memeriksa Multibody ketika `cek.readyMB` bernilai benar | `START_V6('START','LITE')` lalu `START_V6('START','MB')` |
| Menguji digital twin dengan contoh DAQ atau CAN | `START_V6('TWIN')` atau `START_V6('CAN')` |
| Menguji semua integrasi MATLAB secara bertahap | Tutup `sm_car` lalu jalankan `q = START_V6('QUALIFY');` di sesi baru |
| Mengubah pengemudi dan strategi | [V6/drivers.json](V6/drivers.json) dan [V6/settings.json](V6/settings.json) |
| Memeriksa model Formula 1 terpisah | [F1/V14](F1/V14) dan [START_F1.m](START_F1.m) |

## Verifikasi tanpa membuka MATLAB

Jalankan dengan Python 3.10 atau lebih baru dari folder utama. Di Windows, `py -3` juga bisa digunakan sebagai pengganti `python`.

```sh
python -B tests/verify_files.py
python -B V6/tests/verify6.py
python -B V6/tests/all6.py
python -B -m unittest discover -s tests -p "test_*.py"
python -B tests/verify_telemetry.py
```

Periksa checksum sebelum mengubah konfigurasi. Hasil baru masuk ke `results/` dan diagnostik ke `work/`. Rekaman bawaan merupakan simulasi. Pengujian Python tidak memverifikasi kompilasi MATLAB, kesesuaian kendaraan fisik atau operasi HIL.

## Sumber dan lisensi

Lihat [asal komponen](docs/SUMBER.md), [lisensi MathWorks](source/LICENSE.md) serta [lisensi sumber visual](F1/Viewer/07_Assets/MATHWORKS_SOURCE_LICENSE.md). Pertahankan berkas lisensi saat mendistribusikan komponen sumber. Model dan perhitungan ini ditujukan untuk studi bersama produk MathWorks.

<details>
<summary>Panduan Grid 08 dan START_FS versi sebelumnya</summary>

# FormulaLab • GRID 08

**19 Desember 2026 · v3.0 · Hockenheim F · Formula Student EV**

Delapan mobil berangkat dari grid yang sama. Setiap mobil menghitung posisi, kemudi, pengereman, putaran roda dan energi baterainya sendiri. Mobil #01 memakai A* untuk memilih jalur di antara lawan. Tujuh mobil lainnya bereaksi terhadap jarak dan kecepatan relatif sesuai karakter masing-masing.

![Kamera Grid TV saat perebutan posisi di lurusan start](docs/FS01_Grid08.png)

*Bingkai dari pemutar yang dirender lewat OpenGL ES dengan panel telemetri video. Warna dan rincian tampilan MATLAB dapat berbeda.*

## Tonton dalam satu menit

1. Ekstrak ZIP di folder baru, misalnya `C:\FS3`. Pertahankan ZIP di dalam folder `source`. Buka [race/Grid08.html](race/Grid08.html) secara lokal di Edge atau Chrome terbaru. Seluruh data dan mesh tersimpan di dalam HTML.
2. Tekan **Putar**. Gunakan **Rombongan** saat start lalu **Grid TV** atau **Chase**. Pilih nama pada klasemen untuk mengikuti pembalap tertentu. Tekan **C** untuk berganti kamera atau **Spasi** untuk menjeda.
3. Pilih **Manuver A*** untuk melompat ke perpindahan jalur #01. **Jalur A*** menampilkan rencana dengan warna biru muda. Lihat dari **Helikopter** pada 0,5×. Posisi aktual berasal dari hasil kendali dan bisa berbeda dari jalur rencana.
4. Pilih **Salipan berikutnya** untuk menuju pergantian posisi. **Unduh CSV** menyalin telemetri seluruh peserta. Satu putaran berakhir saat pembalap terakhir mencapai finis.

Peramban harus dapat menjalankan JavaScript dan DecompressionStream. Untuk tampilan 3D diperlukan WebGL 2. Jika yang muncul hanya peta, periksa akselerasi grafis. Unduh dahulu dari Drive dan buka di komputer karena pratinjau Drive dapat membatasi eksekusi HTML.

## Menjalankan dari MATLAB R2025b

Buka sesi baru dan jadikan `C:\FS3\FormulaLab` sebagai **Current Folder**. Cek `which START_GRID -all` dan `which START_FS -all` untuk memastikan keduanya berasal dari folder ini. Hindari menambahkan semua subfolder ke path karena terdapat model bernama sama.

| Perintah | Yang dijalankan |
|---|---|
| `START_GRID` | Tayangan rekaman 8 mobil di jendela MATLAB. Klik Putar. Setara dengan `START_FS('GRID')` dan `START_FS('PREVIEW')` |
| `START_GRID('WEB')` | Pemutar web bawaan dengan 9 kamera dan kontrol untuk melihat salipan |
| `r = START_FS('GRIDCHECK')` | Memeriksa format data bawaan, urutan peserta, waktu dan kelengkapan aset tanpa membuka jendela |
| `r = START_GRID('SIMGRID')` | Menghitung ulang semua mobil dengan Python 3.10+, menulis HTML baru lalu membuka tayangan MATLAB |
| `START_FS('GRID',r.folder)` | Memutar kembali hasil perhitungan yang dipilih |
| `report = START_FS;` | Uji awal SMOKE Simscape satu mobil selama 4 detik |
| `START_FS('ALL')` | Tujuh pengujian teknik satu mobil. Berhenti jika suatu pemeriksaan gagal |
| `START_FS('RACE')` | Simscape satu mobil di Hockenheim F selama 20 detik |
| `START_FS('SOLO')` atau `START_FS('WEB_SOLO')` | Lap contoh satu mobil di MATLAB atau pemutar HTML lama |

**Pembagian model.** GRID memakai delapan instans model numerik FS01 di Python. MATLAB dan HTML memutar hasilnya. Perhitungan ulang memerlukan Python yang dapat dipanggil sebagai `py -3`, `python` atau `python3`. Pemutaran rekaman bawaan dapat langsung dilakukan tanpa Python. Multibody Explorer tetap menjalankan satu rakitan Simscape. Visual latar GP memakai mesh baru pada slot File Solid dan berkas kontak roda CRG bawaan tetap utuh. Lihat [alur satu mobil dan F1 V14](SOLO.md).

## Mengubah gaya mengemudi

Urutan dalam [race/drivers.json](race/drivers.json) menentukan posisi start. Simpan nomor sebagai teks dua digit unik. Pertahankan tepat satu profil dengan `"planner":"astar"`. Tabel ini memberi contoh perbedaan perintah pengendali pada rilis awal. Batas kecepatan ditulis dalam m/s dan jeda start dalam detik.

| Start | Mobil | Gaya | Batas | Jeda start |
|---|---|---|---:|---:|
| 1 | #33 Aruna | Hemat energi | 23,80 | 0,28 |
| 2 | #12 Jati | Rem terlambat | 26,15 | 0,19 |
| 3 | #24 Bima | Defensif | 24,70 | 0,24 |
| 4 | #55 Kirana | Apex awal | 25,70 | 0,20 |
| 5 | #07 Sena | Halus | 25,80 | 0,30 |
| 6 | #01 Aksa | A* adaptif | 28,65 | 0,15 |
| 7 | #86 Lintang | Agresif | 28,00 | 0,23 |
| 8 | #19 Damar | Keluar cepat | 27,10 | 0,22 |

Contoh eksperimen untuk #86 Lintang. Simpan salinan JSON, ubah `headway` dari `0.27` ke `0.45` dan biarkan nilai lain tetap. Jalankan perintah berikut dan bandingkan jumlah salipan, waktu finis dan energi. Gunakan titik desimal di dalam JSON.

```matlab
r = START_GRID('SIMGRID');
disp(struct2table(r.stats.results))
web(fullfile(r.folder,'Grid08.html'),'-browser')
```

Periksa subfolder baru `results/grid_...` untuk setiap percobaan. Pemutar bawaan selalu membaca data rilis. Jika eksekusi berhenti, periksa `simulation.txt` di folder hasil serta `contact_samples`, `min_center_margin_m` dan `finish_s` di `race.json`. Profil yang diubah dapat menghasilkan kontak atau gagal menyelesaikan putaran.

## Batas dan bukti

- Garis tengah Hockenheim F sepanjang **4.570,38 m** berasal dari proyek. Lebar jalan, bangunan, tribun dan vegetasi merupakan rancangan visual. Pengemudi memakai permukaan planar. Kecepatan dan tenaga tetap mengikuti FS01 EV satu motor belakang, tabel motor asli dan baterai 230 Ah. F1 V14 tetap terpisah.
- Delapan mobil menyelesaikan satu lap numerik bawaan. Hasil A* dan Dijkstra diperiksa pada 672 keputusan. Proses uji mencakup data rekaman, logika pemutar dan render OpenGL ES. Uji langsung di MATLAB R2025b, Simscape dan peramban interaktif masih diperlukan.
- [Hasil, cara kerja A* dan uji ulang](docs/GRID.md) · [Model FS01](docs/VALIDASI.md) · [Sumber](docs/SUMBER.md) · [Lisensi template MathWorks](source/LICENSE.md).

Gunakan `python tests/verify_files.py` sebelum mengedit untuk memeriksa keutuhan file. Ketentuan lisensi sumber MathWorks tetap berlaku, termasuk penggunaan bersama produk atau layanan MathWorks.

</details>
