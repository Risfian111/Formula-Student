# F1 V14N — Four-Corner Travel Envelope Audit (MATLAB R2025b)

V14N adalah analisis **respon bump/rebound terukur di test rig fixed-chassis**, menggunakan model V14M empat sudut yang sudah **PASS** kalibrasi. V14N **tidak** menambahkan ban, ground contact, hard stop, limit joint, atau chassis free.

## Basis validasi yang sudah dilakukan di PC pengguna

V14M hasil kalibrasi berhasil untuk FL/FR/RL/RR. Laporan: `F1_V14M_Report.mat`. NaturalLength FL/FR sekitar 317,29 mm; RL/RR sekitar 320,93 mm. Beban support masih asumsi sprung 642 kg dan distribusi depan 45%.

## Instalasi dan menjalankan

1. Ekstrak paket ini di folder manapun.
2. Pada MATLAB, arahkan Current Folder ke folder hasil ekstraksi.
3. Definisikan `root` lokasi **proyek V14 utama**, bukan folder ZIP:

```matlab
root = fullfile(fileparts(which('START_F1')), 'F1', 'V14');  % Add the repository root to the path first
INSTALL_V14N(root);
F1_V14N_preflight(root);
F1_V14N_build(root);
report = F1_V14N_run(root);
```

`F1_V14N_build` menghasilkan salinan `04_Results/F1_V14N_ALL_TravelEnvelope.slx`. Semua NaturalLength hasil V14M dipertahankan.

## Metode

- Pengujian 9 simulasi dengan gaya support tepat +World-Z, mengikuti profil ramp yang sudah digunakan V14M.
- Gaya support tiap roda = beban statis asumsi tiap sudut + `0, ±150, ±300, ±450, ±600 N`.
- Perubahan gaya diterapkan **bersamaan pada keempat roda**. Tidak mensimulasikan cornering, pitch, roll, atau transfer beban chassis bebas.
- Data diambil dari **Transform Sensor** (`F1_V14L_pos_FL/FR/RL/RR`) dan sensor gaya langsung coilover (`F1_V14L_coil_*`).
- Dibandingkan dengan baseline gaya support statis dalam waktu dan window hold yang sama.
- Diukur *steady displacement*, puncak transient relatif baseline, lateral shift, drift, serta kekakuan incremental hasil fit.

### Penting: arti batas travel

Default `N.assumedBumpEnvelope_mm=20` dan `N.assumedReboundEnvelope_mm=20` adalah **ambang rancangan sementara** yang dipilih untuk eksperimen numerik. Angka ini BUKAN limit mekanik hasil geometri 3D, clearance desain, posisi bump stop, maupun sertifikasi aman F1. `MarginToAssumedBumpEnvelope_mm` dan `MarginToAssumedReboundEnvelope_mm` mengukur margin **ke ambang asumsi** tersebut saja.

Untuk mengetahui batas fisik nyata, tahap lanjutan harus menambahkan *joint motion controlled sweep*, sensor jarak komponen, joint stops dan cek benturan komponen. Jangan mengartikan `[PASS] Numerical checks within PROVISIONAL envelope` sebagai validasi clearance fisik.

## Output

Di folder `04_Results`:

- `F1_V14N_SignedLoad_Cases.csv` — 36 baris (9 kondisi × 4 sudut)
- `F1_V14N_Corner_Envelope_Summary.csv` — 4 baris ringkasan
- `F1_V14N_Telemetry.csv` — sembilan simulasi, sensor Z dan gaya
- `F1_V14N_Report.mat` — struct `report` dan parameter uji
- `F1_V14N_Envelope.png` — grafik bila ekspor berhasil

## Jika simulasi gagal

Kirim output `F1_V14N_preflight(root)`, `F1_V14N_build(root)`, atau error pertama pada `F1_V14N_run(root)`. Builder memeriksa nama dan konfigurasi sensor/force. Jika `root requires Symbolic Math Toolbox`, variabel `root` kosong: definisikan ulang path proyek sesuai contoh.

## Batas validitas

Paket sudah diperiksa secara struktural dan **belum dieksekusi di MATLAB R2025b**. Tidak ada klaim bahwa V14N telah lulus solver. Hasil V14M dan model sebelumnya tetap aman. Benchmark ini tidak mencakup ground clearance, geometri full two-pivot A-arm, ban, gaya aerodinamika, dan chassis bergerak bebas.
