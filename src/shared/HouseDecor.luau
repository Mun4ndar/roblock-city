--!strict
-- HouseDecor: katalog perabot isi rumah + aturan penempatan (dipakai server DAN client).
-- Server tetap yang memutuskan: client hanya memakai fungsi ini untuk bayangan (hijau/merah).
--
-- Ruang pemain (lihat HouseConfig.INTERIOR): lantai 26 x 22 stud, tinggi 11, pintu keluar di dinding
-- selatan (+Z). Posisi tengah perabot (x, z) relatif ke tengah lantai, tersimpan dalam SETENGAH stud
-- (bilangan bulat). r = 0..3: putaran 90 derajat; r = 0 muka perabot menghadap +Z (ke dalam ruang bila
-- punggungnya di dinding utara), r = 1 menghadap +X, r = 2 menghadap -Z, r = 3 menghadap -X.
-- Menambah perabot = menambah satu entri di ITEMS + model Blender (tools/blender/perabot_rumah.py)
-- bernama sama di ReplicatedStorage.Assets.Dekor.

local HouseDecor = {}

export type Kind = "floor" | "flat" | "wall"

-- Kotak tabrakan: pusat (cx, cz) di lantai, alas y0, ukuran (sx, sz, sy); sumbu lokal perabot.
export type Box = { number }

export type Def = {
	id: string,
	name: string,
	icon: string,
	cat: string,
	price: number,
	w: number, -- lebar (sumbu X lokal)
	d: number, -- kedalaman (sumbu Z lokal)
	h: number, -- tinggi
	kind: Kind, -- floor = menutup lantai, flat = karpet, wall = tergantung di dinding
	mountY: number?, -- wall: tinggi tepi bawah dari lantai
	colH: number?, -- tinggi kotak tabrakan bawaan (default h)
	boxes: { Box }?,
	seats: { { number } }?, -- { x, y, z } pusat dudukan
	starter: number?, -- jumlah gratis untuk setiap pemain
}

export type Piece = { id: string, x: number, z: number, r: number, u: number }

-- Perabot bawaan rumah yang tidak bisa dipindah (lihat HouseFurnish); low = tepi bawah benda tempel di dinding.
export type Fixed = { x: number, z: number, hx: number, hz: number, h: number, low: number? }

export type Category = { id: string, name: string, icon: string }

HouseDecor.HALF_X = 13
HouseDecor.HALF_Z = 11
HouseDecor.ROOM_HEIGHT = 11
HouseDecor.MAX_PLACED = 40
HouseDecor.MAX_OWNED_EACH = 8
HouseDecor.MAX_OWNED = 80
HouseDecor.SELL_REFUND = 0.5
HouseDecor.NEED_INSIDE = 45 -- jarak mendatar maksimum dari tengah ruang agar boleh menata
HouseDecor.TEMPLATE_FOLDER = "Dekor" -- ReplicatedStorage.Assets.Dekor
HouseDecor.ATTR_UID = "DekorU" -- atribut Model perabot terpasang: nomor unik
HouseDecor.ATTR_ID = "DekorId"

-- Area bebas di depan pintu keluar (dinding selatan) yang tidak boleh ditutup perabot lantai.
local DOOR_CLEAR = { x0 = -3, x1 = 3, z0 = 7, z1 = 11 }
-- Bagian dinding yang tidak boleh dipasangi hiasan dinding: jendela (utara) dan pintu (selatan).
local WALL_BLOCK = {
	[1] = { -4.5, 4.5 },
	[2] = { -2.8, 2.8 },
}

HouseDecor.CATEGORIES = {
	{ id = "tamu", name = "Ruang Tamu", icon = "🛋️" },
	{ id = "kamar", name = "Kamar", icon = "🛏️" },
	{ id = "dapur", name = "Dapur", icon = "🍳" },
	{ id = "hias", name = "Hiasan", icon = "🌿" },
} :: { Category }

HouseDecor.ITEMS = {
	-- ruang tamu
	{
		id = "sofa2",
		name = "Sofa Dua Dudukan",
		icon = "🛋️",
		cat = "tamu",
		price = 220,
		w = 6.2,
		d = 3,
		h = 2.9,
		kind = "floor",
		colH = 1.5,
		starter = 1,
		seats = { { -1.2, 1.9, 0.25 }, { 1.2, 1.9, 0.25 } },
	},
	{
		id = "sofa3",
		name = "Sofa Tiga Dudukan",
		icon = "🛋️",
		cat = "tamu",
		price = 380,
		w = 8.4,
		d = 3,
		h = 2.9,
		kind = "floor",
		colH = 1.5,
		seats = { { -2.3, 1.9, 0.25 }, { 0, 1.9, 0.25 }, { 2.3, 1.9, 0.25 } },
	},
	{
		id = "kursiSantai",
		name = "Kursi Santai",
		icon = "💺",
		cat = "tamu",
		price = 150,
		w = 3.2,
		d = 3,
		h = 3,
		kind = "floor",
		colH = 1.5,
		seats = { { 0, 1.9, 0.25 } },
	},
	{
		id = "mejaKopi",
		name = "Meja Kopi",
		icon = "☕",
		cat = "tamu",
		price = 90,
		w = 4.4,
		d = 2.4,
		h = 2.4,
		kind = "floor",
		colH = 1.5,
		starter = 1,
	},
	{
		id = "rakTV",
		name = "Rak TV dan Televisi",
		icon = "📺",
		cat = "tamu",
		price = 450,
		w = 6.4,
		d = 1.8,
		h = 4.8,
		kind = "floor",
		boxes = { { 0, 0, 0, 6.4, 1.8, 2 }, { 0, 0.1, 2, 5, 0.6, 2.8 } },
	},
	{
		id = "rakBuku",
		name = "Rak Buku",
		icon = "📚",
		cat = "tamu",
		price = 200,
		w = 4.6,
		d = 1.4,
		h = 6.6,
		kind = "floor",
	},
	{
		id = "piano",
		name = "Piano dan Bangku",
		icon = "🎹",
		cat = "tamu",
		price = 650,
		w = 5.2,
		d = 3.6,
		h = 4.6,
		kind = "floor",
		colH = 1.6,
		boxes = { { 0, -0.8, 0, 5.2, 1.9, 4.6 }, { 0, 1.0, 0, 2.4, 1.2, 1.5 } },
		seats = { { 0, 1.8, 1.0 } },
	},
	{
		id = "karpetBesar",
		name = "Karpet Besar",
		icon = "🟫",
		cat = "tamu",
		price = 120,
		w = 8,
		d = 6,
		h = 0.15,
		kind = "flat",
	},
	{
		id = "karpetKecil",
		name = "Karpet Kecil",
		icon = "🟧",
		cat = "tamu",
		price = 60,
		w = 4.4,
		d = 3,
		h = 0.15,
		kind = "flat",
		starter = 1,
	},
	-- kamar tidur
	{
		id = "kasurSingle",
		name = "Kasur Single",
		icon = "🛏️",
		cat = "kamar",
		price = 180,
		w = 4,
		d = 7.6,
		h = 3.3,
		kind = "floor",
		colH = 1.5,
		starter = 1,
	},
	{
		id = "kasurDouble",
		name = "Kasur Besar",
		icon = "🛏️",
		cat = "kamar",
		price = 420,
		w = 6,
		d = 8,
		h = 3.3,
		kind = "floor",
		colH = 1.5,
	},
	{
		id = "nakas",
		name = "Nakas dan Lampu Tidur",
		icon = "🪔",
		cat = "kamar",
		price = 80,
		w = 2,
		d = 1.8,
		h = 3.4,
		kind = "floor",
		starter = 1,
	},
	{
		id = "lemari",
		name = "Lemari Pakaian",
		icon = "🚪",
		cat = "kamar",
		price = 300,
		w = 5,
		d = 2,
		h = 7,
		kind = "floor",
	},
	{
		id = "mejaBelajar",
		name = "Meja Belajar",
		icon = "💻",
		cat = "kamar",
		price = 160,
		w = 4.8,
		d = 2.4,
		h = 3.6,
		kind = "floor",
		colH = 2.6,
	},
	-- dapur dan ruang makan
	{
		id = "mejaMakan",
		name = "Meja Makan",
		icon = "🍽️",
		cat = "dapur",
		price = 240,
		w = 5,
		d = 3.4,
		h = 2.7,
		kind = "floor",
	},
	{
		id = "kursiMakan",
		name = "Kursi Makan",
		icon = "🪑",
		cat = "dapur",
		price = 40,
		w = 1.8,
		d = 1.8,
		h = 3.6,
		kind = "floor",
		colH = 1.6,
		seats = { { 0, 1.9, 0 } },
	},
	{
		id = "kulkas",
		name = "Kulkas",
		icon = "🧊",
		cat = "dapur",
		price = 320,
		w = 2.6,
		d = 2.6,
		h = 6.6,
		kind = "floor",
	},
	{
		id = "kabinetDapur",
		name = "Kabinet dan Kompor",
		icon = "🍳",
		cat = "dapur",
		price = 260,
		w = 4.4,
		d = 2.2,
		h = 3.4,
		kind = "floor",
		colH = 3.25,
	},
	-- hiasan
	{
		id = "tanaman",
		name = "Tanaman Hias",
		icon = "🪴",
		cat = "hias",
		price = 70,
		w = 2.2,
		d = 2.2,
		h = 5.2,
		kind = "floor",
		colH = 4,
	},
	{
		id = "lampuLantai",
		name = "Lampu Lantai",
		icon = "💡",
		cat = "hias",
		price = 90,
		w = 1.4,
		d = 1.4,
		h = 5.6,
		kind = "floor",
	},
	{
		id = "akuarium",
		name = "Akuarium",
		icon = "🐠",
		cat = "hias",
		price = 350,
		w = 4.4,
		d = 1.6,
		h = 3.4,
		kind = "floor",
	},
	{
		id = "lukisan",
		name = "Lukisan Pemandangan",
		icon = "🖼️",
		cat = "hias",
		price = 70,
		w = 4,
		d = 0.3,
		h = 3,
		kind = "wall",
		mountY = 3.8,
	},
	{
		id = "jamDinding",
		name = "Jam Dinding",
		icon = "🕒",
		cat = "hias",
		price = 50,
		w = 1.8,
		d = 0.3,
		h = 1.8,
		kind = "wall",
		mountY = 5.2,
	},
	{
		id = "cermin",
		name = "Cermin",
		icon = "🪞",
		cat = "hias",
		price = 90,
		w = 2.4,
		d = 0.3,
		h = 4.4,
		kind = "wall",
		mountY = 2.2,
	},
} :: { Def }

-- Tata letak awal: perabot gratis ini dipasang otomatis saat pemain pertama kali masuk rumah.
HouseDecor.STARTER_LAYOUT = {
	{ id = "karpetKecil", x = -8, z = -3, r = 1 },
	{ id = "sofa2", x = -11.5, z = -3, r = 1 },
	{ id = "mejaKopi", x = -8, z = -3, r = 1 },
	{ id = "kasurSingle", x = 10.5, z = -7.2, r = 0 },
	{ id = "nakas", x = 7, z = -10.1, r = 0 },
}

local byId: { [string]: Def } = {}
for _, def in HouseDecor.ITEMS do
	byId[def.id] = def
end

function HouseDecor.item(id: string): Def?
	return byId[id]
end

-- ---------------------------------------------------------------- geometri

local function snap(value: number): number
	return math.floor(value * 2 + 0.5) / 2
end

-- Setengah ukuran jejak (sumbu X dan Z dunia ruang) untuk putaran r.
function HouseDecor.half(def: Def, r: number): (number, number)
	if r % 2 == 0 then
		return def.w / 2, def.d / 2
	end
	return def.d / 2, def.w / 2
end

-- Dinding terdekat (1 utara, 2 selatan, 3 barat, 4 timur) untuk titik (x, z).
local function nearestWall(x: number, z: number): number
	local best, bestDistance = 1, math.huge
	local candidates = {
		{ 1, z + HouseDecor.HALF_Z },
		{ 2, HouseDecor.HALF_Z - z },
		{ 3, x + HouseDecor.HALF_X },
		{ 4, HouseDecor.HALF_X - x },
	}
	for _, candidate in candidates do
		if candidate[2] < bestDistance then
			best, bestDistance = candidate[1], candidate[2]
		end
	end
	return best
end

local WALL_ROTATION = { 0, 2, 1, 3 }

-- Merapikan permintaan: pembulatan ke 0,5 stud, masuk ke dalam ruang, hiasan dinding menempel ke dinding.
-- Mengembalikan x, z (stud), r.
function HouseDecor.resolve(def: Def, x: number, z: number, r: number): (number, number, number)
	x, z = snap(x), snap(z)
	if def.kind == "wall" then
		local wall = nearestWall(x, z)
		local rot = WALL_ROTATION[wall]
		local hx, hz = HouseDecor.half(def, rot)
		if wall == 1 then
			return snap(math.clamp(x, -HouseDecor.HALF_X + hx, HouseDecor.HALF_X - hx)),
				-HouseDecor.HALF_Z + hz,
				rot
		elseif wall == 2 then
			return snap(math.clamp(x, -HouseDecor.HALF_X + hx, HouseDecor.HALF_X - hx)),
				HouseDecor.HALF_Z - hz,
				rot
		elseif wall == 3 then
			return -HouseDecor.HALF_X + hx,
				snap(math.clamp(z, -HouseDecor.HALF_Z + hz, HouseDecor.HALF_Z - hz)),
				rot
		end
		return HouseDecor.HALF_X - hx,
			snap(math.clamp(z, -HouseDecor.HALF_Z + hz, HouseDecor.HALF_Z - hz)),
			rot
	end
	local rot = r % 4
	local hx, hz = HouseDecor.half(def, rot)
	return math.clamp(x, -HouseDecor.HALF_X + hx, HouseDecor.HALF_X - hx),
		math.clamp(z, -HouseDecor.HALF_Z + hz, HouseDecor.HALF_Z - hz),
		rot
end

local function overlap(
	ax: number,
	az: number,
	ahx: number,
	ahz: number,
	bx: number,
	bz: number,
	bhx: number,
	bhz: number
): boolean
	return math.abs(ax - bx) < ahx + bhx - 0.02 and math.abs(az - bz) < ahz + bhz - 0.02
end

function HouseDecor.wallOf(_z: number, _x: number, r: number): number
	if r == 0 then
		return 1
	elseif r == 2 then
		return 2
	elseif r == 1 then
		return 3
	end
	return 4
end

-- Apakah perabot (x, z stud, putaran r; sudah lewat resolve) muat di antara perabot lain?
-- ignore = nomor unik perabot yang sedang dipindah (diabaikan).
function HouseDecor.fits(
	def: Def,
	x: number,
	z: number,
	r: number,
	placed: { Piece },
	ignore: number?,
	fixed: { Fixed }?
): (boolean, string?)
	local hx, hz = HouseDecor.half(def, r)
	if def.kind == "floor" then
		if
			overlap(
				x,
				z,
				hx,
				hz,
				(DOOR_CLEAR.x0 + DOOR_CLEAR.x1) / 2,
				(DOOR_CLEAR.z0 + DOOR_CLEAR.z1) / 2,
				(DOOR_CLEAR.x1 - DOOR_CLEAR.x0) / 2,
				(DOOR_CLEAR.z1 - DOOR_CLEAR.z0) / 2
			)
		then
			return false, "Jangan menutup jalan di depan pintu ya."
		end
	end
	local wall = if def.kind == "wall" then HouseDecor.wallOf(z, x, r) else 0
	if def.kind == "wall" then
		local block = WALL_BLOCK[wall]
		if block then
			local along = if wall <= 2 then x else z
			local half = def.w / 2
			if along + half > block[1] + 0.02 and along - half < block[2] - 0.02 then
				return false, "Bagian dinding ini untuk jendela atau pintu."
			end
		end
	end
	for _, other in placed do
		if other.u ~= ignore then
			local odef = byId[other.id]
			if odef then
				local ox, oz = other.x / 2, other.z / 2
				local ohx, ohz = HouseDecor.half(odef, other.r)
				local hit = overlap(x, z, hx, hz, ox, oz, ohx, ohz)
				if hit then
					if def.kind == "floor" and odef.kind == "floor" then
						return false, "Tempatnya sudah terisi perabot lain."
					elseif def.kind == "flat" and odef.kind == "flat" then
						return false, "Karpet tidak boleh bertumpuk."
					elseif def.kind == "wall" and odef.kind == "wall" then
						return false, "Sudah ada hiasan dinding di sana."
					elseif
						def.kind == "wall"
						and odef.kind == "floor"
						and odef.h > (def.mountY or 0)
					then
						return false, "Terhalang perabot yang tinggi."
					elseif
						def.kind == "floor"
						and odef.kind == "wall"
						and def.h > (odef.mountY or 0)
					then
						return false, "Terhalang hiasan dinding."
					end
				end
			end
		end
	end
	if fixed then
		for _, block in fixed do
			if overlap(x, z, hx, hz, block.x, block.z, block.hx, block.hz) then
				if block.low == nil then
					-- berdiri di lantai: hiasan dinding hanya boleh bila lebih tinggi dari perabotnya
					if def.kind ~= "wall" or block.h > (def.mountY or 0) then
						return false, "Terhalang perabot bawaan rumah."
					end
				elseif def.kind == "wall" then
					return false, "Sudah ada kabinet atau cermin di sana."
				elseif def.kind == "floor" and def.h > block.low then
					return false, "Terhalang kabinet atau cermin di dinding."
				end
			end
		end
	end
	return true, nil
end

-- Kotak tabrakan perabot (koordinat lokal: pusat lantai, depan +Z).
function HouseDecor.boxes(def: Def): { Box }
	if def.kind ~= "floor" then
		return {}
	end
	if def.boxes then
		return def.boxes
	end
	return { { 0, 0, 0, def.w, def.d, def.colH or def.h } }
end

return table.freeze(HouseDecor)
