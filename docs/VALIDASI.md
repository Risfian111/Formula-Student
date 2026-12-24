# Catatan teknik dan hasil verifikasi FS01

**Versi 3** • Baca [hasil GRID 08](GRID.md) untuk pengujian delapan mobil. Bagian berikut menjelaskan model dasar dan verifikasi mode solo dari rilis sebelumnya.

**Keputusan utama** • Formula Student EV satu motor belakang. Rasio awal 2,00. Peta motor dan kapasitas baterai dipertahankan. F1 V14 diuji terpisah.

## 1 · Apa yang sudah diuji

Versi 2.0 memisahkan verifikasi teknis dari tampilan Grand Prix. Lihat [panduan Grand Prix](GRAND_PRIX.md) untuk metode uji dan asal gambar.

| Pekerjaan | Bukti | Status |
|---|---|---|
| Integritas arsip, struktur SLX, arah perintah torsi, tabel dan regresi | `tests/test_package.py` dan `docs/tests.txt` | 10 dari 10 uji Python lulus pada konfigurasi rilis |
| Integrasi tampilan GP, bus SOC, geometri visual, jejak waktu dan perhitungan ulang putaran | `tests/test_grandprix.py` dan `docs/tests.txt` | 10 dari 10 uji tambahan Python lulus |
| Pemutar lokal dan video | `docs/dashboard.txt` serta `docs/render.txt` | Enam kamera diperiksa melalui OpenGL ES dan 500 bingkai video dirender |
| Toleransi langkah waktu | `examples/convergence.csv` | 9 skenario selesai pada 2 ms dan 1 ms, semuanya dalam ambang studi |
| Geometri kaku dan posisi relatif permukaan | `comparison.json`, `clearance.json` dan CSV di `examples` | 252 solusi satu sisi dan 504 posisi kiri/kanan per konfigurasi |
| Simulasi energi kontinu | `examples/endurance.json` dan `endurance.csv` | 22 km diselesaikan di sirkuit latihan sintetis |
| Logika dashboard | `docs/dashboard.txt` | Penggantian skenario, kanal, waktu serta impor CSV diuji dengan Node.js. Tampilan visual di peramban belum diperiksa |
| MATLAB, Simulink dan Simscape | `START_FS` serta `START_F1` | Build dan pengujian dengan solver belum dijalankan |
| Mobil asli, uji lintasan, hasil CFD, HIL dan koneksi langsung Unreal | Memerlukan pengukuran, perangkat dan lingkungan masing-masing | Belum terverifikasi |

Angka berikut berasal dari model numerik pendamping. Gunakan untuk menilai sensitivitas dan memprioritaskan pengujian. Jangan menggunakannya sebagai waktu resmi, jaminan jarak bebas, dasar pembuatan komponen atau kalibrasi keselamatan.

## 2 · Penggerak dan identitas data

Di `engine/fs_topology.m`, tiga subsistem motor pada salinan kerja diganti batas pasif dengan arus, aliran panas dan torsi nol. Roda depan tetap bebas. Port mekanik pasif R2 yang tidak dipakai dipisahkan dari bus poros. Tiga terminal diferensial memenuhi `2ωC = ωL + ωR` dan `TL = TR`. Kedua keluaran masuk ke reduksi identik di belakang. Kecepatan kedua roda boleh berbeda saat belok. Diferensial ideal ini belum memodelkan kelonggaran, gesekan internal atau penguncian.

Label bawaan `Electric L1 R1 L2 R2` dan nama bus `MotorL2` dipertahankan untuk kompatibilitas. Pada model hasil build, cari blok hijau `FS01 Traction motor` dan `FS01 Open differential` di `sm_car/Vehicle/Vehicle/Powertrain/Power/Electric L1 R1 L2 R2`. Pengontrol Default merutekan permintaan hanya melalui Gain1. Tiga gain lainnya nol. Hindari pemilihan ulang varian empat motor dari antarmuka template.

| Data | Rujukan dan pemeriksaan |
|---|---|
| Torsi dan putaran | `Power.MotorL2.TorqueSpd`, 14 titik, torsi puncak 200 Nm |
| Efisiensi | `LossTable` dan `ThermalLoss`, matriks 14 × 11 pada 25 dan 100 °C |
| Baterai | `Power.Battery`, tegangan tanpa beban dan resistansi terminal terhadap SOC dan suhu. Tujuh nilai kapasitas masing-masing 230 Ah. SOC awal 0,80 |
| Identitas tabel | Python membaca preset langsung dari ZIP. `fs_guard.m` memeriksa 490 nilai pada 19 bidang terhadap `source/template_tables.json`. Ketidakcocokan menghentikan build |

Kapasitas Ah tidak menentukan energi kWh tanpa data tegangan. Studi menghitung energi terminal dari integral tegangan × arus dan memperbarui SOC melalui integrasi arus. Tidak ada penggantian baterai menjadi paket kecil khusus kompetisi.

## 3 · Perubahan fisik yang dimodelkan

Analisis jarak bebas di bagian ini memakai permukaan teknik FS01_Aero.STL pada CORE. Hasilnya tidak memvalidasi ruang bebas, struktur atau aerodinamika selubung bergaya F1 pada GP.

| Besaran | Template | FS01 |
|---|---:|---:|
| Jarak sumbu roda | 1.530 mm | 1.530 mm |
| Lebar jejak depan / belakang | 1.238 / 1.150 mm | Sama |
| Radius ban bebas | 233,23 mm | Sama |
| Y dudukan luar tie rod depan kiri | 592,46 mm | 604,46 mm |
| X dudukan dalam tie rod belakang kiri | 17,82 mm | 7,82 mm |
| Z dudukan dalam tie rod belakang kiri | 248,14 mm | 248,328 mm |
| Elemen aero depan terpisah | Posisi semula | Geser 50 mm tiap sisi ke arah tengah |
| Pegas depan / belakang | 82.087,5 / 76.625 N/m | Sama |
| Koefisien redam depan / belakang | 750.000 / 750.000 Ns/m | 6.000 / 6.100 Ns/m sebagai dugaan awal |
| Pusat tekanan dari gandar depan | 800 mm ke belakang | 826,2 mm ke belakang, target beban aero depan 46% |

Posisi tie rod menggunakan kerangka lokal gandar kiri lalu dicerminkan. Posisi roda ditentukan oleh lima kendala panjang, dengan perpindahan vertikal ditetapkan. Sampel terdiri dari tujuh posisi vertikal (−26, −20, −10, 0, 10, 20 dan 26 mm), 35 posisi rack depan (−17 sampai 17 mm dengan interval 1 mm) dan rack belakang tetap. Rentang ±26 mm merupakan target studi. Ketersediaan langkah tersebut pada damper dan sambungan asli perlu dibuktikan. Angka ±17 mm dipakai saat analisis geometri dan belum menjadi pembatas mekanis baru di Simscape.

| Indikator pada sampel | Template | FS01 |
|---|---:|---:|
| Deviasi toe depan terbesar pada rack netral | 0,0840° | 0,0488° |
| Deviasi toe belakang terbesar | 0,1484° | 0,1043° |
| Rentang estimasi jarak ban paling kritis ke permukaan STL | −29,54 hingga −27,54 mm | +10,06 hingga +12,06 mm |
| Celah terendah tie rod ke lengan menurut pendekatan batang | 0,68 mm | 7,48 mm |

**Lokasi kritis.** Model awal menunjukkan tumpang tindih di FR saat rack +17 mm dan roda −26 mm. Setelah revisi, titik paling dekat berpindah ke RR saat roda +26 mm. Pengukuran memakai selubung ban silindris tertutup dan 23.028 segitiga dari lima STL. Algoritme membagi segitiga secara adaptif dengan rentang batas 2 mm. Pengujian batang mengurangi jarak antarsumbu dengan asumsi jumlah radius 16 mm. Nilai positif hanya berlaku pada sampel dan bentuk pendekatan tersebut.

**Kemudi.** Pada rack +8 mm, sudut FL dan FR mencapai 9,716° dan 9,166°. Rata-rata 9,441° mendekati sudut sepeda ekuivalen 9,518° untuk radius 9,125 m. Selisih roda 0,550° masih di bawah nilai ideal geometris 1,253° pada posisi tersebut. Tentukan sasaran Ackermann berdasarkan karakter ban, beban dan slip terukur sebelum menetapkan dudukan akhir.

Dua kelompok terpisah pada STL aero digeser tanpa membelah segitiga. Tinjau ulang braket, posisi baut, celah terhadap komponen lain dan koefisien aero pada CAD asli. Simulasi belum mencakup deformasi ban, kelenturan struktur, toleransi manufaktur, seluruh posisi kontinu, selang, ujung sambungan atau kontak antarsemua komponen. Cd 1,0 dan Cl −2,5 masih memakai nilai template.

## 4 · Hasil perhitungan pendamping

| Uji | Hasil rilis | Cara membaca |
|---|---|---|
| Grand Prix | 4.572,83 m dalam 205,134 s. Kecepatan puncak 90,14 km/jam | Putaran numerik pada garis tengah proyek. Deviasi lokal maksimum 1,087 m, energi neto 885,88 Wh. SOC akhir 78,636% |
| Akselerasi | 75 m dalam 5,888 s, kecepatan akhir 88,13 km/jam | Dari diam, rasio 2,00, energi terminal 43,08 Wh |
| Pengereman | 14,56 m dalam 1,684 s | Dari 60 km/jam hingga kecepatan ≤0,1 m/s. Energi kembali sekitar 0,51 Wh |
| Meluncur bebas | 37,52 km/jam setelah 12 s | Awal 60 km/jam, lintasan datar |
| Respons kemudi | Durasi 6 s | Masukan setara sudut roda 3,5°. Lihat yaw rate, ay dan roll |
| Tonjolan kiri | Durasi 4 s | Profil setinggi 14 mm dan panjang 1,3 m |
| Grip asimetris | Durasi 5 s | Skala grip RL 0,48. Selisih kecepatan puncak antar langkah waktu paling besar, 0,268 km/jam |
| Slalom sintetis | Deviasi puncak 0,250 m | Jarak terhadap titik referensi lokal |
| Skidpad | Putaran kedua kanan 7,768 s dan kiri 7,766 s | Dua putaran per sisi, waktu dihitung dari indeks lintasan |
| Autocross latihan | 20,154 s | Satu lintasan sekitar 197 m. Panjang dan bentuk dirancang untuk uji berulang |
| Endurance latihan | 22 km, 2,308 kWh neto, SOC 80,00% menjadi 76,46% | 111 lap penuh dan sebagian lap berikutnya. Kondisi termal serta SOC diteruskan antarlap |

Studi rasio di `examples/ratios.csv` mencakup sembilan pilihan dari 1,75 hingga 4,00. Rasio 2,50 menurunkan waktu 75 m ke 5,269 s sambil menaikkan energi ke 53,91 Wh dan mencapai batas buatan 235 A. Rasio bawaan tetap 2,00 sampai ada data arus, suhu dan batas putaran yang diizinkan tim.

**Batas model pendamping.** Gerak bodi memakai pendekatan sudut kecil, empat massa roda vertikal dan empat putaran roda. Gaya ban merupakan penyederhanaan Magic Formula dengan elips gesek. Sudut kemudi memakai tabel geometri pada ketinggian nominal. Bump steer dinilai terpisah. Tidak ada model termal ban, rugi aksesori lengkap, respons inverter terperinci atau pengujian batas kekuatan.

**Uji sensitivitas langkah waktu.** Selisih mutlak harus di bawah 0,12 s, 0,60 m, 0,40 km/jam serta 0,10 Wh ditambah 1,5% nilai mutlak energi acuan. Kedua langkah waktu juga harus memenuhi pemeriksaan masing-masing skenario. Ini mengukur kepekaan numerik. Akurasi terhadap mobil tetap memerlukan data pengukuran.

## 5 · Mengubah konfigurasi

| Bagian `FS01.json` | Berlaku pada |
|---|---|
| `motor.gear` dan `battery.initial_soc` | Simscape dan studi numerik |
| Titik tie rod, pegas, peredam dan parameter aero | Keduanya. Kecepatan, inersia serta gaya pada masing-masing model dihitung dengan tingkat detail berbeda |
| `geometry.aero_inset_mm` | STL teknik CORE memakai 50 mm. Jika berubah, buat ulang mesh dan pengujian. Peluncur native memeriksa nilainya |
| Dimensi dasar dari preset | Peluncur membandingkannya dengan geometri template. Untuk mengubah wheelbase atau track, sesuaikan seluruh titik terkait dan tinjau ulang CAD |
| `screen`, rasio gerak, stabilizer pendekatan, efisiensi reduksi, regen, batas arus, parameter 1RC dan pendinginan tambahan | Hanya perhitungan pendamping. Massa total 300 kg, massa tak terpegas 12 kg per roda, target slip 0,11 dan bias rem depan 62% adalah asumsi |
| `viewer` | Tampilan langsung, kamera awal 1–6 dan pembaruan maksimal 20 Hz dalam waktu simulasi |
| `gates` | Ambang pemeriksaan poros untuk MATLAB, toleransi geometri dan batas lintasan untuk analisis |

Studi memakai batas arus pelepasan 235 A dan pengisian 55 A. Kontrol traksi, pengurangan torsi karena suhu dan pembagian rem regeneratif merupakan strategi uji Python. Simscape menggunakan kontrol, baterai, pendinginan dan rem dari arsitektur template yang disesuaikan untuk jalur penggerak FS01. Profil pedal dan kondisi awal kedua model berbeda. Angka hasil keduanya tidak dapat dipertukarkan.

## 6 · Pemeriksaan hasil native dan instrumentasi

1. Tinjau struktur melalui `START_FS('BUILD')`. Pastikan ketiga blok pasif, dua poros keluaran diferensial, satu motor dan kontrol Default aktif. Periksa distribusi massa serta keadaan awal setelah model mencapai keseimbangan.
2. Jalankan `START_FS`. Torsi poros depan harus di bawah 0,5 Nm, perbedaan belakang di bawah 1 Nm, puncak belakang di atas 2 Nm, puncak motor di atas 1 Nm dan kendaraan bergerak lebih dari 0,2 m. Tegangan harus positif dan SOC harus berada dalam rentang pemeriksaan. Uji awal harus mencapai 4 s.
3. Jalankan `START_FS('ALL')`. Periksa sendiri apakah setiap event selesai, termasuk waktu akhir, arah yaw, posisi akhir, kecepatan saat rem mulai bekerja, kemajuan skidpad dan kondisi berhenti. ACCEL memakai permintaan pedal 77% dan deteksi 75 m. BRAKE mengerem setelah akselerasi selama 4 s. Logika `driveChecks` terutama menguji penggerak.
4. Untuk korelasi dengan kendaraan, rekam massa bersama pengemudi, beban tiap sudut, data pegas dan damper, rasio gerak, koordinat aktual titik sambung, kurva ban, kecepatan keempat roda, rack, IMU, arus, tegangan, SOC dan suhu pada basis waktu bersama. Ulangi kondisi masukan yang sama sebelum menghitung galat.

`engine/fs_channels.m` mendefinisikan 35 kanal GP atau 22 kanal CORE ditambah waktu. Pose menggunakan m dan rad. Kolom `_raw` mempertahankan nilai keluaran bus. Pemutar memakai rad/s untuk putaran roda. SOC di bus merupakan persen yang dihasilkan Gain2 dengan penguatan 100. CSV menyajikan `soc_pct` dan `soc` sekaligus. Integral `terminalSigned_Wh` mengikuti arah sensor arus template. Verifikasi tandanya melalui perubahan SOC. Dalam studi pendamping, arus positif berarti pelepasan dan SOC disimpan sebagai fraksi.

`examples/daq.csv` berisi data skidpad dengan derau dan jeda dua sampel pada 50 Hz. ID `0x512` sengaja hilang selama 15 sampel antara detik 2,0 hingga sebelum 2,3. `can.csv` dan `FS01.dbc` menyimpan frame virtual 0x510 sampai 0x514 dengan empat bilangan bertanda 16-bit little-endian per frame. `ReplayUE.csv` menyajikan posisi dalam cm dan rotasi dalam derajat. Sumbu Y dibalik untuk tampilan. Tidak ada pengiriman ke bus mobil.

## 7 · Cabang F1 V14

V14 memakai rig dengan sasis ditahan dan tie rod berupa kendala panjang ideal. V14N pernah menghasilkan laju roda incremental sekitar 49,62 dan 51,26 N/mm. Angka rancangan awal 165 dan 145 N/mm disimpan terpisah. Keduanya tidak digunakan sebagai parameter pegas FS01.

V14R2C membedakan port gaya `f_in` atau `f` dari frame `F`. Pengujian menyimpan data posisi dan orientasi, menguji jumlah serta cakupan waktu sampel, kemudian menilai respons rack, batas gaya, simetri dan celah pendekatan. Ambang studi meliputi galat penahanan 0,25 mm, drift 0,10 mm/s, batas gaya ±250 N, saturasi maksimum 1%, simetri 0,10°, beda yaw analitis 0,20° dan celah pendekatan sekurang-kurangnya 10 mm. ZERO hanya memeriksa kondisi netral. Keberhasilan solver tidak otomatis memenuhi seluruh ambang.
