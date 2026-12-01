--!strict
-- LocStrings.Navigasi: tempat baru di Papan Info, Peta HP, dan Teleport Cepat
-- (butik, pos polisi, kantor pekerjaan, rumah unik, panggung konser).

local exact: { [string]: string } = {
	-- nama tujuan
	["Butik Baju ROBLOCK"] = "ROBLOCK Clothing Boutique",
	["Pos Polisi"] = "Police Post",
	["Kantor Pekerjaan"] = "Jobs Office",
	["Hotel Bintang Kota"] = "City Star Hotel",
	["Rumah Toko Roti"] = "Bakery House",
	["Rumah Main & Perosotan"] = "Playhouse with Slide",
	["Perpustakaan Mini"] = "Mini Library",
	["Rumah Pohon"] = "Treehouse",
	["Butik Baju"] = "Clothing Boutique",
	["Bioskop"] = "Cinema",
	["Kantor Pos"] = "Post Office",
	["Perpustakaan"] = "Library",
	["Aula Sekolah"] = "School Hall",
	["Duduk nyaman dan nonton film di layar besar."] = "Sit back and watch a film on the big screen.",
	["Rak buku, meja baca, dan suasana tenang."] = "Bookshelves, reading desks and a calm mood.",
	["Kantor pos: loket dan tempat kirim surat."] = "Post office: counters and a place to send letters.",
	["Aula sekolah dengan panggung dan deretan kursi."] = "School hall with a stage and rows of seats.",
	["Swalayan ROBLOCK"] = "ROBLOCK Supermarket",
	["Pizza Pelangi"] = "Rainbow Pizza",
	["Bank Kota"] = "City Bank",
	["Toko Elektronik"] = "Electronics Shop",
	["Swalayan besar: belanja kebutuhan sehari-hari."] = "Big supermarket: everyday shopping.",
	["Kedai pizza warna-warni dengan koki ramah."] = "A colourful pizza place with a friendly chef.",
	["Bank kota: teller ramah untuk urusan uangmu."] = "City bank: friendly tellers for your money.",
	["Toko gadget dan alat elektronik."] = "Gadget and electronics shop.",
	["Panggung Konser"] = "Concert Stage",
	-- deskripsi Papan Info
	["Butik baju: batik, kebaya, seragam, dan jas."] = "Clothing boutique: batik, kebaya, uniforms and suits.",
	["Jadi polisi: patroli keliling kota dengan mobil."] = "Be a police officer: patrol the city by car.",
	["Jadi kurir, sopir bus, ojek online, atau sopir angkot."] = "Be a courier, bus driver, ride-hailing rider or minibus driver.",
	["Joget bareng band di depan panggung."] = "Dance along with the band in front of the stage.",
	["Puluhan rumah warga. Pilih dan hias rumahmu!"] = "Dozens of homes. Pick and decorate yours!",
	["Rumah mungil berbentuk toko roti."] = "A tiny house shaped like a bakery.",
	["Rumah dengan perosotan dan mainan warna-warni."] = "A house with a slide and colourful toys.",
	["Rumah mungil penuh rak buku."] = "A tiny house full of bookshelves.",
	["Rumah di atas pohon, dikelilingi daun."] = "A house up in a tree, surrounded by leaves.",
	["Api unggun, memancing, dan gitar di tepi danau."] = "Campfire, fishing and guitar by the lake.",
	-- kategori dan penanda di peta
	["⭐ Pemula"] = "⭐ Starter",
	["🛍️ Toko & Makan"] = "🛍️ Shops & Food",
	["💼 Kerja & Layanan"] = "💼 Work & Services",
	["🏠 Rumah & Hotel"] = "🏠 Homes & Hotels",
	["🎡 Hiburan"] = "🎡 Fun",
	["🌿 Alam & Wisata"] = "🌿 Nature & Trips",
	["Toko & Makan"] = "Shops & Food",
	["Kerja & Layanan"] = "Work & Services",
	["Rumah & Hotel"] = "Homes & Hotels",
	["Hiburan"] = "Fun",
	["Alam & Wisata"] = "Nature & Trips",
	["Tempat untuk mulai bermain, cocok untuk pemain baru."] = "Great places to start, perfect for new players.",
	["Tidak ada tempat yang cocok."] = "No matching places.",
	-- Teleport Cepat
	["— Dekat Taman Awal —"] = "— Near the Start Park —",
	["— Hiburan —"] = "— Fun —",
	["— Tempat Jauh —"] = "— Far Away —",
	["Batik, kebaya, seragam, dan jas"] = "Batik, kebaya, uniforms and suits",
	["Mulai tugas dan ambil mobil patroli"] = "Start duty and take a patrol car",
	["Kurir, bus, ojek online, angkot"] = "Courier, bus, ride-hailing, minibus",
	["Adzan, sholat, dan tausiah"] = "Adhan, prayer and sermon",
	["Rumah warga dan rumah unik"] = "Homes and special houses",
	["Naik feri dan lihat pelabuhan"] = "Ride the ferry and see the harbour",
	["Pusat kota dan kafe"] = "Downtown and the cafe",
}

local patterns: { { string } } = {}

return { exact = exact, patterns = patterns }
