--[[
	ROBLOCK CITY: isi bangunan kota yang tadinya hanya kotak tertutup:
	Perpustakaan, Bioskop, Kantor Pos, Aula, dan Bengkel.

	Cara kerjanya sama dengan map/BuildInteriors.luau: ruang dalam dibangun tepat DI ATAS bangunannya
	(y = 2000), pemain pindah lewat portal (part bertag "Portal", PortalService). Posisi mendatar
	pemain tidak berubah, jadi GPS/misi tetap benar.

	Pakai (Studio, mode Edit):
	  require(game.ServerStorage.MapBuilders.BuildInteriorsKota)()

	Hasil: Workspace.Map.InteriorKota (dibuat ulang setiap dijalankan, terpisah dari Map.Interiors).
	Menambah ruang baru = satu fungsi pembangun + satu baris di BUILDERS. Lampu plafon sengaja redup
	(Brightness 0.25): lampu titik yang bertumpuk membuat lantai putih silau.
]]

local CollectionService = game:GetService("CollectionService")

local rgb = Color3.fromRGB
local DEPTH = 2000
local WHITE = rgb(246, 248, 250)
local DARK = rgb(52, 58, 70)
local WOOD = rgb(160, 112, 70)
local WOOD_DARK = rgb(104, 70, 44)
local LAMP = rgb(255, 238, 206)
local RED = rgb(190, 50, 56)
local METAL = rgb(190, 196, 204)

local function P(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?,
	collide: boolean?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = collide ~= false
	p.CastShadow = false
	p.Parent = parent
	return p
end

local function text(
	part: BasePart,
	face: Enum.NormalId,
	label: string,
	color: Color3,
	background: Color3?
)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = if background then 0 else 1
	l.BackgroundColor3 = background or Color3.new()
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.TextColor3 = color
	l.Text = label
	l.Parent = gui
	gui.Parent = part
end

local function cylinder(
	parent: Instance,
	name: string,
	diameter: number,
	length: number,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?,
	collide: boolean?
): Part
	-- Silinder Roblox berporos X; putar supaya berdiri tegak (poros Y) bila diperlukan lewat cf.
	local p = P(parent, name, Vector3.new(length, diameter, diameter), cf, color, material, collide)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function ball(
	parent: Instance,
	name: string,
	diameter: number,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?,
	collide: boolean?
): Part
	local p =
		P(parent, name, Vector3.new(diameter, diameter, diameter), cf, color, material, collide)
	p.Shape = Enum.PartType.Ball
	return p
end

-- Ruangan: lantai, plafon, empat dinding tebal, lampu plafon redup. origin = tengah lantai.
local function room(
	parent: Instance,
	origin: CFrame,
	w: number,
	d: number,
	h: number,
	floor: Color3,
	wall: Color3,
	lampsX: number,
	lampsZ: number,
	floorMaterial: Enum.Material?
)
	local shell = {
		P(
			parent,
			"Lantai",
			Vector3.new(w + 12, 6, d + 12),
			origin * CFrame.new(0, -3, 0),
			floor,
			floorMaterial
		),
		P(
			parent,
			"Plafon",
			Vector3.new(w + 12, 6, d + 12),
			origin * CFrame.new(0, h + 3, 0),
			WHITE
		),
		P(
			parent,
			"DindingUtara",
			Vector3.new(w + 12, h + 12, 6),
			origin * CFrame.new(0, h / 2, -d / 2 - 3),
			wall
		),
		P(
			parent,
			"DindingSelatan",
			Vector3.new(w + 12, h + 12, 6),
			origin * CFrame.new(0, h / 2, d / 2 + 3),
			wall
		),
		P(
			parent,
			"DindingBarat",
			Vector3.new(6, h + 12, d),
			origin * CFrame.new(-w / 2 - 3, h / 2, 0),
			wall
		),
		P(
			parent,
			"DindingTimur",
			Vector3.new(6, h + 12, d),
			origin * CFrame.new(w / 2 + 3, h / 2, 0),
			wall
		),
	}
	for _, part in shell do
		part.CastShadow = true
	end
	-- lis dinding bawah (plint) supaya dinding terlihat berbingkai
	local skirting = rgb(
		math.floor(wall.R * 255 * 0.72),
		math.floor(wall.G * 255 * 0.72),
		math.floor(wall.B * 255 * 0.72)
	)
	P(
		parent,
		"PlintU",
		Vector3.new(w, 1, 0.3),
		origin * CFrame.new(0, 0.5, -d / 2 + 0.15),
		skirting,
		nil,
		false
	)
	P(
		parent,
		"PlintS",
		Vector3.new(w, 1, 0.3),
		origin * CFrame.new(0, 0.5, d / 2 - 0.15),
		skirting,
		nil,
		false
	)
	P(
		parent,
		"PlintB",
		Vector3.new(0.3, 1, d),
		origin * CFrame.new(-w / 2 + 0.15, 0.5, 0),
		skirting,
		nil,
		false
	)
	P(
		parent,
		"PlintT",
		Vector3.new(0.3, 1, d),
		origin * CFrame.new(w / 2 - 0.15, 0.5, 0),
		skirting,
		nil,
		false
	)
	for ix = 1, lampsX do
		for iz = 1, lampsZ do
			local x = -w / 2 + (ix - 0.5) * w / lampsX
			local z = -d / 2 + (iz - 0.5) * d / lampsZ
			local lamp = P(
				parent,
				"LampuPlafon",
				Vector3.new(5, 0.4, 5),
				origin * CFrame.new(x, h - 0.2, z),
				LAMP,
				Enum.Material.Neon,
				false
			)
			local light = Instance.new("PointLight")
			light.Range = 32
			light.Brightness = 0.25
			light.Color = LAMP
			light.Shadows = false
			light.Parent = lamp
		end
	end
end

local function portal(part: BasePart, id: string, target: string, label: string)
	part:SetAttribute("PortalId", id)
	part:SetAttribute("PortalTarget", target)
	part:SetAttribute("PortalText", label)
	CollectionService:AddTag(part, "Portal")
end

-- Pintu keluar di dinding selatan (menghadap ke dalam) + portal luar di depan bangunan.
local function doors(
	parent: Instance,
	origin: CFrame,
	d: number,
	id: string,
	outside: CFrame,
	outsideSize: Vector3
)
	local frame = P(
		parent,
		"KusenPintu",
		Vector3.new(9.4, 8.6, 0.3),
		origin * CFrame.new(0, 4.3, d / 2 - 0.35),
		WOOD_DARK,
		nil,
		false
	)
	frame.Name = "KusenPintu"
	local exit = P(
		parent,
		"PintuKeluar",
		Vector3.new(8, 8, 0.4),
		origin * CFrame.new(0, 4, d / 2 - 0.2),
		rgb(120, 190, 230),
		Enum.Material.Glass
	)
	text(exit, Enum.NormalId.Front, "KELUAR", WHITE)
	portal(exit, id .. "Dalam", id .. "Luar", "Keluar")
	local entry = P(parent, "PintuMasuk", outsideSize, outside, WHITE, nil, false)
	entry.Transparency = 1
	portal(entry, id .. "Luar", id .. "Dalam", "Masuk")
end

local function chair(parent: Instance, cf: CFrame, color: Color3)
	P(parent, "Kursi", Vector3.new(2.2, 0.5, 2.2), cf * CFrame.new(0, 1.5, 0), color)
	P(parent, "SandaranKursi", Vector3.new(2.2, 2.2, 0.4), cf * CFrame.new(0, 2.6, 0.9), color)
	P(parent, "KakiKursi", Vector3.new(1.6, 1.3, 1.6), cf * CFrame.new(0, 0.65, 0), DARK)
end

local function plant(parent: Instance, cf: CFrame)
	cylinder(
		parent,
		"Pot",
		2,
		2,
		cf * CFrame.new(0, 1, 0) * CFrame.Angles(0, 0, math.pi / 2),
		rgb(190, 110, 70)
	)
	ball(parent, "Daun", 3.4, cf * CFrame.new(0, 3.4, 0), rgb(70, 160, 80), nil, false)
end

local function table_(
	parent: Instance,
	cf: CFrame,
	w: number,
	d: number,
	color: Color3,
	topColor: Color3?
)
	P(
		parent,
		"AtasMeja",
		Vector3.new(w, 0.4, d),
		cf * CFrame.new(0, 2.8, 0),
		topColor or color,
		Enum.Material.WoodPlanks
	)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			P(
				parent,
				"KakiMeja",
				Vector3.new(0.4, 2.6, 0.4),
				cf * CFrame.new(sx * (w / 2 - 0.5), 1.3, sz * (d / 2 - 0.5)),
				color,
				Enum.Material.Wood
			)
		end
	end
end

-- rak buku penuh: frame kayu + beberapa baris buku warna-warni. Muka rak menghadap -Z (cf).
local rng = Random.new(2026)
local BOOK_COLORS = {
	rgb(196, 62, 62),
	rgb(66, 120, 196),
	rgb(236, 190, 66),
	rgb(80, 160, 100),
	rgb(150, 90, 180),
	rgb(240, 130, 50),
	rgb(60, 170, 180),
	rgb(230, 230, 224),
}

local function bookshelf(parent: Instance, cf: CFrame, w: number, h: number, rows: number)
	local depth = 1.6
	P(
		parent,
		"RakPunggung",
		Vector3.new(w, h, 0.2),
		cf * CFrame.new(0, h / 2, depth / 2 - 0.1),
		WOOD_DARK,
		Enum.Material.Wood
	)
	P(
		parent,
		"RakSamping",
		Vector3.new(0.3, h, depth),
		cf * CFrame.new(-w / 2 + 0.15, h / 2, 0),
		WOOD,
		Enum.Material.Wood
	)
	P(
		parent,
		"RakSamping",
		Vector3.new(0.3, h, depth),
		cf * CFrame.new(w / 2 - 0.15, h / 2, 0),
		WOOD,
		Enum.Material.Wood
	)
	P(
		parent,
		"RakAtas",
		Vector3.new(w, 0.3, depth),
		cf * CFrame.new(0, h - 0.15, 0),
		WOOD,
		Enum.Material.Wood
	)
	local gap = (h - 0.6) / rows
	for r = 0, rows - 1 do
		local y = 0.3 + r * gap
		P(
			parent,
			"PapanRak",
			Vector3.new(w, 0.3, depth),
			cf * CFrame.new(0, y, 0),
			WOOD,
			Enum.Material.Wood
		)
		-- buku: potongan berwarna berderet (satu part per kelompok buku)
		local x = -w / 2 + 0.6
		while x < w / 2 - 1.2 do
			local bw = rng:NextNumber(0.9, 2.2)
			bw = math.min(bw, w / 2 - 0.5 - x)
			local bh = gap - rng:NextNumber(0.55, 1.1)
			P(
				parent,
				"Buku",
				Vector3.new(bw, bh, depth - 0.5),
				cf * CFrame.new(x + bw / 2, y + 0.15 + bh / 2, 0.1),
				BOOK_COLORS[rng:NextInteger(1, #BOOK_COLORS)],
				nil,
				false
			)
			x += bw + rng:NextNumber(0.05, 0.25)
		end
	end
end

local function rug(
	parent: Instance,
	cf: CFrame,
	w: number,
	d: number,
	color: Color3,
	border: Color3
)
	P(
		parent,
		"KarpetTepi",
		Vector3.new(w, 0.12, d),
		cf * CFrame.new(0, 0.06, 0),
		border,
		Enum.Material.Fabric,
		false
	)
	P(
		parent,
		"Karpet",
		Vector3.new(w - 1.6, 0.16, d - 1.6),
		cf * CFrame.new(0, 0.08, 0),
		color,
		Enum.Material.Fabric,
		false
	)
end

local function sign(
	parent: Instance,
	cf: CFrame,
	w: number,
	h: number,
	label: string,
	color: Color3,
	textColor: Color3
)
	local board = P(parent, "Papan", Vector3.new(w, h, 0.3), cf, color, nil, false)
	text(board, Enum.NormalId.Front, label, textColor)
	return board
end

--------------------------------------------------------------------------
-- Perpustakaan Kota
--------------------------------------------------------------------------

local function library(parent: Instance)
	local f = Instance.new("Folder")
	f.Name = "Perpustakaan"
	local o = CFrame.new(272, DEPTH, -374)
	local w, d, h = 64, 44, 14
	room(f, o, w, d, h, rgb(150, 108, 72), rgb(238, 226, 200), 4, 3, Enum.Material.WoodPlanks)
	doors(f, o, d, "perpustakaan", CFrame.new(272, 4.2, -412.8), Vector3.new(10, 6.5, 1))

	-- karpet baca di tengah
	rug(f, o * CFrame.new(0, 0, 0), 30, 22, rgb(52, 112, 130), rgb(236, 196, 96))

	-- rak buku di dinding utara, barat, dan timur
	for i = 0, 5 do
		bookshelf(f, o * CFrame.new(-27 + i * 10.8, 0, -d / 2 + 0.9), 10.2, 10, 5)
	end
	for i = 0, 2 do
		bookshelf(
			f,
			o * CFrame.new(-w / 2 + 0.9, 0, -9 + i * 10.8) * CFrame.Angles(0, -math.pi / 2, 0),
			10.2,
			9,
			4
		)
		bookshelf(
			f,
			o * CFrame.new(w / 2 - 0.9, 0, -9 + i * 10.8) * CFrame.Angles(0, math.pi / 2, 0),
			10.2,
			9,
			4
		)
	end
	-- papan nama besar di atas rak utara
	sign(
		f,
		o * CFrame.new(0, 11.6, -d / 2 + 0.25) * CFrame.Angles(0, math.pi, 0),
		26,
		2.4,
		"PERPUSTAKAAN KOTA",
		rgb(52, 112, 130),
		WHITE
	)

	-- dua baris rak rendah di tengah (punggung ke punggung), pembatas ruang baca
	for _, x in { -17, 17 } do
		bookshelf(f, o * CFrame.new(x, 0, -3.8), 9, 5.2, 2)
		bookshelf(f, o * CFrame.new(x, 0, -2.2) * CFrame.Angles(0, math.pi, 0), 9, 5.2, 2)
	end

	-- meja baca + kursi + lampu meja
	local tableSpots = { Vector3.new(-9, 0, -11), Vector3.new(9, 0, -11), Vector3.new(0, 0, 8) }
	for i, p in tableSpots do
		local tcf = o * CFrame.new(p)
		table_(f, tcf, 9, 4, WOOD_DARK, WOOD)
		for k = -1, 1, 2 do
			chair(
				f,
				tcf * CFrame.new(k * 2.4, 0, -3.1),
				if i % 2 == 0 then rgb(196, 62, 62) else rgb(66, 120, 196)
			)
			chair(
				f,
				tcf * CFrame.new(k * 2.4, 0, 3.1) * CFrame.Angles(0, math.pi, 0),
				if i % 2 == 0 then rgb(236, 190, 66) else rgb(80, 160, 100)
			)
		end
		-- lampu meja hijau
		P(
			f,
			"LampuMejaKaki",
			Vector3.new(0.3, 1.4, 0.3),
			tcf * CFrame.new(0, 3.7, 0),
			METAL,
			Enum.Material.Metal,
			false
		)
		P(
			f,
			"LampuMejaTudung",
			Vector3.new(1.8, 0.8, 1.1),
			tcf * CFrame.new(0, 4.6, 0),
			rgb(40, 130, 90),
			nil,
			false
		)
		-- buku terbuka
		P(
			f,
			"BukuTerbuka",
			Vector3.new(1.6, 0.15, 1.1),
			tcf * CFrame.new(2.6, 3.05, 0),
			WHITE,
			nil,
			false
		)
		P(
			f,
			"BukuTertutup",
			Vector3.new(1.2, 0.3, 0.9),
			tcf * CFrame.new(-2.6, 3.1, 0.2),
			rgb(196, 62, 62),
			nil,
			false
		)
	end

	-- meja pustakawan dekat pintu (sisi timur)
	local desk = o * CFrame.new(20, 0, 14)
	P(
		f,
		"KonterPustakawan",
		Vector3.new(12, 3.6, 3),
		desk * CFrame.new(0, 1.8, 0),
		WOOD_DARK,
		Enum.Material.Wood
	)
	P(
		f,
		"AtasKonter",
		Vector3.new(12.6, 0.4, 3.6),
		desk * CFrame.new(0, 3.8, 0),
		WOOD,
		Enum.Material.WoodPlanks
	)
	P(f, "Komputer", Vector3.new(2, 1.5, 0.3), desk * CFrame.new(-3, 4.8, 0.4), DARK, nil, false)
	P(
		f,
		"TumpukanBuku",
		Vector3.new(1.6, 1, 1.2),
		desk * CFrame.new(3, 4.5, 0),
		rgb(66, 120, 196),
		nil,
		false
	)
	P(
		f,
		"TumpukanBuku2",
		Vector3.new(1.4, 0.8, 1.1),
		desk * CFrame.new(3, 5.4, 0),
		rgb(236, 190, 66),
		nil,
		false
	)
	chair(f, desk * CFrame.new(0, 0, -3.4) * CFrame.Angles(0, math.pi, 0), rgb(52, 112, 130))
	local deskSign = sign(
		f,
		o * CFrame.new(20, 8.6, d / 2 - 0.25),
		12,
		2.2,
		"PEMINJAMAN BUKU",
		rgb(236, 190, 66),
		DARK
	)
	deskSign.CFrame = o * CFrame.new(20, 8.6, d / 2 - 0.3)
	deskSign:FindFirstChildOfClass("SurfaceGui").Face = Enum.NormalId.Back

	-- pojok anak: karpet bulat, kursi mungil, pelangi
	local kids = o * CFrame.new(-20, 0, 12)
	cylinder(
		f,
		"KarpetBulat",
		12,
		0.16,
		kids * CFrame.new(0, 0.08, 0) * CFrame.Angles(0, 0, math.pi / 2),
		rgb(244, 150, 180),
		Enum.Material.Fabric,
		false
	)
	cylinder(
		f,
		"KarpetBulatDalam",
		8,
		0.2,
		kids * CFrame.new(0, 0.1, 0) * CFrame.Angles(0, 0, math.pi / 2),
		rgb(120, 200, 220),
		Enum.Material.Fabric,
		false
	)
	for i = 0, 3 do
		local a = i * math.pi / 2 + 0.4
		local bean = ball(
			f,
			"PufAnak",
			2.6,
			kids * CFrame.new(math.cos(a) * 4.4, 1.1, math.sin(a) * 4.4),
			BOOK_COLORS[(i * 2) % #BOOK_COLORS + 1],
			Enum.Material.Fabric
		)
		bean.Size = Vector3.new(2.8, 2.2, 2.8)
		bean.Shape = Enum.PartType.Block
	end
	local rack = kids * CFrame.new(0, 0, 8.4) * CFrame.Angles(0, math.pi, 0)
	bookshelf(f, rack, 8, 4.2, 2)
	sign(
		f,
		o * CFrame.new(-20, 8, d / 2 - 0.25) * CFrame.Angles(0, math.pi, 0),
		11,
		2,
		"SUDUT ANAK",
		rgb(244, 150, 180),
		WHITE
	)
	f:FindFirstChild("Papan")
	-- sign needs to face inside: southern wall -> Front must face -Z; flip handled by Angles above.

	-- globe dan tangga rak
	local gl = o * CFrame.new(26, 0, -3)
	cylinder(
		f,
		"GlobeTiang",
		0.4,
		3,
		gl * CFrame.new(0, 1.5, 0) * CFrame.Angles(0, 0, math.pi / 2),
		WOOD_DARK,
		nil,
		false
	)
	ball(f, "Globe", 2.8, gl * CFrame.new(0, 4.2, 0), rgb(70, 130, 200), nil, false)
	P(
		f,
		"Benua",
		Vector3.new(1.4, 1, 1.2),
		gl * CFrame.new(0.9, 4.6, 1),
		rgb(90, 160, 90),
		nil,
		false
	)
	-- tanda tenang
	sign(
		f,
		o * CFrame.new(-w / 2 + 0.25, 8, 9) * CFrame.Angles(0, math.pi / 2, 0),
		7,
		2.2,
		"TENANG, YA!",
		rgb(196, 62, 62),
		WHITE
	)
	-- tanaman sudut
	plant(f, o * CFrame.new(-29, 0, -17))
	plant(f, o * CFrame.new(29, 0, -17))
	plant(f, o * CFrame.new(29, 0, 18))
	plant(f, o * CFrame.new(-29, 0, 18))
	-- jam dinding
	local clock = cylinder(
		f,
		"Jam",
		3,
		0.3,
		o * CFrame.new(-11, 11.4, -d / 2 + 0.3) * CFrame.Angles(0, math.pi / 2, 0),
		WHITE,
		nil,
		false
	)
	P(
		f,
		"JarumJam",
		Vector3.new(0.15, 1.2, 0.1),
		o * CFrame.new(-11, 11.8, -d / 2 + 0.4),
		DARK,
		nil,
		false
	)
	P(
		f,
		"JarumJam",
		Vector3.new(0.8, 0.12, 0.1),
		o * CFrame.new(-10.7, 11.4, -d / 2 + 0.4),
		DARK,
		nil,
		false
	)
	clock.Name = "JamDinding"
	f.Parent = parent
end

--------------------------------------------------------------------------
-- Bioskop
--------------------------------------------------------------------------

local function cinema(parent: Instance)
	local f = Instance.new("Folder")
	f.Name = "Bioskop"
	local o = CFrame.new(-380, DEPTH, -604)
	local w, d, h = 56, 48, 18
	local maroon = rgb(92, 34, 46)
	room(f, o, w, d, h, rgb(60, 36, 44), maroon, 3, 3)
	doors(
		f,
		o,
		d,
		"bioskop",
		CFrame.new(-380, 4.2, -562.8) * CFrame.Angles(0, math.pi, 0),
		Vector3.new(12, 6.5, 1)
	)

	-- layar + bingkai + tirai merah
	local screen = P(
		f,
		"Layar",
		Vector3.new(36, 14, 0.4),
		o * CFrame.new(0, 9.4, -d / 2 + 0.4),
		rgb(24, 30, 52),
		Enum.Material.Neon,
		false
	)
	text(screen, Enum.NormalId.Front, "FILM KELUARGA\nSEGERA DIMULAI", rgb(255, 224, 120))
	screen.Color = rgb(40, 70, 130)
	P(
		f,
		"BingkaiLayar",
		Vector3.new(38, 16, 0.3),
		o * CFrame.new(0, 9.4, -d / 2 + 0.2),
		rgb(24, 24, 28),
		nil,
		false
	)
	for _, sx in { -1, 1 } do
		P(
			f,
			"Tirai",
			Vector3.new(6, 17, 1.2),
			o * CFrame.new(sx * 22.6, 8.6, -d / 2 + 0.8),
			RED,
			Enum.Material.Fabric,
			false
		)
		P(
			f,
			"TiraiLipit",
			Vector3.new(1.4, 17, 1.6),
			o * CFrame.new(sx * 19.2, 8.6, -d / 2 + 0.9),
			rgb(150, 36, 44),
			Enum.Material.Fabric,
			false
		)
	end
	P(
		f,
		"TiraiAtas",
		Vector3.new(52, 3, 1.4),
		o * CFrame.new(0, 16.4, -d / 2 + 0.9),
		RED,
		Enum.Material.Fabric,
		false
	)
	P(f, "Panggung", Vector3.new(40, 0.8, 3), o * CFrame.new(0, 0.4, -d / 2 + 2), rgb(40, 28, 32))

	-- tribun berundak + kursi merah (menghadap layar)
	local rows = 6
	for r = 0, rows - 1 do
		local z = -14 + r * 4.4
		local y = r * 0.7
		P(
			f,
			"Undakan",
			Vector3.new(50, 0.7 * (r + 1), 4.4),
			o * CFrame.new(0, 0.35 * (r + 1), z),
			rgb(54, 44, 52)
		)
		for i = 0, 11 do
			local x = -17.6 + i * 3.2
			if i >= 6 then
				x += 3.2 -- lorong tengah
			end
			local sc = o * CFrame.new(x, 0.7 * (r + 1) - 0.7 + 0.6, z)
			P(
				f,
				"KursiBioskop",
				Vector3.new(2.4, 0.6, 2.2),
				sc * CFrame.new(0, 0.7, 0),
				RED,
				Enum.Material.Fabric
			)
			P(
				f,
				"SandaranBioskop",
				Vector3.new(2.4, 2.6, 0.5),
				sc * CFrame.new(0, 2.0, 1.0),
				rgb(160, 40, 48),
				Enum.Material.Fabric
			)
			P(
				f,
				"SandaranTangan",
				Vector3.new(0.3, 0.9, 1.8),
				sc * CFrame.new(1.35, 1.2, 0),
				rgb(40, 28, 32),
				nil,
				false
			)
		end
		-- lampu lantai lorong
		P(
			f,
			"LampuLorong",
			Vector3.new(0.3, 0.2, 3),
			o * CFrame.new(-1.6, 0.7 * (r + 1) + 0.15, z),
			rgb(255, 200, 100),
			Enum.Material.Neon,
			false
		)
		P(
			f,
			"LampuLorong",
			Vector3.new(0.3, 0.2, 3),
			o * CFrame.new(1.6, 0.7 * (r + 1) + 0.15, z),
			rgb(255, 200, 100),
			Enum.Material.Neon,
			false
		)
		local _ = y
	end
	-- karpet lorong merah
	P(
		f,
		"KarpetLorong",
		Vector3.new(3, 0.12, 36),
		o * CFrame.new(0, 0.06, 10),
		RED,
		Enum.Material.Fabric,
		false
	)

	-- lobi (dekat pintu): loket tiket + kios popcorn
	local ticket = o * CFrame.new(-18, 0, 19)
	P(f, "LoketTiket", Vector3.new(12, 4, 3), ticket * CFrame.new(0, 2, 0), rgb(60, 60, 78))
	P(
		f,
		"AtasLoket",
		Vector3.new(12.6, 0.4, 3.6),
		ticket * CFrame.new(0, 4.2, 0),
		WOOD,
		Enum.Material.WoodPlanks
	)
	local tsign =
		sign(f, o * CFrame.new(-18, 8, d / 2 - 0.3), 10, 2.4, "TIKET", rgb(250, 190, 70), DARK)
	tsign.CFrame = o * CFrame.new(-18, 8, d / 2 - 0.3) * CFrame.Angles(0, math.pi, 0)
	local popcorn = o * CFrame.new(18, 0, 19)
	for i = 0, 5 do
		P(
			f,
			"KiosBelang",
			Vector3.new(2, 4, 3),
			popcorn * CFrame.new(-5 + i * 2, 2, 0),
			if i % 2 == 0 then RED else WHITE
		)
	end
	P(
		f,
		"AtasKios",
		Vector3.new(12.6, 0.4, 3.6),
		popcorn * CFrame.new(0, 4.2, 0),
		rgb(250, 240, 220)
	)
	local mesin = P(
		f,
		"MesinPopcorn",
		Vector3.new(3, 4.5, 2.4),
		popcorn * CFrame.new(-3, 6.6, 0),
		rgb(255, 214, 90),
		Enum.Material.Glass,
		false
	)
	mesin.Transparency = 0.25
	P(
		f,
		"RangkaMesin",
		Vector3.new(3.4, 0.6, 2.8),
		popcorn * CFrame.new(-3, 4.6, 0),
		RED,
		nil,
		false
	)
	cylinder(
		f,
		"EmberPopcorn",
		1.8,
		1.8,
		popcorn * CFrame.new(2, 5.3, 0) * CFrame.Angles(0, 0, math.pi / 2),
		RED,
		nil,
		false
	)
	ball(f, "Popcorn", 1.7, popcorn * CFrame.new(2, 6.4, 0), rgb(255, 236, 170), nil, false)
	local psign = sign(
		f,
		o * CFrame.new(18, 8, d / 2 - 0.3) * CFrame.Angles(0, math.pi, 0),
		10,
		2.4,
		"POPCORN",
		RED,
		WHITE
	)
	psign.Name = "PapanPopcorn"

	-- poster film di dinding samping
	local posters = { rgb(80, 160, 220), rgb(240, 130, 50), rgb(80, 180, 120), rgb(220, 90, 150) }
	for i, c in posters do
		local p1 = P(
			f,
			"Poster",
			Vector3.new(4.4, 6.2, 0.3),
			o * CFrame.new(-w / 2 + 0.25, 7, 6 - (i - 1) * 6.4) * CFrame.Angles(0, math.pi / 2, 0),
			c,
			nil,
			false
		)
		text(
			p1,
			Enum.NormalId.Front,
			({ "PETUALANG", "KUCING &\nBULAN", "RAJA\nHUTAN", "PUTRI\nPELANGI" })[i],
			WHITE
		)
		P(
			f,
			"BingkaiPoster",
			Vector3.new(5, 6.8, 0.2),
			o * CFrame.new(-w / 2 + 0.15, 7, 6 - (i - 1) * 6.4) * CFrame.Angles(0, math.pi / 2, 0),
			DARK,
			nil,
			false
		)
	end
	sign(
		f,
		o * CFrame.new(w / 2 - 0.25, 7, 8) * CFrame.Angles(0, -math.pi / 2, 0),
		9,
		2.4,
		"SEMUA UMUR",
		rgb(60, 170, 120),
		WHITE
	)
	sign(
		f,
		o * CFrame.new(w / 2 - 0.25, 7, 2) * CFrame.Angles(0, -math.pi / 2, 0),
		9,
		2.4,
		"HP DIAM, YA",
		rgb(250, 190, 70),
		DARK
	)
	plant(f, o * CFrame.new(-25, 0, 19))
	plant(f, o * CFrame.new(25, 0, 19))
	f.Parent = parent
end

--------------------------------------------------------------------------
-- Kantor Pos
--------------------------------------------------------------------------

local function postOffice(parent: Instance)
	local f = Instance.new("Folder")
	f.Name = "KantorPos"
	local o = CFrame.new(-380, DEPTH, -366)
	local w, d, h = 46, 32, 12
	local orange = rgb(240, 130, 30)
	local blue = rgb(40, 90, 170)
	room(f, o, w, d, h, rgb(206, 212, 218), rgb(246, 236, 214), 3, 2)
	doors(f, o, d, "kantorPos", CFrame.new(-380, 4.2, -399.2), Vector3.new(10, 6.5, 1))
	-- garis lantai oranye
	P(f, "JalurAntrean", Vector3.new(34, 0.1, 1), o * CFrame.new(0, 0.05, 2), orange, nil, false)

	-- konter layanan di utara: 3 loket kaca
	P(f, "KonterPanjang", Vector3.new(40, 3.6, 3), o * CFrame.new(0, 1.8, -7), blue)
	P(
		f,
		"AtasKonter",
		Vector3.new(40.6, 0.4, 3.8),
		o * CFrame.new(0, 3.8, -7),
		WOOD,
		Enum.Material.WoodPlanks
	)
	for i = -1, 1 do
		local cx = i * 12.5
		local glass = P(
			f,
			"KacaLoket",
			Vector3.new(8, 4.4, 0.2),
			o * CFrame.new(cx, 6.2, -7.6),
			rgb(190, 228, 245),
			Enum.Material.Glass,
			false
		)
		glass.Transparency = 0.55
		P(
			f,
			"RangkaLoket",
			Vector3.new(8.6, 0.4, 0.4),
			o * CFrame.new(cx, 8.5, -7.6),
			DARK,
			nil,
			false
		)
		local lk = sign(
			f,
			o * CFrame.new(cx, 10, -8.8) * CFrame.Angles(0, math.pi, 0),
			7,
			1.8,
			"LOKET " .. (i + 2),
			orange,
			WHITE
		)
		lk.Name = "PapanLoket"
		P(
			f,
			"Timbangan",
			Vector3.new(2.2, 0.5, 1.8),
			o * CFrame.new(cx + 2.6, 4.25, -6.6),
			METAL,
			Enum.Material.Metal,
			false
		)
		P(
			f,
			"KomputerLoket",
			Vector3.new(1.8, 1.4, 0.3),
			o * CFrame.new(cx - 2.6, 4.9, -7.6),
			DARK,
			nil,
			false
		)
		chair(f, o * CFrame.new(cx, 0, -11) * CFrame.Angles(0, math.pi, 0), rgb(40, 90, 170))
	end
	-- rak paket + kardus di belakang konter
	for i = 0, 3 do
		local sx = -16.5 + i * 11
		P(
			f,
			"RakPaket",
			Vector3.new(8, 0.3, 2),
			o * CFrame.new(sx, 4, -15),
			rgb(150, 156, 164),
			Enum.Material.Metal
		)
		P(
			f,
			"RakPaket",
			Vector3.new(8, 0.3, 2),
			o * CFrame.new(sx, 7.5, -15),
			rgb(150, 156, 164),
			Enum.Material.Metal
		)
		P(
			f,
			"TiangRak",
			Vector3.new(0.3, 8, 0.3),
			o * CFrame.new(sx - 4, 4, -15),
			rgb(150, 156, 164),
			Enum.Material.Metal,
			false
		)
		P(
			f,
			"TiangRak",
			Vector3.new(0.3, 8, 0.3),
			o * CFrame.new(sx + 4, 4, -15),
			rgb(150, 156, 164),
			Enum.Material.Metal,
			false
		)
		local boxColor = rgb(196, 150, 100)
		P(f, "Kardus", Vector3.new(3, 2.2, 1.6), o * CFrame.new(sx - 1.8, 5.2, -15), boxColor)
		P(
			f,
			"Kardus",
			Vector3.new(2.4, 1.8, 1.6),
			o * CFrame.new(sx + 1.8, 4.9, -15),
			rgb(212, 170, 120)
		)
		P(
			f,
			"Kardus",
			Vector3.new(3.4, 1.8, 1.6),
			o * CFrame.new(sx - 1.4, 8.7, -15),
			rgb(212, 170, 120)
		)
		P(
			f,
			"PitaKardus",
			Vector3.new(0.3, 2.3, 1.7),
			o * CFrame.new(sx - 1.8, 5.2, -15),
			rgb(230, 210, 160),
			nil,
			false
		)
	end
	-- kotak surat besar (berdiri), gaya klasik
	for i, c in { orange, blue } do
		local mb = o * CFrame.new(-19 + i * 4, 0, 10)
		P(f, "KotakSuratBadan", Vector3.new(3, 4, 2.6), mb * CFrame.new(0, 2, 0), c)
		cylinder(
			f,
			"KotakSuratAtas",
			2.6,
			3,
			mb * CFrame.new(0, 4.3, 0) * CFrame.Angles(math.pi / 2, 0, 0) * CFrame.Angles(0, 0, 0),
			c,
			nil,
			true
		).Size =
			Vector3.new(3, 2.6, 2.6)
		P(
			f,
			"LubangSurat",
			Vector3.new(1.8, 0.2, 0.2),
			mb * CFrame.new(0, 3.2, -1.35),
			DARK,
			nil,
			false
		)
	end
	-- tali antrean (tiang + pita)
	for i = 0, 3 do
		local sx = -6 + i * 4
		cylinder(
			f,
			"TiangAntrean",
			0.5,
			3,
			o * CFrame.new(sx, 1.5, 3) * CFrame.Angles(0, 0, math.pi / 2),
			METAL,
			Enum.Material.Metal,
			false
		)
		ball(
			f,
			"BolaAntrean",
			0.7,
			o * CFrame.new(sx, 3.1, 3),
			rgb(240, 200, 80),
			Enum.Material.Metal,
			false
		)
		if i < 3 then
			P(
				f,
				"PitaAntrean",
				Vector3.new(3.6, 0.3, 0.15),
				o * CFrame.new(sx + 2, 2.6, 3),
				RED,
				Enum.Material.Fabric,
				false
			)
		end
	end
	-- bangku tunggu + meja tulis + tanaman
	for i = 0, 2 do
		chair(f, o * CFrame.new(10 + i * 2.8, 0, 12) * CFrame.Angles(0, math.pi, 0), blue)
	end
	local desk = o * CFrame.new(-8, 0, 12)
	table_(f, desk, 7, 3, WOOD_DARK, WOOD)
	P(f, "PenaMeja", Vector3.new(0.2, 1.4, 0.2), desk * CFrame.new(0, 3.5, 0), blue, nil, false)
	P(
		f,
		"KertasSurat",
		Vector3.new(1.6, 0.1, 1.2),
		desk * CFrame.new(-2, 3.05, 0),
		WHITE,
		nil,
		false
	)
	P(
		f,
		"AmplopMeja",
		Vector3.new(1.3, 0.12, 0.9),
		desk * CFrame.new(2, 3.05, 0.2),
		rgb(250, 232, 190),
		nil,
		false
	)
	-- papan dan poster
	sign(
		f,
		o * CFrame.new(0, 10.2, -d / 2 + 0.3) * CFrame.Angles(0, math.pi, 0),
		16,
		2.6,
		"KANTOR POS",
		orange,
		WHITE
	)
	sign(
		f,
		o * CFrame.new(-w / 2 + 0.25, 7.5, 2) * CFrame.Angles(0, math.pi / 2, 0),
		9,
		2.4,
		"KIRIM SURAT & PAKET",
		blue,
		WHITE
	)
	sign(
		f,
		o * CFrame.new(w / 2 - 0.25, 7.5, 2) * CFrame.Angles(0, -math.pi / 2, 0),
		9,
		2.4,
		"PRANGKO & KARTU POS",
		orange,
		WHITE
	)
	local stampBoard = P(
		f,
		"PapanPrangko",
		Vector3.new(0.3, 5, 8),
		o * CFrame.new(w / 2 - 0.2, 5.5, -3),
		rgb(40, 90, 170),
		nil,
		false
	)
	for r = 0, 1 do
		for c = 0, 3 do
			P(
				f,
				"Prangko",
				Vector3.new(0.2, 1.8, 1.4),
				stampBoard.CFrame * CFrame.new(-0.2, -1.2 + r * 2.4, -2.7 + c * 1.8),
				BOOK_COLORS[(r * 4 + c) % #BOOK_COLORS + 1],
				nil,
				false
			)
		end
	end
	plant(f, o * CFrame.new(-21, 0, -12))
	plant(f, o * CFrame.new(21, 0, 12))
	f.Parent = parent
end

--------------------------------------------------------------------------
-- Aula serbaguna
--------------------------------------------------------------------------

local function hall(parent: Instance)
	local f = Instance.new("Folder")
	f.Name = "Aula"
	local o = CFrame.new(-236, DEPTH, 9)
	local w, d, h = 52, 40, 15
	room(f, o, w, d, h, rgb(150, 110, 74), rgb(236, 228, 214), 4, 3, Enum.Material.WoodPlanks)
	doors(
		f,
		o,
		d,
		"aula",
		CFrame.new(-263.8, 4.2, 9) * CFrame.Angles(0, math.pi / 2, 0),
		Vector3.new(12, 6.5, 1)
	)

	-- panggung di utara
	P(
		f,
		"Panggung",
		Vector3.new(34, 2, 10),
		o * CFrame.new(0, 1, -d / 2 + 5),
		rgb(120, 82, 54),
		Enum.Material.WoodPlanks
	)
	P(
		f,
		"TangggaPanggung",
		Vector3.new(6, 1, 2),
		o * CFrame.new(-12, 0.5, -d / 2 + 11),
		rgb(120, 82, 54),
		Enum.Material.WoodPlanks
	)
	P(
		f,
		"TepiPanggung",
		Vector3.new(34, 0.3, 0.4),
		o * CFrame.new(0, 2.15, -d / 2 + 10.1),
		rgb(236, 196, 96),
		Enum.Material.Neon,
		false
	)
	-- tirai merah + spanduk
	for _, sx in { -1, 1 } do
		P(
			f,
			"Tirai",
			Vector3.new(8, 13, 1.2),
			o * CFrame.new(sx * 14, 8.5, -d / 2 + 0.8),
			RED,
			Enum.Material.Fabric,
			false
		)
		P(
			f,
			"TiraiLipit",
			Vector3.new(1.6, 13, 1.6),
			o * CFrame.new(sx * 9.4, 8.5, -d / 2 + 0.9),
			rgb(150, 36, 44),
			Enum.Material.Fabric,
			false
		)
	end
	P(
		f,
		"TiraiAtas",
		Vector3.new(36, 2.4, 1.4),
		o * CFrame.new(0, 13.4, -d / 2 + 0.9),
		RED,
		Enum.Material.Fabric,
		false
	)
	P(
		f,
		"LatarPanggung",
		Vector3.new(20, 9, 0.2),
		o * CFrame.new(0, 7.5, -d / 2 + 0.3),
		rgb(60, 120, 170),
		nil,
		false
	)
	sign(
		f,
		o * CFrame.new(0, 7.6, -d / 2 + 0.5) * CFrame.Angles(0, math.pi, 0),
		18,
		4,
		"AULA SERBAGUNA",
		rgb(60, 120, 170),
		WHITE
	)
	-- podium + mikrofon
	local pod = o * CFrame.new(5, 2, -d / 2 + 6)
	P(
		f,
		"Podium",
		Vector3.new(3, 3.4, 2),
		pod * CFrame.new(0, 1.7, 0),
		WOOD_DARK,
		Enum.Material.Wood
	)
	P(
		f,
		"PodiumAtas",
		Vector3.new(3.4, 0.3, 2.4),
		pod * CFrame.new(0, 3.5, 0),
		WOOD,
		Enum.Material.Wood
	)
	cylinder(
		f,
		"StandMik",
		0.2,
		2,
		pod * CFrame.new(0, 4.6, 0.2) * CFrame.Angles(0, 0, math.pi / 2),
		DARK,
		nil,
		false
	)
	ball(f, "Mikrofon", 0.5, pod * CFrame.new(0, 5.7, 0.2), DARK, nil, false)
	-- piano di sisi panggung
	local pi = o * CFrame.new(-8, 2, -d / 2 + 6)
	P(
		f,
		"PianoBadan",
		Vector3.new(7, 3, 4),
		pi * CFrame.new(0, 2, 0),
		rgb(24, 24, 28),
		Enum.Material.SmoothPlastic
	)
	P(f, "PianoTuts", Vector3.new(6.4, 0.2, 1.2), pi * CFrame.new(0, 3.6, 2.2), WHITE, nil, false)
	for k = 0, 5 do
		P(
			f,
			"TutsHitam",
			Vector3.new(0.5, 0.3, 0.7),
			pi * CFrame.new(-2.6 + k * 1, 3.75, 1.9),
			DARK,
			nil,
			false
		)
	end
	for _, sx in { -3, 3 } do
		P(f, "KakiPiano", Vector3.new(0.5, 1.4, 0.5), pi * CFrame.new(sx, 0.7, 0), DARK, nil, false)
	end
	chair(f, pi * CFrame.new(0, 0, 4.4), rgb(52, 58, 70))

	-- kursi penonton: 6 baris, dua blok dengan lorong tengah
	for r = 0, 5 do
		for i = 0, 11 do
			local x = -17.6 + i * 3.2
			if i >= 6 then
				x += 3
			end
			chair(
				f,
				o * CFrame.new(x, 0, -3 + r * 3.6) * CFrame.Angles(0, math.pi, 0),
				if (r + i) % 2 == 0 then rgb(66, 120, 196) else rgb(236, 190, 66)
			)
		end
	end
	rug(f, o * CFrame.new(0, 0, 6), 3, 28, RED, rgb(236, 196, 96))

	-- bendera kelas + papan prestasi di dinding samping
	local flags = {
		rgb(220, 60, 60),
		rgb(80, 160, 220),
		rgb(250, 190, 70),
		rgb(80, 180, 120),
		rgb(220, 90, 150),
		rgb(150, 100, 200),
	}
	for i = 0, 11 do
		P(
			f,
			"Bendera",
			Vector3.new(2.2, 1.6, 0.1),
			o * CFrame.new(-24 + i * 4.4, 12.4 - math.abs(math.sin(i / 11 * math.pi)) * -0.0, 0),
			flags[i % #flags + 1],
			nil,
			false
		)
	end
	P(f, "TaliBendera", Vector3.new(50, 0.1, 0.1), o * CFrame.new(0, 13.2, 0), DARK, nil, false)
	for i = 0, 2 do
		local y = o * CFrame.new(-w / 2 + 0.25, 7, -8 + i * 8) * CFrame.Angles(0, math.pi / 2, 0)
		P(f, "PiagamBingkai", Vector3.new(5.6, 4, 0.2), y, WOOD_DARK, nil, false)
		local pl = P(f, "Piagam", Vector3.new(5, 3.4, 0.3), y, WHITE, nil, false)
		text(
			pl,
			Enum.NormalId.Front,
			({ "JUARA 1\nLOMBA MEWARNAI", "JUARA 1\nPAWAI BUDAYA", "SEKOLAH\nTERBERSIH" })[i + 1],
			rgb(160, 110, 40)
		)
	end
	sign(
		f,
		o * CFrame.new(w / 2 - 0.25, 7, -2) * CFrame.Angles(0, -math.pi / 2, 0),
		12,
		2.6,
		"PENTAS SENI KOTA",
		rgb(60, 120, 170),
		WHITE
	)
	plant(f, o * CFrame.new(-23, 0, 16))
	plant(f, o * CFrame.new(23, 0, 16))
	plant(f, o * CFrame.new(-23, 0, -4))
	plant(f, o * CFrame.new(23, 0, -4))
	f.Parent = parent
end

--------------------------------------------------------------------------
-- Bengkel
--------------------------------------------------------------------------

local function garage(parent: Instance)
	local f = Instance.new("Folder")
	f.Name = "Bengkel"
	local o = CFrame.new(186, DEPTH, 249)
	local w, d, h = 34, 28, 12
	local orange = rgb(240, 120, 30)
	room(f, o, w, d, h, rgb(112, 116, 124), rgb(230, 232, 236), 3, 2, Enum.Material.Concrete)
	doors(f, o, d, "bengkel", CFrame.new(186, 4.2, 234.8), Vector3.new(14, 6.5, 1))
	-- lajur keselamatan kuning-hitam
	for i = 0, 13 do
		P(
			f,
			"LajurKeselamatan",
			Vector3.new(1.4, 0.1, 1.4),
			o * CFrame.new(-w / 2 + 2 + i * 2.4, 0.05, d / 2 - 2),
			if i % 2 == 0 then rgb(250, 210, 40) else DARK,
			nil,
			false
		)
	end
	P(
		f,
		"KotakKerja",
		Vector3.new(16, 0.1, 12),
		o * CFrame.new(-4, 0.05, -1),
		rgb(250, 210, 40),
		nil,
		false
	)
	P(
		f,
		"LantaiKerja",
		Vector3.new(15, 0.14, 11),
		o * CFrame.new(-4, 0.07, -1),
		rgb(92, 96, 104),
		Enum.Material.Concrete,
		false
	)

	-- mobil kecil di atas lift
	local lift = o * CFrame.new(-4, 0, -1)
	for _, sx in { -1, 1 } do
		P(
			f,
			"TiangLift",
			Vector3.new(1.2, 9, 1.2),
			lift * CFrame.new(sx * 6.6, 4.5, 0),
			rgb(250, 210, 40),
			Enum.Material.Metal
		)
		P(
			f,
			"RelLift",
			Vector3.new(2.2, 0.6, 11),
			lift * CFrame.new(sx * 4.4, 3.2, 0),
			METAL,
			Enum.Material.Metal
		)
	end
	local car = lift * CFrame.new(0, 3.5, 0)
	P(f, "BadanMobil", Vector3.new(7, 2, 10.6), car * CFrame.new(0, 1.8, 0), rgb(220, 50, 56))
	P(f, "KabinMobil", Vector3.new(6, 1.8, 5.2), car * CFrame.new(0, 3.7, 0.4), rgb(236, 60, 66))
	local win = P(
		f,
		"KacaMobil",
		Vector3.new(6.2, 1.2, 4.6),
		car * CFrame.new(0, 3.8, 0.4),
		rgb(170, 216, 255),
		Enum.Material.Glass,
		false
	)
	win.Transparency = 0.4
	for _, sx in { -3.6, 3.6 } do
		for _, sz in { -3.4, 3.4 } do
			cylinder(f, "RodaMobil", 2.4, 1, car * CFrame.new(sx, 1.2, sz), DARK, nil, false)
			cylinder(
				f,
				"VelgMobil",
				1.2,
				1.1,
				car * CFrame.new(sx, 1.2, sz),
				METAL,
				Enum.Material.Metal,
				false
			)
		end
	end
	for _, sx in { -2.4, 2.4 } do
		P(
			f,
			"LampuDepan",
			Vector3.new(1.2, 0.8, 0.3),
			car * CFrame.new(sx, 2, -5.4),
			rgb(255, 244, 200),
			Enum.Material.Neon,
			false
		)
	end

	-- papan perkakas + meja kerja di dinding utara
	local peg = P(
		f,
		"PapanPerkakas",
		Vector3.new(18, 7, 0.4),
		o * CFrame.new(0, 7, -d / 2 + 0.2),
		rgb(176, 138, 96),
		Enum.Material.WoodPlanks,
		false
	)
	peg.Name = "PapanPerkakas"
	local tools =
		{ rgb(220, 60, 60), rgb(80, 150, 220), rgb(250, 190, 70), rgb(80, 180, 120), METAL }
	for i = 0, 8 do
		local c = tools[i % #tools + 1]
		P(
			f,
			"Perkakas",
			Vector3.new(0.6, 3 + (i % 3) * 0.8, 0.3),
			o * CFrame.new(-7.6 + i * 1.9, 7 + ((i % 2) - 0.5) * 1.6, -d / 2 + 0.55),
			c,
			nil,
			false
		)
		P(
			f,
			"KepalaPerkakas",
			Vector3.new(1.4, 0.7, 0.3),
			o
				* CFrame.new(
					-7.6 + i * 1.9,
					8.6 + ((i % 2) - 0.5) * 1.6 + (i % 3) * 0.3,
					-d / 2 + 0.55
				),
			METAL,
			Enum.Material.Metal,
			false
		)
	end
	local bench = o * CFrame.new(0, 0, -d / 2 + 2.6)
	P(
		f,
		"MejaKerja",
		Vector3.new(18, 3.2, 3),
		bench * CFrame.new(0, 1.6, 0),
		rgb(120, 90, 60),
		Enum.Material.Wood
	)
	P(
		f,
		"AtasMejaKerja",
		Vector3.new(18.4, 0.4, 3.4),
		bench * CFrame.new(0, 3.4, 0),
		rgb(150, 150, 156),
		Enum.Material.Metal
	)
	P(f, "KotakPerkakas", Vector3.new(4, 2.2, 2), bench * CFrame.new(-5, 4.6, 0), RED)
	P(
		f,
		"GagangKotak",
		Vector3.new(2.4, 0.3, 0.3),
		bench * CFrame.new(-5, 5.9, 0),
		DARK,
		nil,
		false
	)
	P(
		f,
		"Ragum",
		Vector3.new(1.4, 1.4, 1.4),
		bench * CFrame.new(5, 4.3, 0),
		rgb(60, 66, 76),
		Enum.Material.Metal,
		false
	)

	-- tumpukan ban + rak oli
	for i = 0, 2 do
		cylinder(
			f,
			"Ban",
			4,
			1.4,
			o * CFrame.new(-w / 2 + 3, 0.7 + i * 1.4, 2) * CFrame.Angles(0, 0, math.pi / 2),
			rgb(34, 34, 38),
			Enum.Material.Rubber
		)
	end
	for i = 0, 1 do
		cylinder(
			f,
			"Ban",
			4,
			1.4,
			o * CFrame.new(-w / 2 + 3, 0.7 + i * 1.4, 7) * CFrame.Angles(0, 0, math.pi / 2),
			rgb(34, 34, 38),
			Enum.Material.Rubber
		)
	end
	local shelf = o * CFrame.new(w / 2 - 1.2, 0, -2) * CFrame.Angles(0, -math.pi / 2, 0)
	for lv = 0, 2 do
		P(
			f,
			"RakOli",
			Vector3.new(14, 0.3, 1.8),
			shelf * CFrame.new(0, 2 + lv * 2.8, 0),
			rgb(120, 126, 136),
			Enum.Material.Metal
		)
		for k = 0, 5 do
			local c = ({ rgb(250, 210, 40), rgb(220, 60, 60), rgb(80, 150, 220) })[(k + lv) % 3 + 1]
			cylinder(
				f,
				"KalengOli",
				1.3,
				1.6,
				shelf
					* CFrame.new(-5.6 + k * 2.2, 2.9 + lv * 2.8, 0)
					* CFrame.Angles(0, 0, math.pi / 2),
				c,
				nil,
				false
			)
		end
	end
	P(
		f,
		"TiangRakOli",
		Vector3.new(0.3, 8.6, 0.3),
		shelf * CFrame.new(-6.8, 4.3, 0.8),
		rgb(120, 126, 136),
		Enum.Material.Metal,
		false
	)
	P(
		f,
		"TiangRakOli",
		Vector3.new(0.3, 8.6, 0.3),
		shelf * CFrame.new(6.8, 4.3, 0.8),
		rgb(120, 126, 136),
		Enum.Material.Metal,
		false
	)
	-- drum oli + kompresor
	for i = 0, 1 do
		cylinder(
			f,
			"DrumOli",
			2.8,
			4,
			o * CFrame.new(w / 2 - 3 - i * 3.2, 2, 9.4) * CFrame.Angles(0, 0, math.pi / 2),
			if i == 0 then rgb(60, 110, 190) else rgb(190, 60, 60),
			Enum.Material.Metal
		)
	end
	cylinder(
		f,
		"TabungKompresor",
		2,
		3.6,
		o
			* CFrame.new(w / 2 - 12, 1.8, 11)
			* CFrame.Angles(math.pi / 2, 0, 0)
			* CFrame.Angles(0, 0, math.pi / 2)
			* CFrame.Angles(0, math.pi / 2, 0),
		orange,
		nil,
		true
	).Size =
		Vector3.new(3.6, 2.4, 2.4)
	-- papan nama
	sign(
		f,
		o * CFrame.new(0, 10, -d / 2 + 0.4) * CFrame.Angles(0, math.pi, 0),
		14,
		2.2,
		"BENGKEL KOTA",
		orange,
		WHITE
	)
	sign(
		f,
		o * CFrame.new(-w / 2 + 0.25, 7.5, -4) * CFrame.Angles(0, math.pi / 2, 0),
		9,
		2.2,
		"KESELAMATAN DULU!",
		rgb(250, 210, 40),
		DARK
	)
	sign(
		f,
		o * CFrame.new(w / 2 - 0.25, 7.5, 6) * CFrame.Angles(0, -math.pi / 2, 0),
		9,
		2.2,
		"GANTI OLI & BAN",
		rgb(60, 110, 190),
		WHITE
	)
	f.Parent = parent
end

local BUILDERS = {
	library,
	cinema,
	postOffice,
	hall,
	garage,
}

return function()
	local map = workspace:WaitForChild("Map")
	local old = map:FindFirstChild("InteriorKota")
	if old then
		old:Destroy()
	end
	local root = Instance.new("Folder")
	root.Name = "InteriorKota"
	for _, build in BUILDERS do
		build(root)
	end
	root.Parent = map
	return root
end
