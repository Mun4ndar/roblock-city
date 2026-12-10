--!strict
-- DestinationConfig: daftar SEMUA tujuan yang bisa dipilih di Peta dan GPS, dikelompokkan per zona.
-- Posisi diukur dari Workspace.Map (titik di depan pintu / halaman bangunan). Menambah tempat baru =
-- menambah satu baris di LIST; tidak ada kode lain yang perlu diubah.
--   major = tampil di peta kecil walau diperkecil dan di peta penuh pada semua perbesaran.
--   arrive = jarak (stud, mendatar) yang dianggap sudah sampai; bawaan 35.

local DestinationConfig = {}

export type Zone = { id: string, name: string, icon: string, color: Color3 }
export type Destination = {
	id: string,
	name: string,
	zone: string,
	icon: string,
	position: Vector3,
	major: boolean,
	arrive: number,
	color: Color3?, -- warna khusus pin (bawaan: warna zona)
	cat: string, -- id kategori di CATEGORIES (untuk filter peta HP)
	starter: boolean, -- tempat yang disarankan untuk pemain baru
}

export type Category = { id: string, name: string, icon: string }

DestinationConfig.DEFAULT_ARRIVE = 35

-- Urutan = urutan tab zona.
DestinationConfig.ZONES = {
	{ id = "kota", name = "Pusat Kota", icon = "🏙️", color = Color3.fromRGB(122, 92, 255) },
	{ id = "kotakecil", name = "Kota Kecil", icon = "🏪", color = Color3.fromRGB(0, 170, 140) },
	{
		id = "perumahan",
		name = "Perumahan",
		icon = "🏘️",
		color = Color3.fromRGB(255, 140, 66),
	},
	{ id = "pantai", name = "Pantai", icon = "🏖️", color = Color3.fromRGB(0, 184, 217) },
	{ id = "desa", name = "Desa & Kebun", icon = "🌾", color = Color3.fromRGB(64, 180, 90) },
	{ id = "bandara", name = "Bandara", icon = "✈️", color = Color3.fromRGB(60, 120, 230) },
} :: { Zone }

-- Kategori untuk filter di Peta/HP (urutan = urutan chip). Satu tempat = satu kategori.
DestinationConfig.CATEGORIES = {
	{ id = "toko", name = "Toko & Makan", icon = "🛍️" },
	{ id = "kerja", name = "Kerja & Layanan", icon = "💼" },
	{ id = "rumah", name = "Rumah & Hotel", icon = "🏠" },
	{ id = "hiburan", name = "Hiburan", icon = "🎡" },
	{ id = "alam", name = "Alam & Wisata", icon = "🌿" },
} :: { Category }

-- Kategori tiap tujuan (id -> kategori). Tempat baru yang belum didaftar jatuh ke "hiburan".
local CAT_OF: { [string]: string } = {
	kantorPos = "kerja",
	swalayan = "toko",
	pizzaPelangi = "toko",
	tokoElektronik = "toko",
	bankKota = "kerja",
	mall = "toko",
	tokoCostume = "toko",
	toko = "toko",
	startduck = "toko",
	kafeKota = "toko",
	indomart = "toko",
	roblockStore = "toko",
	warung = "toko",
	spbu = "toko",
	dealer = "toko",
	pasarTani = "toko",
	tokoBibit = "toko",
	kafePantai = "toko",
	kantorPekerjaan = "kerja",
	posPolisi = "kerja",
	balaiKota = "kerja",
	rumahSakit = "kerja",
	damkar = "kerja",
	ambulans = "kerja",
	bengkel = "kerja",
	sekolah = "kerja",
	masjid = "kerja",
	terminalFeri = "kerja",
	terminalBandara = "kerja",
	landasan = "kerja",
	lapanganDesa = "kerja",
	pesawatMaskapai = "kerja",
	perumahan = "rumah",
	rumahTokoRoti = "rumah",
	rumahMain = "rumah",
	rumahPerpus = "rumah",
	rumahPohon = "rumah",
	hotel = "rumah",
	resort = "rumah",
	perkemahan = "alam",
	ladang = "alam",
	dermaga = "alam",
	sewaJetSki = "alam",
}

-- Tempat yang disarankan untuk pemain baru (ditandai ⭐, ada chip "Pemula").
local STARTER = {
	kantorPekerjaan = true,
	tokoCostume = true,
	toko = true,
	dealer = true,
	tamanBermain = true,
	tamanKota = true,
	perumahan = true,
}

local LIST: { Destination } = {}

local function add(
	id: string,
	name: string,
	zone: string,
	icon: string,
	x: number,
	z: number,
	major: boolean?,
	arrive: number?
)
	table.insert(LIST, {
		id = id,
		name = name,
		zone = zone,
		icon = icon,
		position = Vector3.new(x, 1, z),
		major = major == true,
		arrive = arrive or DestinationConfig.DEFAULT_ARRIVE,
		cat = CAT_OF[id] or "hiburan",
		starter = STARTER[id] == true,
	})
end

-- ---------------------------------------------------------------- Pusat Kota
add("mall", "ROBLOCK Mall", "kota", "🛍️", 525, -530, true, 60)
add("kafeKota", "Kafe Kota", "kota", "☕", 20, -551, true)
add("spbu", "SPBU", "kota", "⛽", 771, -330, false, 50)
add("bioskop", "Bioskop", "kota", "🎬", -380, -550, true, 40)
add("kantorPos", "Kantor Pos", "kota", "📮", -380, -412, false, 40)
add("perpustakaan", "Perpustakaan", "kota", "📚", 272, -426, true, 40)

-- gedung kota yang bisa dimasuki (portal di Map.InteriorGedung); titik = pintu masuk.
-- { id, nama, ikon, x, z, kategori, tampil di peta kecil }
local GEDUNG: { { any } } = {
	{ "gdMenaraRoblock", "Menara ROBLOCK", "🏙️", 258, -964, "kerja", true },
	{ "gdMenaraBiru", "Menara Biru", "🏢", -110, -972, "kerja", false },
	{ "gdMenaraKembarA", "Menara Kembar A", "🏢", 200, -774, "kerja", false },
	{ "gdMenaraKembarB", "Menara Kembar B", "🏢", 320, -774, "kerja", false },
	{ "gdMenaraToska", "Menara Toska", "🏢", -100, -574, "kerja", false },
	{ "gdKantorToska", "Kantor Toska", "🏢", 480, -768, "kerja", false },
	{ "gdKantorTerang", "Kantor Terang", "🏢", 10, -770, "kerja", false },
	{ "gdKantorPusat", "Kantor Pusat", "🏢", -72, -406, "kerja", false },
	{ "gdKantorKecil", "Kantor Kecil", "🏢", 580, -770, "kerja", false },
	{ "gdKantorGelap", "Kantor Gelap", "🏢", -110, -765, "kerja", false },
	{ "gdKantorPutih", "Kantor Putih", "🏢", 10, -960, "kerja", false },
	{ "gdPusatBisnis", "Pusat Bisnis", "💼", 258, -548, "kerja", true },
	{ "gdHotelPusat", "Hotel Pusat Kota", "🏨", 525, -971, "rumah", true },
	{ "gdAptSelatan", "Apartemen Selatan", "🏬", -262, -427, "rumah", false },
	{ "gdAptKrem", "Apartemen Krem", "🏬", 580, -403, "rumah", false },
	{ "gdAptHijau", "Apartemen Hijau", "🏬", 470, -403, "rumah", false },
	{ "gdAptLaut", "Apartemen Laut", "🏬", -268, -967, "rumah", false },
	{ "gdAptUjung", "Apartemen Ujung", "🏬", 703, -961, "rumah", false },
	{ "gdAptBata", "Apartemen Bata", "🏬", -390, -763, "rumah", false },
	{ "gdAptKuning", "Apartemen Kuning", "🏬", 720, -758, "rumah", false },
	{ "gdAptTaman", "Apartemen Taman", "🏬", -262, -567, "rumah", false },
	{ "gdAptPink", "Apartemen Pink", "🏬", 820, -758, "rumah", false },
	{ "gdAptMint", "Apartemen Mint", "🏬", -275, -758, "rumah", false },
}
for _, g in GEDUNG do
	CAT_OF[g[1]] = g[6]
	add(g[1], g[2], "kota", g[3], g[4], g[5], g[7] == true, 40)
end

-- ---------------------------------------------------------------- Kota Kecil (sekitar taman tempat muncul)
add("balaiKota", "Balai Kota", "kotakecil", "🏛️", 160, 108, true, 45)
add("tokoCostume", "Butik Baju ROBLOCK", "kotakecil", "👗", -92, 196, true, 40)
add("swalayan", "Swalayan ROBLOCK", "kotakecil", "🛒", -50, 152, true, 30)
add("pizzaPelangi", "Pizza Pelangi", "kotakecil", "🍕", -78, 152, false, 30)
add("bankKota", "Bank Kota", "kotakecil", "🏦", -106, 152, false, 30)
add("tokoElektronik", "Toko Elektronik", "kotakecil", "🔌", -134, 152, false, 30)
add("posPolisi", "Pos Polisi", "kotakecil", "👮", 285, 182, true, 45)
add("kantorPekerjaan", "Kantor Pekerjaan", "kotakecil", "💼", 280, 224, true, 45)
add("rumahSakit", "Rumah Sakit", "kotakecil", "🏥", 40, 200, true, 45)
add("damkar", "Pemadam Kebakaran", "kotakecil", "🚒", 146, 236, true)
add("ambulans", "Garasi Ambulans", "kotakecil", "🚑", 78, 160, false)
add("toko", "Toko Modern", "kotakecil", "🏪", 138, 200, false)
add("startduck", "Kafe Startduck", "kotakecil", "🦆", 184, 200, false)
add("bengkel", "Bengkel", "kotakecil", "🔧", 186, 232, true)
add("dealer", "Dealer Mobil", "kotakecil", "🚗", -67, 275, true, 50)
add("indomart", "Indomart", "kotakecil", "🛒", 140, 45, false)
add("roblockStore", "Roblock Store", "kotakecil", "📱", 140, -35, false)
add("warung", "Warung Kelontong", "kotakecil", "🥫", 140, -78, false)
add("pameranDamkar", "Pameran Alat Pemadam", "kotakecil", "🧯", 138, 293, false, 45)

-- ---------------------------------------------------------------- Perumahan
add("aula", "Aula Sekolah", "perumahan", "🎭", -278, 9, false, 40)
add("hotel", "Hotel Bintang Kota", "perumahan", "🏨", 270, -52, true, 50)
add("masjid", "Masjid", "perumahan", "🕌", 562, -20, true, 45)
add("sekolah", "Sekolah", "perumahan", "🏫", -183, -90, true, 50)
add("lapanganSekolah", "Lapangan Sekolah", "perumahan", "⚽", -165, 94, false, 45)
add("basketBarat", "Lapangan Basket Barat", "perumahan", "🏀", -390, -18, false, 45)
add("basketTimur", "Lapangan Basket Timur", "perumahan", "🏀", 712, 300, false, 45)
add("tamanBermain", "Taman Bermain", "perumahan", "🎠", 440, 104, true, 50)
add("tamanKota", "Taman Kota", "perumahan", "🌳", 716, 55, true, 60)
add("pasarMalam", "Pasar Malam (buka sore)", "perumahan", "🏮", 668, 122, true, 45)
add("panggungKonser", "Panggung Konser (malam)", "perumahan", "🎤", -322, 947, true, 45)
add("arenaDrag", "Arena Drag Race", "perumahan", "🏁", -120, 930, true, 60)
add("arenaLomba", "Arena Lomba 17-an (Agustus)", "perumahan", "🇮🇩", 802, 100, false, 45)
add("tamanBermainBarat", "Taman Bermain Barat", "perumahan", "🎡", -160, 330, false, 45)
add("perumahan", "Kompleks Perumahan", "perumahan", "🏘️", 180, 620, true, 120)
-- rumah bertipe unik (dilihat dari luar; titik di depan pintu)
add("rumahTokoRoti", "Rumah Toko Roti", "perumahan", "🥐", 133, 350, false, 30)
add("rumahMain", "Rumah Main & Perosotan", "perumahan", "🧸", 13, 350, false, 30)
add("rumahPerpus", "Perpustakaan Mini", "perumahan", "📚", 163, 536, false, 30)
add("rumahPohon", "Rumah Pohon", "perumahan", "🌳", 438, -124, false, 30)

-- ---------------------------------------------------------------- Pantai
add("kafePantai", "Kafe Pantai", "pantai", "🎶", 1620, -300, true, 45)
add("sewaJetSki", "Sewa Jet Ski", "pantai", "🛥️", 1645, -386, true, 30)
add("resort", "Resort ROBLOCK", "pantai", "🌴", 1249, -440, true, 60)
add("dermaga", "Dermaga", "pantai", "⚓", 1694, -120, true, 50)
-- titik di dermaga feri (dekat tombol "Naik Feri"), bukan di loket yang 180 stud di utara
add("terminalFeri", "Terminal Feri", "pantai", "⛴️", 1304, 612, true, 35)

-- ---------------------------------------------------------------- Desa & Kebun
add("pasarTani", "Pasar Tani", "desa", "🌽", -660, 105, true)
add("tokoBibit", "Toko Bibit", "desa", "🌱", -746, 88, true)
add("ladang", "Perkebunan Besar (Ladang)", "desa", "🥬", -757, 178, true, 70)
add("perkemahan", "Perkemahan", "desa", "⛺", -865, -420, true, 50)
add("lapanganDesa", "Lapangan Terbang Desa", "desa", "🛩️", -1404, 375, true, 50)

-- ---------------------------------------------------------------- Bandara
add("terminalBandara", "Terminal Bandara", "bandara", "🛫", -975, 400, true, 50)
add("landasan", "Landasan Pacu", "bandara", "✈️", -1010, 844, true, 80)
add("pesawatMaskapai", "Pesawat AWAN AIR (Gerbang 2)", "bandara", "🛫", -1040, 545, true, 40)

DestinationConfig.LIST = LIST

-- Pin emas khusus untuk toko premium supaya mudah dicari di peta.
for _, d in LIST do
	if d.id == "tokoCostume" then
		d.color = Color3.fromRGB(255, 184, 0)
	end
end

-- ---------------------------------------------------------------- util

local byId: { [string]: Destination } = {}
for _, d in LIST do
	byId[d.id] = d
end
local zoneById: { [string]: Zone } = {}
for _, z in DestinationConfig.ZONES do
	zoneById[z.id] = z
end

function DestinationConfig.get(id: string): Destination?
	return byId[id]
end

local catById: { [string]: Category } = {}
for _, c in DestinationConfig.CATEGORIES do
	catById[c.id] = c
end

function DestinationConfig.category(id: string): Category
	return catById[id] or catById.hiburan
end

-- Cocok dengan filter? nil = semua; "pemula" = tempat saran pemula; selain itu id kategori.
function DestinationConfig.matches(dest: Destination, filter: string?): boolean
	if filter == nil then
		return true
	end
	if filter == "pemula" then
		return dest.starter
	end
	return dest.cat == filter
end

-- Kata kunci tambahan untuk pencarian (huruf kecil): singkatan dan sebutan sehari-hari.
local KEYWORDS: { [string]: string } = {
	damkar = "damkar pemadam kebakaran",
	rumahSakit = "rs rumah sakit dokter klinik",
	ambulans = "ambulans garasi",
	tokoCostume = "butik baju kostum costume pakaian",
	posPolisi = "polisi pos polisi",
	kantorPekerjaan = "kerja pekerjaan kurir bus ojol ojek angkot",
	swalayan = "supermarket belanja",
	pizzaPelangi = "pizza makan restoran",
	bankKota = "bank atm uang tabungan",
	tokoElektronik = "elektronik gadget hp",
	balaiKota = "walikota balai kota",
	masjid = "mesjid sholat adzan",
	sekolah = "sd smp belajar kelas",
	perumahan = "rumah perumahan kompleks",
	hotel = "penginapan kamar",
	pasarMalam = "pasar malam jajan",
	panggungKonser = "konser musik band joget",
	kantorPos = "pos surat paket",
	bioskop = "film nonton cinema",
	perpustakaan = "buku baca",
	spbu = "bensin pom",
	toko = "minimarket serba ada",
	indomart = "minimarket",
	dealer = "mobil motor beli",
	bengkel = "montir velg cat",
	kafeKota = "kafe kopi cafe",
	startduck = "kafe kopi cafe bebek",
	kafePantai = "kafe cafe musik",
	terminalFeri = "feri kapal pelabuhan",
	terminalBandara = "bandara pesawat",
	lapanganDesa = "pesawat pilot desa landasan",
	pesawatMaskapai = "pesawat pilot maskapai pramugari terbang",
	perkemahan = "kemah camping tenda memancing",
	ladang = "kebun tani tanam",
	sewaJetSki = "jetski jet ski air",
	dermaga = "pelabuhan kapal",
}

-- Cocok dengan kata pencarian (huruf kecil)? Memeriksa nama, kata kunci, dan nama kategori.
function DestinationConfig.matchesQuery(dest: Destination, query: string): boolean
	if query == "" then
		return true
	end
	if string.find(string.lower(dest.name), query, 1, true) then
		return true
	end
	local keywords = KEYWORDS[dest.id]
	if keywords and string.find(keywords, query, 1, true) then
		return true
	end
	return string.find(string.lower(DestinationConfig.category(dest.cat).name), query, 1, true)
		~= nil
end

function DestinationConfig.zone(id: string): Zone
	return zoneById[id]
end

return DestinationConfig
