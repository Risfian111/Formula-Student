# FormulaLab FS01 V6

**Formula Student EV RWD · 23 Desember 2026 · Target MATLAB R2025b**

Mulai dari [petunjuk instalasi](../MULAI_V6.txt). Untuk meninjau hasil, buka [replay dua lap](Grid06.html), [dasbor baterai](reference/DAQ/Twin.html), dan [laporan pemeriksaan](docs/HASIL_UJI.md). Aset dan konfigurasi mobil berasal dari proyek ini. Model Formula 1 V14 tetap berdiri sendiri.

## Alur V6

Paket ini menambahkan START_V6, TWIN_V6, TWIN_PAIR_V6, MEASURE_V6, MULAI_V6.txt dan direktori V6 dalam folder FormulaLab yang sama. Versi lama dan hasil pengguna tetap terpisah. Tabel motor dan kapasitas asli tidak ditulis ulang.

- [Lihat studi 12 sesi](reference/Study.html) atau jalankan `START_V6('STUDY')`. Gunakan `START_V6('MATRIX')` untuk menghitung ulang 12 balapan. Waktu proses dapat panjang. Hasil baru berada di folder yang dilaporkan MATLAB.
- `START_V6('LAB')` menguji penghubung, sensor, geometri dan injeksi kesalahan tanpa lisensi Simulink. `START_V6('SELFTEST')` menjalankan 26 uji Python. Keduanya memakai Python 3.10 atau lebih baru melalui MATLAB.
- `q = START_V6('QUALIFY');` menjalankan VERIFY, CHECK, SELFTEST, COMPARE, SOLO dan HYBRID bertahap. Mulai di sesi MATLAB baru dengan sm_car tertutup. Masing-masing tahap disimpan di qualification.json. HYBRID dilewati bila SOLO gagal. Periksa q.passed dan q.stages. Hasil pengujian numerik sebelumnya tetap tersimpan di V6/reference.
- Perbandingan SL, LITE, MB memeriksa perubahan tiap kanal dan mencocokkan waktu rekaman 50 Hz dengan posisi, orientasi dan kecepatan di CSV 10 Hz. Toleransi studi terhadap SL adalah 0,50 m, 1 km/jam, 3°/s, 2 Wh, 1° dan 1/3,6 m/s untuk posisi, kecepatan maju, laju belok, energi, yaw dan vektor kecepatan. Rekaman melalui tombol Run memakai controller.csv. Pemanggilan sim otomatis juga menyimpan sensors.mat dan feedback.csv untuk pemeriksaan terpisah.
- SOLO menambahkan pemeriksaan kejadian tujuh manuver ke hasil penggerak. Ambang merupakan pilihan internal untuk tahap penyaringan. Contohnya lebih dari separuh sampel dekat jalur skidpad dan jarak lebih dari satu keliling lingkaran studi. Hasil tidak mengesahkan penyelesaian acara kompetisi.

## Jalur uji pertama

Jalankan perintah satu per satu di Command Window dari folder FormulaLab. Jalur relatif mengacu pada folder ini. Hindari folder kerja lama dan salinan template lain di MATLAB path.

    rehash
    which START_V6 -all
    r0 = START_V6('CHECK');
    r1 = START_V6('START','SL');
    assert(r1.checks.passed)
    r2 = START_V6('START','LITE');
    assert(r2.checks.passed)
    r3 = START_V6;
    assert(r3.checks.passed)

Sesi START berlangsung 25 detik waktu simulasi. Waktu komputer bisa lebih lama. Jika CHECK berhasil tetapi SL gagal, lihat pesan pertama di work/Grid6_*/ERROR.txt dan log proses. Jika SL lulus tetapi LITE gagal, periksa pemuatan sm_lib, nesl_utility, port mekanik dan satuan file STL. Jika hanya MB gagal, periksa sambungan putaran, kemudi, kompresi dan konverter perintah gerak. Jangan memaksa status lulus. Hindari Fast Restart dan Accelerator untuk proses dua arah ini.

| Perintah MATLAB | Yang dijalankan |
|---|---|
| START_V6('WEB') | Membuka rekaman bawaan. Tidak memerlukan Python atau Simulink |
| START_V6('VERIFY') | Memeriksa SHA-256 paket dan file dasar yang diperlukan. Gunakan sebelum mengubah konfigurasi |
| START_V6('SELFTEST') | Uji Python, termasuk injeksi torsi, data rusak, ban, A*, sensor dan replay |
| START_V6('CHECK') | Memeriksa path dan 32 aset CAD, lalu enam langkah pertukaran data. Tidak mengompilasi model |
| START_V6('COMPARE') | Menjalankan SL, LITE dan MB selama 25 detik, menyimpan backends.csv di results/FS6_COMPARE_* |
| START_V6('BUILD') | Membangun dan membuka diagram MB dua lap. Klik Run untuk memulai, kemudian REPLAY |
| START_V6('BUILD','SL') | Membuka versi Simulink diskrit agar sambungan delapan kendaraan mudah diperiksa |
| START_V6('RACE') | Menjalankan dua lap dengan tiga servis terjadwal dan pengendali A* + MPC pada #01 |
| START_V6('ATTACK') | Dua lap dengan A* dan pengendali kecepatan dasar pada #01 |
| START_V6('REACTIVE') | Dua lap dengan keputusan jalur reaktif dan MPC pada #01 |
| START_V6('AB') | Menghitung ketiga strategi di Python, merangkum waktu dan energi di paired.csv |
| START_V6('PIT') | Uji pit 64 detik untuk #33 dan #01 |
| START_V6('LAP') atau START_V6('WET') | Satu lap kering atau satu lap dengan zona basah |
| START_V6('DUEL') | Sesi 75 detik dengan semua peserta |
| START_V6('GEARS') | Uji 22 km pada siklus autocross FS untuk tiap rasio. Perhitungan ini bisa lama |
| START_V6('SOLO') | Memanggil tujuh uji satu mobil dari START_FS('ALL') |
| START_V6('HYBRID') | Eksperimen sm_car untuk #01 disertai tujuh lawan numerik |
| START_V6('TWIN') atau START_V6('CAN') | Menyelaraskan data DAQ atau CAN sintetis terhadap simulasi skidpad |
| START_V6('HOLDOUT') | Mengestimasi koreksi tegangan di slalom dan menguji parameter terkunci di skidpad |
| START_V6('REPLAY') | Pilih race.json dari satu sesi V6 lengkap di results. Rekonstruksi HTML, pemeriksaan dan ekspor Unreal |

Pilih backend sebagai argumen kedua untuk START, DUEL, PIT, LAP, WET, RACE, ATTACK dan REACTIVE. Pilihan MB adalah bawaan. LITE memakai tampilan roda tetap, SL memakai model diskrit dan PY memakai referensi Python. Contoh cepat untuk mencoba tanpa Simscape adalah `r = START_V6('PIT','PY');`. Untuk mengatasi Python ganda, jalankan `setenv('FS6_PYTHON','C:\lokasi\python.exe')` dengan lokasi Python 3.10+ yang benar. Ubah dashboard_Hz di settings.json menjadi 0 untuk menonaktifkan gambar MATLAB selama komputasi. Buat ulang model sesudah mengubah data atau memindahkan folder.

## Dependensi dan batas bukti

VERIFY memeriksa integritas rilis terhadap daftar SHA-256. Perubahan yang disengaja pada FS01.json, drivers.json atau settings.json akan dilaporkan. Simpan satu salinan rilis awal untuk pembanding. Jalankan CHECK sebelum menguji perubahan. Jika FS6_PYTHON tidak disetel, jalur FS5_PYTHON masih dapat dipakai. Setelah memasang versi ini, buat ulang diagram dengan START_V6. Model lama tetap mengacu pada kode versinya sendiri.

Pembangun mengakses port fisik melalui [nama dan label port Simscape](https://www.mathworks.com/help/simscape/ref/simscape.connection.connectionportproperties.html) dan [simscape.addConnection](https://www.mathworks.com/help/simscape/ref/simscape.addconnection.html). Mode SL memakai [Discrete State-Space](https://www.mathworks.com/help/simulink/slref/discretestatespace.html). Pemeriksaan sintaks tidak menjamin kompilasi di R2025b. Bila muncul kegagalan, kirim berkas kualifikasi beserta pesan pertama dari tahap yang gagal.

## Arsitektur simulasi

- Delapan mobil menerima perintah berdasarkan posisi, orientasi dan kecepatan masing-masing. Satu paket masuk memuat 48 sinyal. Balasan berisi 104 nilai kendali dan satu tanda berhenti. Satu langkah tunda sensor diprediksi kembali dengan gaya yang ditahan.
- SL mengintegrasikan posisi X, Y dan yaw beserta kecepatannya. MB menggunakan satu massa kaku planar per kendaraan dengan roda visual bergerak. LITE menghilangkan gerak visual roda. Kontak ban, dinamika vertikal, gerak roll dan pitch, baterai, motor serta perencanaan dihitung di Python untuk ketiganya. Delapan replika lengkap sm_car tidak dibutuhkan.
- Perintah lokal dikirim melalui stdin/stdout di komputer yang sama. Langkah kendali 20 ms. Model gaya memakai sepuluh langkah internal 2 ms. CSV setiap 100 ms ditambah sampel paling akhir. Tim harus menguji performa waktu nyata sendiri sebelum menggunakannya untuk HIL.
- Pengaturan penggerak satu motor, diferensial terbuka dan rasio 2,00 mengikuti FS01.json. Peta Power.MotorL2 dan kapasitas Power.Battery dibaca dari template R2025b. Puncak 200 Nm dan kapasitas 230 Ah tetap. Uji otomatis membandingkan 490 nilai asli. Profil delapan pengemudi dapat diedit di drivers.json.
- A* mempertimbangkan tiga koridor dan enam tahap 55 m, menilai perubahan jalur, tikungan dan prediksi trafik. Dijkstra mengaudit biaya dan keberadaan rute pada graf identik. Saat buntu, pengemudi mengikuti mobil di depannya. Pengendali prediktif longitudinal menguji sembilan percepatan konstan untuk delapan interval 0,2 detik. Kemudi mengikuti titik pandang ke depan. Perbandingan #01 mempertahankan periode keputusan 0,32 detik dan strategi pit.
- Lintasan memakai garis tengah yang sudah ada sepanjang 4.570,38 m. Profil kemiringan melintang, riak, kerb dan zona basah dibuat untuk studi. WET mengurangi faktor cengkeraman ke 0,78 di 1.070–1.820 m termasuk transisi 24 m. Permukaan kontak dihitung per roda. Visual memakai kemiringan melintang dari rumus yang sama. Riak per roda tetap dihitung dalam kontak ban. Posisi bangunan, kerb dan lingkungan merupakan interpretasi. Belum ada data survei elevasi baru.
- Sudut dasar bodi GP mengikuti visual proyek. Tombol Bodi GP atau Bodi FS01 mengubah skala gambar. Pemeriksaan fisika tetap memakai proyeksi selubung asumsi FS01 3,18 × 1,52 m dengan jarak sumbu roda 1,53 m. Dua bodi grafis yang tampak dekat memerlukan pemeriksaan jarak CAD terpisah.

## Mode HYBRID eksperimental

Gunakan sesi MATLAB baru dengan sm_car tertutup. Mode ini memerlukan seluruh dependensi proyek FS01 GP, termasuk paket Simscape untuk kendaraan dan baterai. Jalur kerja menggunakan work/FS01_GP. fs_build mempersiapkan salinan proyek, memeriksa struktur dan tabel, lalu penghubung menyisipkan Bus Assignment pada keluaran Driver di memori. Setelah simulasi, perubahan bus dibuang. Simulasi memerlukan konfigurasi CRG Hockenheim F yang sesuai.

Pengendali #01 menerima vektor FS01 berisi 35 kanal pada 50 Hz, mengirim sudut setir dan kedua pedal dengan tunda 20 ms. Lawan bereaksi terhadap #01. Gaya benturan lawan tidak diberikan ke sm_car. Arah vektor kecepatan pendekatan mengikuti yaw. Periksa arah setir, acuan koordinat, kondisi awal dan skala sinyal sebelum memperpanjang durasi. File sm_car_log.csv memuat kanal yang diobservasi. Beberapa kolom grid.csv khusus #01 menggunakan nol untuk menjaga bentuk tabel saat data tidak tersedia. Baca hybrid_scope.json sebelum analisis. Gunakan sm_car_log.csv untuk pengamat baterai. Hanya protokol dengan mobil tiruan yang sudah diuji di sini.

## Digital twin dan data masukan

Gunakan jalur file absolut atau jalur yang valid dari folder MATLAB saat ini.

    hasil = TWIN_V6('sesi_A.csv','referensi_A.csv',40,'DAQ','01');
    hasil = TWIN_V6('grid.csv','',0,'DAQ','01');
    hasil = TWIN_V6('can.csv','',40,'CAN','01');

Sediakan time_s, pack_V dan pack_A. Arus positif berarti pengosongan. Kanal tambahan meliputi number, source_s, state, soc dalam fraksi 0–1, speed_kmh, yaw_rate_dps, pack_C, motor_C, FL_rpm. Nama alternatif Speed, YawRate, Voltage, Current, SOC dalam persen, PackTemp, MotorTemp dan FLSpeed didukung. Kolom source_s diutamakan. Argumen ketiga adalah tunda dalam ms bila waktu sumber tidak tersedia. Jangan menganggap angka contoh 40 ms berlaku pada logger lain. Pisahkan tiap sesi pada file berbeda. Gunakan state bernilai OK jika ada. Status lain, sampel mundur atau data berusia di atas 250 ms dicatat dalam rejected.csv. Energi tidak diintegrasikan melintasi jeda di atas 250 ms.

Pengamat 1-RC dengan EKF dua keadaan mengestimasi SOC dan polarisasi. Rangkaian memakai tabel suhu dan SOC asli, noise model asumsi dan penolakan inovasi tegangan ekstrem. File estimate.csv memuat usia sampel, perkiraan tegangan, inovasi, ketidakpastian SOC, suhu model dan energi. Twin.html menyajikan grafik. RMSE awal dan terkoreksi membandingkan data input terhadap referensi pada waktu terima dan waktu sumber. Ini terpisah dari galat prediksi EKF.

Profil CAN bawaan merujuk examples/FS01.dbc, ID heksadesimal 510–514 dengan lima frame pada timestamp sama. Untuk frame dengan cap waktu berbeda pada profil ini gunakan CAN_ASYNC. Untuk DBC lain, dekode ke CSV DAQ lebih dahulu. Implementasi ini hanya membaca berkas atau baris JSON, tanpa transmisi ke kendaraan.

    py -3 -B V6/core/twin6.py --stream
    py -3 -B V6/core/holdout6.py results/studi_AB --train slalom.csv --test skidpad.csv --number 01

Pada mode stream kirim satu objek JSON per baris, misalnya `{"time_s":0,"pack_V":283,"pack_A":12,"soc":0.80,"pack_C":27}`. Waktu harus meningkat. HOLDOUT memakai satu sesi A untuk menyesuaikan skala R0 dan bias tegangan. Parameter disimpan di frozen.json sebelum pengujian sesi B. Kedua file harus memuat SOC dan suhu pack, mulai dengan asumsi polarisasi nol dan memakai waktu yang kontinu. Hasil tidak mengubah FS01.json. Kalibrasi mobil nyata tetap memerlukan pengukuran.

## Memakai data baru

    t = TWIN_V6('can.csv','',40,'CAN_ASYNC','01',10);
    p = TWIN_PAIR_V6('sesi_A.csv','sesi_B.csv','acuan_B.csv','01');
    g = MEASURE_V6('D:\DataFS01\mekanika');
    g0 = START_V6('GEOMETRY');

Angka 40 ms dan rentang maksimum 10 ms hanyalah contoh. Untuk data CAN, gunakan timestamp dan satuan DBC yang sesuai. TWIN_PAIR_V6 menyimpan evaluasi tegangan terkunci dan dasbor EKF nominal terpisah. MEASURE_V6 membandingkan kurva yang disediakan terhadap model. Lihat [petunjuk CSV](inputs/README.md).

## Membaca hasil dan menjalankan ulang

Setiap sesi membuat folder baru. Periksa checks.json, terutama passed, errors, sumber pemeriksaan dan nomor mobil. Periksa race.json untuk puncak per mobil, wheel_unload, waktu lap, residual prediksi dan perbedaan torsi. Lihat pit.json dan plans.csv untuk strategi, grid.csv untuk data, serta sensors.mat pada simulasi MATLAB. Unreal.csv berisi koordinat dalam cm dengan Y dan yaw dibalik, sudut rotasi dan kemudi, putaran roda dalam derajat dan ID peserta. Pengguna Unreal perlu menyiapkan aktor, titik acuan dan pemutar sendiri.

Tanpa MATLAB, gunakan Python 3.10+ dari FormulaLab. Pilih folder hasil yang belum pernah dipakai.

    py -3 -B V6/tests/verify6.py
    py -3 -B V6/tests/all6.py
    py -3 -B V6/core/lab6.py results/lab_baru
    py -3 -B V6/core/race6.py run results/coba PIT
    py -3 -B V6/web/build6.py results/coba
    py -3 -B V6/tests/pipe6.py results/loop START
    py -3 -B V6/tests/hybrid_probe6.py results/hybrid_probe

Pemodelan dan pemeriksaan inti memakai pustaka standar Python. Generator aset opsional memerlukan NumPy dan SciPy. Aset lengkap sudah disertakan. Pengujian browser opsional memakai Playwright. Lisensi sumber disertakan di source/LICENSE.md.
