# Menggunakan pengukuran sendiri

Berkas CSV di folder ini hanya berisi kepala kolom. Salin berkas yang akan digunakan ke folder sesi baru. Pisahkan sesi A untuk kalibrasi dan sesi B untuk evaluasi. Jangan memakai ulang sampel dari sesi A.

## Sensor dan baterai

- Gunakan koma sebagai pemisah dan titik desimal. Waktu penerimaan `time_s` dan waktu sumber `source_s` dalam detik harus bertambah. Kolom sumber boleh dikosongkan jika tunda diketahui dan akan dimasukkan secara manual.
- Gunakan `state=OK`. Hapus kolom status jika tidak merekam status. `number` berisi nomor dua digit atau dihilangkan untuk satu mobil.
- `pack_A` positif berarti pengosongan. `pack_V` dan `pack_A` diperlukan. Kolom `soc` memiliki rentang 0–1. Alternatif `SOC` atau `soc_pct` memakai persen. Suhu dalam °C. Untuk uji A/B, SOC dan suhu pack diperlukan.
- Untuk CAN, gunakan ID heksadesimal 510 sampai 514 sesuai `examples/FS01.dbc`, DLC 8, dan 8 byte heksadesimal pada `data_hex`. Mode CAN memakai waktu yang sama. CAN_ASYNC membentuk grup dengan rentang waktu terbatas dan memakai waktu terima terakhir. Satu frame hanya boleh digunakan sekali. Jangan gunakan profil ini langsung pada DBC kendaraan yang berbeda.
- Sesi dinilai memakai tabel asli mobil FS01. Kesesuaian kapasitas, tegangan, konfigurasi kendaraan, urutan sensor dan satuan perlu dikonfirmasi lebih dahulu. Fitur ini hanya membaca berkas.

## Perbandingan mekanika

Jalankan `r = MEASURE_V6('D:\DataFS01\mekanika');` dengan satu atau beberapa CSV berikut. Hapus templat kosong dari direktori masukan. Setiap file perlu minimal dua baris pengukuran. Keluaran tersimpan pada direktori baru di results.

| CSV | Definisi |
|---|---|
| steering.csv | Posisi rack dalam mm pada simpangan vertikal nol, sudut roda kiri dan kanan dalam derajat. Positif ke kiri. Rentang tabel −17 hingga 17 mm. |
| tyres.csv | Kecepatan maju roda dalam m/s, beban normal N, faktor grip, slip longitudinal sebagai fraksi, sudut dari atan2(vy,vx) dalam derajat, gaya lokal Fx dan Fy dalam N. Sumbu Y ke kiri. Uji memakai vx minimal 3 m/s. |
| road.csv | Jarak sepanjang garis tengah dalam m, offset ke kiri dalam m dan tinggi lokal dalam mm terhadap datum jalan yang sama. Kurangi elevasi global yang tidak ada di model. |

Kolom error dihitung sebagai data dikurangi model. RMSE dan puncak absolut berada di engineering.json. Status passed memeriksa konsistensi internal geometri. Penilaian kecocokan fisik membutuhkan toleransi dan ketidakpastian sensor dari tim.
