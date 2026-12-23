# F1 V14Q.2 — Rear Tire–Chassis 3D Primitive Clearance Audit (MATLAB R2025b)

## Tujuan

Memeriksa indikator V14O `rear AABB side gap = -42.7 mm` pada **geometri simulasi yang benar-benar digunakan**, dengan data posisi `p` dan orientasi `R` 3D dari V14P.

Paket ini **tidak mengubah** `.slx`, parameter suspensi, preload, 48 hardpoint, `sm_car.slx`, atau V13. Hasil CSV/MAT/PNG baru disimpan di `04_Results`.

## Batas fisika dan geometri yang sangat penting

- Chassis V14 adalah **Brick Solid** berukuran 3.05 × 1.15 × 0.30 m, **bukan CAD monocoque F1 nyata**.
- Ban V14 adalah **Cylindrical Solid** berjari-jari 0.355 m, lebar depan 0.305 m, belakang 0.405 m. Bentuknya **silinder pejal**, bukan ban toroidal atau carcass ban.
- Algoritma mengevaluasi permukaan silinder yang disampel terhadap volume brick, menggunakan posisi 3D dan rotasi frame roda. Sampel di dalam brick adalah **bukti overlap dua geometri primitif model ini**. Nilai positif bukan sertifikasi bebas tabrakan kontinu; sampel dapat melewatkan benturan di antara titik/waktu sampling.
- Jarak negatif yang dilaporkan adalah *signed distance sampel permukaan silinder ke box*, **bukan kedalaman penetrasi kontak fisik yang tervalidasi**.
- Belum memeriksa swept solids wishbone, upright, pushrod, rocker, wheel steering envelope, dan CAD eksterior. Tidak ada kontak fisik ban-chassis pada Simscape ini.
- Jangan langsung memperkecil ukuran ban atau track untuk menghilangkan hasil overlap. Pertimbangkan **lokal wheel-well atau taper chassis** setelah pemeriksaan CAD nyata.

## Cara menjalankan

```matlab
root = fullfile(fileparts(which('START_F1')), 'F1', 'V14');  % Add the repository root to the path first

INSTALL_V14Q2(root);
info   = F1_V14Q2_preflight(root);
report = F1_V14Q2_run(root);          % default REAR: 5 simulasi x 12 detik
```

Opsional bila semua sudut perlu uji bump/rebound:

```matlab
reportAll = F1_V14Q2_run(root,'ALL'); % 9 simulasi x 12 detik
```

Model V14P ditutup atau dibiarkan terbuka *tanpa unsaved edits* sebelum menjalankan. Simulasi tidak menyimpan SLX.

## Keluaran

- `F1_V14Q2_3D_ProxyClearance_Cases.csv` — setiap kasus dan setiap sudut
- `F1_V14Q2_3D_ProxyClearance_Summary.csv` — margin dan flag per sudut
- `F1_V14Q2_3D_ProxyClearance_Report.mat` — report lengkap
- `F1_V14Q2_Nominal_ProxyGeometry.png` — ilustrasi geometri primitif nominal, bukan foto/CAD

**Catatan:** menjalankan `ALL` sesudah `REAR` akan menimpa hasil V14Q2 dengan hasil `ALL` (tidak mengubah laporan V14 lain).

## Membaca hasil

- `WorstSampledSurfaceDistance_mm < 0`: permukaan silinder sampel masuk ke volume chassis brick → **proxy overlap**.
- `WorstSampledSurfaceDistance_mm > 0`: sampel yang diuji tidak masuk box → **bukan** jaminan bebas interferensi.
- `MinimumInboardTireSurfaceAbsY_mm`: tepi terdalam ban dalam sumbu Y; digunakan untuk opsi teoretis lebar chassis *lokal* yang memberikan jarak lateral 10 mm pada kondisi tersampel.
- `rearLocalWidthSufficientFor10mmYSeparation_mm`: perkiraan batas lebar chassis lokal belakang, **bukan** perubahan otomatis, bukan kelayakan struktural/ergonomi/FIA.

## Setelah V14Q.2

1. Bila rear proxy benar-benar overlap, buat geometri monocoque/wheel-well **terpisah** dari Brick Solid mass reference, dan audit swept envelope pada CAD sesuai bentuk aktual.
2. Memastikan perubahan geometri dan inertial mass konsisten; jangan memodifikasi Brick Solid baseline V14 tanpa backup.
3. Selesaikan validasi A-arm dua pivot, steering rack dan joint axis sebelum V15 chassis bebas dan kontak ban-jalan.

## Validasi paket

Kode telah diperiksa secara statis dan geometri nominal dibandingkan dengan perhitungan numerik independen. **Belum diuji langsung pada MATLAB R2025b**; hasil solver hanya dapat dikonfirmasi di instalasi pengguna.
