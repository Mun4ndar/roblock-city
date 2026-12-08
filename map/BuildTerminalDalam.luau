--!strict
--[[
	ROBLOCK CITY: isi gedung terminal bandara yang bisa dimasuki langsung (tanpa portal).

	Mesh terminal (ServerStorage.AsetBandara.TerminalMentah 86787191804754, tools/bangun_terminal.py) kini punya
	bukaan kaca: depan tengah (x -7.65..7.65) dan belakang di x +-68.87 (lebar 15.3). Builder ini:
	  - membuang kotak tabrakan "Badan" lama (gedung padat) dan menggantinya dengan dinding kaca tak terlihat,
	    tiang, meja check-in, bangku;
	  - memasang pintu kaca geser otomatis (tag AutoDoor + atribut SlideX, ShopDoorService);
	  - mengisi dalam terminal: sekat kaca pemeriksaan keamanan, kios berdinding kaca, papan jadwal,
	    papan maskapai di meja check-in, antrean, umbul-umbul, spanduk, taman miniatur pesawat, area bermain anak,
	    lounge, kantin, tanaman, kursi (Seat bernama "Kursi" untuk pemain dan NPC PlaceNpcConfig);
	  - mematikan portal lama ke ruang terminal terpisah (Interiors.Bandara + InteriorGedung.TerminalModern
	    dipindah ke ServerStorage.CadanganPeta).
	Hasil: Workspace.Map.Airport.BandaraBaru.TerminalDalam. Aman dijalankan ulang.
	Koordinat: lx/lz = offset dari pusat terminal (-975, 464); depan (jalan) = -Z, belakang (apron) = +Z.
]]

local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local CX, CZ = -975, 464
local FLOOR = 1.6 -- permukaan lantai mesh (tabrakan Teras di 1.8)
local M = Enum.Material
local rgb = Color3.fromRGB

local WHITE = rgb(245, 247, 250)
local GLASS = rgb(170, 215, 240)
local METAL = rgb(170, 178, 190)
local DARK = rgb(44, 50, 62)
local NAVY = rgb(30, 70, 140)

type Opts = {
	t: number?,
	solid: boolean?,
	query: boolean?,
	shadow: boolean?,
	class: string?,
	shape: Enum.PartType?,
}

local function W(lx: number, y: number, lz: number): CFrame
	return CFrame.new(CX + lx, y, CZ + lz)
end

local function part(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3?,
	mat: Enum.Material?,
	o: Opts?
): BasePart
	local opts: Opts = o or {}
	local p: BasePart
	if opts.class == "Seat" then
		p = Instance.new("Seat")
	elseif opts.class == "Wedge" then
		p = Instance.new("WedgePart")
	else
		local pp = Instance.new("Part")
		if opts.shape then
			pp.Shape = opts.shape
		end
		p = pp
	end
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color or WHITE
	p.Material = mat or M.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Transparency = opts.t or 0
	p.CanCollide = if opts.solid == nil then true else opts.solid
	p.CanQuery = if opts.query == nil then p.CanCollide else opts.query
	p.CanTouch = opts.class == "Seat"
	p.CastShadow = if opts.shadow == nil then false else opts.shadow
	p.Parent = parent
	return p
end

local function deco(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3?,
	mat: Enum.Material?
): BasePart
	return part(parent, name, size, cf, color, mat, { solid = false })
end

local function label(
	p: BasePart,
	text: string,
	face: Enum.NormalId,
	color: Color3,
	bg: Color3?,
	font: Enum.Font?
): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0.6
	gui.Parent = p
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = if bg then 0 else 1
	t.BackgroundColor3 = bg or Color3.new(0, 0, 0)
	t.BorderSizePixel = 0
	t.Text = text
	t.TextColor3 = color
	t.TextScaled = true
	t.Font = font or Enum.Font.GothamBold
	t.Parent = gui
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.04, 0)
	pad.PaddingRight = UDim.new(0.04, 0)
	pad.PaddingTop = UDim.new(0.1, 0)
	pad.PaddingBottom = UDim.new(0.1, 0)
	pad.Parent = t
	return t
end

-- papan tipis bertulisan; menghadap -Z (yaw 0) atau arah lain lewat yaw
local function sign(
	parent: Instance,
	name: string,
	lx: number,
	y: number,
	lz: number,
	w: number,
	h: number,
	text: string,
	bg: Color3,
	fg: Color3,
	yaw: number?
): BasePart
	local p =
		deco(parent, name, Vector3.new(w, h, 0.2), W(lx, y, lz) * CFrame.Angles(0, yaw or 0, 0), bg)
	label(p, text, Enum.NormalId.Front, fg)
	return p
end

-- pijakan tak terlihat (bisa di-raycast, tidak bertabrakan): NPC penjaga di balik meja tinggi berdiri lebih tinggi
local function standPad(parent: Instance, lx: number, lz: number, h: number)
	part(parent, "PijakanPetugas", Vector3.new(3, h, 1.6), W(lx, FLOOR + h / 2, lz), WHITE, nil, {
		t = 1,
		solid = false,
		query = true,
	})
end

local function folder(parent: Instance, name: string): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

-- ---------------------------------------------------------------- dinding kaca (sekat)
local function glassWall(
	parent: Instance,
	x0: number,
	x1: number,
	lz: number,
	h: number,
	alongZ: boolean?
)
	local len = math.abs(x1 - x0)
	local mid = (x0 + x1) / 2
	local function at(y: number): CFrame
		if alongZ then
			return W(lz, y, mid)
		end
		return W(mid, y, lz)
	end
	local sz = if alongZ then Vector3.new(0.25, h, len) else Vector3.new(len, h, 0.25)
	part(parent, "DindingKaca", sz, at(FLOOR + h / 2), GLASS, M.Glass, { t = 0.62, query = false })
	local rail = if alongZ then Vector3.new(0.4, 0.35, len) else Vector3.new(len, 0.35, 0.4)
	deco(parent, "ListAtas", rail, at(FLOOR + h + 0.17), METAL, M.Metal)
	local kick = if alongZ then Vector3.new(0.35, 0.5, len) else Vector3.new(len, 0.5, 0.35)
	deco(parent, "ListBawah", kick, at(FLOOR + 0.25), METAL, M.Metal)
	local posts = math.max(1, math.floor(len / 6))
	for i = 0, posts do
		local k = x0 + (x1 - x0) * i / posts
		local cf = if alongZ then W(lz, FLOOR + h / 2, k) else W(k, FLOOR + h / 2, lz)
		deco(parent, "TiangKaca", Vector3.new(0.3, h, 0.3), cf, METAL, M.Metal)
	end
end

-- ---------------------------------------------------------------- pintu kaca geser
-- pintu ganda di bidang lz, lebar 15.3; daun bergeser ke samping di balik panel kaca tetap.
local function slidingDoor(parent: Instance, name: string, lx: number, lz: number, inward: number)
	local m = Instance.new("Model")
	m.Name = name
	m:SetAttribute("Radius", 13)
	m.Parent = parent
	local leafW, leafH = 7.6, 9.6
	local z = lz + inward * 0.55
	for _, side in { -1, 1 } do
		local cx = lx + side * leafW / 2
		local hinge = part(
			m,
			"Engsel" .. (if side < 0 then "Kiri" else "Kanan"),
			Vector3.new(0.2, 0.2, 0.2),
			W(cx, FLOOR + leafH / 2, z),
			METAL,
			nil,
			{ t = 1, solid = false }
		)
		hinge:SetAttribute("SlideX", side * 7.2)
		local function piece(
			nm: string,
			size: Vector3,
			off: Vector3,
			col: Color3,
			mat: Enum.Material,
			t: number?
		)
			local p = part(
				m,
				nm,
				size,
				W(cx + off.X, FLOOR + off.Y, z + off.Z),
				col,
				mat,
				{ solid = false, t = t }
			)
			p.Anchored = false
			local wd = Instance.new("WeldConstraint")
			wd.Part0 = hinge
			wd.Part1 = p
			wd.Parent = p
		end
		piece(
			"Daun",
			Vector3.new(leafW - 0.1, leafH - 0.2, 0.12),
			Vector3.new(0, leafH / 2, 0),
			GLASS,
			M.Glass,
			0.55
		)
		piece(
			"BingkaiAtas",
			Vector3.new(leafW, 0.3, 0.22),
			Vector3.new(0, leafH - 0.15, 0),
			METAL,
			M.Metal
		)
		piece(
			"BingkaiBawah",
			Vector3.new(leafW, 0.5, 0.22),
			Vector3.new(0, 0.25, 0),
			METAL,
			M.Metal
		)
		piece(
			"BingkaiTepi",
			Vector3.new(0.25, leafH, 0.22),
			Vector3.new(-side * (leafW / 2 - 0.12), leafH / 2, 0),
			METAL,
			M.Metal
		)
		piece(
			"BingkaiLuar",
			Vector3.new(0.25, leafH, 0.22),
			Vector3.new(side * (leafW / 2 - 0.12), leafH / 2, 0),
			METAL,
			M.Metal
		)
		piece(
			"Stiker",
			Vector3.new(3, 0.35, 0.14),
			Vector3.new(0, 4.6, 0),
			rgb(255, 200, 60),
			M.SmoothPlastic
		)
	end
	CollectionService:AddTag(m, "AutoDoor")
	-- kaca mati di atas pintu (bukaan mesh setinggi 21) + ambang + rel
	deco(
		parent,
		"KacaAtasPintu",
		Vector3.new(15.3, 11.2, 0.3),
		W(lx, FLOOR + leafH + 0.6 + 5.6, lz),
		GLASS,
		M.Glass
	).Transparency =
		0.45
	deco(
		parent,
		"RelPintu",
		Vector3.new(15.6, 0.7, 0.8),
		W(lx, FLOOR + leafH + 0.25, lz + inward * 0.4),
		METAL,
		M.Metal
	)
	deco(
		parent,
		"Keset",
		Vector3.new(12, 0.06, 5),
		W(lx, FLOOR + 0.03, lz + inward * 3.2),
		rgb(60, 66, 78),
		M.Fabric
	)
	deco(
		parent,
		"SensorPintu",
		Vector3.new(1.4, 0.4, 0.5),
		W(lx, FLOOR + leafH + 0.85, lz + inward * 0.6),
		DARK
	)
end

-- ---------------------------------------------------------------- perabot kecil
local function plant(parent: Instance, lx: number, lz: number, big: boolean?)
	local s = if big then 1.4 else 1
	part(
		parent,
		"Pot",
		Vector3.new(2.2 * s, 2 * s, 2.2 * s),
		W(lx, FLOOR + s, lz),
		rgb(240, 240, 235),
		M.SmoothPlastic,
		{
			shape = Enum.PartType.Cylinder,
			query = false,
		}
	).CFrame = W(
		lx,
		FLOOR + s,
		lz
	) * CFrame.Angles(0, 0, math.pi / 2)
	deco(
		parent,
		"Daun",
		Vector3.new(3.4 * s, 3.4 * s, 3.4 * s),
		W(lx, FLOOR + 2 * s + 1.4 * s, lz),
		rgb(70, 160, 80),
		M.Grass
	).Shape =
		Enum.PartType.Ball
	deco(
		parent,
		"DaunAtas",
		Vector3.new(2.2 * s, 2.2 * s, 2.2 * s),
		W(lx + 0.3, FLOOR + 2 * s + 3 * s, lz - 0.2),
		rgb(90, 180, 95),
		M.Grass
	).Shape =
		Enum.PartType.Ball
end

local function seat(
	parent: Instance,
	lx: number,
	y: number,
	lz: number,
	yaw: number,
	color: Color3?
)
	local s = part(
		parent,
		"Kursi",
		Vector3.new(1.9, 0.3, 1.9),
		W(lx, y, lz) * CFrame.Angles(0, yaw, 0),
		color or rgb(40, 90, 170),
		M.Fabric,
		{
			class = "Seat",
			query = true,
		}
	)
	if color == nil then
		s.Transparency = 1
	end
	return s
end

local function sofa(
	parent: Instance,
	lx: number,
	lz: number,
	yaw: number,
	color: Color3,
	len: number
)
	local base = W(lx, FLOOR, lz) * CFrame.Angles(0, yaw, 0)
	part(
		parent,
		"BadanSofa",
		Vector3.new(len, 1.4, 2.6),
		base * CFrame.new(0, 0.7, 0),
		color,
		M.Fabric,
		{ query = false }
	)
	deco(
		parent,
		"SandaranSofa",
		Vector3.new(len, 2, 0.6),
		base * CFrame.new(0, 2.2, 1),
		color,
		M.Fabric
	)
	deco(
		parent,
		"LenganSofa",
		Vector3.new(0.6, 1.2, 2.6),
		base * CFrame.new(-len / 2 + 0.3, 2, 0),
		color,
		M.Fabric
	)
	deco(
		parent,
		"LenganSofa",
		Vector3.new(0.6, 1.2, 2.6),
		base * CFrame.new(len / 2 - 0.3, 2, 0),
		color,
		M.Fabric
	)
	local n = math.max(1, math.floor(len / 2.2))
	for i = 1, n do
		local x = -len / 2 + (i - 0.5) * len / n
		local cf = base * CFrame.new(x, 1.55, -0.2)
		local s = part(
			parent,
			"Kursi",
			Vector3.new(1.8, 0.3, 1.8),
			cf,
			color,
			M.Fabric,
			{ class = "Seat", query = true }
		)
		s.Transparency = 1
	end
end

local function suitcase(parent: Instance, lx: number, lz: number, color: Color3, yaw: number?)
	local cf = W(lx, FLOOR + 1.2, lz) * CFrame.Angles(0, yaw or 0, 0)
	deco(parent, "Koper", Vector3.new(1.5, 2.4, 0.9), cf, color)
	deco(parent, "GagangKoper", Vector3.new(0.8, 0.5, 0.15), cf * CFrame.new(0, 1.45, 0), DARK)
end

-- ---------------------------------------------------------------- kios berdinding kaca
type Kiosk = { lx: number, name: string, color: Color3, goods: { Color3 } }

local function kiosk(parent: Instance, k: Kiosk)
	local f = folder(parent, "Kios")
	f:SetAttribute("Nama", k.name)
	local w, z0, z1 = 18, -37.6, -27
	local d = z1 - z0
	local zc = (z0 + z1) / 2
	deco(
		f,
		"LantaiKios",
		Vector3.new(w, 0.08, d),
		W(k.lx, FLOOR + 0.04, zc),
		k.color:Lerp(WHITE, 0.6),
		M.SmoothPlastic
	)
	glassWall(f, z0, z1, k.lx - w / 2, 8.4, true)
	glassWall(f, z0, z1, k.lx + w / 2, 8.4, true)
	glassWall(f, k.lx - w / 2, k.lx - 3, z1, 8.4)
	glassWall(f, k.lx + 3, k.lx + w / 2, z1, 8.4)
	-- papan nama di atas pintu kios
	local board =
		deco(f, "PapanKios", Vector3.new(w + 0.6, 1.8, 0.5), W(k.lx, FLOOR + 9.5, z1), k.color)
	label(board, k.name, Enum.NormalId.Back, WHITE)
	deco(f, "AtapKios", Vector3.new(w + 0.6, 0.3, d), W(k.lx, FLOOR + 8.75, zc), WHITE)
	-- meja kasir + rak barang
	part(
		f,
		"MejaKios",
		Vector3.new(8, 3.4, 2),
		W(k.lx - 3, FLOOR + 1.7, -32),
		k.color,
		M.SmoothPlastic,
		{ query = false }
	)
	deco(f, "AtasMejaKios", Vector3.new(8.4, 0.25, 2.4), W(k.lx - 3, FLOOR + 3.5, -32), WHITE)
	deco(f, "MesinKasir", Vector3.new(1.2, 0.9, 1), W(k.lx - 5, FLOOR + 4.05, -32), DARK)
	standPad(f, k.lx - 3, -34.4, 1)
	for r = 0, 1 do
		local rx = k.lx + 4.5
		local rz = -35.6 + r * 4.6
		part(
			f,
			"Rak",
			Vector3.new(6, 5.6, 1.4),
			W(rx, FLOOR + 2.8, rz),
			rgb(236, 230, 220),
			M.Wood,
			{ query = false }
		)
		for shelf = 0, 2 do
			for i = 0, 3 do
				local col = k.goods[(i + shelf + r) % #k.goods + 1]
				deco(
					f,
					"Barang",
					Vector3.new(1.1, 1, 1),
					W(rx - 2.25 + i * 1.5, FLOOR + 1.3 + shelf * 1.7, rz - 0.75),
					col
				)
			end
		end
	end
end

-- ---------------------------------------------------------------- utama
return function(): number
	local map = Workspace:FindFirstChild("Map")
	local airport = map and map:FindFirstChild("Airport")
	local bandara = airport and airport:FindFirstChild("BandaraBaru")
	local terminal = bandara and bandara:FindFirstChild("TerminalModern")
	if bandara == nil or terminal == nil then
		warn("[BuildTerminalDalam] Map.Airport.BandaraBaru.TerminalModern tidak ada")
		return 0
	end
	local backup = ServerStorage:FindFirstChild("CadanganPeta") or Instance.new("Folder")
	backup.Name = "CadanganPeta"
	backup.Parent = ServerStorage

	-- gedung padat lama -> cadangan; portal lama ke ruang terminal terpisah -> cadangan
	local solid = terminal:FindFirstChild("Tabrakan")
	local body = solid and solid:FindFirstChild("Badan")
	if body then
		local old = backup:FindFirstChild("TerminalBadanLama")
		if old then
			old:Destroy()
		end
		body.Name = "TerminalBadanLama"
		body.Parent = backup
	end
	local oldRooms = {
		{ map:FindFirstChild("Interiors"), "Bandara", "InteriorBandaraLama" },
		{ map:FindFirstChild("InteriorGedung"), "TerminalModern", "InteriorTerminalModernLama" },
	}
	for _, entry in oldRooms do
		local holder = entry[1] :: Instance?
		local room = holder and holder:FindFirstChild(entry[2] :: string)
		if room then
			local old = backup:FindFirstChild(entry[3] :: string)
			if old then
				old:Destroy()
			end
			for _, d in room:GetDescendants() do
				if CollectionService:HasTag(d, "Portal") then
					CollectionService:RemoveTag(d, "Portal")
				end
			end
			room.Name = entry[3] :: string
			room.Parent = backup
		end
	end

	local existing = bandara:FindFirstChild("TerminalDalam")
	if existing then
		existing:Destroy()
	end
	local root = Instance.new("Folder")
	root.Name = "TerminalDalam"

	-- ------------------------------------------------ tabrakan: dinding luar, tiang, meja, bangku
	local col = folder(root, "Tabrakan")
	local function wall(x0: number, x1: number, lz: number)
		part(
			col,
			"DindingLuar",
			Vector3.new(x1 - x0, 22, 1),
			W((x0 + x1) / 2, FLOOR + 11, lz),
			WHITE,
			nil,
			{
				t = 1,
				query = false,
			}
		)
	end
	wall(-177, -7.65, -38)
	wall(7.65, 177, -38)
	wall(-177, -76.52, 38)
	wall(-61.22, 61.22, 38)
	wall(76.52, 177, 38)
	for _, sx in { -1, 1 } do
		part(
			col,
			"DindingUjung",
			Vector3.new(1, 22, 77),
			W(sx * 177, FLOOR + 11, 0),
			WHITE,
			nil,
			{ t = 1, query = false }
		)
	end
	for k = -8, 8 do
		for _, sz in { -20, 20 } do
			part(
				col,
				"Tiang",
				Vector3.new(22, 1.8, 1.8),
				W(k * 21.5, FLOOR + 11, sz) * CFrame.Angles(0, 0, math.pi / 2),
				WHITE,
				nil,
				{
					t = 1,
					shape = Enum.PartType.Cylinder,
					query = false,
				}
			)
		end
	end
	local COUNTERS = { -132, -80, -28, 28, 80, 132 }
	for _, cx in COUNTERS do
		-- hanya separuh depan meja: petugas berdiri di belakangnya (di dalam badan meja mesh)
		part(
			col,
			"MejaCheckIn",
			Vector3.new(30, 2.4, 1.7),
			W(cx, FLOOR + 1.2, -3.25),
			WHITE,
			nil,
			{ t = 1, query = false }
		)
		for _, ex in { -1, 1 } do
			part(
				col,
				"UjungMeja",
				Vector3.new(1, 2.4, 4.2),
				W(cx + ex * 14.5, FLOOR + 1.2, -2),
				WHITE,
				nil,
				{ t = 1, query = false }
			)
		end
	end
	local seats = folder(root, "KursiTunggu")
	for bx = -150, 150, 50 do
		part(
			col,
			"Bangku",
			Vector3.new(22, 1.4, 2.4),
			W(bx, FLOOR + 0.7, 26),
			WHITE,
			nil,
			{ t = 1, query = false }
		)
		for i = 0, 7 do
			local x = bx - 9.6 + i * 2.75
			seat(seats, x, 3.05, 25.2, 0)
			seat(seats, x, 3.05, 26.8, math.pi)
		end
	end

	-- ------------------------------------------------ pintu kaca geser
	local doors = folder(root, "Pintu")
	slidingDoor(doors, "PintuMasukDepan", 0, -38, 1)
	slidingDoor(doors, "PintuGerbangBarat", -68.87, 38, -1)
	slidingDoor(doors, "PintuGerbangTimur", 68.87, 38, -1)
	sign(doors, "TandaMasuk", 0, FLOOR + 10.6, -38.4, 7, 0.9, "PINTU MASUK", NAVY, WHITE)
	sign(
		doors,
		"TandaGerbangBarat",
		-68.87,
		FLOOR + 10.6,
		37.4,
		9,
		1.1,
		"✈ GATE 1 · GATE 2",
		NAVY,
		rgb(255, 214, 80)
	)
	sign(
		doors,
		"TandaGerbangTimur",
		68.87,
		FLOOR + 10.6,
		37.4,
		9,
		1.1,
		"✈ GATE 3 · GATE 4",
		NAVY,
		rgb(255, 214, 80)
	)

	-- ------------------------------------------------ sekat kaca pemeriksaan keamanan (lz 8)
	local sec = folder(root, "SekatKeamanan")
	glassWall(sec, -176, -8, 8, 8.4)
	glassWall(sec, 8, 176, 8, 8.4)
	local secSign =
		deco(sec, "PapanKeamanan", Vector3.new(16, 1.6, 0.3), W(0, FLOOR + 10.4, 8), NAVY)
	label(secSign, "🛂 PEMERIKSAAN KEAMANAN", Enum.NormalId.Front, WHITE)
	label(secSign, "🛄 RUANG TUNGGU KEBERANGKATAN", Enum.NormalId.Back, WHITE)
	-- gerbang detektor logam
	for _, sx in { -5.4, -1.6 } do
		part(
			sec,
			"TiangDetektor",
			Vector3.new(0.7, 7.4, 1.3),
			W(sx, FLOOR + 3.7, 8),
			rgb(220, 224, 230),
			M.SmoothPlastic,
			{
				query = false,
			}
		)
	end
	deco(
		sec,
		"AtasDetektor",
		Vector3.new(4.5, 0.9, 1.3),
		W(-3.5, FLOOR + 7.85, 8),
		rgb(220, 224, 230)
	)
	deco(
		sec,
		"LampuDetektor",
		Vector3.new(0.5, 0.4, 0.3),
		W(-3.5, FLOOR + 7.85, 7.3),
		rgb(80, 220, 120),
		M.Neon
	)
	-- mesin x-ray dengan ban berjalan
	part(
		sec,
		"MesinXray",
		Vector3.new(3, 3.6, 5),
		W(4, FLOOR + 1.8, 8),
		rgb(200, 205, 214),
		M.SmoothPlastic,
		{ query = false }
	)
	deco(sec, "TerowonganXray", Vector3.new(2.2, 1.4, 5.1), W(4, FLOOR + 1.6, 8), DARK)
	deco(
		sec,
		"BanBerjalan",
		Vector3.new(2.2, 0.3, 9),
		W(4, FLOOR + 1.05, 8),
		rgb(40, 40, 46),
		M.Rubber
	)
	deco(
		sec,
		"LayarXray",
		Vector3.new(1.6, 1.2, 0.2),
		W(6.2, FLOOR + 4.6, 5.2) * CFrame.Angles(0, math.pi * 0.85, 0),
		rgb(60, 140, 220),
		M.Neon
	)
	deco(sec, "NampanXray", Vector3.new(1.8, 0.25, 1.4), W(4, FLOOR + 1.3, 3.9), rgb(110, 120, 140))

	-- ------------------------------------------------ meja check-in: papan maskapai + antrean
	local ck = folder(root, "CheckIn")
	local AIRLINES = {
		{ "SINGA AIR", rgb(200, 40, 40) },
		{ "AWAN AIR", rgb(30, 90, 190) },
		{ "GARUDI", rgb(20, 110, 140) },
		{ "CITILINKU", rgb(120, 180, 40) },
		{ "PELANGI AIR", rgb(150, 70, 190) },
		{ "BATIQ AIR", rgb(180, 30, 60) },
	}
	for i, cx in COUNTERS do
		local a = AIRLINES[i]
		local board =
			deco(ck, "PapanMaskapai", Vector3.new(25, 3.6, 0.1), W(cx, 0.4 + 7.5, -0.56), a[2])
		label(board, "✈ " .. a[1] .. "  ·  CHECK-IN " .. i, Enum.NormalId.Front, WHITE).AutoLocalize =
			false
		-- pijakan tak terlihat: NPC petugas (PlaceNpcConfig) berdiri lebih tinggi supaya badannya terlihat di atas meja
		part(
			ck,
			"PijakanPetugas",
			Vector3.new(4, 1.3, 1.2),
			W(cx, FLOOR + 0.65, -1.4),
			WHITE,
			nil,
			{
				t = 1,
				solid = false,
				query = true,
			}
		)
		for _, row in { -7, -11 } do
			for _, ox in { -8, 0, 8 } do
				deco(
					ck,
					"TiangAntre",
					Vector3.new(0.35, 3, 0.35),
					W(cx + ox, FLOOR + 1.5, row),
					METAL,
					M.Metal
				)
				deco(
					ck,
					"KakiAntre",
					Vector3.new(1.1, 0.15, 1.1),
					W(cx + ox, FLOOR + 0.08, row),
					METAL,
					M.Metal
				)
			end
			for _, ox in { -4, 4 } do
				deco(
					ck,
					"SabukAntre",
					Vector3.new(7.6, 0.3, 0.08),
					W(cx + ox, FLOOR + 2.6, row),
					a[2],
					M.Fabric
				)
			end
		end
		suitcase(ck, cx - 11, -9, rgb(240, 120, 90), 0.3)
		suitcase(ck, cx + 11.5, -6, rgb(80, 170, 220), -0.2)
	end

	-- ------------------------------------------------ papan jadwal keberangkatan (gantung)
	local fids = folder(root, "PapanJadwal")
	local board =
		deco(fids, "LayarJadwal", Vector3.new(22, 6, 0.6), W(0, FLOOR + 14, -8), rgb(16, 22, 36))
	deco(fids, "TaliGantung", Vector3.new(0.2, 5, 0.2), W(-9, FLOOR + 19.5, -8), METAL, M.Metal)
	deco(fids, "TaliGantung", Vector3.new(0.2, 5, 0.2), W(9, FLOOR + 19.5, -8), METAL, M.Metal)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.LightInfluence = 0
	gui.Brightness = 1.2
	gui.AutoLocalize = false -- nama maskapai & kota karangan jangan diterjemahkan
	gui.Parent = board
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = gui
	local rows = {
		{ "🛫 KEBERANGKATAN", rgb(255, 214, 80) },
		{ "AW 123   KOTA AWAN      GATE 2   NAIK PESAWAT", rgb(120, 230, 140) },
		{ "SG 210   PULAU PELANGI  GATE 1   TEPAT WAKTU", WHITE },
		{ "GD 088   KOTA BAMBU     GATE 3   TEPAT WAKTU", WHITE },
		{ "CL 315   GUNUNG MADU    GATE 4   CHECK-IN", WHITE },
		{ "BQ 707   TELUK CERIA    GATE 1   15:30", WHITE },
	}
	for i, r in rows do
		local t = Instance.new("TextLabel")
		t.LayoutOrder = i
		t.Size = UDim2.new(1, 0, 1 / #rows, 0)
		t.BackgroundTransparency = 1
		t.Text = r[1]
		t.TextColor3 = r[2]
		t.TextScaled = true
		t.Font = if i == 1 then Enum.Font.GothamBold else Enum.Font.Code
		t.TextXAlignment = if i == 1 then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
		t.Parent = gui
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0.03, 0)
		pad.PaddingTop = UDim.new(0.1, 0)
		pad.PaddingBottom = UDim.new(0.1, 0)
		pad.Parent = t
	end

	-- ------------------------------------------------ spanduk + umbul-umbul (meriah)
	local fest = folder(root, "Meriah")
	local welcome = sign(
		fest,
		"SpandukSelamatDatang",
		0,
		FLOOR + 17.6,
		-33,
		46,
		3,
		"✈ SELAMAT DATANG DI ROBLOCK CITY! ✈",
		rgb(230, 60, 60),
		WHITE
	)
	label(welcome, "TERIMA KASIH SUDAH BERKUNJUNG! 👋", Enum.NormalId.Back, WHITE)
	sign(
		fest,
		"SpandukSelamatJalan",
		0,
		FLOOR + 17.6,
		33,
		46,
		3,
		"SELAMAT JALAN, SAMPAI JUMPA LAGI! 👋",
		rgb(30, 90, 190),
		WHITE
	)
	local FLAG_COLORS = {
		rgb(230, 50, 50),
		WHITE,
		rgb(255, 200, 40),
		rgb(60, 170, 90),
		rgb(60, 130, 230),
		rgb(240, 120, 180),
	}
	for ri, lz in { -24, -12, 15, 30 } do
		deco(fest, "TaliBendera", Vector3.new(346, 0.12, 0.12), W(0, 19.2, lz), rgb(120, 120, 120))
		local n = 0
		for x = -170, 170, 5 do
			n += 1
			local c = FLAG_COLORS[(n + ri) % #FLAG_COLORS + 1]
			local sag = 0.6 * math.cos((x % 21.5) / 21.5 * math.pi * 2)
			deco(
				fest,
				"Bendera",
				Vector3.new(1.4, 1.8, 0.06),
				W(x, 18.2 + sag * 0.3, lz),
				c,
				M.Fabric
			)
		end
	end

	-- ------------------------------------------------ taman bunga melingkari tiang tengah + miniatur pesawat gantung
	local mini = folder(root, "TamanMiniatur")
	part(
		mini,
		"BakTaman",
		Vector3.new(1.2, 7, 7),
		W(0, FLOOR + 0.6, -20) * CFrame.Angles(0, 0, math.pi / 2),
		rgb(225, 225, 230),
		M.SmoothPlastic,
		{
			shape = Enum.PartType.Cylinder,
		}
	)
	deco(
		mini,
		"Rumput",
		Vector3.new(0.2, 6.4, 6.4),
		W(0, FLOOR + 1.25, -20) * CFrame.Angles(0, 0, math.pi / 2),
		rgb(80, 170, 80),
		M.Grass
	).Shape =
		Enum.PartType.Cylinder
	for i = 0, 9 do
		local a = i / 10 * math.pi * 2
		local c = FLAG_COLORS[i % #FLAG_COLORS + 1]
		deco(
			mini,
			"Bunga",
			Vector3.new(0.8, 0.8, 0.8),
			W(math.cos(a) * 2.4, FLOOR + 1.7, -20 + math.sin(a) * 2.4),
			c
		).Shape =
			Enum.PartType.Ball
	end
	local plane = W(10.75, FLOOR + 13.5, -29) * CFrame.Angles(0, math.rad(20), math.rad(-6))
	for _, ox in { -3, 3 } do
		deco(
			mini,
			"TaliMiniatur",
			Vector3.new(0.08, 7, 0.08),
			(plane * CFrame.new(ox, 0, 0)) * CFrame.new(0, 3.6, 0),
			METAL,
			M.Metal
		)
	end
	deco(mini, "BadanMiniatur", Vector3.new(12, 1.8, 1.8), plane, WHITE).Shape =
		Enum.PartType.Cylinder
	deco(mini, "HidungMiniatur", Vector3.new(1.8, 1.8, 1.8), plane * CFrame.new(6, 0, 0), WHITE).Shape =
		Enum.PartType.Ball
	deco(
		mini,
		"SayapMiniatur",
		Vector3.new(2.6, 0.22, 12),
		plane * CFrame.new(0.4, -0.3, 0),
		rgb(30, 90, 190)
	)
	deco(
		mini,
		"EkorMiniatur",
		Vector3.new(1.8, 2.6, 0.22),
		plane * CFrame.new(-5.3, 1.3, 0),
		rgb(230, 60, 60)
	)
	deco(
		mini,
		"EkorDatar",
		Vector3.new(1.4, 0.2, 4.2),
		plane * CFrame.new(-5.3, 0.2, 0),
		rgb(30, 90, 190)
	)
	deco(
		mini,
		"GarisMiniatur",
		Vector3.new(10, 0.3, 1.86),
		plane * CFrame.new(0, -0.2, 0),
		rgb(40, 190, 200)
	)

	-- ------------------------------------------------ kios kaca sepanjang kaca depan
	local shops = folder(root, "KiosKaca")
	local KIOSKS: { Kiosk } = {
		{
			lx = -110,
			name = "☕ KOPI AWAN",
			color = rgb(120, 80, 50),
			goods = { rgb(240, 220, 190), rgb(150, 100, 60), WHITE },
		},
		{
			lx = -45,
			name = "🎁 OLEH-OLEH NUSANTARA",
			color = rgb(200, 90, 40),
			goods = { rgb(240, 180, 60), rgb(200, 60, 60), rgb(110, 170, 80) },
		},
		{
			lx = 45,
			name = "🧸 TOKO MAINAN CERIA",
			color = rgb(230, 90, 150),
			goods = { rgb(80, 170, 240), rgb(255, 210, 60), rgb(240, 110, 160) },
		},
		{
			lx = 110,
			name = "🛒 MINIMARKET KILAT",
			color = rgb(40, 150, 90),
			goods = { rgb(240, 80, 70), rgb(70, 140, 230), rgb(250, 210, 70) },
		},
	}
	for _, k in KIOSKS do
		kiosk(shops, k)
	end

	-- ------------------------------------------------ area bermain anak (barat, aula depan)
	local kids = folder(root, "AreaAnak")
	for ix = 0, 5 do
		for iz = 0, 5 do
			local c = FLAG_COLORS[(ix + iz) % #FLAG_COLORS + 1]
			deco(
				kids,
				"MatEmpuk",
				Vector3.new(4, 0.2, 4),
				W(-171 + ix * 4, FLOOR + 0.1, -35 + iz * 4),
				c:Lerp(WHITE, 0.25),
				M.Fabric
			)
		end
	end
	glassWall(kids, -173, -149, -13, 3.2)
	glassWall(kids, -37.5, -18, -149, 3.2, true)
	sign(
		kids,
		"PapanAreaAnak",
		-161,
		FLOOR + 6.5,
		-13.2,
		12,
		1.6,
		"🧒 AREA BERMAIN ANAK",
		rgb(255, 170, 40),
		WHITE,
		math.pi
	)
	deco(
		kids,
		"TiangPapanAnak",
		Vector3.new(0.3, 3.5, 0.3),
		W(-166, FLOOR + 4.2, -13.2),
		METAL,
		M.Metal
	)
	deco(
		kids,
		"TiangPapanAnak",
		Vector3.new(0.3, 3.5, 0.3),
		W(-156, FLOOR + 4.2, -13.2),
		METAL,
		M.Metal
	)
	-- perosotan kecil
	for i = 0, 3 do
		part(
			kids,
			"TanggaPerosotan",
			Vector3.new(3, 0.8 * (i + 1), 1.2),
			W(-166, FLOOR + 0.4 * (i + 1), -33 + i * 1.2),
			rgb(255, 200, 40),
			M.Plastic
		)
	end
	part(
		kids,
		"PuncakPerosotan",
		Vector3.new(3, 3.2, 2.4),
		W(-166, FLOOR + 1.6, -27.6),
		rgb(60, 140, 230),
		M.Plastic
	)
	part(
		kids,
		"Perosotan",
		Vector3.new(2.6, 0.3, 7),
		W(-166, FLOOR + 1.6, -23.4) * CFrame.Angles(math.rad(-25), 0, 0),
		rgb(240, 80, 80),
		M.Plastic
	)
	-- kolam bola
	for _, wz in { -33.5, -26.5 } do
		part(
			kids,
			"DindingKolamBola",
			Vector3.new(8, 1.6, 0.5),
			W(-156, FLOOR + 0.8, wz),
			rgb(80, 200, 220),
			M.Plastic
		)
	end
	for _, wx in { -160, -152 } do
		part(
			kids,
			"DindingKolamBola",
			Vector3.new(0.5, 1.6, 7),
			W(wx, FLOOR + 0.8, -30),
			rgb(80, 200, 220),
			M.Plastic
		)
	end
	local rnd = Random.new(7)
	for i = 1, 36 do
		local c = FLAG_COLORS[i % #FLAG_COLORS + 1]
		local b = deco(
			kids,
			"Bola",
			Vector3.new(0.9, 0.9, 0.9),
			W(
				-159.3 + rnd:NextNumber() * 6.6,
				FLOOR + 0.5 + rnd:NextNumber() * 0.7,
				-33 + rnd:NextNumber() * 6
			),
			c,
			M.Plastic
		)
		b.Shape = Enum.PartType.Ball
	end

	-- ------------------------------------------------ ruang santai (timur, aula depan)
	local lounge = folder(root, "RuangSantai")
	sofa(lounge, 162, -34, math.pi, rgb(60, 110, 190), 8)
	sofa(lounge, 162, -20, 0, rgb(60, 110, 190), 8)
	part(
		lounge,
		"MejaSantai",
		Vector3.new(5, 1.4, 2.4),
		W(162, FLOOR + 0.7, -27),
		rgb(150, 110, 70),
		M.Wood,
		{ query = false }
	)
	for i, c in { rgb(230, 60, 60), rgb(40, 150, 220) } do
		local vx = 150.5 + (i - 1) * 3.2
		part(
			lounge,
			"MesinMinuman",
			Vector3.new(2.8, 6.4, 2),
			W(vx, FLOOR + 3.2, -36.4),
			c,
			M.SmoothPlastic,
			{ query = false }
		)
		deco(
			lounge,
			"KacaMesin",
			Vector3.new(1.8, 3.6, 0.1),
			W(vx - 0.3, FLOOR + 4, -35.38),
			rgb(200, 230, 250),
			M.Glass
		).Transparency =
			0.3
	end
	sign(
		lounge,
		"PapanSantai",
		162,
		FLOOR + 7.4,
		-36.9,
		10,
		1.4,
		"🛋️ RUANG SANTAI · 🔌 ISI DAYA HP",
		rgb(60, 110, 190),
		WHITE
	)

	-- ------------------------------------------------ ruang tunggu: lounge kaca (barat) + kantin kaca (timur)
	local air = folder(root, "RuangTunggu")
	glassWall(air, -176, -150, 13, 8.4)
	glassWall(air, -140, -124, 13, 8.4)
	glassWall(air, 13, 37.5, -124, 8.4, true)
	sign(
		air,
		"PapanLounge",
		-145,
		FLOOR + 9.6,
		12.8,
		14,
		1.6,
		"⭐ LOUNGE PENUMPANG",
		rgb(200, 160, 40),
		WHITE
	)
	-- bangku mesh (lx -150) ada di dalam lounge; sofa di dinding belakang
	sofa(air, -168, 34.5, 0, rgb(170, 60, 70), 10)
	sofa(air, -132, 34.5, 0, rgb(170, 60, 70), 10)
	deco(
		air,
		"KarpetLounge",
		Vector3.new(50, 0.06, 23),
		W(-150, FLOOR + 0.03, 25.5),
		rgb(150, 60, 70),
		M.Fabric
	)
	local tv = deco(
		air,
		"TvLounge",
		Vector3.new(8, 4.5, 0.3),
		W(-175.8, FLOOR + 7, 26) * CFrame.Angles(0, -math.pi / 2, 0),
		rgb(20, 24, 30)
	)
	label(tv, "📺 SELAMAT MENIKMATI PERJALANAN", Enum.NormalId.Front, rgb(150, 210, 255))

	glassWall(air, 150, 176, 13, 8.4)
	glassWall(air, 124, 140, 13, 8.4)
	glassWall(air, 13, 37.5, 124, 8.4, true)
	sign(
		air,
		"PapanKantin",
		145,
		FLOOR + 9.6,
		12.8,
		14,
		1.6,
		"🍜 KANTIN BANDARA",
		rgb(220, 100, 40),
		WHITE
	)
	part(
		air,
		"MejaKantin",
		Vector3.new(12, 3.4, 2.4),
		W(162, FLOOR + 1.7, 35),
		rgb(220, 100, 40),
		M.SmoothPlastic,
		{ query = false }
	)
	deco(air, "AtasMejaKantin", Vector3.new(12.4, 0.25, 2.8), W(162, FLOOR + 3.5, 35), WHITE)
	standPad(air, 162, 37, 1)
	sign(
		air,
		"MenuKantin",
		162,
		FLOOR + 8,
		37.3,
		10,
		2.4,
		"NASI GORENG · MIE AYAM · ES TEH",
		rgb(40, 40, 46),
		rgb(255, 220, 120)
	)
	-- bangku mesh (lx 150, lz 26) ada di dalam kantin; meja makan di sekitarnya
	for i, pos in
		{ Vector2.new(130, 19), Vector2.new(158, 19), Vector2.new(170, 19), Vector2.new(132, 32) }
	do
		local tcol = if i % 2 == 0 then rgb(250, 200, 60) else rgb(80, 170, 220)
		part(
			air,
			"MejaMakan",
			Vector3.new(3.2, 0.3, 3.2),
			W(pos.X, FLOOR + 2.6, pos.Y),
			WHITE,
			M.SmoothPlastic,
			{ query = false }
		)
		part(
			air,
			"KakiMeja",
			Vector3.new(0.5, 2.5, 0.5),
			W(pos.X, FLOOR + 1.25, pos.Y),
			METAL,
			M.Metal,
			{ query = false }
		)
		for _, off in { Vector2.new(0, -2.6), Vector2.new(0, 2.6) } do
			local yaw = if off.Y < 0 then math.pi else 0
			deco(
				air,
				"Bangku",
				Vector3.new(1.8, 1.4, 1.8),
				W(pos.X + off.X, FLOOR + 0.7, pos.Y + off.Y),
				tcol,
				M.Plastic
			)
			seat(air, pos.X + off.X, FLOOR + 1.55, pos.Y + off.Y, yaw)
		end
	end

	-- meja gerbang (boarding) di samping pintu ke apron
	for _, g in { { -68.87, "GATE 1 · 2  ✈ AWAN AIR" }, { 68.87, "GATE 3 · 4" } } do
		local gx = g[1] :: number
		part(
			air,
			"MejaGerbang",
			Vector3.new(6, 3.4, 2),
			W(gx + 12, FLOOR + 1.7, 33),
			NAVY,
			M.SmoothPlastic,
			{ query = false }
		)
		deco(
			air,
			"AtasMejaGerbang",
			Vector3.new(6.4, 0.25, 2.4),
			W(gx + 12, FLOOR + 3.5, 33),
			WHITE
		)
		standPad(air, gx + 12, 35.2, 1)
		sign(
			air,
			"LayarGerbang",
			gx + 12,
			FLOOR + 6.6,
			34.4,
			6,
			1.6,
			g[2] :: string,
			rgb(16, 22, 36),
			rgb(255, 214, 80)
		)
	end

	-- ------------------------------------------------ tanaman
	local green = folder(root, "Tanaman")
	for _, x in { -80, -20, 20, 80, -140, 140 } do
		plant(green, x, -36.4, true)
	end
	for _, x in { -100, -40, 40, 100 } do
		plant(green, x, 36.4)
	end
	for _, x in { -12, 12 } do
		plant(green, x, 9.6)
		plant(green, x, 6.4)
	end

	root.Parent = bandara
	return #root:GetDescendants()
end
