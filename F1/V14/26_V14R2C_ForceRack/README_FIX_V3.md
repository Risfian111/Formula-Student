# F1 V14R2C FIX V3 (MATLAB R2025b) — Fix ambigu port F vs f_in

## Penyebab yang dipastikan dari log V2

Joint: `B, F, f_in` dengan `MotionActuationMode=ComputedMotion` dan
`TorqueActuationMode=InputTorque`.

Baris V2 `strcmpi(n,'f_in') | strcmpi(n,'f')` secara tidak sengaja memilih
**dua** port: `F` (frame/follower, karena compare case insensitive terhadap
`f`) dan `f_in` (input gaya). `assert(numel(ix)==1)` kemudian gagal.

## Yang berubah di V3

Hanya pemeriksaan/seleksi port gaya pada `F1_V14R2C_build.m`, kini
menyeleksi `f_in` secara case-sensitive dan menerima `f` kecil hanya sebagai
fallback. Menambahkan diagnostic `[R2C PORT CHECK]`.

File lain dari V2 dibawa utuh agar paket bisa diekstrak lengkap. `R2B`,
`V14R1`, `sm_car`, `V13`, `V14Q3` tidak disentuh skrip ini.

## Instalasi

1. Tutup R2B/R2C di Simulink tanpa menyimpan perubahan yang tidak perlu.
2. Ekstrak ZIP V3 ke root `F1_V14_Multibody_Engineering_R2025b`,
   dan izinkan overwrite di folder `26_V14R2C_ForceRack` saja.
3. Pastikan MATLAB Current Folder adalah root dengan `04_Results`.
4. Jalankan:

```matlab
root = pwd;
addpath(fullfile(root,'26_V14R2C_ForceRack'),'-begin');
rehash;
clear F1_V14R2C_build;
which F1_V14R2C_build -all
info = F1_V14R2C_build(root);
```

Jika `[R2C BUILT]` muncul, baru lanjut:

```matlab
zero = F1_V14R2C_run(root,'ZERO');
```

**Jangan** jalankan SHORT/FULL sampai ZERO selesai dan memenuhi pemeriksaan
solver. Jika gagal kirim output Command Window (error lengkap).

## Status uji

- Lulus: perbandingan port literal `B, F, f_in` dan inspeksi skrip statis.
- Belum diuji: eksekusi MATLAB R2025b, solver dan mekanika actual.
- R2C hasil gagal sebelumnya berupa salinan byte-identik R2B akan diarsipkan
  otomatis; output R2C lain tidak akan ditimpa.

## Perhatian

Fakta bahwa model berhasil dibangun tidak berarti steering mechanism sudah
bebas dari overconstraint. PD dan sat +/-250 N masih asumsi awal.
