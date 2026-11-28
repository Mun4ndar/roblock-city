# Panduan UI ROBLOCK CITY

Aturan ini merangkum hasil audit UI (28 Nov 2026). Tampilan tombol yang sudah ada TIDAK diubah.

## Ukuran
- Area sentuh tombol: minimal 44 px pada sisi terpendek (tombol tutup panel 44 lebar). Tombol di HP kecil dikecilkan UiScale/panel scale sampai 0,55-0,7, jadi jangan membuat tombol di bawah 40 px.
- Tombol tutup panel: pojok kanan atas, merah (`COLORS.close`), "X" atau "✖", lebar 44. Pada header dengan tab di bawahnya, tinggi boleh 30-36 supaya tidak menutupi tab.
- Teks: minimal 12 px (13 px untuk keterangan/isi). Judul panel 20 px FredokaOne. Jangan memakai 11 px.
- Warna keterangan: `UiKit.COLORS.subtle` (84,94,110), kontras ±6:1 di atas putih.

## Font
- FredokaOne: judul, tombol, angka. GothamMedium/GothamBold: isi dan keterangan.

## Skala panel
- Panel berukuran piksel tetap harus mengecil: `Scale = clamp(min(X / lebar, (Y - 40) / tinggi), min, 1)`. Pengurang 40 = inset bilah atas Roblox. Rumus ini dipakai semua panel menu.

## Zona layar
- Kiri atas: chat Roblox. Kiri tengah (42% tinggi): tombol menu (Kendaraan, Pekerjaan, Rumah).
- Kanan atas: uang, Hadiah Harian, misi. Kanan tengah: HP, GPS, Radio, Hewan.
- Kanan bawah: tombol lompat Roblox di HP. Minimap otomatis bergeser ke kirinya (MinimapController.place).
- Tengah bawah: toast (HudController.toast).

## Aturan sistem
- Satu panel besar pada satu waktu: daftar di `UiManagerController.PANELS`. Panel baru yang memakai `panel.Visible` sebagai status cukup ditambahkan ke daftar itu.
- Pesan singkat: `HudController.toast(pesan, jenis?)` dengan jenis `"info" | "sukses" | "gagal" | "hadiah"`. Tanpa jenis, jenis ditebak dari kata kunci (gagal/kurang/belum, hadiah/bonus, berhasil/selamat).
- Umpan balik tombol: `UiFeedbackController` memasang suara klik, animasi tekan 0,95x, dan haptic ke semua tombol di ScreenGui. Kecualikan tombol dengan atribut `TanpaUmpanBalik = true`.
- Teks baru wajib punya terjemahan Inggris (lihat `Loc`/`LocStrings`).
