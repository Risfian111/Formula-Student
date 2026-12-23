# F1 V14R2C — Patch FIX V2 (MATLAB R2025b)

## Mengapa build sebelumnya gagal?

`F1_V14R2C_build.m` lama menggunakan `assert` yang hanya menerima
`MotionActuationMode=InputMotion` dan `TorqueActuationMode=NoTorque`.
Ternyata file `.slx.autosave` R2B dalam ZIP sumber sudah berisi
`ComputedMotion` dan `InputTorque`. Jika R2B lokal menggunakan keadaan
tersebut, build lama akan berhenti sebelum modifikasi model.

FIX V2 menerima tiga keadaan awal:

- `InputMotion / NoTorque` — sumber motion-driven normal
- `ComputedMotion / NoTorque` — sumber free-motion tanpa aktuator
- `ComputedMotion / InputTorque` — sumber force-driven yang pernah diedit

Keadaan lain dihentikan secara aman dan dilaporkan. Builder tetap
menghapus converter command lama pada SALINAN R2C, lalu membuat aktuasi
force-driven via PD dan saturasi. Sumber R2B tidak diedit.

## Instalasi

1. Pastikan sudah menutup model R2B dan R2C di Simulink tanpa menyimpan perubahan yang tidak diinginkan.
2. Ekstrak ZIP FIX V2 ke root `F1_V14_Multibody_Engineering_R2025b`.
3. Izinkan overwrite file `F1_V14R2C_build.m` dan README **di folder `26_V14R2C_ForceRack` saja**.
4. Tidak perlu mengubah model R2B, V14R1, atau script lain.

## Jalankan

```matlab
root = pwd;
addpath(fullfile(root,'26_V14R2C_ForceRack'),'-begin');
rehash;
which F1_V14R2C_build -all
D = F1_V14R2C_diagnose(root);
info = F1_V14R2C_build(root);
zero = F1_V14R2C_run(root,'ZERO');
```

- Jika hasil build gagal lagi, **kirim Command Window error lengkap**.
- Bila run ZERO belum selesai, jangan dulu melakukan SHORT atau FULL.
- Jika file R2C lama ada dan byte-for-byte sama dengan file sumber R2B, builder mengarsipkan clone lama lalu mulai ulang.
- Jika R2C lama berbeda dari R2B, builder **menolak overwrite** demi keselamatan perubahan yang mungkin ada. Kamu boleh memindahkan R2C tersebut secara manual setelah memeriksa isinya.

## Ruang lingkup validasi

Patch ini memperbaiki kegagalan **pemeriksaan konfigurasi joint awal**.
Belum ada bukti dari run solver bahwa mekanisme tidak overconstrained.
Nilai PD masih hipotesis, tidak tervalidasi terhadap rack F1 nyata.
