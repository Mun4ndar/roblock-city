--[[
	ROBLOCK CITY: interior gedung besar yang tadinya kotak tertutup: 10 Apartemen (lobi), 11 gedung
	kantor/menara + Hotel Downtown (lobi), Pusat Bisnis (pujasera), Terminal Bandara Modern (aula
	check-in), dan Kantor Damkar.

	Sama seperti map/BuildInteriors.luau: ruang dibangun tepat DI ATAS bangunan (y = 2000) dan dimasuki
	lewat portal (PortalService). Perabot sofa/kursi/meja/rak/tanaman/lukisan memakai model Blender
	yang sudah ada di ReplicatedStorage.Assets.Dekor (katalog Tata Rumah), bukan balok.

	Pakai (Studio, mode Edit):
	  require(game.ServerStorage.MapBuilders.BuildInteriorsGedung)()
	Hasil: Workspace.Map.InteriorGedung (dibuat ulang setiap dijalankan).

	Arah: Front part = -Z lokal. Papan di dinding utara: Angles(pi); selatan: tanpa putar; barat: -pi/2;
	timur: +pi/2 (supaya tulisan menghadap ke dalam ruangan).
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local rgb = Color3.fromRGB
local DEPTH = 2000
local WHITE = rgb(246, 248, 250)
local DARK = rgb(52, 58, 70)
local WOOD = rgb(160, 112, 70)
local WOOD_DARK = rgb(104, 70, 44)
local LAMP = rgb(255, 238, 206)
local METAL = rgb(190, 196, 204)
local PI = math.pi

local function P(parent, name, size, cf, color, material, collide)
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

local function text(part, face, label, color)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.TextColor3 = color
	l.Text = label
	l.Parent = gui
	gui.Parent = part
end

local function cylinder(parent, name, diameter, length, cf, color, material, collide)
	local p = P(parent, name, Vector3.new(length, diameter, diameter), cf, color, material, collide)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function ball(parent, name, diameter, cf, color, material, collide)
	local p =
		P(parent, name, Vector3.new(diameter, diameter, diameter), cf, color, material, collide)
	p.Shape = Enum.PartType.Ball
	return p
end

-- model Blender dari katalog Tata Rumah; depan model = +Z, alas di y = 0
local function dekor(parent, name, cf)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild("Dekor")
	local tpl = folder and folder:FindFirstChild(name)
	if tpl == nil then
		return nil
	end
	local c = tpl:Clone()
	for _, d in c:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CastShadow = false
		elseif d:IsA("LuaSourceContainer") then
			d:Destroy()
		end
	end
	c.Parent = parent
	c:PivotTo(cf)
	return c
end

local function room(parent, origin, w, d, h, floor, wall, lampsX, lampsZ, floorMaterial)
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
	local skirting =
		rgb(math.floor(wall.R * 184), math.floor(wall.G * 184), math.floor(wall.B * 184))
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

local function portal(part, id, target, label)
	part:SetAttribute("PortalId", id)
	part:SetAttribute("PortalTarget", target)
	part:SetAttribute("PortalText", label)
	CollectionService:AddTag(part, "Portal")
end

local function doors(parent, origin, d, id, outside, outsideSize)
	P(
		parent,
		"KusenPintu",
		Vector3.new(9.4, 8.6, 0.3),
		origin * CFrame.new(0, 4.3, d / 2 - 0.35),
		WOOD_DARK,
		nil,
		false
	)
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

-- papan tulisan di dinding; side N/S/W/E; pos = geser sepanjang dinding; tulisan menghadap ke dalam
local function wallSign(f, o, w, d, side, pos, y, sw, sh, label, color, tcolor)
	local cf
	if side == "N" then
		cf = CFrame.new(pos, y, -d / 2 + 0.25) * CFrame.Angles(0, PI, 0)
	elseif side == "S" then
		cf = CFrame.new(pos, y, d / 2 - 0.25)
	elseif side == "W" then
		cf = CFrame.new(-w / 2 + 0.25, y, pos) * CFrame.Angles(0, -PI / 2, 0)
	else
		cf = CFrame.new(w / 2 - 0.25, y, pos) * CFrame.Angles(0, PI / 2, 0)
	end
	local b = P(f, "Papan", Vector3.new(sw, sh, 0.3), o * cf, color, nil, false)
	text(b, Enum.NormalId.Front, label, tcolor)
	return b
end

local function chair(parent, cf, color)
	P(parent, "Kursi", Vector3.new(2.2, 0.5, 2.2), cf * CFrame.new(0, 1.5, 0), color)
	P(parent, "SandaranKursi", Vector3.new(2.2, 2.2, 0.4), cf * CFrame.new(0, 2.6, 0.9), color)
	P(parent, "KakiKursi", Vector3.new(1.6, 1.3, 1.6), cf * CFrame.new(0, 0.65, 0), DARK)
end

local function plant(f, cf)
	if dekor(f, "tanaman", cf) == nil then
		ball(f, "Daun", 3.4, cf * CFrame.new(0, 3.4, 0), rgb(70, 160, 80), nil, false)
	end
end

-- lift (hiasan): dua daun pintu baja + tombol + papan "KARYAWAN"
local function lift(f, o, d, x, accent)
	local z = -d / 2 + 0.35
	P(f, "KusenLift", Vector3.new(5.4, 8.8, 0.3), o * CFrame.new(x, 4.4, z), DARK, nil, false)
	P(
		f,
		"DaunLift",
		Vector3.new(2.3, 8, 0.3),
		o * CFrame.new(x - 1.2, 4, z + 0.2),
		METAL,
		Enum.Material.Metal,
		false
	)
	P(
		f,
		"DaunLift",
		Vector3.new(2.3, 8, 0.3),
		o * CFrame.new(x + 1.2, 4, z + 0.2),
		rgb(176, 182, 190),
		Enum.Material.Metal,
		false
	)
	P(
		f,
		"TombolLift",
		Vector3.new(0.7, 1.4, 0.2),
		o * CFrame.new(x + 3.4, 4.2, z + 0.1),
		accent,
		Enum.Material.Neon,
		false
	)
	local plate = P(
		f,
		"PlatLift",
		Vector3.new(4, 1, 0.2),
		o * CFrame.new(x, 9.2, z + 0.1) * CFrame.Angles(0, PI, 0),
		accent,
		nil,
		false
	)
	text(plate, Enum.NormalId.Front, "LIFT", WHITE)
end

local function desk(f, cf, w, accent, label)
	P(f, "BadanMeja", Vector3.new(w, 3.6, 3), cf * CFrame.new(0, 1.8, 0), accent)
	local front = P(
		f,
		"PapanMeja",
		Vector3.new(w - 1, 1.6, 0.2),
		cf * CFrame.new(0, 2, 1.55),
		WHITE,
		nil,
		false
	)
	text(front, Enum.NormalId.Back, label, accent)
	P(
		f,
		"AtasMeja",
		Vector3.new(w + 0.6, 0.4, 3.8),
		cf * CFrame.new(0, 3.8, 0),
		WOOD,
		Enum.Material.WoodPlanks
	)
	P(f, "Komputer", Vector3.new(2, 1.5, 0.3), cf * CFrame.new(-w / 4, 4.8, -0.6), DARK, nil, false)
	ball(
		f,
		"Bel",
		0.7,
		cf * CFrame.new(w / 4, 4.2, 0.2),
		rgb(240, 200, 80),
		Enum.Material.Metal,
		false
	)
	chair(f, cf * CFrame.new(0, 0, -3.6) * CFrame.Angles(0, PI, 0), accent)
end

local function lounge(f, o, cx, cz)
	dekor(f, "karpetBesar", o * CFrame.new(cx, 0, cz))
	dekor(f, "sofa3", o * CFrame.new(cx, 0, cz + 4.4) * CFrame.Angles(0, PI, 0))
	dekor(f, "kursiSantai", o * CFrame.new(cx - 5.6, 0, cz) * CFrame.Angles(0, PI / 2, 0))
	dekor(f, "kursiSantai", o * CFrame.new(cx + 5.6, 0, cz) * CFrame.Angles(0, -PI / 2, 0))
	dekor(f, "mejaKopi", o * CFrame.new(cx, 0, cz))
	dekor(f, "lampuLantai", o * CFrame.new(cx + 7.8, 0, cz + 4.4))
end

--------------------------------------------------------------------------
-- Lobi gedung kantor / menara
--------------------------------------------------------------------------

local function officeLobby(parent, c)
	local f = Instance.new("Folder")
	f.Name = c.id
	local o = CFrame.new(c.x, DEPTH, c.z)
	local w, d, h = 44, 30, 12
	local accent = c.accent
	room(f, o, w, d, h, rgb(212, 208, 200), rgb(242, 238, 230), 3, 2, Enum.Material.Marble)
	doors(f, o, d, c.id, c.entry, Vector3.new(10, 7, 1))
	P(f, "AlurLantai", Vector3.new(6, 0.1, d - 4), o * CFrame.new(0, 0.05, 0), accent, nil, false)
	-- dinding utara: papan nama gedung + dua lift
	local band = P(
		f,
		"PanelNama",
		Vector3.new(24, 6, 0.4),
		o * CFrame.new(0, 7.6, -d / 2 + 0.2),
		accent,
		nil,
		false
	)
	local nameBoard = P(
		f,
		"NamaGedung",
		Vector3.new(22, 4, 0.2),
		o * CFrame.new(0, 7.6, -d / 2 + 0.45) * CFrame.Angles(0, PI, 0),
		accent,
		nil,
		false
	)
	text(nameBoard, Enum.NormalId.Front, c.name, WHITE)
	band.Color =
		rgb(math.floor(accent.R * 200), math.floor(accent.G * 200), math.floor(accent.B * 200))
	lift(f, o, d, -15, accent)
	lift(f, o, d, 15, accent)
	desk(f, o * CFrame.new(0, 0, -5), 14, accent, "RESEPSIONIS")
	-- ruang tunggu di timur
	lounge(f, o, 14, 6)
	-- papan daftar lantai di barat
	wallSign(f, o, w, d, "W", -2, 6.5, 8, 6, c.floors, accent, WHITE)
	wallSign(f, o, w, d, "W", 9, 5.5, 6, 2, "TOILET & MUSHOLA", rgb(60, 120, 170), WHITE)
	wallSign(f, o, w, d, "E", -8, 5.5, 8, 2.4, "LANTAI ATAS: KARYAWAN", rgb(250, 190, 70), DARK)
	dekor(f, "lukisan", o * CFrame.new(w / 2 - 0.2, 6, -8) * CFrame.Angles(0, -PI / 2, 0))
	for _, p in
		{
			Vector3.new(-20, 0, -12),
			Vector3.new(20, 0, -12),
			Vector3.new(-20, 0, 12),
			Vector3.new(20, 0, 12),
		}
	do
		plant(f, o * CFrame.new(p))
	end
	f.Parent = parent
end

--------------------------------------------------------------------------
-- Lobi apartemen
--------------------------------------------------------------------------

local function apartmentLobby(parent, c)
	local f = Instance.new("Folder")
	f.Name = c.id
	local o = CFrame.new(c.x, DEPTH, c.z)
	local w, d, h = 38, 28, 11
	local accent = c.accent
	room(f, o, w, d, h, rgb(176, 130, 90), rgb(244, 236, 224), 3, 2, Enum.Material.WoodPlanks)
	doors(f, o, d, c.id, c.entry, Vector3.new(10, 7, 1))
	local nameBoard = wallSign(f, o, w, d, "N", 0, 8, 20, 3.4, c.name, accent, WHITE)
	nameBoard.Name = "NamaApartemen"
	lift(f, o, d, -13, accent)
	lift(f, o, d, -6, accent)
	desk(f, o * CFrame.new(5, 0, -6), 10, accent, "PENJAGA")
	-- dinding timur: kotak surat penghuni 4 x 5 + papan pengumuman
	for r = 0, 3 do
		for k = 0, 4 do
			local cb = P(
				f,
				"KotakSurat",
				Vector3.new(0.5, 1.7, 2.4),
				o * CFrame.new(w / 2 - 0.45, 3 + r * 2, -9 + k * 2.8),
				(r + k) % 2 == 0 and accent or rgb(220, 224, 230),
				Enum.Material.Metal,
				false
			)
			P(
				f,
				"LubangKotak",
				Vector3.new(0.1, 0.2, 1.4),
				cb.CFrame * CFrame.new(-0.3, 0.3, 0),
				DARK,
				nil,
				false
			)
		end
	end
	wallSign(f, o, w, d, "E", -2, 11, 10, 1.6, "KOTAK SURAT", rgb(60, 120, 170), WHITE)
	-- sudut santai + rak buku mini
	dekor(f, "karpetBesar", o * CFrame.new(-8, 0, 7))
	dekor(f, "sofa2", o * CFrame.new(-8, 0, 11) * CFrame.Angles(0, PI, 0))
	dekor(f, "kursiSantai", o * CFrame.new(-13, 0, 7) * CFrame.Angles(0, PI / 2, 0))
	dekor(f, "mejaKopi", o * CFrame.new(-8, 0, 7))
	dekor(f, "rakBuku", o * CFrame.new(-17, 0, 1) * CFrame.Angles(0, -PI / 2, 0))
	dekor(f, "lampuLantai", o * CFrame.new(-4, 0, 11))
	-- pojok main anak: karpet kecil + balok mainan
	dekor(f, "karpetKecil", o * CFrame.new(10, 0, 8))
	local toys = { rgb(220, 60, 60), rgb(80, 160, 220), rgb(250, 190, 70), rgb(80, 180, 120) }
	for i, tc in toys do
		P(
			f,
			"BalokMainan",
			Vector3.new(1.2, 1.2, 1.2),
			o
				* CFrame.new(8.6 + i * 1.1, 0.7 + (i % 2) * 0.1, 8 + (i % 2) * 0.8)
				* CFrame.Angles(0, i * 0.4, 0),
			tc,
			Enum.Material.Plastic
		)
	end
	wallSign(f, o, w, d, "S", 10, 6.5, 8, 2, "SUDUT MAIN ANAK", rgb(244, 150, 180), WHITE)
	plant(f, o * CFrame.new(-17, 0, -11))
	plant(f, o * CFrame.new(17, 0, -11))
	plant(f, o * CFrame.new(17, 0, 11))
	dekor(f, "lukisan", o * CFrame.new(-w / 2 + 0.2, 6, -4) * CFrame.Angles(0, PI / 2, 0))
	f.Parent = parent
end

--------------------------------------------------------------------------
-- Pusat Bisnis: pujasera
--------------------------------------------------------------------------

local function businessCenter(parent)
	local f = Instance.new("Folder")
	f.Name = "PusatBisnis"
	local o = CFrame.new(258, DEPTH, -604)
	local w, d, h = 76, 44, 14
	room(f, o, w, d, h, rgb(206, 200, 190), rgb(240, 234, 224), 4, 3, Enum.Material.Marble)
	doors(
		f,
		o,
		d,
		"pusatBisnis",
		CFrame.new(258, 4.2, -548.4) * CFrame.Angles(0, PI, 0),
		Vector3.new(12, 7, 1)
	)
	wallSign(f, o, w, d, "N", 0, 11.5, 30, 3.2, "PUJASERA PUSAT BISNIS", rgb(40, 110, 150), WHITE)
	local stalls = {
		{ "KOPI", rgb(110, 70, 44), -27 },
		{ "ROTI & KUE", rgb(240, 170, 60), -9 },
		{ "JUS BUAH", rgb(80, 180, 110), 9 },
		{ "MIE & NASI", rgb(220, 70, 60), 27 },
	}
	for _, s in stalls do
		local sx = s[3]
		local st = o * CFrame.new(sx, 0, -d / 2 + 4)
		P(f, "KonterLapak", Vector3.new(12, 3.6, 3), st * CFrame.new(0, 1.8, 3), s[2])
		P(
			f,
			"AtasLapak",
			Vector3.new(12.6, 0.4, 3.6),
			st * CFrame.new(0, 3.8, 3),
			rgb(244, 240, 232)
		)
		P(f, "AtapLapak", Vector3.new(12.6, 0.5, 4.4), st * CFrame.new(0, 9, 2.6), s[2], nil, false)
		P(
			f,
			"TiangLapak",
			Vector3.new(0.3, 5, 0.3),
			st * CFrame.new(-6, 6.4, 4.6),
			DARK,
			nil,
			false
		)
		P(f, "TiangLapak", Vector3.new(0.3, 5, 0.3), st * CFrame.new(6, 6.4, 4.6), DARK, nil, false)
		local b = P(
			f,
			"PapanLapak",
			Vector3.new(10, 2, 0.2),
			st * CFrame.new(0, 7.6, 4.7),
			s[2],
			nil,
			false
		)
		text(b, Enum.NormalId.Back, s[1], WHITE)
		P(f, "Dapur", Vector3.new(11, 7, 2), st * CFrame.new(0, 3.5, -2.2), rgb(222, 224, 230))
		ball(f, "Hidangan", 1.4, st * CFrame.new(-3, 4.7, 3), rgb(250, 220, 150), nil, false)
		ball(f, "Hidangan", 1.4, st * CFrame.new(2, 4.7, 3), rgb(240, 130, 90), nil, false)
	end
	-- meja makan + kursi: 3 x 2 kelompok
	for ix = -1, 1 do
		for iz = 0, 1 do
			local tc = o * CFrame.new(ix * 20, 0, -1 + iz * 12)
			dekor(f, "mejaMakan", tc)
			dekor(f, "kursiMakan", tc * CFrame.new(-1.7, 0, 3.2) * CFrame.Angles(0, PI, 0))
			dekor(f, "kursiMakan", tc * CFrame.new(1.7, 0, 3.2) * CFrame.Angles(0, PI, 0))
			dekor(f, "kursiMakan", tc * CFrame.new(-1.7, 0, -3.2))
			dekor(f, "kursiMakan", tc * CFrame.new(1.7, 0, -3.2))
		end
	end
	-- ATM + meja info
	local atm = o * CFrame.new(-w / 2 + 2, 0, 8)
	P(f, "BadanATM", Vector3.new(3, 7, 2.4), atm * CFrame.new(0, 3.5, 0), rgb(40, 110, 150))
	P(
		f,
		"LayarATM",
		Vector3.new(0.2, 2, 2),
		atm * CFrame.new(1.6, 4.6, 0),
		rgb(160, 220, 250),
		Enum.Material.Neon,
		false
	)
	wallSign(f, o, w, d, "W", 14, 9, 5, 1.6, "ATM", rgb(40, 110, 150), WHITE)
	desk(f, o * CFrame.new(28, 0, 16), 10, rgb(40, 110, 150), "INFORMASI")
	dekor(f, "sofa3", o * CFrame.new(-28, 0, 17) * CFrame.Angles(0, PI, 0))
	dekor(f, "mejaKopi", o * CFrame.new(-28, 0, 13))
	for _, p in
		{
			Vector3.new(-34, 0, -18),
			Vector3.new(34, 0, -18),
			Vector3.new(34, 0, 8),
			Vector3.new(-34, 0, 17),
		}
	do
		plant(f, o * CFrame.new(p))
	end
	f.Parent = parent
end

--------------------------------------------------------------------------
-- Terminal Bandara Modern: aula check-in
--------------------------------------------------------------------------

local function terminal(parent)
	local f = Instance.new("Folder")
	f.Name = "TerminalModern"
	local o = CFrame.new(-975, DEPTH, 458)
	local w, d, h = 84, 44, 16
	room(f, o, w, d, h, rgb(184, 190, 198), rgb(238, 240, 244), 4, 3, Enum.Material.Marble)
	doors(f, o, d, "terminalModern", CFrame.new(-975, 4.2, 401.4), Vector3.new(14, 7, 1))
	local win = P(
		f,
		"JendelaBesar",
		Vector3.new(w - 8, 9, 0.2),
		o * CFrame.new(0, 8, -d / 2 + 0.1),
		rgb(170, 216, 255),
		Enum.Material.Neon,
		false
	)
	win.Name = "JendelaBesar"
	for i = 0, 6 do
		P(
			f,
			"Kusen",
			Vector3.new(0.6, 9, 0.5),
			o * CFrame.new(-36 + i * 12, 8, -d / 2 + 0.3),
			WHITE,
			nil,
			false
		)
	end
	for i = 1, 5 do
		local c = o * CFrame.new(-36 + i * 12, 0, -6)
		P(f, "KonterCheckIn", Vector3.new(7, 3.6, 2.6), c * CFrame.new(0, 1.8, 0), WHITE)
		P(
			f,
			"AtasKonter",
			Vector3.new(7.3, 0.3, 2.9),
			c * CFrame.new(0, 3.75, 0),
			rgb(40, 150, 140)
		)
		P(f, "Timbangan", Vector3.new(3, 0.6, 3), c * CFrame.new(4.8, 0.3, 0), DARK)
		local b = P(
			f,
			"PapanCheckIn",
			Vector3.new(7, 1.6, 0.3),
			c * CFrame.new(0, 8, -1),
			rgb(40, 150, 140),
			nil,
			false
		)
		text(b, Enum.NormalId.Back, "CHECK-IN " .. i, WHITE)
		P(f, "TiangPapan", Vector3.new(0.3, 4, 0.3), c * CFrame.new(0, 5.4, -1), DARK, nil, false)
	end
	local board = P(
		f,
		"PapanJadwal",
		Vector3.new(0.4, 8, 22),
		o * CFrame.new(w / 2 - 0.3, 9, 2),
		rgb(20, 24, 32),
		nil,
		false
	)
	text(
		board,
		Enum.NormalId.Left,
		"JADWAL TERBANG\nKota Awan   08.00\nPulau Pantai 09.15\nTeluk Biru   11.30\nPulau Hijau  13.45",
		rgb(255, 214, 80)
	)
	for row = 0, 2 do
		for i = 0, 8 do
			chair(
				f,
				o * CFrame.new(-26 + i * 2.8, 0, 5 + row * 5),
				if row % 2 == 0 then rgb(40, 150, 140) else rgb(250, 190, 70)
			)
		end
	end
	local cols = { rgb(230, 80, 80), rgb(70, 170, 110), rgb(250, 190, 70), rgb(150, 100, 200) }
	for i, c in cols do
		P(
			f,
			"Koper",
			Vector3.new(1.6, 2.6, 1),
			o * CFrame.new(-16 + i * 2.4, 1.3, 11 + (i % 2) * 2),
			c
		)
	end
	local cafe = o * CFrame.new(-w / 2 + 12, 0, 12)
	P(
		f,
		"KonterKafe",
		Vector3.new(12, 3.6, 3),
		cafe * CFrame.new(0, 1.8, 0),
		WOOD,
		Enum.Material.WoodPlanks
	)
	P(f, "AtasKafe", Vector3.new(12.4, 0.3, 3.4), cafe * CFrame.new(0, 3.75, 0), rgb(90, 64, 44))
	local cs = wallSign(
		f,
		o,
		w,
		d,
		"S",
		-w / 2 + 12,
		8,
		11,
		2.2,
		"KAFE TERMINAL",
		rgb(250, 190, 70),
		rgb(90, 64, 44)
	)
	cs.Name = "PapanKafe"
	dekor(f, "sofa3", o * CFrame.new(30, 0, 16) * CFrame.Angles(0, PI, 0))
	dekor(f, "mejaKopi", o * CFrame.new(30, 0, 12))
	plant(f, o * CFrame.new(-38, 0, -18))
	plant(f, o * CFrame.new(38, 0, -18))
	plant(f, o * CFrame.new(38, 0, 18))
	f.Parent = parent
end

--------------------------------------------------------------------------
-- Kantor Pemadam Kebakaran
--------------------------------------------------------------------------

local function fireOffice(parent)
	local f = Instance.new("Folder")
	f.Name = "KantorDamkar"
	local o = CFrame.new(130, DEPTH, 255)
	local w, d, h = 26, 24, 11
	local red = rgb(200, 50, 50)
	room(f, o, w, d, h, rgb(170, 172, 178), rgb(244, 238, 232), 2, 2, Enum.Material.Concrete)
	doors(f, o, d, "kantorDamkar", CFrame.new(130, 4.2, 239.4), Vector3.new(8, 6.5, 1))
	wallSign(f, o, w, d, "N", 0, 8, 14, 2.6, "POS PEMADAM KEBAKARAN", red, WHITE)
	desk(f, o * CFrame.new(0, 0, -4), 10, red, "PIKET")
	-- loker baju tugas + helm di dinding barat
	for i = 0, 3 do
		P(
			f,
			"Loker",
			Vector3.new(0.8, 6.4, 2.4),
			o * CFrame.new(-w / 2 + 0.6, 3.2, -6 + i * 3),
			rgb(190, 196, 204),
			Enum.Material.Metal
		)
		P(
			f,
			"PintuLoker",
			Vector3.new(0.1, 5.8, 2),
			o * CFrame.new(-w / 2 + 1.05, 3.2, -6 + i * 3),
			red,
			nil,
			false
		)
		ball(
			f,
			"Helm",
			1.3,
			o * CFrame.new(-w / 2 + 1.7, 7.2, -6 + i * 3),
			rgb(250, 210, 40),
			nil,
			false
		)
	end
	-- tiang peluncur + papan peta wilayah + tabung pemadam
	cylinder(
		f,
		"TiangPeluncur",
		0.5,
		11,
		o * CFrame.new(8, 5.5, -2) * CFrame.Angles(0, 0, PI / 2),
		METAL,
		Enum.Material.Metal,
		false
	).Orientation =
		Vector3.new(0, 0, 90)
	wallSign(f, o, w, d, "E", 4, 6.5, 8, 5, "PETA WILAYAH\nSIAGA 24 JAM", rgb(60, 110, 170), WHITE)
	for i = 0, 2 do
		cylinder(
			f,
			"TabungPemadam",
			1,
			3,
			o * CFrame.new(10, 1.5, 5 + i * 1.6) * CFrame.Angles(0, 0, PI / 2),
			red,
			nil,
			false
		).Orientation =
			Vector3.new(0, 0, 90)
	end
	dekor(f, "sofa2", o * CFrame.new(-5, 0, 8) * CFrame.Angles(0, PI, 0))
	dekor(f, "mejaKopi", o * CFrame.new(-5, 0, 4.4))
	plant(f, o * CFrame.new(-11, 0, 10))
	f.Parent = parent
end

--------------------------------------------------------------------------
-- Daftar bangunan
--------------------------------------------------------------------------

local function offices()
	-- id, nama, warna, tengah (x, z), pintu (Entrance) x,z, arah keluar (+1 = +Z, -1 = -Z), daftar lantai
	local data = {
		{ "menaraBiru", "MENARA BIRU", rgb(40, 100, 180), -110, -998, -110, -973, 1 },
		{ "menaraKembarA", "MENARA KEMBAR A", rgb(60, 130, 170), 200, -798, 200, -775, 1 },
		{ "menaraKembarB", "MENARA KEMBAR B", rgb(60, 130, 170), 320, -798, 320, -775, 1 },
		{ "kantorToska", "KANTOR TOSKA", rgb(30, 140, 140), 480, -798, 480, -769, 1 },
		{ "kantorTerang", "KANTOR TERANG", rgb(230, 150, 40), 10, -798, 10, -771, 1 },
		{ "menaraToska", "MENARA TOSKA", rgb(30, 140, 140), -100, -602, -100, -575, 1 },
		{ "kantorPusat", "KANTOR PUSAT", rgb(120, 70, 160), -72, -367, -72, -405, -1 },
		{ "kantorKecil", "KANTOR KECIL", rgb(80, 160, 90), 580, -798, 580, -771, 1 },
		{ "hotelDowntown", "HOTEL DOWNTOWN", rgb(170, 60, 70), 525, -994, 525, -972, 1 },
		{ "menaraRoblock", "MENARA ROBLOCK", rgb(220, 60, 60), 258, -994, 258, -965, 1 },
		{ "kantorGelap", "KANTOR GELAP", rgb(60, 70, 100), -110, -799, -110, -766, 1 },
		{ "kantorPutih", "KANTOR PUTIH", rgb(100, 140, 200), 10, -988, 10, -961, 1 },
	}
	local out = {}
	for _, r in data do
		local dir = r[8]
		local entry = CFrame.new(r[6], 4.2, r[7] + dir * 1.4)
			* (if dir > 0 then CFrame.Angles(0, PI, 0) else CFrame.new())
		table.insert(out, {
			id = r[1],
			name = r[2],
			accent = r[3],
			x = r[4],
			z = r[5],
			entry = entry,
			floors = "DAFTAR LANTAI\n1 Lobi\n2-5 Kantor\n6-9 Rapat\nAtap Taman",
		})
	end
	return out
end

local function apartments()
	-- id, nama, warna, tengah x, z, setengah kedalaman bbox, sisi depan (-1 = -Z untuk rotY 180, +1 = +Z)
	local data = {
		{ "aptSelatan", "APARTEMEN SELATAN", rgb(70, 130, 190), -262, -382, 44.5, -1 },
		{ "aptKrem", "APARTEMEN KREM", rgb(214, 170, 110), 580, -368, 34.5, -1 },
		{ "aptHijau", "APARTEMEN HIJAU", rgb(70, 160, 110), 470, -368, 34.5, -1 },
		{ "aptLaut", "APARTEMEN LAUT", rgb(60, 150, 190), -268, -994, 26.5, 1 },
		{ "aptUjung", "APARTEMEN UJUNG", rgb(150, 100, 190), 703, -994, 32.5, 1 },
		{ "aptBata", "APARTEMEN BATA", rgb(190, 90, 70), -390, -798, 34.5, 1 },
		{ "aptKuning", "APARTEMEN KUNING", rgb(240, 190, 60), 720, -798, 39.5, 1 },
		{ "aptTaman", "APARTEMEN TAMAN", rgb(90, 170, 90), -262, -602, 34.5, 1 },
		{ "aptPink", "APARTEMEN PINK", rgb(240, 130, 170), 820, -798, 39.5, 1 },
		{ "aptMint", "APARTEMEN MINT", rgb(80, 190, 170), -275, -798, 39.5, 1 },
	}
	local out = {}
	for _, r in data do
		local dir = r[7]
		local ez = r[5] + dir * (r[6] + 0.8)
		local entry = CFrame.new(r[4], 4.2, ez)
			* (if dir > 0 then CFrame.Angles(0, PI, 0) else CFrame.new())
		table.insert(
			out,
			{ id = r[1], name = r[2], accent = r[3], x = r[4], z = r[5], entry = entry }
		)
	end
	return out
end

return function()
	local map = workspace:WaitForChild("Map")
	local old = map:FindFirstChild("InteriorGedung")
	if old then
		old:Destroy()
	end
	local root = Instance.new("Folder")
	root.Name = "InteriorGedung"
	for _, c in offices() do
		officeLobby(root, c)
	end
	for _, c in apartments() do
		apartmentLobby(root, c)
	end
	businessCenter(root)
	terminal(root)
	fireOffice(root)
	root.Parent = map
	return root
end
