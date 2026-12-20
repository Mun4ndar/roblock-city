--!strict
-- Rumah pemain: tipe & harga, pilihan cat, dan hiasan halaman.
-- Menambah hiasan baru = menambah satu entri di ITEMS (dibangun dari part).
-- Modul ini ikut ter-replikasi ke client; server tetap memvalidasi semuanya.

local HouseConfig = {}

local rgb = Color3.fromRGB

export type Tier = {
	id: string,
	name: string,
	price: number,
	description: string,
}

-- Satu part hiasan. offset relatif terhadap titik slot halaman (y = 0 di tanah).
export type PartSpec = {
	size: Vector3,
	offset: CFrame,
	color: Color3,
	material: Enum.Material?,
	shape: Enum.PartType?,
	collide: boolean?, -- default true
	light: boolean?, -- lampu yang menyala saat malam
	bounce: number?, -- kecepatan pantul (trampolin)
	transparency: number?, -- default 0 (air kolam)
}

export type ItemDef = {
	id: string,
	name: string,
	icon: string,
	price: number,
	parts: { PartSpec },
}

export type YardSlot = { name: string, offset: CFrame }

-- Keadaan rumah pemain yang dikirim ke client (atribut Player "House", JSON).
export type HouseView = {
	design: string?,
	hasGarage: boolean?,
	id: number, -- rumah yang dibeli (0 = belum punya)
	live: number, -- rumah yang ditempati di server ini (bisa rumah pengganti)
	tier: string,
	locked: boolean, -- true = hanya pemilik yang bisa masuk
	paint: { [string]: number },
	items: { [string]: string },
	pos: { number }, -- x, y, z depan pintu
	level: number, -- tingkat upgrade halaman belakang (0 = belum)
}

-- ---------------------------------------------------------------- aturan

HouseConfig.DESIGN_PRICE = 0
HouseConfig.DESIGN_COOLDOWN = 60
HouseConfig.DESIGNS = {
	{
		id = "rumah_i",
		name = "Rumah Desa",
		icon = "🌾",
		description = "Dapur hangat dengan rak rempah.",
		noGarage = false,
	},
	{
		id = "rumah_j",
		name = "Vila Pantai",
		icon = "🏖️",
		description = "Ada papan selancar dan kerang.",
		noGarage = true,
	},
	{
		id = "rumah_k",
		name = "Toko Roti",
		icon = "🥐",
		description = "Rak penuh roti dan bendera kecil.",
		noGarage = false,
	},
	{
		id = "rumah_l",
		name = "Rumah Main",
		icon = "🌈",
		description = "Pelangi dan rak mainan warna-warni.",
		noGarage = true,
	},
	{
		id = "rumah_m",
		name = "Rumah Bata",
		icon = "🧱",
		description = "Dinding bata dan bingkai foto.",
		noGarage = false,
	},
	{
		id = "rumah_n",
		name = "Rumah Pohon",
		icon = "🌳",
		description = "Daun merambat di antara lampion.",
		noGarage = false,
	},
	{
		id = "rumah_o",
		name = "Perpustakaan Mini",
		icon = "📚",
		description = "Dua dinding penuh buku cerita.",
		noGarage = false,
	},
}

function HouseConfig.design(id: string)
	for _, design in HouseConfig.DESIGNS do
		if design.id == id then
			return design
		end
	end
	return nil
end

HouseConfig.SELL_REFUND = 0.5 -- bagian harga yang kembali saat rumah dijual
HouseConfig.PAINT_PRICE = 25 -- biaya sekali ganti cat (kembali ke warna asli gratis)
HouseConfig.BUY_DISTANCE = 40 -- harus sedekat ini (stud) dengan rumah untuk membeli
HouseConfig.HOME_COOLDOWN = 30 -- jeda tombol Pulang (detik)

HouseConfig.TAG_HOUSE = "House"
HouseConfig.ATTR_PLAYER = "House" -- atribut Player: JSON HouseView
HouseConfig.ATTR_ID = "HouseId" -- atribut Model rumah
HouseConfig.ATTR_TIER = "HouseTier"
HouseConfig.ATTR_OWNER_ID = "HouseOwnerId" -- 0 = kosong
HouseConfig.ATTR_OWNER_NAME = "HouseOwnerName"
HouseConfig.ATTR_PROMPT = "HousePrompt" -- atribut ProximityPrompt di pintu: id rumah
HouseConfig.TAG_BOUNCE = "BouncePad" -- part yang memantulkan pemain (trampolin)
HouseConfig.ATTR_BOUNCE = "Bounce" -- kecepatan pantulnya

HouseConfig.STARTER_TIER = "kecil" -- tipe rumah gratis untuk pemain baru

HouseConfig.TIERS = {
	{
		id = "kecil",
		name = "Rumah Mungil",
		price = 0, -- gratis: dibagikan otomatis ke pemain baru (HouseService.grantStarter)
		description = "Satu lantai, rumah pertamamu GRATIS untuk semua warga.",
	},
	{
		id = "keluarga",
		name = "Rumah Keluarga",
		price = 6000,
		description = "Lebih lega: ada garasi atau lantai dua.",
	},
	{
		id = "besar",
		name = "Rumah Besar",
		price = 12000,
		description = "Dua lantai lengkap dengan garasi.",
	},
} :: { Tier }

-- Bagian rumah yang bisa dicat. Indeks 0 = warna asli rumah.
HouseConfig.PAINT_SLOTS = {
	{ id = "wall", name = "Dinding" },
	{ id = "roof", name = "Atap" },
	{ id = "door", name = "Pintu" },
}

HouseConfig.PAINT = {
	wall = {
		rgb(250, 215, 120),
		rgb(170, 215, 240),
		rgb(245, 180, 190),
		rgb(190, 230, 170),
		rgb(240, 240, 230),
		rgb(205, 190, 240),
		rgb(255, 170, 120),
		rgb(130, 200, 200),
	},
	roof = {
		rgb(170, 70, 55),
		rgb(70, 80, 110),
		rgb(90, 110, 70),
		rgb(60, 100, 150),
		rgb(110, 70, 50),
		rgb(80, 80, 90),
		rgb(150, 60, 110),
		rgb(40, 130, 120),
	},
	door = {
		rgb(120, 80, 50),
		rgb(200, 60, 60),
		rgb(50, 110, 190),
		rgb(60, 150, 90),
		rgb(250, 250, 245),
		rgb(60, 60, 70),
		rgb(240, 190, 60),
		rgb(150, 90, 190),
	},
} :: { [string]: { Color3 } }

-- Titik hiasan di halaman, relatif terhadap pusat rumah (depan rumah = -Z).
HouseConfig.YARD_SLOTS = {
	{ name = "Depan kanan", offset = CFrame.new(5, 0, -11) },
	{ name = "Depan kiri", offset = CFrame.new(-9, 0, -11) },
	{ name = "Samping", offset = CFrame.new(-13.5, 0, 0) * CFrame.Angles(0, math.pi / 2, 0) },
	{ name = "Belakang", offset = CFrame.new(0, 0, 12) },
} :: { YardSlot }

-- Silinder tegak: size = (tinggi, diameter, diameter).
local function up(x: number, y: number, z: number): CFrame
	return CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.pi / 2)
end

local WOOD = rgb(150, 100, 60)
local METAL = rgb(120, 126, 136)
local CYL = Enum.PartType.Cylinder
local BALL = Enum.PartType.Ball

HouseConfig.ITEMS = {
	{
		id = "pot",
		name = "Pot Bunga",
		icon = "🌷",
		price = 40,
		parts = {
			{
				size = Vector3.new(1.6, 2, 2),
				offset = up(0, 0.8, 0),
				color = rgb(190, 110, 70),
				shape = CYL,
			},
			{
				size = Vector3.new(2.2, 2.2, 2.2),
				offset = CFrame.new(0, 2.4, 0),
				color = rgb(70, 160, 80),
				shape = BALL,
				collide = false,
			},
			{
				size = Vector3.new(0.9, 0.9, 0.9),
				offset = CFrame.new(0.6, 3.3, 0.2),
				color = rgb(255, 120, 170),
				shape = BALL,
				collide = false,
			},
			{
				size = Vector3.new(0.9, 0.9, 0.9),
				offset = CFrame.new(-0.5, 3.2, -0.4),
				color = rgb(255, 210, 80),
				shape = BALL,
				collide = false,
			},
			{
				size = Vector3.new(0.8, 0.8, 0.8),
				offset = CFrame.new(-0.1, 3.5, 0.6),
				color = rgb(250, 250, 250),
				shape = BALL,
				collide = false,
			},
		},
	},
	{
		id = "bendera",
		name = "Tiang Bendera",
		icon = "🚩",
		price = 70,
		parts = {
			{
				size = Vector3.new(13, 0.4, 0.4),
				offset = up(0, 6.5, 0),
				color = METAL,
				shape = CYL,
				material = Enum.Material.Metal,
			},
			{
				size = Vector3.new(1, 1.4, 1.4),
				offset = up(0, 0.5, 0),
				color = rgb(200, 200, 205),
				shape = CYL,
			},
			{
				size = Vector3.new(3.6, 1.1, 0.12),
				offset = CFrame.new(1.95, 12.2, 0),
				color = rgb(220, 40, 40),
				collide = false,
			},
			{
				size = Vector3.new(3.6, 1.1, 0.12),
				offset = CFrame.new(1.95, 11.1, 0),
				color = rgb(250, 250, 250),
				collide = false,
			},
		},
	},
	{
		id = "lampu",
		name = "Lampu Taman",
		icon = "💡",
		price = 90,
		parts = {
			{
				size = Vector3.new(5, 0.5, 0.5),
				offset = up(0, 2.5, 0),
				color = rgb(50, 54, 62),
				shape = CYL,
				material = Enum.Material.Metal,
			},
			{
				size = Vector3.new(0.5, 1.4, 1.4),
				offset = up(0, 0.25, 0),
				color = rgb(50, 54, 62),
				shape = CYL,
			},
			{
				size = Vector3.new(1.5, 1.5, 1.5),
				offset = CFrame.new(0, 5.6, 0),
				color = rgb(255, 236, 180),
				shape = BALL,
				material = Enum.Material.Neon,
				collide = false,
				light = true,
			},
		},
	},
	{
		id = "kelinci",
		name = "Patung Kelinci",
		icon = "🐰",
		price = 100,
		parts = {
			{
				size = Vector3.new(2.2, 2.2, 2.2),
				offset = CFrame.new(0, 1.1, 0),
				color = rgb(245, 245, 240),
				shape = BALL,
			},
			{
				size = Vector3.new(1.6, 1.6, 1.6),
				offset = CFrame.new(0, 2.7, -0.2),
				color = rgb(245, 245, 240),
				shape = BALL,
				collide = false,
			},
			{
				size = Vector3.new(0.4, 1.6, 0.3),
				offset = CFrame.new(-0.4, 4, -0.1),
				color = rgb(245, 245, 240),
				collide = false,
			},
			{
				size = Vector3.new(0.4, 1.6, 0.3),
				offset = CFrame.new(0.4, 4, -0.1),
				color = rgb(245, 245, 240),
				collide = false,
			},
			{
				size = Vector3.new(0.3, 0.3, 0.3),
				offset = CFrame.new(0, 2.7, -1),
				color = rgb(255, 150, 170),
				shape = BALL,
				collide = false,
			},
			{
				size = Vector3.new(0.25, 0.25, 0.25),
				offset = CFrame.new(-0.35, 3, -0.85),
				color = rgb(40, 40, 50),
				shape = BALL,
				collide = false,
			},
			{
				size = Vector3.new(0.25, 0.25, 0.25),
				offset = CFrame.new(0.35, 3, -0.85),
				color = rgb(40, 40, 50),
				shape = BALL,
				collide = false,
			},
		},
	},
	{
		id = "bangku",
		name = "Bangku Taman",
		icon = "🪑",
		price = 120,
		parts = {
			{
				size = Vector3.new(5, 0.4, 1.8),
				offset = CFrame.new(0, 1.5, 0),
				color = WOOD,
				material = Enum.Material.WoodPlanks,
			},
			{
				size = Vector3.new(5, 1.6, 0.4),
				offset = CFrame.new(0, 2.6, 0.8),
				color = WOOD,
				material = Enum.Material.WoodPlanks,
			},
			{
				size = Vector3.new(0.4, 1.3, 1.6),
				offset = CFrame.new(-2.1, 0.65, 0),
				color = METAL,
				material = Enum.Material.Metal,
			},
			{
				size = Vector3.new(0.4, 1.3, 1.6),
				offset = CFrame.new(2.1, 0.65, 0),
				color = METAL,
				material = Enum.Material.Metal,
			},
		},
	},
	{
		id = "kolam",
		name = "Kolam Ikan",
		icon = "🐟",
		price = 250,
		parts = {
			{
				size = Vector3.new(0.8, 6, 6),
				offset = up(0, 0.4, 0),
				color = rgb(150, 150, 158),
				shape = CYL,
				material = Enum.Material.Slate,
			},
			{
				size = Vector3.new(0.2, 5, 5),
				offset = up(0, 0.82, 0),
				color = rgb(70, 170, 230),
				shape = CYL,
				material = Enum.Material.Glass,
				collide = false,
			},
			{
				size = Vector3.new(0.9, 0.3, 0.4),
				offset = CFrame.new(0.8, 0.95, 0.5),
				color = rgb(255, 140, 40),
				collide = false,
			},
			{
				size = Vector3.new(0.9, 0.3, 0.4),
				offset = CFrame.new(-0.9, 0.95, -0.6) * CFrame.Angles(0, 1, 0),
				color = rgb(250, 250, 250),
				collide = false,
			},
			{
				size = Vector3.new(1.2, 0.1, 1.2),
				offset = CFrame.new(-0.6, 0.95, 1.2),
				color = rgb(60, 150, 70),
				shape = CYL,
				collide = false,
			},
		},
	},
	{
		id = "trampolin",
		name = "Trampolin",
		icon = "🤸",
		price = 350,
		parts = {
			{
				size = Vector3.new(0.4, 7, 7),
				offset = up(0, 1.8, 0),
				color = rgb(40, 44, 54),
				shape = CYL,
				bounce = 75,
			},
			{
				size = Vector3.new(0.5, 7.8, 7.8),
				offset = up(0, 1.7, 0),
				color = rgb(60, 140, 235),
				shape = CYL,
			},
			{
				size = Vector3.new(1.6, 0.4, 0.4),
				offset = up(2.6, 0.8, 2.6),
				color = METAL,
				shape = CYL,
			},
			{
				size = Vector3.new(1.6, 0.4, 0.4),
				offset = up(-2.6, 0.8, 2.6),
				color = METAL,
				shape = CYL,
			},
			{
				size = Vector3.new(1.6, 0.4, 0.4),
				offset = up(2.6, 0.8, -2.6),
				color = METAL,
				shape = CYL,
			},
			{
				size = Vector3.new(1.6, 0.4, 0.4),
				offset = up(-2.6, 0.8, -2.6),
				color = METAL,
				shape = CYL,
			},
		},
	},
} :: { ItemDef }

-- ---------------------------------------------------------------- upgrade rumah

-- Upgrade bertahap halaman belakang: tiap tingkat menambah bagian baru di atas tingkat sebelumnya.
-- Semuanya dari Part (bukan mesh) supaya tidak pernah tembus pandang dari sudut mana pun.
-- Koordinat relatif pusat rumah di tanah; belakang rumah = +Z (dinding belakang di z = 7.5,
-- hiasan slot "Belakang" sampai z = 16). Pohon, bangku, dan semak peta di dalam ZONA
-- disimpan sementara selama halaman belakang terpasang (lihat HouseService).
export type Upgrade = {
	level: number,
	id: string,
	name: string,
	icon: string,
	price: number,
	description: string,
	parts: { PartSpec },
	-- Air sungguhan (Terrain Water, bisa berenang): kotak relatif ke rumah. Tanah di bawahnya disimpan
	-- dulu lalu dikembalikan saat upgrade dilepas (HouseService).
	water: { offset: CFrame, size: Vector3, clear: { offset: CFrame, size: Vector3 } }?,
	-- true = rumah jadi dua lantai (HouseConfig.STORY_VARIANT) + kamar atas lewat pintu tangga di dalam rumah
	story: boolean?,
	done: string?, -- pesan setelah dibeli (bawaan: "<nama> sudah jadi! Lihat di belakang rumahmu.")
}

HouseConfig.UPGRADE_ZONE = { minX = -13.5, maxX = 13.5, minZ = 8, maxZ = 38.5 }

local HEDGE = rgb(72, 140, 70)
local SOIL = rgb(110, 76, 52)
local STONE = rgb(238, 236, 230)
local DARK = rgb(52, 54, 60)
local WARM = rgb(255, 222, 160)
local POOL_TILE = rgb(176, 222, 236)
local PAVING = rgb(214, 200, 176)
local DECK = Enum.Material.WoodPlanks

local function flowers(): { PartSpec }
	local colors = { rgb(245, 120, 170), rgb(255, 210, 70), rgb(250, 250, 250), rgb(170, 120, 230) }
	local list: { PartSpec } = {}
	for side = -1, 1, 2 do
		for k = 0, 9 do
			table.insert(list, {
				size = Vector3.new(0.9, 0.9, 0.9),
				offset = CFrame.new(side * 10.8, 0.95, 10.8 + k * 2.6),
				color = colors[(k + (if side > 0 then 2 else 0)) % #colors + 1],
				shape = BALL,
				collide = false,
			})
		end
	end
	return list
end

local function join(...: { PartSpec }): { PartSpec }
	local all: { PartSpec } = {}
	for _, list in { ... } do
		table.move(list, 1, #list, #all + 1, all)
	end
	return all
end

local function lounger(x: number): { PartSpec }
	return {
		{ size = Vector3.new(1.8, 0.7, 3.4), offset = CFrame.new(x, 0.35, 30), color = DARK },
		{
			size = Vector3.new(2.2, 0.35, 4.2),
			offset = CFrame.new(x, 0.88, 30),
			color = rgb(240, 130, 80),
		},
		{
			size = Vector3.new(2.2, 0.3, 2.2),
			offset = CFrame.new(x, 1.75, 32.7) * CFrame.Angles(-math.rad(40), 0, 0),
			color = rgb(240, 130, 80),
		},
	}
end

local function gazeboRoof(): { PartSpec }
	local list: { PartSpec } = {}
	local steps = { { 7.4, 7 }, { 5.6, 5.2 }, { 3.6, 3.2 }, { 1.6, 1.2 } }
	for index, s in steps do
		table.insert(list, {
			size = Vector3.new(s[1], 0.45, s[2]),
			offset = CFrame.new(6.6, 5.6 + (index - 1) * 0.45, 32.2),
			color = rgb(160, 72, 52),
		})
	end
	-- lampu untai di tepi atap
	for index, p in
		{ { -3.5, -3.3 }, { 0, -3.3 }, { 3.5, -3.3 }, { -3.5, 3.3 }, { 0, 3.3 }, { 3.5, 3.3 } }
	do
		table.insert(list, {
			size = Vector3.new(0.4, 0.4, 0.4),
			offset = CFrame.new(6.6 + p[1], 5.2, 32.2 + p[2]),
			color = WARM,
			material = Enum.Material.Neon,
			shape = BALL,
			collide = false,
			light = index == 2 or index == 5,
		})
	end
	return list
end

HouseConfig.UPGRADES = {
	{
		level = 1,
		id = "taman",
		name = "Taman Belakang",
		icon = "🌷",
		price = 1500,
		description = "Pagar tanaman, bunga, lampu taman, pohon, dan bangku.",
		parts = join({
			-- pagar tanaman menyambung ke sudut belakang rumah (dinding belakang di z = 7.5)
			{
				size = Vector3.new(1.2, 2.4, 29.2),
				offset = CFrame.new(-12.4, 1.2, 23.4),
				color = HEDGE,
				material = Enum.Material.Grass,
			},
			{
				size = Vector3.new(1.2, 2.4, 29.2),
				offset = CFrame.new(12.4, 1.2, 23.4),
				color = HEDGE,
				material = Enum.Material.Grass,
			},
			{
				size = Vector3.new(26, 2.4, 1.2),
				offset = CFrame.new(0, 1.2, 37.4),
				color = HEDGE,
				material = Enum.Material.Grass,
			},
			{
				size = Vector3.new(1.8, 0.5, 27),
				offset = CFrame.new(-10.8, 0.25, 23),
				color = SOIL,
				material = Enum.Material.Ground,
			},
			{
				size = Vector3.new(1.8, 0.5, 27),
				offset = CFrame.new(10.8, 0.25, 23),
				color = SOIL,
				material = Enum.Material.Ground,
			},
			{
				size = Vector3.new(0.35, 3.2, 0.35),
				offset = CFrame.new(-9.2, 1.6, 15),
				color = DARK,
			},
			{
				size = Vector3.new(0.35, 3.2, 0.35),
				offset = CFrame.new(9.2, 1.6, 15),
				color = DARK,
			},
			{
				size = Vector3.new(0.9, 0.9, 0.9),
				offset = CFrame.new(-9.2, 3.5, 15),
				color = WARM,
				material = Enum.Material.Neon,
				shape = BALL,
				collide = false,
				light = true,
			},
			{
				size = Vector3.new(0.9, 0.9, 0.9),
				offset = CFrame.new(9.2, 3.5, 15),
				color = WARM,
				material = Enum.Material.Neon,
				shape = BALL,
				collide = false,
				light = true,
			},
			{
				size = Vector3.new(4, 0.9, 0.9),
				offset = up(-9.3, 2, 34.6),
				color = rgb(110, 76, 50),
				shape = CYL,
			},
			{
				size = Vector3.new(3.2, 3.2, 3.2),
				offset = CFrame.new(-9.3, 4.9, 34.6),
				color = rgb(80, 160, 80),
				shape = BALL,
				collide = false,
			},
			{
				size = Vector3.new(2.4, 2.4, 2.4),
				offset = CFrame.new(-8.2, 4.3, 33.8),
				color = rgb(96, 172, 84),
				shape = BALL,
				collide = false,
			},
			{
				size = Vector3.new(2.2, 2.2, 2.2),
				offset = CFrame.new(-10.2, 5.7, 35.2),
				color = rgb(70, 150, 76),
				shape = BALL,
				collide = false,
			},
			{
				size = Vector3.new(4.6, 0.3, 1.4),
				offset = CFrame.new(0, 1.2, 35.4),
				color = WOOD,
				material = DECK,
			},
			{
				size = Vector3.new(4.6, 1.2, 0.25),
				offset = CFrame.new(0, 2, 36.05),
				color = WOOD,
				material = DECK,
			},
			{
				size = Vector3.new(0.3, 1.05, 1.2),
				offset = CFrame.new(-2, 0.53, 35.4),
				color = DARK,
			},
			{
				size = Vector3.new(0.3, 1.05, 1.2),
				offset = CFrame.new(2, 0.53, 35.4),
				color = DARK,
			},
		}, flowers()),
	},
	{
		level = 2,
		id = "kolam_renang",
		name = "Kolam Renang",
		icon = "🏊",
		price = 4000,
		description = "Kolam renang berair sungguhan (bisa berenang), dua kursi santai, dan payung.",
		-- lubang kolam 14 x 7, dalam 4 stud; dinding dan dasar keramik menutupi tanah di sekitarnya
		-- clear: tanah (dan rumput part halaman) yang dikosongkan supaya permukaan air terlihat; lantai
		-- teras batu di sekeliling kolam menutup tepi lubangnya.
		water = {
			offset = CFrame.new(0, -2.1, 22.5),
			size = Vector3.new(14, 4.2, 7),
			-- digali sampai -8,4: voxel tanah (4 stud) di bawah lubang menggembung ke atas, jadi harus jauh
			-- di bawah dasar keramik (-4) supaya kolam tetap dalam dan pemain berenang, bukan berjalan.
			clear = { offset = CFrame.new(0, -4.05, 22.75), size = Vector3.new(19, 8.7, 12.5) },
		},
		parts = join({
			{
				size = Vector3.new(20, 0.3, 2.5),
				offset = CFrame.new(0, 0.15, 16.75),
				color = PAVING,
				material = Enum.Material.Slate,
			},
			{
				size = Vector3.new(20, 0.3, 3),
				offset = CFrame.new(0, 0.15, 28.5),
				color = PAVING,
				material = Enum.Material.Slate,
			},
			{
				size = Vector3.new(2.5, 0.3, 9),
				offset = CFrame.new(-8.75, 0.15, 22.5),
				color = PAVING,
				material = Enum.Material.Slate,
			},
			{
				size = Vector3.new(2.5, 0.3, 9),
				offset = CFrame.new(8.75, 0.15, 22.5),
				color = PAVING,
				material = Enum.Material.Slate,
			},
			{
				size = Vector3.new(15, 0.4, 8),
				offset = CFrame.new(0, -4.2, 22.5),
				color = POOL_TILE,
				material = Enum.Material.Marble,
			},
			{
				size = Vector3.new(15, 4.4, 0.5),
				offset = CFrame.new(0, -2.2, 18.75),
				color = POOL_TILE,
				material = Enum.Material.Marble,
			},
			{
				size = Vector3.new(15, 4.4, 0.5),
				offset = CFrame.new(0, -2.2, 26.25),
				color = POOL_TILE,
				material = Enum.Material.Marble,
			},
			{
				size = Vector3.new(0.5, 4.4, 7),
				offset = CFrame.new(-7.25, -2.2, 22.5),
				color = POOL_TILE,
				material = Enum.Material.Marble,
			},
			{
				size = Vector3.new(0.5, 4.4, 7),
				offset = CFrame.new(7.25, -2.2, 22.5),
				color = POOL_TILE,
				material = Enum.Material.Marble,
			},
			-- anak tangga di ujung timur supaya mudah naik keluar kolam
			{
				size = Vector3.new(1.2, 3.5, 2.4),
				offset = CFrame.new(6.4, -2.25, 22.5),
				color = POOL_TILE,
				material = Enum.Material.Marble,
			},
			{
				size = Vector3.new(1.2, 2.0, 2.4),
				offset = CFrame.new(5.2, -3.0, 22.5),
				color = POOL_TILE,
				material = Enum.Material.Marble,
			},
			{
				size = Vector3.new(16, 0.8, 1),
				offset = CFrame.new(0, 0.4, 18.5),
				color = STONE,
				material = Enum.Material.Concrete,
			},
			{
				size = Vector3.new(16, 0.8, 1),
				offset = CFrame.new(0, 0.4, 26.5),
				color = STONE,
				material = Enum.Material.Concrete,
			},
			{
				size = Vector3.new(1, 0.8, 7),
				offset = CFrame.new(-7.5, 0.4, 22.5),
				color = STONE,
				material = Enum.Material.Concrete,
			},
			{
				size = Vector3.new(1, 0.8, 7),
				offset = CFrame.new(7.5, 0.4, 22.5),
				color = STONE,
				material = Enum.Material.Concrete,
			},
			{
				size = Vector3.new(5.8, 0.25, 0.25),
				offset = up(-9, 2.9, 30.3),
				color = rgb(240, 240, 240),
				shape = CYL,
			},
			{
				size = Vector3.new(0.3, 5, 5),
				offset = up(-9, 5.8, 30.3),
				color = rgb(235, 80, 80),
				shape = CYL,
				collide = false,
			},
			{
				size = Vector3.new(0.5, 0.5, 0.5),
				offset = CFrame.new(-9, 6.05, 30.3),
				color = rgb(250, 250, 250),
				shape = BALL,
				collide = false,
			},
		}, lounger(-5.5), lounger(-2.6)),
	},
	{
		level = 3,
		id = "gazebo",
		name = "Gazebo & BBQ",
		icon = "🍖",
		price = 7500,
		description = "Gazebo kayu berlampu untai, meja bundar, dan panggangan BBQ.",
		parts = join({
			{
				size = Vector3.new(6.4, 0.4, 6),
				offset = CFrame.new(6.6, 0.2, 32.2),
				color = WOOD,
				material = DECK,
			},
			{
				size = Vector3.new(0.45, 5.2, 0.45),
				offset = CFrame.new(3.7, 3, 29.5),
				color = WOOD,
			},
			{
				size = Vector3.new(0.45, 5.2, 0.45),
				offset = CFrame.new(9.5, 3, 29.5),
				color = WOOD,
			},
			{
				size = Vector3.new(0.45, 5.2, 0.45),
				offset = CFrame.new(3.7, 3, 34.9),
				color = WOOD,
			},
			{
				size = Vector3.new(0.45, 5.2, 0.45),
				offset = CFrame.new(9.5, 3, 34.9),
				color = WOOD,
			},
			{
				size = Vector3.new(0.25, 2.6, 2.6),
				offset = up(6.6, 1.9, 32.2),
				color = WOOD,
				material = DECK,
				shape = CYL,
			},
			{
				size = Vector3.new(1.4, 0.35, 0.35),
				offset = up(6.6, 1.1, 32.2),
				color = DARK,
				shape = CYL,
			},
			{
				size = Vector3.new(1, 1, 1),
				offset = up(4.8, 0.9, 32.2),
				color = rgb(200, 150, 100),
				shape = CYL,
			},
			{
				size = Vector3.new(1, 1, 1),
				offset = up(8.4, 0.9, 32.2),
				color = rgb(200, 150, 100),
				shape = CYL,
			},
			{
				size = Vector3.new(0.4, 1.1, 0.4),
				offset = CFrame.new(1.3, 0.55, 30.4),
				color = DARK,
			},
			{
				size = Vector3.new(1.6, 0.9, 1),
				offset = CFrame.new(1.3, 1.55, 30.4),
				color = rgb(40, 40, 46),
			},
			{
				size = Vector3.new(1.4, 0.1, 0.8),
				offset = CFrame.new(1.3, 2.05, 30.4),
				color = rgb(255, 120, 40),
				material = Enum.Material.Neon,
				collide = false,
				light = true,
			},
		}, gazeboRoof()),
	},
	{
		level = 4,
		id = "lantai_dua",
		name = "Lantai Dua",
		icon = "🏠",
		price = 12000,
		description = "Rumah satu lantai jadi dua lantai, plus kamar santai di atas lewat pintu tangga di dalam rumah.",
		parts = {},
		story = true,
		done = "Lantai Dua sudah jadi! Naik lewat pintu tangga di dalam rumahmu.",
	},
} :: { Upgrade }

-- ---------------------------------------------------------------- isi rumah

-- Ruang dalam dibangun setinggi ini (stud) tepat di atas rumah; pemain masuk lewat pintu.
-- Jauh di atas supaya tidak terlihat dari tanah. (Di bawah tanah tidak bisa: kabut
-- Atmosphere menebal di ketinggian rendah dan ruangan jadi putih semua.)
HouseConfig.INTERIOR_HEIGHT = 2000
-- Pintu keluar di dalam ruang (relatif ke tengah lantai), menghadap ke dalam.
HouseConfig.INTERIOR_DOOR = CFrame.new(0, 3.7, 10.8)
-- Entri 1..INTERIOR_SHELL_COUNT di INTERIOR adalah kulit ruangan (lantai, plafon, dinding, lampu,
-- jendela); sisanya perabot. Kalau templat perabot mesh ada (ServerStorage.AsetRumah.perabot,
-- dibuat di Blender dengan tata letak yang sama), perabot part disembunyikan dan hanya jadi tabrakan.
HouseConfig.INTERIOR_SHELL_COUNT = 11

local WALL = rgb(250, 240, 222)
local SOFA = rgb(86, 136, 200)
local WHITE = rgb(248, 248, 246)
local PLASTER = Enum.Material.Plaster
local PLANKS = Enum.Material.WoodPlanks

-- Ruang 26 x 22 stud, tinggi 11. offset relatif ke tengah lantai (y = 0 di permukaan lantai).
-- Mengubah/menambah perabot = mengubah daftar ini; semua rumah mengikuti.
HouseConfig.INTERIOR = {
	-- lantai, plafon, dinding
	-- (kulit ruangan sengaja tebal 6 stud: dinding tipis ditembus sinar matahari)
	{
		size = Vector3.new(38, 6, 34),
		offset = CFrame.new(0, -3, 0),
		color = rgb(196, 154, 108),
		material = PLANKS,
	},
	{ size = Vector3.new(38, 6, 34), offset = CFrame.new(0, 14, 0), color = WHITE },
	{
		size = Vector3.new(38, 18, 6),
		offset = CFrame.new(0, 5.5, -14),
		color = WALL,
		material = PLASTER,
	},
	{
		size = Vector3.new(38, 18, 6),
		offset = CFrame.new(0, 5.5, 14),
		color = WALL,
		material = PLASTER,
	},
	{
		size = Vector3.new(6, 18, 22),
		offset = CFrame.new(-16, 5.5, 0),
		color = WALL,
		material = PLASTER,
	},
	{
		size = Vector3.new(6, 18, 22),
		offset = CFrame.new(16, 5.5, 0),
		color = WALL,
		material = PLASTER,
	},
	-- lampu plafon dan jendela terang
	{
		size = Vector3.new(3, 0.4, 3),
		offset = CFrame.new(-7, 10.8, -3),
		color = rgb(255, 240, 205),
		material = Enum.Material.Neon,
		collide = false,
		light = true,
	},
	{
		size = Vector3.new(3, 0.4, 3),
		offset = CFrame.new(7, 10.8, -3),
		color = rgb(255, 240, 205),
		material = Enum.Material.Neon,
		collide = false,
		light = true,
	},
	{
		size = Vector3.new(3, 0.4, 3),
		offset = CFrame.new(0, 10.8, 6),
		color = rgb(255, 240, 205),
		material = Enum.Material.Neon,
		collide = false,
		light = true,
	},
	{
		size = Vector3.new(8, 4.5, 0.2),
		offset = CFrame.new(0, 6, -10.9),
		color = rgb(176, 220, 255),
		material = Enum.Material.Neon,
		collide = false,
	},
	{
		size = Vector3.new(8.6, 0.4, 0.5),
		offset = CFrame.new(0, 3.6, -10.8),
		color = WHITE,
		collide = false,
	},
	-- ruang tamu: karpet, sofa, meja, TV
	{
		size = Vector3.new(7, 0.12, 10),
		offset = CFrame.new(-8, 0.06, -4),
		color = rgb(236, 186, 120),
		collide = false,
	},
	{ size = Vector3.new(3, 1.4, 8), offset = CFrame.new(-4, 0.7, -4), color = SOFA },
	{ size = Vector3.new(0.9, 2.4, 8), offset = CFrame.new(-2.9, 2, -4), color = SOFA },
	{ size = Vector3.new(3, 2.2, 0.9), offset = CFrame.new(-4, 1.1, -8.4), color = SOFA },
	{ size = Vector3.new(3, 2.2, 0.9), offset = CFrame.new(-4, 1.1, 0.4), color = SOFA },
	{
		size = Vector3.new(2.4, 0.3, 4),
		offset = CFrame.new(-8, 1.4, -4),
		color = WOOD,
		material = PLANKS,
	},
	{ size = Vector3.new(1.6, 1.2, 3), offset = CFrame.new(-8, 0.6, -4), color = rgb(90, 64, 44) },
	{
		size = Vector3.new(1.6, 1.6, 6),
		offset = CFrame.new(-12.2, 0.8, -4),
		color = WOOD,
		material = PLANKS,
	},
	{
		size = Vector3.new(0.3, 3.2, 5.4),
		offset = CFrame.new(-12.4, 3.4, -4),
		color = rgb(24, 26, 34),
		material = Enum.Material.Glass,
	},
	-- kamar: tempat tidur, meja kecil + lampu, lemari
	{
		size = Vector3.new(6, 1.2, 9),
		offset = CFrame.new(9.5, 0.6, -6),
		color = WOOD,
		material = PLANKS,
	},
	{ size = Vector3.new(5.6, 0.8, 8.6), offset = CFrame.new(9.5, 1.6, -6), color = WHITE },
	{
		size = Vector3.new(5.7, 0.3, 5.5),
		offset = CFrame.new(9.5, 2.1, -4.5),
		color = rgb(240, 150, 170),
	},
	{ size = Vector3.new(4, 0.6, 1.8), offset = CFrame.new(9.5, 2.3, -9.3), color = WHITE },
	{
		size = Vector3.new(2, 1.8, 2),
		offset = CFrame.new(5.2, 0.9, -9.6),
		color = WOOD,
		material = PLANKS,
	},
	{
		size = Vector3.new(1, 1, 1),
		offset = CFrame.new(5.2, 2.4, -9.6),
		color = rgb(255, 226, 170),
		material = Enum.Material.Neon,
		shape = BALL,
		collide = false,
	},
	{
		size = Vector3.new(2, 8, 5),
		offset = CFrame.new(12.4, 4, 2.6),
		color = WOOD,
		material = PLANKS,
	},
	-- dapur dan meja makan
	{ size = Vector3.new(8, 3, 2.2), offset = CFrame.new(8, 1.5, 10.2), color = WHITE },
	{
		size = Vector3.new(8.2, 0.3, 2.4),
		offset = CFrame.new(8, 3.15, 10.2),
		color = rgb(70, 76, 88),
	},
	{
		size = Vector3.new(2.4, 6.5, 2.6),
		offset = CFrame.new(12.1, 3.25, 7.6),
		color = rgb(206, 212, 220),
		material = Enum.Material.Metal,
	},
	{
		size = Vector3.new(5, 0.3, 3.4),
		offset = CFrame.new(6.5, 2.6, 3),
		color = WOOD,
		material = PLANKS,
	},
	{ size = Vector3.new(1, 2.5, 1), offset = CFrame.new(6.5, 1.25, 3), color = rgb(90, 64, 44) },
	{
		size = Vector3.new(1.8, 1.6, 1.8),
		offset = CFrame.new(6.5, 0.8, 0.2),
		color = rgb(240, 150, 90),
	},
	{
		size = Vector3.new(1.8, 1.6, 1.8),
		offset = CFrame.new(6.5, 0.8, 5.8),
		color = rgb(240, 150, 90),
	},
	-- rak buku dan tanaman
	{
		size = Vector3.new(5, 7, 1.4),
		offset = CFrame.new(-8, 3.5, 10.6),
		color = WOOD,
		material = PLANKS,
	},
	{
		size = Vector3.new(4.4, 1, 1),
		offset = CFrame.new(-8, 4.6, 10.2),
		color = rgb(210, 70, 70),
		collide = false,
	},
	{
		size = Vector3.new(4.4, 1, 1),
		offset = CFrame.new(-8, 2.6, 10.2),
		color = rgb(70, 120, 200),
		collide = false,
	},
	{
		size = Vector3.new(1.6, 1.8, 1.8),
		offset = up(-11.6, 0.8, 7.6),
		color = rgb(190, 110, 70),
		shape = CYL,
	},
	{
		size = Vector3.new(2.6, 2.6, 2.6),
		offset = CFrame.new(-11.6, 2.8, 7.6),
		color = rgb(70, 160, 80),
		shape = BALL,
		collide = false,
	},
} :: { PartSpec }

-- ---------------------------------------------------------------- util

local tierById: { [string]: Tier } = {}
for _, tier in HouseConfig.TIERS do
	tierById[tier.id] = tier
end
local itemById: { [string]: ItemDef } = {}
for _, item in HouseConfig.ITEMS do
	itemById[item.id] = item
end

function HouseConfig.tier(id: string): Tier?
	return tierById[id]
end

function HouseConfig.upgrade(level: number): Upgrade?
	return HouseConfig.UPGRADES[level]
end

-- Uang yang kembali dari upgrade saat rumah dijual (bagian SELL_REFUND dari semua tingkat yang dibeli).
function HouseConfig.upgradeRefund(level: number): number
	local total = 0
	for _, upgrade in HouseConfig.UPGRADES do
		if upgrade.level <= level then
			total += upgrade.price
		end
	end
	return math.floor(total * HouseConfig.SELL_REFUND)
end

function HouseConfig.item(id: string): ItemDef?
	return itemById[id]
end

-- Tipe rumah ditentukan dari bentuk bangunannya di peta.
function HouseConfig.tierFor(stories: number, hasGarage: boolean): string
	if stories >= 2 and hasGarage then
		return "besar"
	elseif stories >= 2 or hasGarage then
		return "keluarga"
	end
	return "kecil"
end

function HouseConfig.address(id: number): string
	return "Rumah No. " .. tostring(id)
end

function HouseConfig.sellPrice(tierId: string): number
	local tier = tierById[tierId]
	return if tier then math.floor(tier.price * HouseConfig.SELL_REFUND) else 0
end

-- ---------------------------------------------------------------- lantai dua (upgrade tingkat 4)

-- Templat rumah satu lantai -> versi dua lantainya (ServerStorage.AsetRumah, dari tools/blender/rumah_kit.py
-- bangun("i2") dst). Tipe yang sudah dua lantai tidak perlu varian; tipe tanpa varian hanya dapat kamar atas.
HouseConfig.STORY_VARIANT = {
	rumah_c = "rumah_c2",
	rumah_d = "rumah_d2",
	rumah_e = "rumah_e2",
	rumah_i = "rumah_i2",
	rumah_j = "rumah_j2",
	rumah_k = "rumah_k2",
	rumah_l = "rumah_l2",
} :: { [string]: string }

-- Saat upgrade, kulit lama dan baru berdiri bersama selama STORY_HOLD detik; tiap client menukarnya begitu mesh
-- kulit baru selesai dimuat (HouseSwapController), jadi rumah tidak pernah terlihat kosong.
HouseConfig.STORY_HOLD = 30
HouseConfig.STORY_OLD_TAG = "KulitLama"
HouseConfig.STORY_NEW_TAG = "KulitBaru"

-- Kamar atas dibangun setinggi ini di atas ruang dalam (kulit ruangannya sama dengan INTERIOR 1..SHELL_COUNT).
HouseConfig.UPPER_LIFT = 40
-- Pintu tangga di dinding selatan, di ruang bawah dan kamar atas (relatif ke tengah lantai, menghadap ke dalam).
HouseConfig.STAIR_DOOR = CFrame.new(-10, 3.7, 10.8)

local SOFA2 = rgb(96, 120, 170)
local SHELF = rgb(130, 90, 58)

-- Perabot kamar santai di lantai atas (koordinat seperti INTERIOR: ruang x -13..13, z -11..11).
HouseConfig.UPPER_ROOM = {
	{
		size = Vector3.new(12, 0.12, 9),
		offset = CFrame.new(1, 0.06, 0),
		color = rgb(120, 160, 200),
		collide = false,
	},
	-- TV di dinding timur + meja TV
	{
		size = Vector3.new(0.3, 4.2, 7),
		offset = CFrame.new(12.75, 4.6, 0),
		color = rgb(20, 20, 24),
	},
	{
		size = Vector3.new(0.12, 3.6, 6.4),
		offset = CFrame.new(12.55, 4.6, 0),
		color = rgb(40, 70, 120),
		material = Enum.Material.Glass,
		collide = false,
	},
	{
		size = Vector3.new(1.8, 2, 7),
		offset = CFrame.new(12, 1, 0),
		color = SHELF,
		material = Enum.Material.Wood,
	},
	-- sofa menghadap TV
	{
		size = Vector3.new(3, 1.8, 8),
		offset = CFrame.new(2.5, 0.9, 0),
		color = SOFA2,
		material = Enum.Material.Fabric,
	},
	{
		size = Vector3.new(0.9, 3.2, 8),
		offset = CFrame.new(1.05, 1.6, 0),
		color = SOFA2,
		material = Enum.Material.Fabric,
	},
	{
		size = Vector3.new(3, 2.4, 0.8),
		offset = CFrame.new(2.5, 1.2, -4.4),
		color = SOFA2,
		material = Enum.Material.Fabric,
	},
	{
		size = Vector3.new(3, 2.4, 0.8),
		offset = CFrame.new(2.5, 1.2, 4.4),
		color = SOFA2,
		material = Enum.Material.Fabric,
	},
	{
		size = Vector3.new(1.6, 1.2, 1.6),
		offset = CFrame.new(2.4, 2.4, -2),
		color = rgb(240, 200, 90),
		material = Enum.Material.Fabric,
	},
	{
		size = Vector3.new(1.6, 1.2, 1.6),
		offset = CFrame.new(2.4, 2.4, 2),
		color = rgb(240, 130, 110),
		material = Enum.Material.Fabric,
	},
	-- meja kopi
	{
		size = Vector3.new(2.6, 0.3, 4),
		offset = CFrame.new(7, 1.45, 0),
		color = SHELF,
		material = Enum.Material.Wood,
	},
	{ size = Vector3.new(1.8, 1.3, 3), offset = CFrame.new(7, 0.65, 0), color = rgb(70, 52, 42) },
	-- bean bag di depan jendela utara
	{
		size = Vector3.new(2.8, 2.8, 2.8),
		offset = CFrame.new(-4, 1.1, -7),
		color = rgb(240, 150, 60),
		shape = BALL,
		material = Enum.Material.Fabric,
	},
	{
		size = Vector3.new(2.8, 2.8, 2.8),
		offset = CFrame.new(-0.6, 1.1, -7.6),
		color = rgb(110, 190, 120),
		shape = BALL,
		material = Enum.Material.Fabric,
	},
	-- rak buku di dinding barat
	{
		size = Vector3.new(1.4, 8, 6),
		offset = CFrame.new(-12.3, 4, -5),
		color = SHELF,
		material = Enum.Material.Wood,
	},
	{
		size = Vector3.new(0.7, 1.3, 5.4),
		offset = CFrame.new(-11.75, 1.6, -5),
		color = rgb(190, 70, 60),
		collide = false,
	},
	{
		size = Vector3.new(0.7, 1.4, 5.2),
		offset = CFrame.new(-11.75, 3.7, -5),
		color = rgb(70, 120, 180),
		collide = false,
	},
	{
		size = Vector3.new(0.7, 1.2, 5.4),
		offset = CFrame.new(-11.75, 5.8, -5),
		color = rgb(230, 190, 80),
		collide = false,
	},
	-- lukisan di dinding barat
	{
		size = Vector3.new(0.2, 3, 4.4),
		offset = CFrame.new(-12.9, 6, 4),
		color = rgb(250, 246, 236),
		collide = false,
	},
	{
		size = Vector3.new(0.12, 2.4, 3.8),
		offset = CFrame.new(-12.8, 6, 4),
		color = rgb(80, 150, 170),
		collide = false,
	},
	-- meja belajar + kursi + lampu meja di pojok tenggara
	{
		size = Vector3.new(5, 0.3, 2.2),
		offset = CFrame.new(9.5, 2.6, 9.6),
		color = SHELF,
		material = Enum.Material.Wood,
	},
	{
		size = Vector3.new(0.4, 2.45, 2),
		offset = CFrame.new(7.3, 1.22, 9.6),
		color = rgb(70, 52, 42),
	},
	{
		size = Vector3.new(0.4, 2.45, 2),
		offset = CFrame.new(11.7, 1.22, 9.6),
		color = rgb(70, 52, 42),
	},
	{
		size = Vector3.new(1.6, 1.6, 1.6),
		offset = CFrame.new(9.5, 0.8, 7.6),
		color = rgb(60, 60, 66),
	},
	{
		size = Vector3.new(0.7, 0.7, 0.7),
		offset = CFrame.new(11, 3.3, 10),
		color = rgb(255, 226, 176),
		material = Enum.Material.Neon,
		shape = BALL,
		collide = false,
		light = true,
	},
	-- tanaman pot
	{
		size = Vector3.new(1.4, 1.4, 1.4),
		offset = CFrame.new(-5.5, 0.7, 9.6),
		color = rgb(180, 110, 80),
	},
	{
		size = Vector3.new(2.4, 2.4, 2.4),
		offset = CFrame.new(-5.5, 2.4, 9.6),
		color = rgb(80, 150, 80),
		shape = BALL,
		collide = false,
	},
	{
		size = Vector3.new(1.4, 1.4, 1.4),
		offset = CFrame.new(11.6, 0.7, -9.4),
		color = rgb(180, 110, 80),
	},
	{
		size = Vector3.new(2.4, 2.4, 2.4),
		offset = CFrame.new(11.6, 2.4, -9.4),
		color = rgb(80, 150, 80),
		shape = BALL,
		collide = false,
	},
} :: { PartSpec }

return table.freeze(HouseConfig)
