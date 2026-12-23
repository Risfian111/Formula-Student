# F1 V14Q3 — Rear Chassis Wheel-Well Candidate & Solver Retest (MATLAB R2025b)

## Mengapa V14Q3 diperlukan

V14Q2 menjalankan 9/9 simulasi, tetapi **sampel geometri ban belakang RL/RR beririsan dengan chassis berbentuk Brick Solid** pada seluruh sampel: jarak sampel terburuk −43,239 mm. Ban depan FL/FR menunjukkan jarak positif +34,509 mm dalam kasus yang sama. Hasil tersebut berlaku hanya untuk **silinder ban dan brick chassis** yang ada pada model, bukan CAD F1 sesungguhnya.

**V14Q3 memperbaiki geometri PROTOTIPE dalam SALINAN model V14P**, bukan sekadar mengubah hasil di tabel:

- Rangka chassis pusat (`Fixed_Chassis`) menjadi Brick Solid sepanjang 3.05 m, lebar 1.020 m, tinggi 0.30 m.
- Dua panel samping kiri/kanan, masing-masing berukuran 2.625 × 0.065 × 0.30 m, mulai pada X = −1.100 m sampai X = +1.525 m. Sisi luar bagian tengah/depan tetap selebar 1.150 m.
- Ketiga solid terhubung secara kaku memakai `Rigid Transform` dan tetap terikat ke **frame chassis lama**, sehingga mounting suspensi dan hardpoint tetap identik.
- Massa total chassis 642 kg dipertahankan melalui distribusi volumetrik di ketiga solid. **Distribusi massa, pusat massa dan inersia BERUBAH**; pengaruhnya wajib dimodelkan ulang saat V15 (chassis bebas).
- Soft stops, wheel-center sensors, rotation matrix sensors, empat suspensi, coilover dan preload hasil V14M tetap ikut dalam SALINAN model.
- Model salinan bernama `F1_V14Q3_ALL_RearTaper.slx` dan ditempatkan di `04_Results`.

**V14Q3 bukan desain monocoque F1.** Tidak mengevaluasi kepatuhan regulasi FIA, kelayakan struktur, aerodinamika, cockpit, suspension-link clearance, ban deformable, steering sweep, atau interaksi fisik/collision contact.

## Instalasi dan eksekusi

Pastikan MATLAB sedang memakai proyek V14 yang telah menyelesaikan V14P dan V14Q2. Definisikan root bila MATLAB Workspace baru:

```matlab
root = fullfile(fileparts(which('START_F1')), 'F1', 'V14');  % Add the repository root to the path first
```

Buka folder ZIP yang diekstrak sebagai Current Folder, kemudian:

```matlab
INSTALL_V14Q3(root);
design = F1_V14Q3_design(root);  % audit geometris dan estimasi CG, read-only
built  = F1_V14Q3_build(root);   % salin V14P dan ubah geometri chassis pada model BARU
report = F1_V14Q3_run(root);     % 5 simulasi x 12 s (baseline dan RL/RR +/-1150N)
```

Opsional, untuk menambahkan pengujian FL/FR:

```matlab
reportAll = F1_V14Q3_run(root,'ALL');  % 9 simulasi x 12 s
```

Simpan log output MATLAB dan kirim agar angka dan status dapat diperiksa. Jangan menganggap V14Q3 PASS sebelum solver di komputermu berhasil.

## Hasil dan evaluasi

`04_Results/F1_V14Q3_CompoundRearClearance_REAR_{Cases,Summary}.csv`, `..._Report.mat`, dan `F1_V14Q3_CompoundRear_TopView.png`.

Setiap simulasi membandingkan **Brick lama** dan **geometri chassis bertingkat baru** menggunakan posisi/orientasi roda 3D dari *simulasi yang sama*. Dengan demikian, data perbandingan tidak tercampur oleh perubahan lintasan gerak akibat pemodelan.

`CandidateWorstSampleGap_mm >= +10` dan `CandidateMaxOverlapPercent = 0` untuk seluruh roda menjadi kriteria **PASS sampled primitive proxy clearance** pada kasus yang diuji. Hasil PASS bukan jaminan bebas benturan CAD 3D/kontinu, sehingga tidak boleh dipakai untuk sertifikasi mekanik.

## Data perhitungan awal (nominal geometri, BUKAN hasil solver)

- Chassis lama = 3050 × 1150 × 300 mm.
- Chassis bertingkat bagian belakang = 3050 × 1020 × 300 mm (core), plus dua panel depan 2625 × 65 × 300 mm.
- Sampel ban nominal belakang: gap candidate sekitar **+25 mm** dibanding Brick lama **−40 mm** (perhitungan independen geometri tanpa deformasi/rotasi).
- Sampel ban nominal depan: gap sekitar **+37,5 mm** pada Brick lama maupun baru.
- Pembagian massa kandidat (dibaca ulang dari model oleh `F1_V14Q3_design`) menghasilkan perkiraan pergeseran CG chassis ke **+21 mm X**. Tidak dipakai untuk free-chassis tanpa kalibrasi.

## Jika builder/solver gagal

Kirim log dari `F1_V14Q3_design`, `F1_V14Q3_build`, atau `F1_V14Q3_run`. Builder membuat backup bila ada file model kandidat sebelumnya. Model V14P/V14O/V14M/V13 tidak disimpan ulang atau diubah oleh package ini.

## Urutan setelah V14Q3

1. Validasi minimum clearance pada geometri CAD nyata termasuk swept suspension links, upright, rocker, dan kemudi.
2. Revisi dua pivot A-arm / caster / kingpin / rack steering, lalu ulangi analisis camber dan toe.
3. Kunci baseline prototipe V14 dan baru integrasikan chassis 6-DOF, tire-ground, load split dan sifat inersia yang terukur pada V15.
