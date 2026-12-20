# Laporan review ROBLOCK CITY

**Fokus utama — rumah pemain, keseruan roleplay, retensi, dan performa Android.**

Saya sudah meninjau kode rumah, sistem sosial, pekerjaan, misi, UI, pencahayaan, skrip pembangun peta, dan generator rumah Blender.

Review ini sepenuhnya baca-saja. **Tidak ada file yang dibuat, diubah, atau dihapus.** Penilaian visual berdasarkan kode dan konfigurasi. Saya tidak menjalankan playtest, mengukur FPS, atau memeriksa hasil render place secara langsung.

## Ringkasan penilaian

| Aspek | Nilai sementara | Kesimpulan |
|---|---:|---|
| Sistem rumah | 7/10 | Fondasi lengkap, tetapi kebebasan memilih dan menjelajahi rumah masih terbatas. |
| Gameplay roleplay | 8/10 | Variasi pekerjaan dan aktivitas kota sudah kuat. |
| Interaksi sosial | 7/10 | Ada kru, pesta, kunjungan, dan label peran. Masih bisa dibuat lebih personal. |
| Retensi | 7,5/10 | Hadiah dan misi cukup lengkap, perlu lebih banyak tujuan kreatif. |
| Potensi visual | 8/10 | Generator Blender dan skrip styling merupakan modal yang bagus. |
| Kesiapan performa HP | 6,5/10 | Sudah ada sejumlah optimasi, tetapi beberapa sistem berpotensi membebani perangkat. |

Nilai tersebut merupakan penilaian desain berdasarkan kode, bukan hasil pengukuran perangkat.

**Kesimpulan utama saya:** ROBLOCK CITY sudah memiliki banyak bahan untuk menjadi game roleplay kota yang menarik. Peningkatan terbesar sekarang bisa diperoleh dengan membuat rumah menjadi pusat kehidupan pemain, tempat mereka berkreasi, menerima teman, dan menjalankan cerita bersama.

---

# 1. RUMAH SEPERTI BROOKHAVEN RP

## 1.1 Apa yang membuat sistem rumah menarik?

Mengacu pada pengalaman bermain yang dijelaskan dalam permintaan, daya tarik sistem rumah semacam Brookhaven berasal dari beberapa hal.

- Pemain langsung mendapatkan kebebasan memilih.
- Rumah menjadi identitas pemain.
- Pemain bisa berjalan dari jalan raya langsung ke ruang keluarga.
- Setiap ruangan memberikan ide untuk bermain peran.
- Teman bisa datang dan menggunakan fasilitas bersama.
- Mengganti rumah mudah sehingga pemain tertarik mencoba berbagai desain.

ROBLOCK CITY sudah memiliki sebagian besar komponen dasarnya. Perbedaan paling besar terletak pada cara pemain mendapatkan rumah dan bagaimana interior terhubung dengan dunia luar.

## 1.2 Perbandingan fitur saat ini

| Fitur | Status ROBLOCK CITY | Temuan |
|---|---|---|
| Rumah gratis pemain baru | ✅ Ada | `HouseService.grantStarter()` otomatis memberikan Rumah Mungil. |
| Memilih lahan kosong | ❌ Belum | Rumah sudah berdiri di alamat tetap. |
| Katalog pilihan rumah | ❌ Belum | Model dipilih oleh skrip pembangun berdasarkan nomor rumah. |
| Banyak desain rumah | ✅ Ada | Tersedia 13 kandidat desain utama C–O dalam `StyleHouses`. |
| Rumah langsung dimasuki dengan berjalan | ❌ Belum | Menggunakan portal menuju ruang terpisah di ketinggian 2.000 stud. |
| Ruang tamu, dapur, kamar tidur | 🟡 Sebagian | Ada perabot dan pembagian fungsi, tetapi tata ruang dasarnya sama. |
| Kamar mandi | ✅ Ada | Tersedia pada sistem perabot bawaan I–O, termasuk sekat. |
| Lantai dua | 🟡 Sebagian | Tersedia melalui upgrade dengan portal tangga. |
| Tangga yang bisa dinaiki langsung | ❌ Belum | Perpindahan lantai dilakukan dengan portal. |
| Pintu interaktif | 🟡 Sebagian | Pintu masuk dan keluar menggunakan prompt. |
| Sakelar lampu | ✅ Ada | Pemilik bisa menyalakan dan mematikan lampu. |
| Tirai | ✅ Ada | Bisa dibuka dan ditutup. |
| Tidur di kasur | ✅ Ada | Menggunakan sistem `HotelBed`. |
| Duduk di perabot | ✅ Ada | Sejumlah perabot dekorasi menggunakan `Seat`. |
| TV, kulkas, kompor interaktif | 🟡 Terbatas | Model tersedia, tetapi belum ditemukan sistem interaksi lengkap untuk perabot bawaan tersebut. |
| Garasi | 🟡 Sebagian | Terdapat model garasi, belum ditemukan mekanisme pintu garasi pemain yang lengkap. |
| Kunci rumah | ✅ Ada | Ada dua jalur pengaturan yang perlu disatukan. |
| Akses teman dan kru | ✅ Ada | Ditangani `SocialService`. |
| Bel pintu | ❌ Belum ditemukan | Belum ada alur meminta izin masuk kepada pemilik. |
| Undangan tamu pribadi | 🟡 Sebagian | Ada kunjungan, undangan kru, dan pesta terbuka. |
| Brankas rumah | ❌ Belum ditemukan | `Brankas Koin` di toko merupakan produk ekonomi, bukan fasilitas rumah. |
| Mengganti cat luar | ✅ Ada | Dinding, atap, dan pintu. |
| Mengganti warna interior | ✅ Ada | Warna dinding dan pilihan lantai tersimpan. |
| Menata perabot | ✅ Ada | Beli, geser, putar, simpan, dan jual. |
| Kolam renang | ✅ Ada | Menggunakan Terrain Water yang bisa digunakan berenang. |
| Taman dan gazebo | ✅ Ada | Termasuk BBQ, lampu, dan tanaman. |
| Pesta rumah | ✅ Ada | Ada sistem tamu dan hadiah. |
| Penyimpanan kepemilikan | ✅ Ada | Rumah, upgrade, dekorasi, dan pengaturan tersimpan dalam data pemain. |

## 1.3 Kekuatan sistem rumah yang sudah ada

### A. Koleksi desain rumah sudah cukup banyak

Dari `map/StyleHouses.luau:9–18` dan `287–298`, terdapat kandidat desain berikut.

| Tipe | Desain |
|---|---|
| C | Rumah atap limas dengan teras |
| D | Rumah pelana silang |
| E | Rumah modern atap miring |
| F | Rumah dengan balkon |
| G | Rumah atap curam dan jendela atap |
| H | Rumah kubus modern |
| I | Rumah desa kayu |
| J | Vila pantai |
| K | Rumah toko roti |
| L | Rumah bermain dengan perosotan |
| M | Townhouse bata |
| N | Rumah pohon |
| O | Perpustakaan mini |

Rumah A dan B masih disediakan sebagai cadangan.

Artinya, **katalog rumah versi pertama sudah bisa memanfaatkan desain yang tersedia di repo**, setelah memastikan templat tersebut lengkap di Studio.

Saya sangat menyukai arah rumah K, L, N, dan O. Masing-masing memiliki identitas yang langsung memancing ide bermain peran anak.

### B. Sistem dekorasi sudah memiliki fondasi yang bagus

File utama:

- `src/shared/HouseDecor.luau`
- `src/server/Services/HouseDecorService.luau`
- `src/client/Controllers/HouseDecorController.luau`

Fitur yang sudah tersedia meliputi:

- Kamera dari atas.
- Pratinjau posisi valid dan tidak valid.
- Penempatan dengan ketukan.
- Perabot bisa diseret dan diputar.
- Validasi kepemilikan dan posisi oleh server.
- Penyimpanan perabot dalam gudang.
- Pemeriksaan benturan dengan perabot bawaan.

Batas yang digunakan saat ini adalah 40 perabot terpasang, 80 barang dimiliki, dan maksimal delapan unit per jenis.

Menurut saya, batas tersebut layak dipertahankan sebagai titik awal untuk Android.

### C. Upgrade halaman belakang cukup lengkap

Berdasarkan `HouseConfig.UPGRADES`:

| Tingkat | Upgrade | Harga |
|---:|---|---:|
| 1 | Taman belakang | $1.500 |
| 2 | Kolam renang | $4.000 |
| 3 | Gazebo dan BBQ | $7.500 |
| 4 | Lantai dua | $12.000 |
| | **Total** | **$25.000** |

Fitur kolam sudah menggunakan air sungguhan. Ini merupakan keunggulan yang layak ditonjolkan dalam katalog rumah.

### D. Tema interior sudah memiliki karakter

`HouseThemes.luau`, `HouseFurnish.luau`, dan `tools/blender/rumah_isi.py` sudah menyediakan dasar untuk interior bertema.

Contohnya rumah toko roti mendapatkan dekorasi roti, rumah bermain mempunyai pelangi dan mainan, sedangkan rumah perpustakaan memiliki rak buku.

Kekurangannya adalah pengalaman menggunakan setiap rumah masih mirip karena denah dasarnya sama.

---

## 1.4 Masalah terbesar sistem rumah sekarang

### Masalah 1 — Pemain tidak bisa memilih desain rumah secara bebas

Pada `map/StyleHouses.luau:197–211`, templat dipilih berdasarkan tinggi bangunan, ketersediaan garasi, dan nomor rumah.

Sementara itu, `HouseService.luau:942–977` menangani pembelian alamat yang sudah memiliki bangunan.

Akibatnya, pemain yang menyukai rumah pohon harus mencari alamat yang kebetulan menggunakan model tersebut.

Untuk anak-anak, proses ini berpotensi membingungkan dan mengurangi keinginan mencoba rumah lain.

### Masalah 2 — Interior terpisah jauh dari bangunan

`HouseConfig.luau:880` menetapkan:

```lua
HouseConfig.INTERIOR_HEIGHT = 2000
```

`HouseService.luau:498–526` kemudian membangun ruangan di ketinggian tersebut dan memasang portal.

Alur sekarang:

```text
Jalan kota
    ↓
Pintu rumah
    ↓
Prompt Masuk
    ↓
Teleport ke Y = 2000
    ↓
Interior
```

Pengalaman yang saya rekomendasikan:

```text
Jalan kota
    ↓
Halaman dan garasi
    ↓
Pintu terbuka
    ↓
Ruang keluarga ─── Dapur ─── Taman belakang
    │
    ├── Kamar mandi
    │
    └── Tangga
          ├── Kamar utama
          └── Kamar anak
```

Sistem sekarang masih berada dalam place yang sama dan saya tidak menemukan kewajiban layar muat khusus pada alur tersebut. Namun, perpindahan dengan teleport tetap mengurangi kesinambungan dunia dan berpotensi memperlihatkan proses pemuatan objek pada koneksi lambat.

### Masalah 3 — Rumah dua lantai belum tentu memiliki interior dua lantai

`HouseService.luau:300–305` memeriksa tingkat upgrade sebelum membangun kamar atas.

Artinya, rumah yang dari luar terlihat memiliki dua lantai masih bisa membutuhkan upgrade tingkat empat agar tersedia kamar atas.

Ini mudah menimbulkan ekspektasi yang keliru.

### Masalah 4 — Pindah rumah terasa mahal

`HouseService.luau:951–955` meminta pemain menjual rumah lama terlebih dahulu.

`HouseConfig.SELL_REFUND` hanya mengembalikan 50% harga, termasuk skema pengembalian upgrade.

Pemain yang telah menghabiskan $25.000 untuk upgrade berpotensi kehilangan $12.500 hanya dari nilai upgrade ketika menjual rumah.

Untuk game yang mengutamakan eksperimen dan roleplay, mekanisme ini membuat pemain kurang berani mencoba desain baru.

---

# 1.5 Rekomendasi pengembangan rumah berdasarkan prioritas

Keterangan ukuran pekerjaan:

- **Kecil** — perubahan konfigurasi atau logika terbatas.
- **Sedang** — menyentuh beberapa modul dan membutuhkan pengujian integrasi.
- **Besar** — perubahan arsitektur, penyimpanan, model, atau beberapa sistem sekaligus.

## Prioritas 1 — Lahan kosong dan katalog rumah

**Pekerjaan besar · Risiko HP sedang**

Ini adalah fitur rumah yang paling saya rekomendasikan.

### Yang dibangun

- Lahan kosong dengan papan “Pilih Rumah”.
- Pemain memilih lahan yang belum ditempati.
- Katalog menampilkan gambar, nama, jumlah lantai, fasilitas, dan harga.
- Pemain memilih model.
- Server memunculkan rumah di lahan tersebut.
- Rumah kembali tersedia ketika pemilik keluar.
- Desain dan dekorasi pemain tetap tersimpan.

Contoh isi katalog:

| Nama | Fasilitas | Akses |
|---|---|---|
| Rumah Ceria | 1 lantai, ruang keluarga | Gratis |
| Pondok Kayu | Teras, taman | Gratis |
| Toko Roti Keluarga | Dapur, etalase | Unlock koin |
| Vila Ombak | Balkon, kolam | Unlock koin |
| Rumah Pelangi | Perosotan, kamar anak | Unlock koin |
| Rumah Pohon | Tangga, ruang bermain | Unlock koin |

### File terkait

- `src/shared/HouseConfig.luau`
- `src/shared/Types.luau`
- `src/shared/Net.luau`
- `src/server/Services/HouseService.luau`
- `src/server/Services/DataService.luau`
- `src/client/Controllers/HouseUiController.luau`
- `src/client/Controllers/HouseSwapController.luau`
- `map/StyleHouses.luau`
- `map/Homes.luau`

### Arsitektur yang disarankan

Pisahkan data berikut dalam profil pemain.

| Data | Fungsi |
|---|---|
| `plotId` | Lahan yang ditempati |
| `templateId` | Model rumah pilihan |
| `unlockedHomes` | Desain yang telah dibuka |
| `paint` | Warna rumah |
| `upgrades` | Fasilitas yang dimiliki |
| `decor` | Penempatan perabot |

Pertahankan kompatibilitas dengan profil rumah lama melalui migrasi data.

### Penghematan HP

- Simpan templat lengkap di `ServerStorage`.
- Gunakan gambar pratinjau ringan.
- Jika memakai `ViewportFrame`, tampilkan hanya rumah yang sedang dipilih.
- Batasi frekuensi pergantian rumah.
- Mulai dari satu blok perumahan percobaan sebelum mengubah semua alamat.

---

## Prioritas 2 — Interior fisik yang bisa dimasuki langsung

**Pekerjaan besar · Risiko HP tinggi**

### Yang dibangun

Buat generasi rumah baru menggunakan sistem modular Blender yang sudah tersedia.

Rumah memiliki dinding berlubang untuk pintu dan jendela, lantai fisik, sekat ruangan, tangga, serta akses halaman belakang.

Mulai dengan tiga desain:

1. Rumah mungil satu lantai.
2. Rumah keluarga dua lantai.
3. Rumah toko roti.

### File terkait

- `tools/blender/rumah_kit.py`
- `tools/blender/rumah_isi.py`
- `tools/blender/rumah_pratinjau.py`
- `map/StyleHouses.luau`
- `src/shared/HouseFurnish.luau`
- `src/shared/HouseDecor.luau`
- `src/server/Services/HouseService.luau`
- `src/server/Services/HouseExtrasService.luau`
- `src/server/Services/PortalService.luau`
- `src/client/Controllers/HouseDecorController.luau`
- `src/client/Controllers/DayNightController.luau`

### Hal teknis penting

Generator `rumah_kit.py` menggunakan kisi 7,5 stud dengan ukuran dasar sekitar 22,5 × 15 stud. Interior sekarang berukuran 26 × 22 stud.

Interior lama tidak dapat langsung dimasukkan ke dalam semua fasad tanpa menyesuaikan ukuran dan denah.

Selain itu, `StyleHouses` masih mempertahankan tabrakan bangunan lama. Bagian tersebut harus dibangun ulang agar pemain dapat berjalan masuk.

### Penghematan HP

- Gabungkan mesh statis berdasarkan material seperti pola generator saat ini.
- Gunakan kotak tabrakan sederhana untuk dinding dan lantai.
- Gunakan satu bidang miring tak terlihat untuk tabrakan tangga.
- Batasi lampu aktif dalam ruangan.
- Muat detail dekorasi berdasarkan jarak pemain.
- Pertahankan portal lama untuk rumah yang belum dikonversi.

**Jangan langsung mengubah seluruh 89 rumah menjadi interior fisik lengkap.** Uji kepadatan satu blok terlebih dahulu.

---

## Prioritas 3 — Satukan kunci, tambahkan bel dan undangan pribadi

**Pekerjaan sedang · Risiko HP rendah**

### Yang dibangun

Satu pengaturan akses yang berlaku konsisten untuk seluruh rumah.

| Mode | Hak masuk |
|---|---|
| Pribadi | Pemilik |
| Teman | Teman yang diizinkan |
| Kru | Anggota kru |
| Tamu undangan | Pemain yang mendapat izin sementara |
| Terbuka | Semua pemain |

Saat pengunjung menekan bel, pemilik menerima pemberitahuan.

> 🔔 Budi ingin berkunjung ke rumahmu.  
> Izinkan · Tolak

Tambahkan juga:

- Undang teman melalui HP.
- Cabut izin tamu.
- Keluarkan tamu dari rumah.
- Matikan bel sementara.
- Izin berakhir saat pemilik keluar.
- Pembatasan frekuensi bel untuk mencegah gangguan.

### File terkait

- `HouseService.luau`
- `HouseExtrasService.luau`
- `SocialService.luau`
- `PortalService.luau`
- `HouseUiController.luau`
- `PhoneController.luau`
- `SocialConfig.luau`
- `Net.luau`

Gunakan identitas pemain dan pilihan pesan yang sudah ditentukan agar interaksi tetap ramah anak.

---

## Prioritas 4 — Perabot yang benar-benar bisa digunakan

**Pekerjaan sedang · Risiko HP rendah–sedang**

Saat ini sudah ada sistem tidur dan sejumlah kursi yang bisa diduduki. Perluas sistem tersebut ke aktivitas rumah tangga.

| Perabot | Interaksi |
|---|---|
| Kulkas | Mengambil susu, buah, jus |
| Kompor | Membuat sarapan |
| TV | Memilih tayangan gambar sederhana |
| Sofa | Duduk bersama |
| Lemari | Membuka pilihan pakaian |
| Meja makan | Meletakkan makanan |
| Wastafel | Cuci tangan |
| Pancuran | Efek air singkat |
| Rak buku | Membaca buku |
| BBQ | Membuat makanan bersama |

### File terkait

- `HouseFurnish.luau`
- `HouseDecor.luau`
- `HouseDecorService.luau`
- `HouseExtrasService.luau`
- `FoodService.luau`
- `FashionService.luau`
- `HotelService.luau`
- `tools/blender/rumah_isi.py`

Gunakan titik interaksi pada mesh yang sudah ada. Hindari pemutaran video, simulasi cairan, dan efek partikel yang terus menyala.

---

## Prioritas 5 — Ganti desain tanpa kehilangan progres

**Pekerjaan sedang · Risiko HP sedang**

Pisahkan pembelian desain rumah dari perpindahan alamat.

Pemain yang sudah membeli rumah keluarga bisa mencoba desain lain yang sudah dibuka tanpa menjual kepemilikannya.

Saat berganti desain:

- Simpan barang milik pemain.
- Terapkan kembali warna yang kompatibel.
- Tempatkan ulang perabot yang masih cocok.
- Masukkan barang yang bertabrakan ke gudang.
- Pertahankan upgrade yang kompatibel.
- Berikan pratinjau sebelum perubahan.

`HouseDecorService.luau:427–445` sudah memiliki mekanisme mengembalikan perabot yang bertabrakan ke gudang. Mekanisme tersebut dapat dikembangkan.

### File terkait

`HouseConfig`, `HouseService`, `HouseDecorService`, `DataService`, `HouseUiController`, `HouseSwapController`, `Types`.

---

## Prioritas 6 — Garasi otomatis dan parkir pribadi

**Pekerjaan sedang · Risiko HP sedang**

Model `rumah_garasi` sudah tersedia sehingga pengembangan bisa difokuskan pada fungsi.

- Pintu garasi terbuka dan tertutup.
- Pemilik dapat memanggil kendaraan miliknya.
- Kendaraan muncul pada titik parkir yang valid.
- Pemain menyimpan kendaraan dari garasi.
- Pintu tidak menutup ketika kendaraan atau pemain menghalangi.
- Warna garasi mengikuti rumah.

### File terkait

`map/Homes.luau`, `map/StyleHouses.luau`, `HouseService`, `VehicleService`, `DoorService`, `HouseUiController`.

Gunakan animasi sederhana pada satu daun pintu. Server tetap mengatur status kendaraan dan izin penggunaan.

---

## Prioritas 7 — Denah berbeda dan akses lantai dua yang konsisten

**Pekerjaan besar · Risiko HP sedang–tinggi**

Buat beberapa denah dasar yang bisa dipakai ulang.

| Denah | Isi |
|---|---|
| Studio | Ruang utama, dapur kecil, kamar mandi |
| Keluarga | Dua kamar, dapur, ruang keluarga |
| Vila | Dua lantai, balkon, teras belakang |
| Rumah usaha | Toko di depan, tempat tinggal di belakang |
| Rumah bermain | Ruang main, kamar anak, perosotan |

Rumah yang secara visual memiliki dua lantai sebaiknya sudah menyediakan lantai kedua.

Upgrade tingkat empat dapat dipertahankan sebagai perluasan rumah mungil, ruang hobi, atau kamar tambahan.

### File terkait

`HouseConfig`, `HouseFurnish`, `HouseThemes`, `HouseDecor`, `HouseDecorService`, `HouseService`, `rumah_kit.py`, `rumah_isi.py`, `rumah_lama_dua.py`.

Untuk mendukung beberapa lantai, data posisi perabot perlu menyimpan identitas ruangan atau lantai selain `x`, `z`, `r`, dan `u`.

---

## Prioritas 8 — Rumah dengan aktivitas khas

**Pekerjaan sedang · Risiko HP rendah–sedang**

Manfaatkan identitas desain yang sudah ada.

| Rumah | Aktivitas khusus |
|---|---|
| Toko roti K | Membuat dan menyajikan roti |
| Rumah bermain L | Bermain perosotan dan menyusun mainan |
| Vila J | Piknik dan pesta pantai |
| Rumah pohon N | Klub anak dan mengamati langit |
| Perpustakaan O | Meminjam dan membaca buku |
| Rumah desa I | Menanam bunga dan sayuran |
| Townhouse M | Studio seni dan menggambar |

### File terkait

`HouseThemes`, `HouseExtrasService`, `HouseFurnish`, `CafeService`, `FoodService`, `FarmService`, `RetentionConfig`.

Ini bisa menjadi identitas asli ROBLOCK CITY tanpa menggunakan aset atau desain merek game lain.

---

## Prioritas 9 — Brankas pribadi dan lemari koleksi

**Pekerjaan kecil–sedang · Risiko HP rendah**

Buat brankas ramah anak yang berfungsi sebagai tempat menyimpan atau melihat koleksi.

- Piala lomba.
- Medali pekerjaan.
- Hadiah acara.
- Kenang-kenangan perjalanan.
- Tabungan pribadi jika sistem ekonomi sudah siap mendukungnya.

Hanya pemilik yang dapat mengatur isinya. Tidak perlu mekanisme pencurian, pembobolan, atau kehilangan barang akibat pemain lain.

### File terkait

`HouseDecor`, `HouseDecorService`, `HouseExtrasService`, `ProgressService`, `DataService`, `Types`.

Versi pertama cukup berupa lemari koleksi agar tidak menambah risiko transaksi uang.

---

## Prioritas 10 — Kolam dan halaman yang lebih hidup

**Pekerjaan sedang · Risiko HP sedang**

Kolam sudah tersedia. Tingkatkan fungsi fasilitas di sekitarnya.

- Kursi santai bisa digunakan.
- Pelampung sederhana.
- BBQ menghasilkan makanan.
- Gazebo memiliki tempat duduk bersama.
- Pemain dapat menyalakan lampu taman.
- Pesta kolam dengan dekorasi sementara.

### File terkait

`HouseConfig.UPGRADES`, `HouseService.applyUpgrade`, `HouseExtrasService`, `FoodService`, `SocialService`.

Untuk pelampung, batasi jumlah objek fisik aktif dan hindari simulasi banyak benda terapung sekaligus.

---

## Prioritas 11 — Preset dekorasi dan warna

**Pekerjaan kecil–sedang · Risiko HP rendah**

Tambahkan pilihan cepat seperti:

- Pastel Ceria.
- Kayu Tropis.
- Modern Putih.
- Pantai Biru.
- Taman Bunga.
- Kamar Anak.

Pemain memilih satu preset dan melihat hasilnya sebelum membeli atau menerapkan.

### File terkait

`HouseConfig`, `HouseExtras`, `HouseThemes`, `HouseDecor`, `HouseUiController`, `HouseDecorController`.

Gunakan warna dan material yang sudah tersedia untuk menghindari penambahan tekstur.

---

## Prioritas 12 — Keluarga dan penghuni bersama

**Pekerjaan sedang–besar · Risiko HP rendah**

Kembangkan sistem sosial agar pemain dapat mengundang penghuni sementara.

Hak akses penghuni bisa dibatasi menjadi:

- Masuk rumah.
- Menggunakan lampu dan tirai.
- Menggunakan dapur.
- Membuka pintu garasi jika diizinkan.
- Menggunakan kamar yang tersedia.

Penghuni tidak boleh menjual rumah, membelanjakan uang pemilik, atau menghapus perabot milik pemilik.

### File terkait

`SocialService`, `SocialConfig`, `HouseService`, `HouseExtrasService`, `HouseDecorService`, `PhoneController`.

Semua undangan harus berdasarkan persetujuan kedua pemain.

---

# 2. GAMEPLAY — 10 peningkatan paling berdampak

ROBLOCK CITY sudah memiliki pekerjaan, transportasi, sekolah, pertanian, klinik, bisnis, acara kota, hotel, dan berbagai aktivitas rekreasi.

`RetentionConfig` juga sudah menyediakan login tujuh hari, tiga misi harian, tiga misi mingguan, misi sosial, dan acara musiman.

Saya menyarankan memperbanyak hubungan antaraktivitas tersebut.

| No. | Usulan | Implementasi konkret | File terkait | Ukuran |
|---:|---|---|---|---|
| 1 | **Misi pemula tentang rumah** | Setelah mendapat rumah gratis, pemain diarahkan pulang, mengganti warna, menaruh perabot, lalu mencoba bel tetangga. | `OnboardingService`, `HouseService`, `HouseDecorService`, `PhoneController` | Sedang |
| 2 | **Pekerjaan antar rumah pemain** | Kurir mengantar paket dan ojol mengantar makanan ke alamat pemain yang bersedia menerima pesanan. Gunakan NPC R6 sebagai tujuan cadangan. | `JobConfig`, `JobService`, `HouseService`, `FoodService` | Sedang |
| 3 | **Cerita keluarga harian** | Rangkaian sarapan di rumah, antar anak ke sekolah, bekerja, lalu makan malam bersama. Langkah dapat diselesaikan secara fleksibel. | `RetentionConfig`, `RetentionService`, `SchoolService`, `HouseExtrasService` | Sedang |
| 4 | **Misi kerja sama** | Dua pemain menyelesaikan tugas bersama, misalnya merawat tanaman, melayani kafe, atau membantu warga tersesat. | `JobConfig`, `JobService`, `SocialService`, `RetentionService` | Sedang |
| 5 | **Paspor wisata kota** | Kumpulkan cap dari sekolah, mercusuar, bandara, taman, dermaga, pasar malam, dan pantai. Hadiah berupa dekorasi rumah. | `MissionConfig.LANDMARKS`, `MissionService`, `ProgressService`, `RetentionController` | Sedang |
| 6 | **Pesta dengan tema** | Tambahkan ulang tahun, piknik, pesta kostum, membaca bersama, dan pesta kolam. Pemilik memilih tema dari daftar. | `SocialService`, `SocialConfig`, `HouseThemes`, `FoodService` | Sedang |
| 7 | **Jadwal kehidupan kota** | Pagi ada kegiatan sekolah, sore olahraga, malam pasar dan konser. HP menampilkan agenda terdekat beserta GPS. | `DayNightConfig`, `TimeService`, `CityEventService`, `PhoneController`, `SchoolService` | Sedang |
| 8 | **Penghargaan profesi** | Pencapaian kurir, dokter, mekanik, petani, dan sopir memberikan piala serta dekorasi khas profesi. | `JobConfig`, `JobService`, `ProgressService`, `HouseDecor` | Sedang |
| 9 | **Pilihan misi harian** | Berikan satu kesempatan mengganti misi yang tidak disukai, terutama misi sosial ketika server sepi. | `RetentionConfig`, `RetentionService`, `RetentionController` | Kecil |
| 10 | **Hadiah login lebih ramah anak** | Tambahkan toleransi satu hari terlewat atau progres kumulatif agar pemain tidak kehilangan seluruh rangkaian karena sekolah atau kegiatan keluarga. | `RetentionConfig.STREAK`, `RetentionService`, `DataService` | Kecil–sedang |

### Perubahan retensi yang paling penting

Saat ini banyak misi didominasi target angka.

Contohnya pada `RetentionConfig.luau`:

- Antar lima paket.
- Isi bensin tiga kali.
- Panen delapan tanaman.
- Selesaikan 40 tugas mingguan.
- Kumpulkan gaji $5.000.

Tambahkan target yang menciptakan cerita.

| Contoh misi baru | Tujuan gameplay |
|---|---|
| Siapkan sarapan di rumah | Mengenalkan perabot |
| Undang teman minum jus | Interaksi sosial |
| Hias kamar dengan tiga barang | Kreativitas |
| Naik angkot menuju sekolah | Pemanfaatan transportasi |
| Buat pesta kebun | Aktivitas kelompok |
| Baca buku di perpustakaan | Eksplorasi |
| Antar bunga kepada tetangga | Roleplay positif |

Sistem `RetentionService.luau:397–422` sudah mendengarkan berbagai event server. Pola yang sama dapat digunakan untuk aktivitas rumah.

---

# 3. TAMPILAN — 10 peningkatan visual

Seluruh rekomendasi berikut mempertahankan gaya tombol yang sudah ada.

## 3.1 Rekomendasi visual

| No. | Usulan | Implementasi | File | Risiko HP |
|---:|---|---|---|---|
| 1 | **Matahari terbit dan senja lebih berwarna** | Tambahkan interpolasi warna keemasan dan merah muda pada transisi `DAWN` serta `DUSK`. | `DayNightConfig`, `DayNightController`, `map/StyleWorld` | Rendah |
| 2 | **Jendela rumah terasa dihuni** | Hubungkan warna jendela rumah pemain dengan keadaan lampu interior. Rumah kosong tetap redup. | `HouseExtrasService`, `DayNightController`, `StyleHouses` | Rendah |
| 3 | **Identitas warna per kawasan** | Perumahan menggunakan pastel hangat, pusat kota abu-biru, pantai krem-toska, dan kawasan sekolah warna ceria. | `map/StyleWorld`, `map/StyleHouses`, `HouseConfig` | Rendah |
| 4 | **Variasi material fasad** | Gunakan perbedaan plester, bata, kayu, batu, dan warna lis pada mesh yang sudah terpisah berdasarkan material. | `rumah_kit.py`, `StyleHouses`, `StyleWorld` | Rendah |
| 5 | **Pencahayaan interior lebih nyaman** | Buat profil cahaya hangat untuk kamar, netral untuk dapur, dan sedikit lebih redup untuk ruang TV. | `HouseExtrasService`, `HouseThemes`, `DayNightController` | Rendah–sedang |
| 6 | **Jalan lebih mudah dikenali** | Tambahkan papan nama jalan, nomor blok, arah sekolah, rumah sakit, dan pantai menggunakan papan sederhana. | `map/StyleWorld`, `map/Homes`, `JobConfig.PLACES`, `MissionConfig` | Rendah |
| 7 | **Vegetasi lebih terarah** | Kelompokkan pohon dan semak di taman, sudut jalan, pembatas perumahan, dan area teduh. Kurangi kepadatan di depan pintu. | `map/StyleNature`, `map/StyleWorld`, `map/StyleHouses` | Rendah–sedang |
| 8 | **Detail halaman rumah** | Tambahkan kotak surat, keset, nomor rumah, pot, serta papan nama dengan variasi terbatas. | `map/StyleHouses`, `HouseConfig`, `HouseService.setSign` | Sedang |
| 9 | **HUD lebih mudah dibaca di HP** | Rapikan jarak antarinformasi, ringkas kartu GPS, dan prioritaskan misi aktif ketika layar sempit. | `HudController`, `PhoneController`, `RetentionController`, `UiManagerController` | Rendah |
| 10 | **Efek interaksi singkat** | Gunakan kilau kecil saat rumah muncul, animasi bel, percikan kolam, dan efek selesai memasak. | `HouseSwapController`, `HouseExtrasController`, `HouseDecorController` | Rendah jika dibatasi |

## 3.2 Pencahayaan malam yang saya rekomendasikan

`DayNightConfig.luau` saat ini menggunakan:

- Siang 16 menit.
- Malam 6 menit.
- Matahari terbit pukul 06.00.
- Matahari terbenam pukul 18.00.
- Persentase jendela menyala 65%.

Durasi ini sudah cukup masuk akal untuk dicoba sebagai dasar.

Saya menyarankan membuat perbedaan suasana berdasarkan waktu.

| Waktu | Suasana |
|---|---|
| 05.00–07.00 | Cahaya lembut kekuningan |
| 07.00–16.00 | Cerah, warna kota jelas |
| 16.00–18.00 | Jingga hangat |
| 18.00–19.30 | Langit biru keunguan |
| 19.30–05.00 | Malam biru lembut, jalan tetap terlihat |

`DayNightController` sudah memiliki interpolasi pencahayaan dan antrean perubahan lampu. Gunakan mekanisme itu untuk memperkaya suasana tanpa menambah banyak sumber cahaya.

## 3.3 Langkah visual yang sebaiknya dipertahankan

Saya menemukan keputusan optimasi yang bagus.

- `StyleNature.luau:20` menetapkan `DECORATION = false`.
- `StyleNature.luau:102–103` mencatat penurunan FPS yang besar ketika rumput terrain diaktifkan pada pengujian sebelumnya.
- `StyleWorld.luau:322` mematikan bayangan lampu yang diprosesnya.
- `DayNightController.luau:121–134` mengatur antrean lampu agar perubahan terjadi bergiliran.
- `rumah_kit.py` menggabungkan objek berdasarkan material.

Pertahankan keputusan tersebut selama pengembangan rumah baru.

Untuk UI, ikuti `docs/PANDUAN_UI.md`, khususnya area sentuh 44 px, teks minimum 12 px, zona layar HP, dan satu panel besar pada satu waktu.

---

# 4. BUG DAN RISIKO TEKNIS

Berikut temuan dari pemeriksaan kode statis. Saya membedakan ketidaksesuaian logika yang terlihat langsung dengan risiko yang masih membutuhkan pengujian runtime.

## 4.1 Prioritas tinggi

### BUG-01 — Dua sistem kunci rumah dapat memberikan status bertentangan

**Tingkat tinggi · Logika terkonfirmasi**

Referensi:

- `src/server/Services/HouseService.luau:1111–1133`
- `src/server/Services/HouseExtrasService.luau:207–239`
- `src/server/Services/SocialService.luau:327–361,408–418`
- `src/server/Services/PortalService.luau:75–94`
- `src/client/Controllers/HouseUiController.luau:284–295`

Menu rumah menggunakan `data.house.locked` dan atribut `PortalLocked`.

Sakelar kunci interior menggunakan pengaturan akses `SocialService`.

Portal memeriksa keduanya secara berurutan.

Contoh masalah:

1. Pemilik mengunci rumah melalui menu.
2. Pemilik membuka akses melalui sakelar interior.
3. Sakelar menampilkan status terbuka.
4. Portal masih menolak tamu karena `PortalLocked` tetap aktif.

Pesta juga memiliki potensi konflik karena `SocialService.canEnter()` memberikan akses saat pesta aktif, sedangkan portal dapat menolak pengunjung sebelum pemeriksaan tersebut.

**Perbaikan:** gunakan satu sumber keputusan akses di server, lalu sinkronkan menu, papan rumah, sakelar, dan portal.

---

### BUG-02 — Rumah lama C–H berpotensi kehilangan perabot bawaan

**Tingkat tinggi · Ketidaksesuaian kode terkonfirmasi, hasil visual perlu dicek di Studio**

Referensi:

- `map/StyleHouses.luau:287–298`
- `src/server/Services/HouseService.luau:79–80,498–515`
- `src/server/Services/HouseExtrasService.luau:346–351,538–539`
- `src/shared/HouseFurnish.luau:141–211,216–235`

`StyleHouses` masih dapat memilih rumah C–H.

Namun, tabel warna dan perabot `HouseFurnish` berfokus pada tipe I–O. Fungsi `furnish()` langsung berhenti jika templat tidak memiliki definisi warna.

Pada saat yang sama, `HouseService` hanya mengambil 11 bagian awal `HouseConfig.INTERIOR` sebagai kulit ruangan.

Dampaknya berpotensi berupa:

- Rumah lama terlihat kosong.
- Kasur masih dapat memberikan prompt meskipun modelnya tidak terlihat.
- Area tertentu dianggap terisi oleh validasi dekorasi meskipun perabot tidak tampil.

**Perbaikan:** sediakan pemetaan templat interior cadangan untuk semua rumah lama. Gunakan interior standar ketika templat khusus tidak tersedia.

---

### BUG-03 — Tabrakan tak terlihat ketika model perabot gagal ditemukan

**Tingkat tinggi · Jalur logika terkonfirmasi**

Referensi:

`src/server/Services/HouseExtrasService.luau:355–397`

Ketika model `isi_*` atau `IsiRef` tidak ditemukan, kode memberikan peringatan lalu tetap melanjutkan pembuatan tabrakan perabot.

Pemain dapat menabrak objek yang tidak terlihat.

**Perbaikan:** buat perabot cadangan sederhana atau hentikan pembangunan tabrakan yang tidak memiliki representasi visual. Tambahkan pemeriksaan kelengkapan aset saat server mulai.

---

### BUG-04 — Risiko penyimpanan profil bertumpuk

**Tingkat tinggi · Risiko DataStore**

Referensi:

- `src/server/Services/DataService.luau:183–210`
- `src/server/Services/DataService.luau:238–245`
- `src/server/Services/DataService.luau:313–336`

Sistem sudah menggunakan `UpdateAsync`, percobaan ulang, dan session locking. Itu merupakan fondasi yang baik.

Namun, autosave dijalankan melalui `task.spawn`, sedangkan proses keluar pemain juga bisa menjalankan penyimpanan. Saya tidak menemukan antrean penyimpanan per profil pada jalur tersebut.

Risikonya adalah operasi penyimpanan lama selesai setelah proses pelepasan profil, terutama saat DataStore lambat. Kondisi ini dapat menyebabkan lock terpasang kembali atau hasil penyimpanan tidak sesuai urutan yang diharapkan.

**Perbaikan:**

- Serialisasi penyimpanan per pemain.
- Jadikan pelepasan profil sebagai operasi terakhir.
- Cegah autosave baru setelah profil mulai dilepas.
- Catat kegagalan penyimpanan terakhir untuk diagnosis.

---

### BUG-05 — Normalisasi data rumah dapat terjadi pada salinan profil

**Tingkat tinggi · Risiko migrasi data**

Referensi:

- `src/server/Services/DataService.luau:233–235`
- `src/server/Services/HouseService.luau:111–129,914–938`

`onProfileLoaded()` menjalankan `sanitize(data)` terhadap data yang diterima melalui event.

Komentar dalam fungsi tersebut sudah menyatakan bahwa data event merupakan salinan. Data asli kemudian diambil untuk `grantStarter()`, tetapi normalisasi sebelumnya belum tentu diterapkan ke profil asli.

Ini berpotensi menyebabkan data lama yang tidak lengkap tetap bermasalah ketika pemain menggunakan fitur cat, upgrade, atau dekorasi halaman.

**Perbaikan:** ambil profil asli melalui `DataService.getData(player)` terlebih dahulu, lalu lakukan sanitasi, klaim, dan pemberian rumah menggunakan data yang sama.

---

## 4.2 Prioritas menengah

### BUG-06 — Referensi pemain dapat tertahan dalam daftar ruangan gelap

**Tingkat sedang · Risiko memori**

Referensi:

`src/server/Services/HouseExtrasService.luau:287–325,577–594`

`room.dark` menyimpan objek `Player` sebagai kunci tabel.

Ketika pengunjung keluar dari server, pembersihan `PlayerRemoving` yang terlihat hanya membersihkan `previousAccess` dan `lastUse`.

Jika pengunjung keluar ketika berada di rumah gelap milik pemain lain, referensinya dapat tetap tersimpan sampai ruangan dihancurkan.

Pemeriksaan `next(room.dark)` juga dapat terus memicu pemindaian tambahan.

**Perbaikan:** bersihkan pemain dari seluruh `room.dark` yang relevan ketika keluar.

---

### BUG-07 — Deteksi ruangan gelap terlalu luas

**Tingkat sedang · Risiko akurasi dan performa**

Referensi:

`src/server/Services/HouseExtrasService.luau:295–305,581–593`

Interior memiliki ukuran 26 × 22 stud, tetapi pemeriksaan menggunakan radius horizontal 40 stud dan selisih vertikal hingga 30 stud.

Jika rumah berdekatan, pengunjung di interior lain berpotensi menerima efek gelap yang salah.

Kode juga memindai semua pemain untuk setiap ruangan gelap setiap 0,5 detik.

**Perbaikan:** gunakan batas lokal ruangan atau catat identitas interior pemain ketika masuk dan keluar.

---

### BUG-08 — Pembangunan ulang halaman dapat menyebabkan lonjakan beban

**Tingkat sedang · Performa**

Referensi:

`src/server/Services/HouseService.luau:724–779`

`applyUpgrade()` menghancurkan model upgrade lama, memulihkan terrain, kemudian membangun ulang seluruh tingkatan yang dimiliki.

Contohnya, membeli gazebo dapat menyebabkan taman dan kolam ikut diproses ulang.

Risikonya mencakup perubahan terrain berulang, replikasi objek, dan gangguan sesaat ketika beberapa pemain melakukan upgrade.

**Perbaikan:** pisahkan model setiap tingkatan dan tambahkan hanya tingkat yang baru dibeli. Pemulihan terrain dilakukan saat kolam benar-benar dilepas.

---

### BUG-09 — Dua model rumah dapat aktif bersamaan cukup lama

**Tingkat sedang · Memori dan rendering**

Referensi:

- `src/shared/HouseConfig.luau:1163–1167`
- `src/client/Controllers/HouseSwapController.luau:17–55`
- `src/server/Services/HouseService.luau:331–442`

`STORY_HOLD` bernilai 30 detik. Sistem ini bertujuan mencegah rumah terlihat kosong ketika mesh baru dimuat.

Pendekatannya masuk akal, tetapi berpotensi meningkatkan penggunaan memori sementara jika banyak rumah berganti model dalam waktu berdekatan.

Risiko akan bertambah setelah katalog pergantian rumah tersedia.

**Perbaikan:** batasi pergantian berulang, pertahankan satu proses pergantian per alamat, dan uji pelepasan model lama berdasarkan kesiapan visual.

---

### BUG-10 — Pemindaian seluruh kendaraan setiap malam

**Tingkat sedang · Performa client**

Referensi:

`src/client/Controllers/DayNightController.luau:46,138–144,236–240`

Setiap dua detik pada malam hari, sistem memeriksa kendaraan dan melakukan `GetDescendants()` untuk menemukan lampu depan.

Biaya meningkat mengikuti jumlah kendaraan serta kompleksitas model.

**Perbaikan:** simpan daftar lampu menggunakan registrasi kendaraan atau tag khusus. Pemeriksaan ulang hanya diperlukan ketika kendaraan ditambahkan atau dihapus.

---

### BUG-11 — Rate limit dekorasi ditempatkan setelah beberapa pemeriksaan

**Tingkat sedang · Ketahanan remote**

Referensi:

`src/server/Services/HouseDecorService.luau:391–412`

`lastCall[player]` baru diperbarui setelah pemeriksaan keberadaan handler, data, dan posisi pemain.

Permintaan tidak valid dapat berulang kali melewati pemeriksaan awal tanpa mengambil jeda yang sama seperti permintaan valid.

**Perbaikan:** terapkan pembatasan permintaan sedini mungkin. Pertahankan seluruh validasi kepemilikan, posisi, harga, dan jumlah barang.

---

### BUG-12 — Status dua lantai tidak konsisten dengan fasilitas

**Tingkat sedang · Gameplay**

Referensi:

- `src/server/Services/HouseService.luau:299–315`
- `src/shared/HouseConfig.luau:1169–1170`
- `map/StyleHouses.luau:197–211`

Rumah dengan fasad dua lantai masih bergantung pada `STORY_LEVEL` untuk mendapatkan kamar atas.

**Perbaikan:** bedakan jumlah lantai bawaan templat dengan jumlah lantai tambahan dari upgrade.

---

### BUG-13 — Aksi kunci menerima nilai tidak valid sebagai perintah toggle

**Tingkat rendah–sedang · Validasi remote**

Referensi:

`src/server/Services/HouseService.luau:1111–1119`

Jika argumen `locked` bukan boolean, fungsi melakukan pembalikan status.

Ini dapat menyebabkan perubahan yang tidak disengaja apabila client mengirim data tidak sesuai kontrak.

**Perbaikan:** tolak argumen yang bukan boolean dan gunakan tindakan toggle terpisah bila memang dibutuhkan.

---

### BUG-14 — Karakter ikon perlu diaudit

**Tingkat rendah · Tampilan dan lokalisasi**

Referensi:

- `src/shared/RetentionConfig.luau:59–64`
- `src/server/Services/HouseService.luau:311–315`

Pembacaan UTF-8 memperlihatkan beberapa ikon berupa `??` dan label tangga seperti `? Lantai 1`.

Perlu diperiksa apakah karakter tersebut memang tersimpan demikian atau merupakan masalah proses ekspor sebelumnya.

**Perbaikan:** gunakan ikon yang didukung secara konsisten dan audit pasangan terjemahan Indonesia–Inggris melalui `Loc` serta `LocStrings`.

---

## 4.3 Hal teknis yang sudah dikerjakan dengan baik

Saya juga menemukan beberapa praktik yang layak dipertahankan.

| Praktik | Referensi |
|---|---|
| Validasi jarak pembelian rumah | `HouseService.luau:942–968` |
| Pemeriksaan pemilik sebelum transaksi | `HouseService.luau:949–958` |
| Pembatasan pemanggilan remote rumah | `HouseService.luau:1261–1272` |
| Validasi posisi dan kepemilikan dekorasi di server | `HouseDecorService.luau:285–406` |
| Pemeriksaan jarak portal | `PortalService.luau:63–74` |
| Pembersihan koneksi ruangan | `HouseExtrasService.luau:311–325` |
| Penyimpanan menggunakan session locking | `DataService.luau:144–210` |
| Pembatasan aksi sosial | `SocialService.luau:830–847` |
| Penghitungan kemajuan misi melalui event server | `RetentionService.luau:397–422` |

Saya tidak menemukan alasan untuk mengganti keseluruhan arsitektur service/controller. Struktur saat ini cukup mendukung pengembangan bertahap.

---

# 5. DAFTAR 5 TERATAS

Jika saya menentukan urutan pekerjaan untuk tim ROBLOCK CITY, berikut pilihan saya.

| Peringkat | Pekerjaan | Dampak | Ukuran | Risiko HP |
|---:|---|---|---|---|
| **1** | **Lahan kosong dan katalog rumah** | Sangat tinggi | Besar | Sedang |
| **2** | **Perbaiki kunci, perabot rumah lama, dan penyimpanan profil** | Sangat tinggi | Sedang | Rendah |
| **3** | **Interior fisik untuk tiga desain rumah pertama** | Sangat tinggi | Besar | Tinggi |
| **4** | **Bel pintu, undangan pribadi, dan penghuni bersama** | Tinggi | Sedang | Rendah |
| **5** | **Perabot interaktif dan misi kehidupan rumah** | Tinggi | Sedang | Rendah–sedang |

### Alasan pemilihan

**1. Lahan dan katalog** memberikan kebebasan langsung kepada pemain serta memanfaatkan koleksi rumah Blender yang sudah tersedia.

**2. Perbaikan fondasi** melindungi progres pemain dan menghindari masalah akses sebelum sistem rumah diperluas. Secara teknis, perbaikan ini sebaiknya dilakukan sebelum katalog dirilis.

**3. Interior fisik** memberikan perubahan pengalaman bermain yang paling terasa ketika pemain berjalan dari kota ke dalam rumah.

**4. Bel dan undangan** membuat rumah menjadi tempat terjadinya interaksi antarpemain.

**5. Perabot dan misi kehidupan rumah** memberikan alasan untuk kembali bermain dan menciptakan cerita setiap hari.

---

# 6. Rencana implementasi yang saya sarankan

## Tahap 1 — Stabilkan fondasi

- Satukan pengaturan kunci rumah.
- Perbaiki interior cadangan C–H.
- Perbaiki normalisasi dan antrean penyimpanan data.
- Bersihkan referensi pemain.
- Optimalkan pemindaian lampu kendaraan.

## Tahap 2 — Rilis kebebasan memilih rumah

- Katalog rumah.
- Pemilihan lahan.
- Pergantian desain tanpa kehilangan progres.
- Pratinjau warna.
- Bel pintu dan undangan.

## Tahap 3 — Rilis rumah generasi baru

- Tiga desain dengan interior fisik.
- Tangga nyata.
- Pintu dan garasi interaktif.
- Perabot dapur, ruang keluarga, serta kamar.
- Akses halaman belakang langsung.

## Tahap 4 — Perkuat kehidupan roleplay

- Rumah toko roti yang berfungsi.
- Keluarga dan penghuni bersama.
- Pengiriman makanan dan paket.
- Pesta bertema.
- Misi kreatif dan koleksi piala.

## Target pengujian Android

Saya menyarankan target awal berikut sebelum memperluas sistem rumah ke seluruh kota. Angka ini merupakan sasaran pengembangan yang perlu divalidasi pada perangkat nyata.

| Pengujian | Target awal |
|---|---|
| Berjalan di perumahan padat | Minimal 30 FPS stabil |
| Pergantian rumah | Tidak menyebabkan layar kosong berkepanjangan |
| Memasuki rumah fisik | Tidak membutuhkan layar muat khusus |
| Dekorasi rumah | Tetap responsif pada 40 perabot |
| Pesta rumah | Uji 6–10 pemain dalam satu rumah |
| Memori | Tidak terus meningkat setelah 20 kali berganti rumah |
| Malam hari | Uji bersama kendaraan dan rumah berlampu |
| UI | Tetap terbaca dalam Bahasa Indonesia dan Inggris |

Seluruh tambahan NPC tetap menggunakan R6, aset menggunakan hasil buatan sendiri atau aset gratis yang sesuai, dan teks baru mengikuti `Loc`/`LocStrings`.

---

# Kesimpulan akhir

**ROBLOCK CITY sudah lebih dekat ke sistem rumah roleplay yang lengkap daripada yang mungkin terlihat dari README.**

Repo memiliki 13 kandidat desain rumah utama, generator Blender modular, dekorasi bebas, tema interior, kolam renang, pesta, pengaturan cat, dan sistem sosial. Modal tersebut cukup kuat untuk dikembangkan menjadi daya tarik utama game.

Hal yang paling perlu ditambahkan adalah pengalaman berikut.

> Pemain masuk kota, memilih lahan di sebelah temannya, memunculkan rumah impian, membuka pintu, berjalan ke dapur, membuat sarapan, mengundang teman, lalu bermain bersama di halaman belakang.

Jika alur tersebut terasa lancar di Android kelas menengah, ROBLOCK CITY berpeluang memiliki identitas roleplay yang kuat melalui rumah, kehidupan kota, pekerjaan, dan suasana Indonesia yang khas.