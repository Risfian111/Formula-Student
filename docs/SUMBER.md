# Asal data dan riwayat rilis

## Sumber milik proyek

Rilis ini disusun dari arsip asli proyek FormulaLab dan pembaruan yang tercantum di bawah. Sidik jari arsip menjadi acuan untuk memeriksa asal setiap komponen.

| Sumber | Pemakaian |
|---|---|
| Patch F1 RedBull MATLAB R2025b | ZIP resmi Formula Student di dalam arsip menjadi sumber utama FS01. Berkas visual F1 yang terpasang di basis lama ditempatkan terpisah dalam cabang Hybrid |
| F1 Grand Project V14 Multibody Engineering R2025b | Rig, konfigurasi teknis, model SLX dan laporan historis |
| Patch V14R2C ForceRack | Perbaikan pemilihan port gaya pada prismatic joint dan dasar uji rack |
| V9 Physics Unreal, V11 Live Simulator, V12 Repair dan sumber V13 dari koleksi proyek | Pemulihan visualisasi dan dependensi sesi Hybrid. Jalur aktif mengikuti lokasi ekstraksi baru |

### Sidik jari SHA-256 masukan

| Arsip | SHA-256 |
|---|---|
| Patch F1 R2025b beserta basis | 4f3350206fa798ff7177d5cf17469fc5d422e66a29b9452fc33d0a26f70eeddd |
| V14 | 57dd325a39f9927a09873405b0adf5343ebad049654f2e70ae78e6e06d26cd79 |
| Patch R2C | 145cd137c3d34c62d4f6ec82840833d8751c19b0e1ef4b58a8377fecae6cee35 |
| Template 25.2.4.12 di source/FS_R2025b.zip | 398dd84b1357ce109df4d6099e644adf272c1d401e6de9a2b41acbbfddeb0ffd |
| FormulaLab FS01 RWD R2025b v1 | 86fb33a543ee7a3728d653d3cf4062d47587cd4ea27de9b4fe45b8c649d3f8d2 |

## Rilis Grid 08 3.0

Basis arsip FormulaLab_FS01_GrandPrix_R2025b_v2.zip dengan SHA-256 `1a8b469e64732911cb1ae3961696aadb8918027ba34e0172716ba003629f08ee`. Folder F1, arsip FS dan tabel kendaraan dipertahankan. Skrip lab/grid.py menjalankan satu lap numerik. Tampilan dibentuk dari garis tengah, aset mobil dan trim proyek. Latar baru berasal dari tools/arena.py. Nama pembalap, corak warna, lebar aspal, objek, bangunan, tata letak penonton dan setelan kontrol merupakan rancangan simulasi. Lihat [metode dan batas pengujian](GRID.md).

## Rilis Grand Prix 2.0

- `tools/make_explorer.py` membuat perantara SLX dari template 25.2.4.12 dan lima entri visual dari model Hybrid. Tidak ada skrip penggerak V14 yang dipasang ke FS01.
- Aset bodi dan lingkungan lama berasal dari `F1/Viewer/10_Phase3/assets/f1_v10_visual_assets.mat`. Visual dunia Explorer juga menggunakan 16 STL dari cabang Hybrid. `tools/make_trim.py` membuat roda, hiasan bodi dan marka tambahan.
- `lab/gp_lap.py` menjalankan model pendamping FS01 di lintasan milik proyek. `tools/build_web.py` memasukkan lap, mesh dan logika pemutar ke satu HTML. Tidak diperlukan unduhan aset saat memutar.
- Video menganimasikan 20 detik awal lap numerik. Gambar sampul dihitung dari aset proyek menggunakan Blender. Merek dan livery mengikuti aset serta referensi visual yang diberikan. Proyek ini tidak menyatakan afiliasi resmi dengan tim atau penyelenggara balapan.

## Jejak perubahan

- FS01 dibangun dari preset Achilles double wishbone. Data sumber diambil dari Scripts_Data/Data_Vehicle/Vehicle_data_dwishbone.m serta fsae190_50R10.tir. Skrip lab/source.py membaca angka tanpa menjalankan kode MATLAB.
- source/startup/startup_sm_car.m mempertahankan tahap inisialisasi data template dan menyerahkan pembukaan model ke START_FS. engine/fs_stage.m memasang salinan startup dan mesh revisi hanya ke proyek FS01.
- engine/fs_topology.m, engine/+FSDrive, engine/fs_apply.m dan engine/fs_guard.m mengatur perubahan penggerak fisik, penerapan parameter dan kecocokan data.
- lab/aero.py membuat ulang mesh FS01 dari permukaan asli. lab/geometry.py dan lab/clearance.py menghitung kembali perbandingan sebelum dan sesudahnya.
- engine/fs_case.m dan engine/fs_channels.m menetapkan skenario dan antarmuka 35 sinyal GP serta 22 sinyal CORE. lab/events.py dan lab/studies.py menjalankan skenario pendamping.
- F1/V14/01_Config membedakan target rancangan dari hasil fitting V14N. F1/V14/26_V14R2C_ForceRack memuat pemeriksaan gaya, rack dan geometri. engine/fs_bench.m menahan kelanjutan uji jika satu tahap gagal.
- Salinan cadangan berulang, cache dan hasil duplikat pengujian rilis tidak dimasukkan. Gunakan SHA256SUMS.txt di tingkat utama untuk versi paket ini.

## Referensi teknis

- [Formula Student Vehicle with Simscape](https://www.mathworks.com/matlabcentral/fileexchange/172279-formula-student-vehicle-with-simscape)
- [Pembuatan pustaka Simscape dengan sscbuild](https://www.mathworks.com/help/simscape/ref/sscbuild.html)
- [Pembuatan sambungan Simulink dengan add_line](https://www.mathworks.com/help/simulink/slref/add_line.html)
- [Formula Student Germany, dokumen peraturan](https://www.formulastudent.de/fsg/rules/). Geometri latihan mengacu pada FS Rules 2026 v1.1, T2.5.1 dan D4. Pemilihan aturan lomba aktual serta pemeriksaan kelayakan lengkap masih diperlukan.

Hak cipta dan izin penggunaan sumber asli tetap berlaku. Lihat source/LICENSE.md serta lisensi di dalam template dan aset cabang F1.
