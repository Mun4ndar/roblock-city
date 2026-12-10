--!strict
-- OnboardingConfig: panduan pemain baru.
--   * Misi Pemula 3 langkah (pilih pekerjaan -> selesaikan 1 tugas -> belanja / naik kendaraan)
--   * bonus main 10 menit (penghitung waktu di layar)
--   * teleport cepat dari HP ke beberapa tempat seru
-- Modul ikut ter-replikasi; server (OnboardingService) yang menghitung langkah, waktu, dan hadiah.
-- Mengubah hadiah / tempat = ubah angka di sini saja.

local HttpService = game:GetService("HttpService")

local OnboardingConfig = {}

export type StepDef = {
	icon: string,
	title: string,
	hint: string,
	reward: number, -- koin saat langkah selesai
}

export type Spot = {
	id: string,
	icon: string,
	name: string,
	note: string,
	position: Vector3, -- titik berdiri (permukaan tanah)
	group: string?, -- judul kelompok di daftar (kelompok sama berurutan)
}

-- Keadaan yang dikirim ke client (atribut Player "Onboarding", JSON).
export type View = {
	step: number, -- jumlah langkah Misi Pemula yang sudah selesai (0..3)
	done: boolean,
	bonusLeft: number, -- sisa detik menuju bonus main (saat atribut dikirim)
	bonusClaimed: boolean,
}

OnboardingConfig.ATTR = "Onboarding"

OnboardingConfig.STEPS = {
	{
		icon = "💼",
		title = "Ambil pekerjaan pertamamu",
		hint = "Tekan tombol Pekerjaan di kiri, lalu tekan Mulai.",
		reward = 100,
	},
	{
		icon = "⭐",
		title = "Selesaikan 1 tugas",
		hint = "Ikuti panah biru di jalan sampai penanda kuning.",
		reward = 150,
	},
	{
		icon = "🛒",
		title = "Belanja atau naik kendaraan",
		hint = "Beli sesuatu di toko, atau naik kendaraan mana saja.",
		reward = 250,
	},
} :: { StepDef }

-- Hadiah akhir Misi Pemula: setelan gratis (lihat FashionConfig.OUTFITS).
OnboardingConfig.FINAL_OUTFIT = "jaket_warga_baru"

-- Tujuan GPS langkah 3 (id di DestinationConfig); yang terdekat dari pemain yang dipakai.
OnboardingConfig.SHOP_TARGETS = { "toko", "indomart", "dealer" }

-- Bonus main: pemain yang bertahan sekian detik mendapat koin. Dihitung server, tersimpan,
-- jadi keluar-masuk tidak mengulang hitungan. DAILY = true: bisa didapat lagi setiap hari.
OnboardingConfig.PLAY_BONUS_SECONDS = 600
OnboardingConfig.PLAY_BONUS_AMOUNT = 500
OnboardingConfig.PLAY_BONUS_DAILY = true

OnboardingConfig.TELEPORT_COOLDOWN = 20 -- detik antar teleport cepat

OnboardingConfig.SPOTS = {
	{
		id = "arenaDrag",
		icon = "🏁",
		name = "Arena Drag Race",
		note = "Balap 2 jalur, paddock klub, dan tongkrongan",
		position = Vector3.new(-120, 1, 962),
	},
	{
		id = "bengkelMod",
		icon = "🔧",
		name = "Bengkel Modifikasi",
		note = "Velg, sayap, lampu, dan mesin mobil",
		position = Vector3.new(186, 1, 300),
	},
	{
		id = "butik",
		icon = "👗",
		name = "Butik Baju",
		note = "Batik, kebaya, seragam, dan jas",
		position = Vector3.new(-92, 1, 196),
		group = "Dekat Taman Awal",
	},
	{
		id = "polisi",
		icon = "👮",
		name = "Pos Polisi",
		note = "Mulai tugas dan ambil mobil patroli",
		position = Vector3.new(285, 1, 182),
		group = "Dekat Taman Awal",
	},
	{
		id = "kantorKerja",
		icon = "💼",
		name = "Kantor Pekerjaan",
		note = "Kurir, bus, ojek online, angkot",
		position = Vector3.new(270, 1, 228),
		group = "Dekat Taman Awal",
	},
	{
		id = "pasarMalam",
		icon = "🏮",
		name = "Pasar Malam",
		note = "Jajan dan wahana, ramai saat sore",
		position = Vector3.new(668, 0, 122),
		group = "Hiburan",
	},
	{
		id = "konser",
		icon = "🎤",
		name = "Panggung Konser",
		note = "Joget bareng di depan panggung",
		position = Vector3.new(-328, 1, 947),
		group = "Hiburan",
	},
	{
		id = "masjid",
		icon = "🕌",
		name = "Masjid",
		note = "Adzan, sholat, dan tausiah",
		position = Vector3.new(562, 1, -20),
		group = "Hiburan",
	},
	{
		id = "perpustakaan",
		icon = "📚",
		name = "Perpustakaan",
		note = "Rak buku dan meja baca",
		position = Vector3.new(272, 1, -421),
		group = "Gedung yang Bisa Dimasuki",
	},
	{
		id = "bioskop",
		icon = "🎬",
		name = "Bioskop",
		note = "Nonton film di layar besar",
		position = Vector3.new(-380, 1, -555),
		group = "Gedung yang Bisa Dimasuki",
	},
	{
		id = "menaraBiru",
		icon = "🏢",
		name = "Menara Biru",
		note = "Lobi dan lantai kantor",
		position = Vector3.new(-110, 1, -964),
		group = "Gedung yang Bisa Dimasuki",
	},
	{
		id = "aptTaman",
		icon = "🏬",
		name = "Apartemen Taman",
		note = "Lihat unit apartemen",
		position = Vector3.new(-262, 1, -559),
		group = "Gedung yang Bisa Dimasuki",
	},
	{
		id = "kantorDamkar",
		icon = "🚒",
		name = "Kantor Damkar",
		note = "Kantor pemadam kebakaran",
		position = Vector3.new(130, 1, 231),
		group = "Gedung yang Bisa Dimasuki",
	},
	{
		id = "sekolah",
		icon = "🏫",
		name = "Sekolah",
		note = "Kelas dan tangga ke lantai atas",
		position = Vector3.new(-183, 1, -98),
		group = "Gedung yang Bisa Dimasuki",
	},
	{
		id = "perumahan",
		icon = "🏘️",
		name = "Kompleks Perumahan",
		note = "Rumah warga dan rumah unik",
		position = Vector3.new(163, 1, 536),
		group = "Tempat Jauh",
	},
	{
		id = "konser",
		icon = "🎤",
		name = "Panggung Konser",
		note = "Joget bareng di depan panggung",
		position = Vector3.new(795, 1, 55),
	},
	{
		id = "pantai",
		icon = "🏖️",
		name = "Pantai",
		note = "Jet ski, voli, dan kafe pantai",
		position = Vector3.new(1580, 0, -170),
		group = "Tempat Jauh",
	},
	{
		id = "feri",
		icon = "⛴️",
		name = "Terminal Feri",
		note = "Naik feri dan lihat pelabuhan",
		position = Vector3.new(1304, 1, 612),
		group = "Tempat Jauh",
	},
	{
		id = "bandara",
		icon = "✈️",
		name = "Bandara",
		note = "Lihat pesawat lepas landas",
		position = Vector3.new(-975, 0, 400),
	},
	{
		id = "pesawatMaskapai",
		icon = "🛫",
		name = "Pesawat AWAN AIR",
		note = "Gerbang 2: langsung masuk kabin, jadi Pilot Maskapai",
		-- dapur depan di balik pintu: di HP sulit membidik anak tangga pertama
		position = Vector3.new(-1021, 9.6, 561.5),
		group = "Tempat Jauh",
	},
	{
		id = "mall",
		icon = "🛍️",
		name = "ROBLOCK Mall",
		note = "Pusat kota dan kafe",
		position = Vector3.new(525, 1, -470),
		group = "Tempat Jauh",
	},
	{
		id = "perkemahan",
		icon = "⛺",
		name = "Perkemahan",
		note = "Api unggun dan air terjun",
		position = Vector3.new(-865, 18, -420),
		group = "Tempat Jauh",
	},
} :: { Spot }

function OnboardingConfig.spot(id: any): Spot?
	if type(id) ~= "string" then
		return nil
	end
	for _, spot in OnboardingConfig.SPOTS do
		if spot.id == id then
			return spot
		end
	end
	return nil
end

-- Membaca keadaan dari atribut Player. nil = server belum mengirimnya.
function OnboardingConfig.read(player: Player): View?
	local raw = player:GetAttribute(OnboardingConfig.ATTR)
	if type(raw) ~= "string" then
		return nil
	end
	local ok, decoded = pcall(HttpService.JSONDecode, HttpService, raw)
	if ok and type(decoded) == "table" and type(decoded.step) == "number" then
		return decoded :: any
	end
	return nil
end

return OnboardingConfig
