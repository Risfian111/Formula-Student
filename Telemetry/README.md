# Telemetri numerik FS01 V6

Sebanyak 12 sesi, masing-masing dua lap dengan delapan mobil, menghasilkan **507.240 baris** di `grid.csv`. Semua rekaman berasal dari simulasi numerik. Gunakan data terukur terpisah untuk validasi kendaraan.

Buka [Study.html](Study.html) dari disk untuk membandingkan strategi atau lihat [matrix.csv](matrix.csv) untuk ringkasan. [deltas.csv](deltas.csv) menyajikan selisih per kondisi.

| Kondisi | A* dan MPC | Reaktif dan MPC | A* tanpa MPC |
|---|---|---|---|
| Standar | [RACE](base/RACE) | [REACTIVE](base/REACTIVE) | [ATTACK](base/ATTACK) |
| Grid terbalik | [RACE](reverse/RACE) | [REACTIVE](reverse/REACTIVE) | [ATTACK](reverse/ATTACK) |
| Zona basah | [RACE](wet/RACE) | [REACTIVE](wet/REACTIVE) | [ATTACK](wet/ATTACK) |
| Suhu ban awal 35 °C | [RACE](cold/RACE) | [REACTIVE](cold/REACTIVE) | [ATTACK](cold/ATTACK) |

Setiap folder memuat konfigurasi, tabel 81 kolom `grid.csv`, pemilihan jalur `plans.csv`, riwayat pit `pit.json`, hasil `race.json` dan pemeriksaan `checks.json`. Ekspor [Unreal.csv](base/RACE/Unreal.csv) tersedia untuk sesi standar RACE.

Jalankan `python -B tests/verify_telemetry.py` dari folder utama. Skrip membaca ulang 12 sesi, memeriksa delapan mobil, hasil #01, pencatatan A* dan jumlah baris. Skrip tidak menulis ulang data.
