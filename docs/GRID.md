# GRID 08 • hasil dan cara menguji ulang

[Kembali ke panduan](../README.md) · [Profil](../race/drivers.json) · [Hasil lengkap](../race/grid/race.json) · [Keputusan A*](../race/grid/plans.csv)

## Hasil rilis bawaan

Waktu dimulai bersamaan dari keadaan diam pada grid berselang. Mobil terdepan berada 6 m di belakang garis. Posisi berikutnya mundur 7,4 m per urutan. Finis dicatat saat koordinat memanjang melewati satu putaran penuh sesudah garis. Mobil yang sudah finis tetap berjalan sambil menunggu peserta terakhir. Urutan finis terkunci.

| Finis | Mobil | Start | Waktu dari start (s) | Puncak (km/jam) | Perpindahan jalur | Salipan tercatat |
|---|---|---:|---:|---:|---:|---:|
| 1 | #01 Aksa | 6 | 231,516 | 99,6 | 7 | 6 |
| 2 | #86 Lintang | 7 | 234,626 | 97,4 | 2 | 6 |
| 3 | #12 Jati | 2 | 236,713 | 91,2 | 0 | 2 |
| 4 | #55 Kirana | 4 | 239,748 | 89,7 | 0 | 3 |
| 5 | #19 Damar | 8 | 241,015 | 94,4 | 1 | 5 |
| 6 | #07 Sena | 5 | 247,567 | 90,0 | 2 | 2 |
| 7 | #24 Bima | 3 | 251,352 | 86,3 | 1 | 1 |
| 8 | #33 Aruna | 1 | 259,255 | 83,2 | 0 | 0 |

Satu salipan dihitung saat urutan sepasang mobil berbalik dengan keunggulan lebih dari 1,8 m setelah bertahan setidaknya 0,4 detik atau saat hasil terkunci di finis. Seluruh balapan mencatat 25 pertukaran posisi, termasuk saling menyalip kembali. Posisi start, batas kecepatan, respons rem dan waktu reaksi tiap profil berbeda. Kemenangan #01 dalam skenario ini belum membuktikan keunggulan algoritma terhadap pengemudi lain.

## Pengambilan keputusan

1. `lab/circuit.py` menghaluskan 572 titik garis tengah Hockenheim F secara periodik. Sampel baru berjarak sekitar 0,5 m dengan 9.141 titik sepanjang 4.570,381 m. Kecepatan referensi mengikuti kelengkungan, perubahan kelengkungan dan batas perlambatan sebelum tikungan. Lebar penuh jalan di model berkisar 13,0–15,3 m.
2. `lab/grid.py` mengintegrasikan delapan objek Car dengan langkah 2 ms, memperbarui kontrol setiap 20 ms dan mencatat data setiap 40 ms. Gaya ban, gerak bodi, roda dan SOC dihitung untuk masing-masing mobil. Interaksi lawan terjadi melalui persepsi dan kendali. Model ini belum memuat benturan antar kendaraan, efek slipstream, pit stop atau degradasi ban selama balapan.
3. Tujuh pengemudi membandingkan celah di jalur bersebelahan. Jarak aman dan selisih kecepatan menentukan peluang pindah. Hanya #01 memakai `lab/race_astar.py`. Pencarian dilakukan dengan interval minimal 0,32 s setelah kecepatan mencapai 11 m/s dan mobil tidak sedang berpindah jalur.
4. A* memeriksa enam segmen 55 m ke depan. Setiap simpul terdiri dari indeks segmen dan koridor kanan, tengah atau kiri. Offset terhadap garis tengah adalah −3,65 m, 0 atau +3,65 m. Perpindahan dibatasi satu koridor per langkah. Prakiraan lawan memakai kecepatan terakhir serta tujuan perpindahannya. Lima posisi di sepanjang setiap sisi digunakan untuk menolak konflik dekat dan memberi biaya untuk lalu lintas, tikungan dan perubahan jalur.
5. Fungsi prioritas memakai biaya terkumpul ditambah perkiraan jarak tersisa dibagi batas kecepatan. Biaya tambahan selalu nonnegatif. Mode audit menjalankan Dijkstra dengan heuristik nol pada graf yang sama untuk memeriksa biaya minimum dan ketersediaan rute. Hanya hasil A* masuk ke pengendali #01.
6. Pengendali memakai langkah pertama rencana, mengecek reservasi ruang di jalur tujuan dan menghindari perpindahan tajam dekat tikungan. Perubahan posisi lateral mengikuti kurva kubik sepanjang 55 m. Pengendali pure pursuit menerjemahkan lintasan menjadi perintah kemudi. Jarak ke mobil depan dapat membatasi gas dan memicu pengereman. Garis berwarna pada pemutar adalah bagian awal rencana terakhir. Jalur aktual menyesuaikan kecepatan, titik apex dan lalu lintas.

### Membaca plans.csv

| Status | Jumlah | Arti |
|---|---:|---|
| path | 557 | Jalur layak. Mobil boleh bertahan atau berpindah |
| corner | 69 | Mobil bertahan saat mendekati tikungan |
| hold | 7 | Perpindahan ditunda karena ruang atau waktu antarperpindahan |
| follow | 39 | Tidak tersedia jalur yang lolos prediksi. Ikuti mobil di depan jika mendekat |

Kolom `lane0` hingga `lane6` mencatat urutan koridor rencana. Kolom `command` menyimpan perintah setelah pemeriksaan lanjutan. Nilai `cost = -1` menandai pencarian tanpa jalur. Untuk melihat tujuh perpindahan yang benar-benar diperintahkan, filter baris `command` yang berbeda dari `from_lane`.

```matlab
r = START_FS('GRIDCHECK');
p = readtable(fullfile(r.folder,'plans.csv'));
disp(p(p.command ~= p.from_lane,{'time_s','s_m','from_lane','command','expanded'}))
T = readtable(fullfile(r.folder,'grid.csv'));
a = T(T.number == 1,:);
tiledlayout(2,1)
nexttile
plot(a.time_s,a.speed_kmh)
ylabel('km/h')
grid on
nexttile
plot(a.time_s,a.offset_m)
ylabel('Offset (m)')
xlabel('Waktu (s)')
grid on
```

## Pengaturan

| Elemen di drivers.json | Efek |
|---|---|
| limit, ay, braking | Batas kecepatan dalam m/s, parameter akselerasi lateral dan perlambatan dalam m/s² |
| pedal, delay | Maksimum perintah gas sebagai fraksi dan jeda start dalam detik |
| headway | Tambahan jarak mengikuti lawan yang sebanding dengan kecepatan, dalam detik |
| attack | Kecenderungan mencari celah untuk tujuh pengemudi reaktif dan toleransi perubahan percepatan lateral |
| look, line | Pengali jarak bidik kemudi yang berubah menurut kecepatan serta besar koreksi lateral di tikungan |
| base, accent, trim | Tiga warna RGB heksadesimal, enam karakter tanpa tanda pagar |

`grid.csv` memuat 51.856 baris, 6.482 waktu dan delapan mobil per waktu. `s_m` adalah kemajuan sepanjang lintasan, `offset_m` posisi lateral, `target` jalur yang sedang dituju, `following` pembatas kecepatan akibat lawan. `gap_m = 999` berarti tidak ada kendaraan relevan dalam jangkauan kendali. SOC dan pedal memakai fraksi 0–1. Daya terminal dalam kW dihitung dari tegangan dikali arus dibagi 1.000. `net_Wh` dan `soc_end` di ringkasan mencakup waktu hingga mobil terakhir selesai. Untuk perbandingan energi tepat di finis, ambil sampel tiap peserta di sekitar `finish_s`.

## Lingkungan dan batas interpretasi

Garis tengah, proyeksi kendaraan dan mesh mengacu pada jalur yang sama. Generator lingkungan menempatkan 30 garasi, 38 bagian tribun, 11.764 figur penonton, 210 figur kru, 1.768 pohon, 13 portal dan 36 papan pengereman. Marka grid, kerb, gravel, dinding pit, pagar serta bekas ban memberikan acuan posisi dan kecepatan. Pemutar memakai 64 sektor lingkungan dan empat tingkat kerincian mobil. Detail shader, tulisan, lampu dan HUD web berbeda dari tampilan MATLAB. Explorer merangkum lingkungan ke 16 kelompok warna dan satu permukaan aspal visual.

Kontur tanah, tata letak bangunan dan lebar jalan adalah pendekatan grafis. Kecepatan dan gaya berasal dari model studi Formula Student dengan jarak sumbu 1,53 m. Model presentasi memakai jarak sumbu visual 3,40 m. Pengujian kedekatan memakai persegi panjang berorientasi 5,50 × 2,10 m di posisi simulasi. Hasil ini tidak mewakili pengukuran lintasan resmi atau validasi dinamika F1.

## Pemeriksaan dan reproduksi

- **Perhitungan penuh dua kali.** Hasil grid.csv, plans.csv dan race.json identik pada lingkungan pengujian ini. Seluruh 672 perbandingan biaya atau status rute A* dan Dijkstra cocok. Jumlah simpul yang diperiksa 7.743 dan 9.739. Pengujian tambahan mencakup 200 graf acak dengan seed tetap serta jalur terblokir.
- **Kontak.** Tidak terdeteksi tumpang tindih pada pemeriksaan 50 Hz. Nilai minimum pemisahan pada sumbu pemisah sekitar 0,957 m. Pengujian ulang dari CSV 25 Hz memproyeksikan empat sudut setiap persegi panjang dan mendapatkan margin terkecil 1,675 m dari tepi aspal. Angka tersebut hanya mencakup sampel dan bentuk pendekatan yang diperiksa.
- **Bukti.** [20 pengujian model dasar dan solo](tests.txt), [7 pengujian grid](grid_tests.txt), [kontrol web grid](grid_web.txt), [pemutar solo](dashboard.txt), [render 550 bingkai](grid_render.txt). Kontrol diuji dengan simulasi DOM dan perekam panggilan WebGL. Shader, buffer dan matriks dirender dengan OpenGL ES 3.2 di Mesa. Video 22 detik memakai panel grafis tersendiri. Pengujian interaktif di peramban dan MATLAB R2025b belum dilakukan.
- **Uji lokal di MATLAB.** Jalankan `START_FS('GRIDCHECK')`, periksa jumlah peserta dan rencana, lalu buka `START_GRID`. Pastikan kamera, jeda dan pemilihan #01 bekerja. Jalankan `START_GRID('SIMGRID')` untuk menguji jalur Python. Gunakan [panduan solo](../SOLO.md) untuk pembaruan diagram Simscape dan pengujian motor.

Dari folder FormulaLab, gunakan Python 3.10+ dan Node.js modern untuk pengujian. Tiga perintah Node bersifat opsional. Pilih direktori keluaran baru untuk menjalankan ulang.

```sh
python tests/verify_files.py
python tests/test_package.py
python tests/test_grandprix.py
python tests/test_grid.py
node tests/ui.cjs
node tests/gp.cjs
node tests/grid.cjs
python lab/grid.py --audit --out results/run01
python tools/build_grid.py results/run01
```

Buka `results/run01/Grid08.html` untuk melihat hasil. Perhitungan dan pembuatan HTML dari aset bawaan cukup dengan pustaka standar Python. Untuk melakukan eksperimen, opsi `--drivers profil.json` pada grid.py membaca berkas profil alternatif. Tes paket bawaan memeriksa konfigurasi rilis awal dan dapat melaporkan perbedaan setelah perubahan profil.

### Pembuatan ulang grafis secara opsional

Gunakan salinan eksperimen karena skrip pembuat aset menulis ulang file rilis. Dengan NumPy dan SciPy jalankan secara berurutan `python tools/arena.py`, `python tools/fleet.py`, `python tools/grid_scenery.py`, lalu `python tools/build_grid.py`. Bila mengubah garis tengah, hitung ulang lap beserta data terkait sebelum membuat HTML. Data kontak CRG untuk Simscape dikelola secara terpisah.

Untuk membuat video di Linux, sediakan Node.js dengan modul @napi-rs/canvas, NumPy, EGL, OpenGL ES 3 dan FFmpeg dengan libx264. Gunakan direktori keluaran kosong.

```sh
node tests/grid.cjs captures movie
python tools/grid_render.py captures --movie
```

Hasil render berada di `captures/Sprint08.mp4`. Tanpa argumen `movie` dan `--movie`, skrip membuat tampilan kamera statis.
