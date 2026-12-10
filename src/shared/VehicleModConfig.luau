--!strict
-- VehicleModConfig: katalog Bengkel Modifikasi (gaya Los Santos Customs).
-- Dipakai server (harga, validasi, tampilan) dan client (menu). Menambah pilihan = menambah satu baris di tabel.
-- Nama merek asli sengaja TIDAK dipakai (risiko moderasi); semua nama plesetan buatan sendiri.
--
-- Data pemain (OwnedVehicle): paint, rim (indeks warna, lihat VehicleConfig) + rs, sp, li, rg, en, ti, ex
-- dan un (set "kategori:pilihan" yang sudah dibeli; pasang ulang gratis).

local VehicleConfig = require(script.Parent:WaitForChild("VehicleConfig"))

local M = {}

export type Item = {
	id: string,
	name: string,
	desc: string,
	price: number,
	color: Color3?,
	data: { [string]: any }?,
}

M.ATTR_ENGINE = "EngineLevel" -- atribut Model kendaraan
M.ATTR_EXHAUST = "ExhaustStyle" -- atribut Model kendaraan
M.ATTR_RGB = "RgbPreset" -- atribut Model kendaraan (id preset animasi)
M.TAG_MOD_PART = "ModPart" -- atribut Part yang dipasang bengkel (dibuang saat dipasang ulang)

-- Suara (audio resmi dari library Roblox; semuanya dipelankan di client)
M.SFX = {
	engine = "rbxassetid://80317022777602", -- Car-Engine-Loop (Roblox Resources)
	click = "rbxassetid://89595070232351", -- ClickDown
	buy = "rbxassetid://91609406292294", -- retro cash register
	swap = "rbxassetid://9117707273", -- Pneumatic Impact Wrench (Pro Sound Effects)
}

-- Kategori menu. `racing` = hanya mobil yang punya titik pasang (MOUNTS).
M.CATEGORIES = {
	{ id = "paint", name = "Cat Bodi", focus = "side", racing = false },
	{ id = "rimstyle", name = "Model Velg", focus = "wheel", racing = true },
	{ id = "rimcolor", name = "Warna Velg", focus = "wheel", racing = false },
	{ id = "spoiler", name = "Spoiler", focus = "rear", racing = true },
	{ id = "light", name = "Lampu Biled", focus = "front", racing = true },
	{ id = "rgb", name = "Lampu RGB", focus = "under", racing = true },
	{ id = "engine", name = "Mesin", focus = "front", racing = true },
	{ id = "tint", name = "Kaca Film", focus = "side", racing = true },
	{ id = "exhaust", name = "Knalpot", focus = "rear", racing = true },
}

-- Titik pasang per mobil, koordinat model (titik asal di tanah, -Z = depan, +Y = atas).
-- head/tail = pusat lampu kanan (kiri dicerminkan), spoiler = pusat dasar sayap, exh = ujung knalpot kanan,
-- width/length untuk skala sayap dan lampu RGB di kolong.
M.MOUNTS = {
	kancil = {
		head = Vector3.new(2.15, 2.76, -6.52),
		rake = 0.5,
		tail = Vector3.new(2.09, 4.36, 6.08),
		spoiler = Vector3.new(0, 5.39, 4.98),
		exh = Vector3.new(1.5, 0.95, 7.3),
		width = 6.3,
		length = 14.8,
		glow = 0.5,
	},
	serasi = {
		head = Vector3.new(2.25, 1.92, -6.72),
		tail = Vector3.new(2.17, 2.5, 7.08),
		spoiler = Vector3.new(0, 4.45, 5.19),
		exh = Vector3.new(1.5, 0.7, 7.5),
		width = 6.2,
		length = 15.2,
		glow = 0.35,
	},
	jelajah = {
		head = Vector3.new(1.9, 3.09, -8.3),
		rake = 0.37,
		tail = Vector3.new(2.48, 4.45, 8.28),
		spoiler = Vector3.new(0, 6.09, 6.5),
		exh = Vector3.new(1.7, 1.3, 8.8),
		width = 6.6,
		length = 17.8,
		glow = 0.85,
	},
	kilat = {
		head = Vector3.new(2.37, 2.48, -7.36),
		rake = 0.68,
		tail = Vector3.new(2.05, 3.44, 7.77),
		spoiler = Vector3.new(0, 4.78, 7.3),
		exh = Vector3.new(1.6, 0.9, 8.2),
		width = 7.0,
		length = 16.6,
		glow = 0.45,
	},
	lanser9 = {
		head = Vector3.new(1.85, 2.18, -7.33),
		rake = 0.64,
		tail = Vector3.new(2.0, 3.0, 7.57),
		spoiler = Vector3.new(0, 3.71, 6.88),
		exh = Vector3.new(1.5, 0.85, 8.2),
		width = 6.2,
		length = 16.4,
		glow = 0.45,
	},
	innofa = {
		head = Vector3.new(2.43, 2.9, -7.81),
		rake = 0.78,
		tail = Vector3.new(2.01, 3.79, 8.39),
		spoiler = Vector3.new(0, 6.13, 7.13),
		exh = Vector3.new(1.5, 1.0, 8.75),
		width = 6.7,
		length = 17.5,
		glow = 0.6,
	},
	briyo = {
		head = Vector3.new(2.41, 2.68, -6.19),
		rake = 0.87,
		tail = Vector3.new(2.9, 3.49, 6.27),
		spoiler = Vector3.new(0, 5.37, 5.4),
		exh = Vector3.new(1.5, 0.8, 7.0),
		width = 7.0,
		length = 14.0,
		glow = 0.45,
	},
	afansa = {
		head = Vector3.new(2.4, 3.28, -6.49),
		rake = 0.61,
		tail = Vector3.new(2.41, 2.79, 7.49),
		spoiler = Vector3.new(0, 6.2, 6.15),
		exh = Vector3.new(1.5, 0.9, 7.75),
		width = 7.0,
		length = 15.5,
		glow = 0.6,
	},
	sienti = {
		head = Vector3.new(2.34, 2.73, -6.92),
		rake = 0.82,
		tail = Vector3.new(2.26, 3.52, 7.27),
		spoiler = Vector3.new(0, 6.18, 6.27),
		exh = Vector3.new(1.5, 0.8, 7.9),
		width = 7.0,
		length = 15.7,
		glow = 0.45,
	},
	serfi = {
		head = Vector3.new(2.29, 2.76, -7.33),
		rake = 0.68,
		tail = Vector3.new(2.25, 3.53, 7.81),
		spoiler = Vector3.new(0, 5.36, 6.86),
		exh = Vector3.new(1.6, 0.9, 8.45),
		width = 7.2,
		length = 16.9,
		glow = 0.7,
	},
}

function M.canMod(vehicleId: string): boolean
	return M.MOUNTS[vehicleId] ~= nil
end

-- ---------------------------------------------------------------- katalog

local STOCK: Item = { id = "0", name = "Standar", desc = "Tampilan asli dari pabrik.", price = 0 }

M.RIMSTYLES = {
	STOCK,
	{ id = "classic", name = "Klasik 6", desc = "Velg cakram klasik enam lubang.", price = 150 },
	{ id = "disc", name = "Cakram", desc = "Velg cakram rata, bersih dan ringan.", price = 200 },
	{ id = "turbo5", name = "Turbo 5", desc = "Lima jari ramping ala mobil balap.", price = 250 },
	{
		id = "star8",
		name = "Bintang 8",
		desc = "Delapan jari tipis berbentuk bintang.",
		price = 280,
	},
	{ id = "mesh10", name = "Mesh 10", desc = "Sepuluh jari rapat bergaya jaring.", price = 300 },
	{ id = "yspoke", name = "Y-Spoke", desc = "Jari bercabang bentuk huruf Y.", price = 320 },
	{ id = "dish6", name = "Deep Dish 6", desc = "Velg cekung dalam, tampak sangar.", price = 350 },
	{ id = "twin", name = "Twin 5", desc = "Jari kembar di tiap sudut. Mewah!", price = 380 },
} :: { Item }

M.SPOILERS = {
	STOCK,
	{ id = "off", name = "Tanpa Sayap", desc = "Lepas sayap. Bodi bersih dan polos.", price = 0 },
	{ id = "lip", name = "Lip Kecil", desc = "Lip tipis di tepi bagasi.", price = 150 },
	{ id = "duck", name = "Ducktail", desc = "Ekor bebek yang melengkung naik.", price = 220 },
	{ id = "gt", name = "GT Wing", desc = "Sayap GT dengan dua tiang.", price = 350 },
	{ id = "swan", name = "Swan Neck", desc = "Sayap leher angsa bergaya balap.", price = 600 },
	{
		id = "drag",
		name = "Drag Wing",
		desc = "Sayap besar dengan sekat samping tinggi.",
		price = 500,
	},
	{
		id = "twin",
		name = "Twin Wing",
		desc = "Sayap dua tingkat untuk tekanan ke bawah.",
		price = 700,
	},
} :: { Item }

-- Lampu depan LED "biled" ala bengkel Indonesia. Tiga merek plesetan terinspirasi merek populer.
M.LIGHTS = {
	STOCK,
	{
		id = "sabur",
		name = "Sabur Biled X",
		desc = "Dua proyektor dengan cincin putih-biru terang.",
		price = 350,
		color = Color3.fromRGB(150, 205, 255),
		data = { ring = Color3.fromRGB(150, 205, 255), kind = "twin" },
	},
	{
		id = "bibop",
		name = "Bibop Quad",
		desc = "Empat LED dengan garis alis kuning ala sein.",
		price = 500,
		color = Color3.fromRGB(255, 200, 80),
		data = { ring = Color3.fromRGB(255, 190, 70), kind = "quad" },
	},
	{
		id = "p7",
		name = "Pro Tujuh 7Bi",
		desc = "Satu lensa besar dengan cincin mata merah.",
		price = 700,
		color = Color3.fromRGB(255, 80, 80),
		data = { ring = Color3.fromRGB(255, 70, 70), kind = "single" },
	},
} :: { Item }

-- Lampu RGB di kolong (underglow). mode: stat = satu warna, rainbow, blink (dua warna), pulse, chase.
M.RGB = {
	{ id = "0", name = "Mati", desc = "Lampu kolong dimatikan.", price = 0 },
	{
		id = "stat_red",
		name = "Merah Menyala",
		desc = "Satu warna menyala terus.",
		price = 200,
		color = Color3.fromRGB(255, 50, 60),
		data = { mode = "stat", c1 = Color3.fromRGB(255, 50, 60) },
	},
	{
		id = "stat_blue",
		name = "Biru Menyala",
		desc = "Satu warna menyala terus.",
		price = 200,
		color = Color3.fromRGB(60, 140, 255),
		data = { mode = "stat", c1 = Color3.fromRGB(60, 140, 255) },
	},
	{
		id = "stat_green",
		name = "Hijau Menyala",
		desc = "Satu warna menyala terus.",
		price = 200,
		color = Color3.fromRGB(60, 255, 120),
		data = { mode = "stat", c1 = Color3.fromRGB(60, 255, 120) },
	},
	{
		id = "stat_purple",
		name = "Ungu Menyala",
		desc = "Satu warna menyala terus.",
		price = 200,
		color = Color3.fromRGB(180, 80, 255),
		data = { mode = "stat", c1 = Color3.fromRGB(180, 80, 255) },
	},
	{
		id = "rainbow",
		name = "Pelangi",
		desc = "Warna bergulir mengikuti pelangi.",
		price = 300,
		color = Color3.fromRGB(255, 200, 60),
		data = { mode = "rainbow", c1 = Color3.fromRGB(255, 255, 255) },
	},
	{
		id = "blink",
		name = "Kedip Ungu-Cyan",
		desc = "Dua warna berkedip bergantian.",
		price = 250,
		color = Color3.fromRGB(80, 230, 255),
		data = {
			mode = "blink",
			c1 = Color3.fromRGB(190, 70, 255),
			c2 = Color3.fromRGB(60, 230, 255),
		},
	},
	{
		id = "pulse",
		name = "Napas Biru",
		desc = "Menyala redup-terang seperti bernapas.",
		price = 250,
		color = Color3.fromRGB(70, 130, 255),
		data = { mode = "pulse", c1 = Color3.fromRGB(70, 130, 255) },
	},
	{
		id = "chase",
		name = "Kejar Hijau",
		desc = "Cahaya berlari dari depan ke belakang.",
		price = 280,
		color = Color3.fromRGB(90, 255, 130),
		data = {
			mode = "chase",
			c1 = Color3.fromRGB(90, 255, 130),
			c2 = Color3.fromRGB(20, 80, 40),
		},
	},
} :: { Item }

-- Tingkat mesin: pengali kecepatan puncak dan percepatan (dipakai client pengemudi dan pengawas server).
M.ENGINES = {
	{
		id = "0",
		name = "Standar",
		desc = "Mesin bawaan pabrik.",
		price = 0,
		data = { speed = 1, accel = 1, pitch = 0 },
	},
	{
		id = "1",
		name = "Stage 1",
		desc = "Filter udara dan ECU. Tenaga naik sedikit.",
		price = 600,
		data = { speed = 1.12, accel = 1.2, pitch = 0.04 },
	},
	{
		id = "2",
		name = "Stage 2",
		desc = "Knalpot free-flow dan injektor besar.",
		price = 1500,
		data = { speed = 1.25, accel = 1.45, pitch = 0.08 },
	},
	{
		id = "3",
		name = "Stage 3 Turbo",
		desc = "Turbo besar. Desisnya terdengar jelas.",
		price = 3200,
		data = { speed = 1.4, accel = 1.75, pitch = 0.12 },
	},
	{
		id = "4",
		name = "Drag Pro",
		desc = "Mesin balap penuh. Start paling meledak!",
		price = 6500,
		data = { speed = 1.6, accel = 2.1, pitch = 0.16 },
	},
} :: { Item }

M.TINTS = {
	{
		id = "0",
		name = "Asli",
		desc = "Kaca gelap bawaan.",
		price = 0,
		data = { color = Color3.fromRGB(10, 11, 14) },
	},
	{
		id = "1",
		name = "Film 40%",
		desc = "Agak gelap, tetap nyaman.",
		price = 80,
		data = { color = Color3.fromRGB(46, 62, 80) },
	},
	{
		id = "2",
		name = "Film 60%",
		desc = "Gelap, khas mobil modifikasi.",
		price = 140,
		data = { color = Color3.fromRGB(26, 32, 42) },
	},
	{
		id = "3",
		name = "Film Hitam",
		desc = "Hitam pekat bak mobil rental VIP.",
		price = 200,
		data = { color = Color3.fromRGB(10, 12, 16) },
	},
} :: { Item }

M.EXHAUSTS = {
	STOCK,
	{
		id = "racing",
		name = "Racing",
		desc = "Ujung besar. Suara lebih dalam.",
		price = 250,
		data = { dia = 0.55, count = 1, pitch = -0.08 },
	},
	{
		id = "double",
		name = "Ganda",
		desc = "Dua ujung knalpot. Suara lebih garang.",
		price = 300,
		data = { dia = 0.45, count = 2, pitch = -0.1 },
	},
	{
		id = "side",
		name = "Samping",
		desc = "Keluar di sisi bodi, gaya mobil drag.",
		price = 280,
		data = { dia = 0.4, count = 1, pitch = -0.06, side = true },
	},
	{
		id = "pop",
		name = "Letupan Api",
		desc = "Api kecil menyembur saat gas dilepas. Aman!",
		price = 450,
		data = { dia = 0.5, count = 2, pitch = -0.12, flame = true },
	},
} :: { Item }

-- warna cat (VehicleConfig.PAINTS) dan velg (VehicleConfig.RIMS) memakai indeks
local PAINT_NAMES =
	{ "Merah", "Jingga", "Kuning", "Hijau", "Tosca", "Biru", "Ungu", "Pink", "Putih", "Hitam" }
local RIM_NAMES = { "Perak", "Hitam", "Emas", "Merah", "Biru" }

local function colorItems(
	colors: { Color3 },
	names: { string },
	price: number,
	stockText: string
): { Item }
	local list: { Item } = { { id = "0", name = "Asli", desc = stockText, price = 0 } }
	for i, c in colors do
		table.insert(list, {
			id = tostring(i),
			name = names[i] or ("Warna " .. i),
			desc = "Warna " .. (names[i] or tostring(i)):lower() .. ".",
			price = price,
			color = c,
		})
	end
	return list
end

M.PAINTS =
	colorItems(VehicleConfig.PAINTS, PAINT_NAMES, VehicleConfig.PAINT_PRICE, "Warna asli mobil.")
M.RIMCOLORS = colorItems(VehicleConfig.RIMS, RIM_NAMES, VehicleConfig.RIM_PRICE, "Warna velg asli.")

local LISTS: { [string]: { Item } } = {
	paint = M.PAINTS,
	rimstyle = M.RIMSTYLES,
	rimcolor = M.RIMCOLORS,
	spoiler = M.SPOILERS,
	light = M.LIGHTS,
	rgb = M.RGB,
	engine = M.ENGINES,
	tint = M.TINTS,
	exhaust = M.EXHAUSTS,
}

-- nama kategori dari remote lama ("rim") ke yang baru
local ALIAS = { rim = "rimcolor" }

function M.normalizeCategory(cat: any): string?
	if type(cat) ~= "string" then
		return nil
	end
	cat = ALIAS[cat] or cat
	return if LISTS[cat] then cat else nil
end

function M.items(cat: string): { Item }
	return LISTS[cat] or {}
end

function M.find(cat: string, itemId: string): Item?
	for _, item in LISTS[cat] or {} do
		if item.id == itemId then
			return item
		end
	end
	return nil
end

-- Kunci field data pemain untuk tiap kategori.
M.FIELD = {
	paint = "paint",
	rimcolor = "rim",
	rimstyle = "rs",
	spoiler = "sp",
	light = "li",
	rgb = "rg",
	engine = "en",
	tint = "ti",
	exhaust = "ex",
} :: { [string]: string }

-- Pilihan yang sedang terpasang untuk satu kategori (id Item); "0" = standar.
function M.current(owned: any, cat: string): string
	local v = owned[M.FIELD[cat]]
	if v == nil then
		return "0"
	end
	return tostring(v)
end

-- Pengali mesin (dibaca client pengemudi dan server).
function M.engineTier(level: any): { speed: number, accel: number, pitch: number }
	local item = M.find("engine", tostring(level or 0)) or M.ENGINES[1]
	local d = item.data :: any
	return { speed = d.speed, accel = d.accel, pitch = d.pitch }
end

return M
