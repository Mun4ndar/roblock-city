--!strict
-- Toko Costume: skin baju/costume yang dipakai saat TIDAK sedang bekerja. Saat bekerja,
-- seragam pekerjaan yang tampil. Costume dirakit UniformService dari part (topi, jaket,
-- aksesoris dada/lengan/punggung) supaya tidak bergantung asset luar.
-- Menambah costume = menambah entri di OUTFITS.

local JobConfig = require(script.Parent:WaitForChild("JobConfig"))

local FashionConfig = {}

export type Outfit = {
	id: string,
	name: string,
	icon: string,
	price: number, -- harga uang game; 0 jika Robux
	robux: number?, -- harga saran Robux untuk Developer Product
	productKey: string?, -- key produk Robux di ShopConfig
	look: JobConfig.Uniform,
	event: string?, -- id event (RetentionConfig): hanya dijual saat event, lewat panel Hadiah
}

-- Keadaan yang dikirim ke client (atribut Player "Fashion", JSON).
export type FashionView = { owned: { [string]: boolean }, active: string }

-- Butik Baju ROBLOCK (map/PasangKompleks, dekat taman spawn): titik kasir. Pembelian sah dalam SHOP_RANGE dari sini.
FashionConfig.SHOP_POSITION = Vector3.new(-106, 1.1, 161)
FashionConfig.SHOP_RANGE = 42
-- Manekin di butik (urutan = indeks panggung 1..12 di tools/blender/butik_baju.py): baju Classic Shirt/Pants yang dijual.
FashionConfig.DISPLAY = {
	"kaos_garis",
	"seragam_sd",
	"seragam_smp",
	"seragam_pramuka",
	"jersey_garuda",
	"batik_kawung",
	"batik_parang",
	"baju_koko",
	"batik_mega",
	"kebaya_merah",
	"kebaya_tosca",
	"jas_pesta",
}
FashionConfig.ATTR_PLAYER = "Fashion"
FashionConfig.ATTR_PROMPT = "FashionShop"

local rgb = Color3.fromRGB
local function look(
	hat: JobConfig.HatKind,
	hatColor: Color3,
	vest: Color3,
	trim: Color3,
	badge: Color3
): JobConfig.Uniform
	return { hat = hat, hatColor = hatColor, vest = vest, trim = trim, badge = badge }
end

-- Pakaian sehari-hari: tanpa topi, tampilannya dari Classic Shirt/Pants (Shared.UniformClothing).
-- Warna di sini hanya dipakai untuk contoh warna di menu toko.
local function plain(main: Color3, accent: Color3): JobConfig.Uniform
	return { hat = "cap", hatColor = main, vest = main, trim = accent, badge = accent, noHat = true }
end

FashionConfig.OUTFITS = {
	-- Dibeli dengan uang game (rekomendasi riset: berdandan adalah inti roleplay).
	{
		id = "kaos_garis",
		name = "Kaos Garis Santai",
		icon = "👕",
		price = 150,
		look = plain(rgb(240, 232, 210), rgb(36, 60, 110)),
	},
	{
		id = "seragam_sd",
		name = "Seragam SD",
		icon = "🎒",
		price = 200,
		look = plain(rgb(244, 245, 247), rgb(196, 30, 40)),
	},
	{
		id = "seragam_smp",
		name = "Seragam SMP",
		icon = "🏫",
		price = 200,
		look = plain(rgb(244, 245, 247), rgb(26, 44, 104)),
	},
	{
		id = "seragam_pramuka",
		name = "Seragam Pramuka",
		icon = "⚜️",
		price = 300,
		look = plain(rgb(196, 160, 104), rgb(110, 76, 44)),
	},
	{
		id = "jersey_garuda",
		name = "Jersey Garuda",
		icon = "⚽",
		price = 300,
		look = plain(rgb(206, 30, 40), rgb(246, 246, 248)),
	},
	{
		id = "batik_kawung",
		name = "Batik Kawung",
		icon = "👔",
		price = 350,
		look = plain(rgb(92, 56, 30), rgb(232, 206, 150)),
	},
	{
		id = "batik_parang",
		name = "Batik Parang",
		icon = "👔",
		price = 350,
		look = plain(rgb(28, 44, 92), rgb(236, 224, 190)),
	},
	{
		id = "baju_koko",
		name = "Baju Koko dan Sarung",
		icon = "🕌",
		price = 350,
		look = plain(rgb(246, 246, 242), rgb(40, 124, 96)),
	},
	{
		id = "batik_mega",
		name = "Batik Mega Mendung",
		icon = "☁️",
		price = 400,
		look = plain(rgb(176, 36, 44), rgb(60, 110, 200)),
	},
	{
		id = "kebaya_merah",
		name = "Kebaya Merah",
		icon = "👗",
		price = 450,
		look = plain(rgb(184, 30, 52), rgb(232, 190, 70)),
	},
	{
		id = "kebaya_tosca",
		name = "Kebaya Tosca",
		icon = "👗",
		price = 450,
		look = plain(rgb(34, 150, 146), rgb(232, 190, 70)),
	},
	{
		id = "jas_pesta",
		name = "Jas Pesta",
		icon = "🤵",
		price = 800,
		look = plain(rgb(26, 26, 30), rgb(190, 30, 44)),
	},
	{
		id = "sayap_malaikat",
		name = "Sayap Malaikat",
		icon = "🪽",
		price = 0,
		robux = 149,
		productKey = "costume_sayap_malaikat",
		look = look(
			"peaked",
			rgb(245, 248, 255),
			rgb(245, 248, 255),
			rgb(255, 224, 110),
			rgb(120, 235, 255)
		),
	},
	{
		id = "naga_api",
		name = "Naga Api",
		icon = "🐉",
		price = 0,
		robux = 199,
		productKey = "costume_naga_api",
		look = look(
			"helmet",
			rgb(225, 55, 55),
			rgb(55, 22, 18),
			rgb(255, 90, 40),
			rgb(255, 184, 0)
		),
	},
	{
		id = "mecha_wing",
		name = "Mecha Wing",
		icon = "🤖",
		price = 0,
		robux = 249,
		productKey = "costume_mecha_wing",
		look = look(
			"helmet",
			rgb(160, 180, 205),
			rgb(45, 55, 70),
			rgb(80, 240, 255),
			rgb(255, 184, 0)
		),
	},
	{
		id = "penyihir_galaksi",
		name = "Penyihir Galaksi",
		icon = "🧙",
		price = 0,
		robux = 299,
		productKey = "costume_penyihir_galaksi",
		look = look(
			"peaked",
			rgb(90, 45, 150),
			rgb(45, 25, 80),
			rgb(170, 100, 255),
			rgb(255, 255, 255)
		),
	},
	{
		id = "raja_petir",
		name = "Raja Petir",
		icon = "⚡",
		price = 0,
		robux = 399,
		productKey = "costume_raja_petir",
		look = look(
			"peaked",
			rgb(240, 196, 80),
			rgb(38, 40, 55),
			rgb(255, 224, 80),
			rgb(120, 235, 255)
		),
	},
	-- Hadiah gratis Misi Pemula (OnboardingConfig.FINAL_OUTFIT). Bertanda event supaya tidak dijual di toko.
	{
		id = "jaket_warga_baru",
		name = "Jaket Warga Baru",
		icon = "🧥",
		price = 0,
		event = "pemula",
		look = look(
			"cap",
			rgb(40, 170, 160),
			rgb(40, 170, 160),
			rgb(255, 255, 255),
			rgb(255, 184, 0)
		),
	},
	-- Setelan terbatas event (dibeli di panel Hadiah HP saat event berlangsung; lihat RetentionConfig).
	{
		id = "baju_merdeka",
		name = "Seragam Merdeka",
		icon = "🇮🇩",
		price = 0,
		event = "agustus",
		look = look(
			"cap",
			rgb(220, 40, 45),
			rgb(245, 245, 245),
			rgb(220, 40, 45),
			rgb(255, 255, 255)
		),
	},
	{
		id = "baju_lebaran",
		name = "Baju Lebaran",
		icon = "🌙",
		price = 0,
		event = "lebaran",
		look = look(
			"cap",
			rgb(30, 30, 35),
			rgb(60, 150, 120),
			rgb(255, 215, 110),
			rgb(255, 215, 110)
		),
	},
	{
		id = "baju_natal",
		name = "Kostum Natal",
		icon = "🎄",
		price = 0,
		event = "natal",
		look = look(
			"peaked",
			rgb(215, 40, 45),
			rgb(215, 40, 45),
			rgb(250, 250, 250),
			rgb(60, 170, 90)
		),
	},
	{
		id = "baju_pesta",
		name = "Kostum Pesta Tahun Baru",
		icon = "🎆",
		price = 0,
		event = "tahunbaru",
		look = look(
			"peaked",
			rgb(255, 205, 60),
			rgb(40, 40, 70),
			rgb(255, 205, 60),
			rgb(120, 220, 255)
		),
	},
} :: { Outfit }

local byId: { [string]: Outfit } = {}
for _, outfit in FashionConfig.OUTFITS do
	byId[outfit.id] = outfit
end

function FashionConfig.get(id: any): Outfit?
	return if type(id) == "string" then byId[id] else nil
end

return table.freeze(FashionConfig)
