--!strict
-- HouseFurnish: perabot BAWAAN tiap rumah (kamar tidur, ruang tamu, dapur dan makan, kamar mandi) + sekat kamar mandi.
-- Model meshnya dari Blender (tools/blender/rumah_isi.py, templat ServerStorage.AsetRumah.isi_i..o); angka tata letak
-- di sini HARUS sama dengan rumah_isi.py. Dipakai server (membangun, tabrakan) dan server+client (HouseDecor.fits
-- supaya Tata Rumah tidak menaruh perabot di atas perabot bawaan).
-- Koordinat: pusat lantai ruang (x -13..13, z -11..11; pintu keluar di dinding selatan z=+11).

local HouseFurnish = {}

local rgb = Color3.fromRGB

export type Block = {
	id: string,
	x: number,
	z: number,
	hx: number, -- setengah lebar sumbu x
	hz: number,
	h: number, -- tinggi atas dari lantai
	low: number?, -- tepi bawah untuk benda tempel di dinding (kabinet gantung, cermin); nil = berdiri di lantai
}

export type Partition = {
	name: string,
	x: number,
	z: number,
	sx: number,
	sz: number,
	y0: number,
	h: number,
}

export type Colors = {
	wood: Color3,
	dark: Color3,
	fabric: Color3,
	accent: Color3,
	white: Color3,
	metal: Color3,
	warm: Color3,
	leaf: Color3,
}

-- Nama templat rumah luar (atribut Templat) -> nama templat perabot di ServerStorage.AsetRumah.
function HouseFurnish.modelName(template: string): string
	return "isi_" .. string.sub(template, -1)
end

-- Tinggi perabot khas tipe di tengah dinding utara.
local EXTRA_HEIGHT: { [string]: number } = {
	rumah_i = 3.7,
	rumah_j = 4.4,
	rumah_k = 5.0,
	rumah_l = 2.9,
	rumah_m = 4.7,
	rumah_n = 3.7,
	rumah_o = 4.3,
}

local function floorBlock(
	id: string,
	x: number,
	z: number,
	hx: number,
	hz: number,
	h: number
): Block
	return { id = id, x = x, z = z, hx = hx, hz = hz, h = h }
end

local function wallBlock(
	id: string,
	x: number,
	z: number,
	hx: number,
	hz: number,
	low: number,
	h: number
): Block
	return { id = id, x = x, z = z, hx = hx, hz = hz, h = h, low = low }
end

local COMMON: { Block } = {
	floorBlock("nakasBarat", -12.0, -8.7, 0.8, 0.8, 1.9),
	floorBlock("nakasTimur", -12.0, -1.3, 0.8, 0.8, 1.9),
	floorBlock("lemari", -8.0, -9.9, 2.8, 1.1, 6.8),
	floorBlock("tv", -12.1, 4.5, 0.9, 3.0, 4.8),
	floorBlock("sofa", -5.2, 4.6, 1.45, 3.2, 3.6),
	floorBlock("mejaKopi", -8.9, 4.6, 1.5, 2.3, 1.4),
	floorBlock("kulkas", 11.9, 1.6, 1.1, 1.2, 6.9),
	floorBlock("meja1", 12.0, 3.9, 1.0, 1.1, 3.2),
	floorBlock("kompor", 12.0, 6.1, 1.0, 1.1, 3.2),
	floorBlock("bakCuci", 12.0, 8.4, 1.0, 1.2, 3.2),
	wallBlock("kabinetGantung", 12.2, 6.2, 0.8, 3.4, 5.8, 8.4),
	floorBlock("mejaMakan", 6.0, 4.6, 2.8, 1.7, 2.5),
	floorBlock("kursi1", 4.6, 2.0, 0.75, 0.75, 3.4),
	floorBlock("kursi2", 7.4, 2.0, 0.75, 0.75, 3.4),
	floorBlock("kursi3", 4.6, 7.2, 0.75, 0.75, 3.4),
	floorBlock("kursi4", 7.4, 7.2, 0.75, 0.75, 3.4),
	floorBlock("bak", 10.6, -9.7, 2.4, 1.3, 1.9),
	floorBlock("kloset", 11.8, -6.0, 1.2, 0.75, 2.9),
	floorBlock("wastafel", 12.0, -3.9, 0.9, 1.0, 3.1),
	wallBlock("cermin", 12.85, -3.9, 0.1, 0.9, 4.5, 7.1),
	-- sekat kamar mandi (tinggi penuh)
	floorBlock("sekatBarat", 6.6, -6.6, 0.25, 4.4, 11),
	floorBlock("sekatSelatanA", 6.975, -2.2, 0.625, 0.25, 11),
	floorBlock("sekatSelatanB", 11.7, -2.2, 1.3, 0.25, 11),
}

-- Sekat kamar mandi (dibangun sebagai Part berdinding plester, ikut warna dinding pemain).
-- Pintu masuk kamar mandi: celah x 7.6..10.4 pada sekat selatan (tinggi 7, di atasnya kusen).
HouseFurnish.PARTITIONS = {
	{ name = "Sekat", x = 6.6, z = -6.6, sx = 0.5, sz = 8.8, y0 = 0, h = 10.9 },
	{ name = "Sekat", x = 6.975, z = -2.2, sx = 1.25, sz = 0.5, y0 = 0, h = 10.9 },
	{ name = "Sekat", x = 11.7, z = -2.2, sx = 2.6, sz = 0.5, y0 = 0, h = 10.9 },
	{ name = "Sekat", x = 9.0, z = -2.2, sx = 2.8, sz = 0.5, y0 = 7.0, h = 3.9 },
} :: { Partition }

-- Lantai ubin tipis: kamar mandi dan dapur.
HouseFurnish.TILES =
	{
		{
			name = "UbinKamarMandi",
			x = 9.925,
			z = -6.725,
			sx = 6.15,
			sz = 8.55,
			color = rgb(214, 220, 224),
		},
		{
			name = "UbinDapur",
			x = 11.45,
			z = 5.05,
			sx = 3.1,
			sz = 10.1,
			color = rgb(206, 208, 210),
		},
	} :: { { name: string, x: number, z: number, sx: number, sz: number, color: Color3 } }

-- Warna tiap tipe (bahan: kayu, gelap, kain, aksen, putih, logam, hangat = roti/lampu, daun).
HouseFurnish.COLORS = {
	rumah_i = {
		wood = rgb(150, 104, 62),
		dark = rgb(70, 52, 42),
		fabric = rgb(118, 138, 110),
		accent = rgb(176, 72, 60),
		white = rgb(238, 232, 216),
		metal = rgb(140, 140, 144),
		warm = rgb(222, 170, 96),
		leaf = rgb(84, 142, 72),
	},
	rumah_j = {
		wood = rgb(198, 160, 110),
		dark = rgb(60, 66, 74),
		fabric = rgb(236, 234, 226),
		accent = rgb(60, 168, 190),
		white = rgb(246, 246, 244),
		metal = rgb(186, 190, 194),
		warm = rgb(240, 200, 120),
		leaf = rgb(70, 160, 90),
	},
	rumah_k = {
		wood = rgb(176, 120, 72),
		dark = rgb(92, 62, 48),
		fabric = rgb(250, 226, 214),
		accent = rgb(232, 110, 140),
		white = rgb(252, 248, 240),
		metal = rgb(200, 200, 204),
		warm = rgb(214, 160, 90),
		leaf = rgb(84, 150, 78),
	},
	rumah_l = {
		wood = rgb(220, 176, 100),
		dark = rgb(90, 80, 110),
		fabric = rgb(90, 160, 235),
		accent = rgb(240, 100, 150),
		white = rgb(250, 250, 246),
		metal = rgb(180, 184, 192),
		warm = rgb(250, 200, 70),
		leaf = rgb(90, 190, 90),
	},
	rumah_m = {
		wood = rgb(130, 90, 62),
		dark = rgb(48, 48, 54),
		fabric = rgb(84, 92, 110),
		accent = rgb(150, 58, 50),
		white = rgb(238, 238, 236),
		metal = rgb(150, 154, 160),
		warm = rgb(214, 170, 100),
		leaf = rgb(70, 130, 80),
	},
	rumah_n = {
		wood = rgb(142, 100, 64),
		dark = rgb(78, 58, 44),
		fabric = rgb(110, 140, 96),
		accent = rgb(206, 140, 60),
		white = rgb(236, 230, 212),
		metal = rgb(130, 132, 134),
		warm = rgb(240, 190, 90),
		leaf = rgb(76, 140, 66),
	},
	rumah_o = {
		wood = rgb(120, 82, 54),
		dark = rgb(60, 48, 44),
		fabric = rgb(150, 70, 74),
		accent = rgb(60, 98, 130),
		white = rgb(242, 238, 228),
		metal = rgb(176, 160, 120),
		warm = rgb(226, 184, 100),
		leaf = rgb(70, 128, 76),
	},
} :: { [string]: Colors }

local cache: { [string]: { Block } } = {}

-- Semua blokir tipe ini (bawaan + perabot khas). Template tak dikenal -> daftar umum saja.
function HouseFurnish.blocks(template: string?): { Block }
	local key = template or ""
	local hit = cache[key]
	if hit then
		return hit
	end
	local list: { Block } = table.clone(COMMON)
	local extraHeight = if template then EXTRA_HEIGHT[template] else nil
	if extraHeight then
		table.insert(list, floorBlock("khas", 0, -9.2, 3.4, 1.6, extraHeight))
		if template == "rumah_l" then
			-- ranjang tingkat lebih tinggi dari ranjang biasa
			list[#list + 1] = floorBlock("ranjangTingkat", -9.8, -5.0, 3.2, 2.4, 5.8)
		end
	end
	if template ~= "rumah_l" then
		table.insert(list, floorBlock("ranjang", -9.8, -5.0, 3.2, 2.4, 2.5))
	end
	table.freeze(list)
	cache[key] = list
	return list
end

-- Tipe rumah (atribut Templat dari map/StyleHouses) rumah bernomor id di perumahan.
function HouseFurnish.templateOfHouse(id: number?): string?
	if id == nil then
		return nil
	end
	local map = workspace:FindFirstChild("Map")
	local zone = if map then map:FindFirstChild("Neighborhoods") else nil
	local houses = if zone then zone:FindFirstChild("Houses") else nil
	local house = if houses then houses:FindFirstChild("Rumah" .. tostring(id)) else nil
	local template = if house then house:GetAttribute("Templat") else nil
	return if type(template) == "string" then template else nil
end

return HouseFurnish
