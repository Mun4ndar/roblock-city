--!nocheck
--[[
	ROBLOCK CITY: Pesawat AWAN AIR "Bowing 7R7" di Gerbang 2 Bandara -> Workspace.Map.Airport.BandaraBaru.Gerbang.PesawatMaskapai.
	Mesh dari Blender (tools/blender/pesawat_maskapai.py -> assets/blender/pesawat_maskapai.fbx), diimpor ke
	ServerStorage.PesawatMaskapaiMentah (insert_asset 71030455487643). Data pusat bagian + kursi: MaskapaiData.
	Isi: warna tiap bagian, tabrakan tak terlihat (lantai, dinding dengan celah pintu, plafon, sekat kokpit),
	84 kursi penumpang (Seat), kursi Kapten + Kopilot, pintu kiri depan (geser), tangga pesawat, layar kokpit,
	lampu peringatan, tanda sabuk pengaman, lampu kabin redup, tulisan kecil AWAN AIR / Bowing 7R7 / PK-RBX.
	Pesawat lama PesawatAWANAIR + Garbarata2 dipindah ke ServerStorage.CadanganPeta (bukan dihapus).
	Perilaku (terbang virtual, NPC, suara): AirlineService + AirlineController.
	Aman dijalankan ulang. Pakai: require(ServerStorage.MapBuilders.BuildPesawatMaskapai)()
]]

local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local D = require(script.Parent.MaskapaiData)

local rgb = Color3.fromRGB
local M = Enum.Material

-- hidung ke -Z (ke arah terminal), pintu di sisi -X; tanah apron y 0.39
local BASE = CFrame.new(-1020, 0.39, 590)

local TOSCA = rgb(0, 150, 150)
local NAVY = rgb(20, 45, 95)
local LOOK = {
	ShellBadan = { rgb(246, 247, 250), M.SmoothPlastic },
	ShellPerut = { rgb(200, 205, 212), M.SmoothPlastic },
	ShellGaris = { TOSCA, M.SmoothPlastic },
	ShellLivery = { TOSCA, M.SmoothPlastic },
	ShellDinding = { rgb(236, 232, 222), M.SmoothPlastic },
	Livery = { TOSCA, M.SmoothPlastic },
	-- bukan M.Glass: Glass tidak menggambar SurfaceGui/benda transparan di belakangnya (pemandangan terbang)
	Kaca = { rgb(170, 205, 225), M.SmoothPlastic, 0.72 },
	Pintu = { rgb(246, 247, 250), M.SmoothPlastic },
	Sayap = { rgb(205, 210, 218), M.Metal },
	Mesin = { rgb(240, 242, 246), M.SmoothPlastic },
	Hitam = { rgb(30, 30, 34), M.SmoothPlastic },
	Logam = { rgb(160, 166, 176), M.Metal },
	LampuMerah = { rgb(255, 40, 40), M.Neon },
	LampuHijau = { rgb(40, 230, 80), M.Neon },
	Karpet = { rgb(40, 60, 110), M.Fabric },
	Lampu = { rgb(255, 244, 220), M.Neon },
	Jok = { NAVY, M.Fabric },
	Kepala = { rgb(230, 235, 240), M.Fabric },
	Rangka = { rgb(70, 74, 82), M.Metal },
	Bagasi = { rgb(240, 240, 236), M.SmoothPlastic },
	Plafon = { rgb(246, 246, 242), M.SmoothPlastic },
	Sekat = { rgb(220, 214, 200), M.SmoothPlastic },
	Galley = { rgb(190, 194, 200), M.Metal },
	GalleyGelap = { rgb(40, 40, 46), M.SmoothPlastic },
	Toilet = { rgb(236, 236, 232), M.SmoothPlastic },
	Kokpit = { rgb(58, 62, 70), M.SmoothPlastic },
	KursiPilot = { rgb(36, 36, 40), M.Fabric },
}

local function L(x, y, z)
	return BASE * CFrame.new(x, y, z)
end

local function part(parent, name, size, cf, color, material, props)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color or rgb(200, 200, 200)
	p.Material = material or M.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if props then
		for k, v in props do
			p[k] = v
		end
	end
	p.Parent = parent
	return p
end

local function invisible(parent, name, size, cf, collide)
	return part(parent, name, size, cf, nil, nil, {
		Transparency = 1,
		CanCollide = collide ~= false,
		CanQuery = collide ~= false,
		CanTouch = false,
		CastShadow = false,
	})
end

local function folder(parent, name)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local function label(p, face, text, color, font, maxSize)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 1
	gui.Parent = p
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Text = text
	t.TextColor3 = color
	t.Font = font or Enum.Font.GothamBlack
	t.TextScaled = true
	t.Parent = gui
	if maxSize then
		local c = Instance.new("UITextSizeConstraint")
		c.MaxTextSize = maxSize
		c.Parent = t
	end
	return t
end

-- Panel instrumen: SurfaceGui berisi judul, layar angka, dan kisi tombol berlampu (tanpa interaksi).
local LIGHTS = {
	rgb(80, 220, 120), -- hijau
	rgb(255, 190, 60), -- kuning
	rgb(235, 240, 255), -- putih
	rgb(30, 34, 40), -- mati
}
local function instrumentPanel(p, face, title, display, rows, faceHeight)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Panel"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	-- kerapatan piksel dipilih supaya judul, layar, dan semua baris tombol muat di tinggi muka panel
	local needed = 8 + 18 + (if display then 22 else 0) + #rows * 26
	gui.PixelsPerStud = needed / faceHeight
	gui.LightInfluence = 0.25
	gui.Brightness = 1
	gui.Parent = p
	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = rgb(38, 42, 50)
	bg.BorderSizePixel = 0
	bg.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 4)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = bg
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 4)
	pad.PaddingLeft = UDim.new(0, 6)
	pad.PaddingRight = UDim.new(0, 6)
	pad.Parent = bg
	local head = Instance.new("TextLabel")
	head.LayoutOrder = 0
	head.Size = UDim2.new(1, 0, 0, 14)
	head.BackgroundTransparency = 1
	head.Text = title
	head.TextColor3 = rgb(170, 180, 195)
	head.Font = Enum.Font.GothamBold
	head.TextScaled = true
	head.Parent = bg
	if display then
		local d = Instance.new("TextLabel")
		d.LayoutOrder = 1
		d.Size = UDim2.new(1, 0, 0, 18)
		d.BackgroundColor3 = rgb(8, 10, 12)
		d.BorderSizePixel = 0
		d.Text = display
		d.TextColor3 = rgb(255, 170, 60)
		d.Font = Enum.Font.Code
		d.TextScaled = true
		d.Parent = bg
	end
	local n = 0
	for r, labels in rows do
		local row = Instance.new("Frame")
		row.LayoutOrder = 1 + r
		row.Size = UDim2.new(1, 0, 0, 22)
		row.BackgroundTransparency = 1
		row.Parent = bg
		local grid = Instance.new("UIGridLayout")
		grid.CellSize = UDim2.new(1 / #labels, -4, 1, 0)
		grid.CellPadding = UDim2.fromOffset(4, 0)
		grid.Parent = row
		for _, text in labels do
			n += 1
			local b = Instance.new("Frame")
			b.BackgroundColor3 = rgb(70, 75, 86)
			b.BorderSizePixel = 0
			b.Parent = row
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0, 3)
			c.Parent = b
			local lamp = Instance.new("Frame")
			lamp.Size = UDim2.new(1, -6, 0, 4)
			lamp.Position = UDim2.fromOffset(3, 2)
			lamp.BorderSizePixel = 0
			lamp.BackgroundColor3 = LIGHTS[(n * 7) % 5 + 1] or LIGHTS[4]
			lamp.Parent = b
			local t = Instance.new("TextLabel")
			t.Size = UDim2.new(1, -2, 1, -8)
			t.Position = UDim2.fromOffset(1, 7)
			t.BackgroundTransparency = 1
			t.Text = text
			t.TextColor3 = rgb(225, 230, 238)
			t.Font = Enum.Font.GothamBold
			t.TextScaled = true
			t.Parent = b
		end
	end
	return gui
end

return function()
	local gate = Workspace.Map.Airport.BandaraBaru.Gerbang
	local old = gate:FindFirstChild("PesawatMaskapai")
	if old then
		old:Destroy()
	end
	-- cadangkan pesawat dekorasi lama + garbarata yang menempati Gerbang 2
	local backup = ServerStorage:FindFirstChild("CadanganPeta")
		or folder(ServerStorage, "CadanganPeta")
	for _, name in { "PesawatAWANAIR", "Garbarata2" } do
		local inst = gate:FindFirstChild(name)
		if inst then
			inst.Parent = backup
		end
	end

	-- kereta bagasi hias di x -1050 menutupi kaki tangga pesawat (z 559..564): geser 12 stud ke utara
	local ground = Workspace.Map.Airport.BandaraBaru:FindFirstChild("KendaraanDarat")
	if ground then
		for _, p in ground:GetChildren() do
			if
				p:IsA("BasePart")
				and math.abs(p.Position.X + 1050) < 3
				and p.Position.Z > 530
				and p.Position.Z < 565
			then
				if p:GetAttribute("DigeserMaskapai") ~= true then
					p.CFrame -= Vector3.new(0, 0, 12)
					p:SetAttribute("DigeserMaskapai", true)
				end
			end
		end
	end

	local raw = ServerStorage:FindFirstChild("PesawatMaskapaiMentah")
	assert(raw, "ServerStorage.PesawatMaskapaiMentah belum ada (insert_asset 71030455487643)")
	local meshes = {}
	for _, d in raw:GetDescendants() do
		if d:IsA("MeshPart") then
			meshes[(d.Name:gsub("^SM_Pm", ""))] = d
		end
	end

	local model = Instance.new("Model")
	model.Name = "PesawatMaskapai"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("Base", BASE)
	model:SetAttribute("CabinMin", Vector3.new(-7.9, D.FLOOR - 0.5, D.COCKPIT_Z[1] - 0.6))
	model:SetAttribute("CabinMax", Vector3.new(7.9, 19.2, D.CABIN_Z[2] + 0.5))
	model:SetAttribute("Phase", "parkir")

	local akar = invisible(model, "Akar", Vector3.new(2, 2, 2), L(0, D.ZC, 0), false)
	model.PrimaryPart = akar

	-- Badan pesawat (mesh) ----------------------------------------------------------
	local body = folder(model, "Badan")
	local door
	for key, info in D.PARTS do
		local src = meshes[key]
		if src then
			local p = src:Clone()
			p.Name = key
			p.Anchored = true
			p.CanCollide = false
			p.CanTouch = false
			p.CanQuery = key == "ShellBadan" or key == "ShellPerut"
			local look = LOOK[key]
			if look then
				p.Color = look[1]
				p.Material = look[2]
				p.Transparency = look[3] or 0
			end
			p.CastShadow = key ~= "Kaca" and key ~= "Lampu"
			p.CFrame = BASE * CFrame.new(info.center) * CFrame.Angles(0, math.pi, 0)
			p.Parent = body
			if key == "Pintu" then
				door = p
			end
		end
	end
	assert(door, "mesh Pintu tidak ada")
	door.Parent = model
	door.Name = "PintuPesawat"
	door:SetAttribute("Tutup", door.CFrame)
	-- pintu geser keluar lalu ke depan (pintu plug)
	door:SetAttribute("Buka", door.CFrame * CFrame.new(1.6, 0, 4.4))
	door.CFrame = door:GetAttribute("Buka")

	-- Tabrakan tak terlihat ----------------------------------------------------------
	local col = folder(model, "Tabrakan")
	local zA, zB = D.COCKPIT_Z[1] - 0.6, D.CABIN_Z[2] + 0.5
	local len, mid = zB - zA, (zA + zB) / 2
	local top = 19.2
	local wallH = top - D.FLOOR
	local wy = D.FLOOR + wallH / 2
	invisible(col, "Lantai", Vector3.new(16, 1, len), L(0, D.FLOOR - 0.5, mid))
	invisible(col, "Atap", Vector3.new(16, 1, len), L(0, top + 0.5, mid))
	invisible(col, "Depan", Vector3.new(16, wallH, 1), L(0, wy, zA - 0.5))
	invisible(col, "Belakang", Vector3.new(16, wallH, 1), L(0, wy, zB + 0.5))
	invisible(col, "DindingKanan", Vector3.new(1, wallH, len), L(8.4, wy, mid))
	local dF, dB = D.DOOR.zFront, D.DOOR.zBack
	invisible(col, "DindingKiriDepan", Vector3.new(1, wallH, dF - zA), L(-8.4, wy, (zA + dF) / 2))
	invisible(
		col,
		"DindingKiriBelakang",
		Vector3.new(1, wallH, zB - dB),
		L(-8.4, wy, (dB + zB) / 2)
	)
	local doorCol =
		invisible(col, "PintuTutup", Vector3.new(1, wallH, dB - dF), L(-8.4, wy, (dF + dB) / 2))
	doorCol.CanCollide = false
	-- sekat kokpit dengan lubang pintu 2.8 stud
	local cz = D.CABIN_Z[1]
	invisible(col, "SekatKiri", Vector3.new(6.5, wallH, 0.6), L(-4.65, wy, cz))
	invisible(col, "SekatKanan", Vector3.new(6.5, wallH, 0.6), L(4.65, wy, cz))
	invisible(col, "SekatAtas", Vector3.new(2.8, top - 16.6, 0.6), L(0, (top + 16.6) / 2, cz))
	-- dapur belakang & toilet tak bisa ditembus
	local toilet = D.PARTS.Toilet
	invisible(
		col,
		"Toilet",
		toilet.size * Vector3.new(1, 1, 0.9),
		L(toilet.center.X, toilet.center.Y, toilet.center.Z)
	)

	-- Kursi penumpang -------------------------------------------------------------------
	local seats = folder(model, "KursiPenumpang")
	for i, pos in D.SEATS do
		local s = Instance.new("Seat")
		s.Name = "Kursi"
		s.Size = Vector3.new(1.6, 0.4, 1.6)
		s.Transparency = 1
		s.CanCollide = false
		s.Anchored = true
		s.CFrame = L(pos.X, pos.Y - 0.2, pos.Z)
		s:SetAttribute("Nomor", i)
		s.Parent = seats
	end
	local cockpit = folder(model, "Kokpit")
	for i, pos in D.PILOT_SEATS do
		local s = Instance.new("Seat")
		s.Name = if i == 1 then "KursiKapten" else "KursiKopilot"
		s.Size = Vector3.new(1.8, 0.4, 1.8)
		s.Transparency = 1
		s.CanCollide = false
		s.Anchored = true
		s.CFrame = L(pos.X, pos.Y - 0.2, pos.Z)
		s.Parent = cockpit
	end

	-- Pintu kokpit di lubang sekat (2.8 x 7 stud, di sekat kokpit). Dibuka/tutup otomatis oleh
	-- AirlineService saat pemain mendekat; posisi Tutup/Buka disimpan di atribut.
	local doorCf = L(0, 9.2 + 3.45, D.CABIN_Z[1] + 0.28)
	local cockpitDoor = part(
		cockpit,
		"PintuKokpit",
		Vector3.new(2.8, 6.9, 0.2),
		doorCf,
		rgb(70, 78, 92),
		M.SmoothPlastic,
		{ CastShadow = false }
	)
	cockpitDoor:SetAttribute("Tutup", doorCf)
	cockpitDoor:SetAttribute("Buka", doorCf * CFrame.new(2.75, 0, 0))
	do
		local gui = Instance.new("SurfaceGui")
		gui.Name = "Tanda"
		gui.Face = Enum.NormalId.Back -- menghadap kabin
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.LightInfluence = 0.4
		gui.Parent = cockpitDoor
		local glass = Instance.new("Frame")
		glass.AnchorPoint = Vector2.new(0.5, 0)
		glass.Position = UDim2.fromScale(0.5, 0.1)
		glass.Size = UDim2.fromScale(0.3, 0.12)
		glass.BackgroundColor3 = rgb(120, 160, 190)
		glass.BorderSizePixel = 0
		glass.Parent = gui
		local sign = Instance.new("TextLabel")
		sign.AnchorPoint = Vector2.new(0.5, 0)
		sign.Position = UDim2.fromScale(0.5, 0.27)
		sign.Size = UDim2.fromScale(0.7, 0.06)
		sign.BackgroundTransparency = 1
		sign.Font = Enum.Font.GothamBlack
		sign.TextScaled = true
		sign.TextColor3 = rgb(230, 235, 245)
		sign.Text = "KOKPIT"
		sign.Parent = gui
		local handle = Instance.new("Frame")
		handle.AnchorPoint = Vector2.new(0.5, 0.5)
		handle.Position = UDim2.fromScale(0.82, 0.52)
		handle.Size = UDim2.fromScale(0.05, 0.12)
		handle.BackgroundColor3 = rgb(190, 195, 205)
		handle.BorderSizePixel = 0
		handle.Parent = gui
	end

	-- Layar kokpit (isi digambar AirlineController di client) -------------------------------
	local panelZ = -40.45
	local screens = {
		{ "LayarPFD", -3.7 },
		{ "LayarND", -2.0 },
		{ "LayarEICAS", 0 },
		{ "LayarND2", 2.0 },
		{ "LayarPFD2", 3.7 },
	}
	for _, s in screens do
		local p = part(
			cockpit,
			s[1],
			Vector3.new(1.55, 1.3, 0.06),
			L(s[2], 12.15, panelZ) * CFrame.Angles(math.rad(-12), 0, 0),
			rgb(10, 12, 16),
			M.SmoothPlastic,
			{ CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }
		)
		p:SetAttribute("Layar", true)
	end
	for i, x in { -2.6, 2.6 } do
		local w = part(
			cockpit,
			"LampuPeringatan" .. i,
			Vector3.new(1.0, 0.32, 0.08),
			L(x, 13.45, -40.75),
			rgb(60, 10, 10),
			M.SmoothPlastic,
			{ CanCollide = false, CanQuery = false, CanTouch = false }
		)
		label(w, Enum.NormalId.Back, "PULL UP", rgb(120, 40, 40), Enum.Font.GothamBlack, 30).Name =
			"Teks"
	end

	-- Panel instrumen tambahan: atas (overhead), samping kiri/kanan, konsol, pedestal, autopilot -------
	local panels = folder(cockpit, "PanelInstrumen")
	local quiet = { CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }
	local dark = rgb(38, 42, 50)
	-- panel datar (muka Top/Bottom) diputar 90 derajat supaya tulisan terbaca dari kursi pilot
	local FLAT = CFrame.Angles(0, math.rad(-90), 0)
	-- panel atas: menggantung di bawah kotak atap kokpit
	local over = part(
		panels,
		"PanelAtas",
		Vector3.new(3.4, 0.06, 4.2),
		L(0, 17.56, -38.2) * FLAT,
		dark,
		M.SmoothPlastic,
		quiet
	)
	instrumentPanel(over, Enum.NormalId.Bottom, "OVERHEAD", nil, {
		{ "BATT", "GEN 1", "APU", "GEN 2", "EXT PWR" },
		{ "HYD A", "HYD B", "FUEL L", "FUEL C", "FUEL R" },
		{ "BLEED", "PACK 1", "PACK 2", "ANTI ICE", "WIPER" },
		{ "LAND", "TAXI", "STROBE", "BEACON", "NAV" },
		{ "SEAT BELT", "NO SMOKE", "EMER", "CALL", "CABIN" },
	}, 3.4)
	for row = 0, 3 do
		for column = 0, 8 do
			part(
				panels,
				"Saklar",
				Vector3.new(0.07, 0.2, 0.07),
				L(-1.8 + column * 0.45, 17.44, -36.85 - row * 0.8)
					* CFrame.Angles(math.rad(if (row + column) % 3 == 0 then -25 else 25), 0, 0),
				rgb(205, 208, 214),
				M.Metal,
				quiet
			)
		end
	end
	-- autopilot (MCP) di muka pelindung silau
	local mcp = part(
		panels,
		"PanelAutopilot",
		Vector3.new(3.4, 0.55, 0.05),
		L(0, 13.375, -40.07),
		dark,
		M.SmoothPlastic,
		quiet
	)
	instrumentPanel(mcp, Enum.NormalId.Back, "AUTOPILOT", "SPD 250   HDG 200   ALT 33000   V/S 0", {
		{ "AP 1", "AP 2", "A/THR", "LOC", "APPR", "FD" },
	}, 0.55)
	for i = -2, 2 do
		local knob = part(
			panels,
			"Kenop",
			Vector3.new(0.12, 0.16, 0.16),
			L(i * 0.62, 13.08, -40.0) * CFrame.Angles(0, math.rad(90), 0),
			rgb(20, 22, 26),
			M.SmoothPlastic,
			quiet
		)
		knob.Shape = Enum.PartType.Cylinder
	end
	-- panel samping kiri & kanan (radio, oksigen, setir roda depan)
	for _, side in { -1, 1 } do
		local wall = part(
			panels,
			if side < 0 then "PanelSampingKiri" else "PanelSampingKanan",
			Vector3.new(0.05, 1.3, 3.0),
			L(side * 6.85, 12.9, -37.8) * CFrame.Angles(0, 0, math.rad(side * 10)),
			dark,
			M.SmoothPlastic,
			quiet
		)
		instrumentPanel(
			wall,
			if side < 0 then Enum.NormalId.Right else Enum.NormalId.Left,
			if side < 0 then "RADIO KAPTEN" else "RADIO KOPILOT",
			if side < 0 then "VHF1 118.300  ATC" else "VHF2 121.500  GND",
			{
				{ "VHF 1", "VHF 2", "HF", "INT", "PA" },
				{ "O2 MASK", "MIC", "XPDR", "7000", "IDENT" },
			},
			1.3
		)
		local console = part(
			panels,
			"PanelKonsol",
			Vector3.new(1.3, 0.04, 4.2),
			-- tulisan memanjang searah konsol, terbaca dari kursi pilot di sisi dalam
			L(side * 4.6, 11.83, -38.25) * CFrame.Angles(0, if side < 0 then 0 else math.pi, 0),
			dark,
			M.SmoothPlastic,
			quiet
		)
		instrumentPanel(console, Enum.NormalId.Top, "KONSOL", nil, {
			{ "MAP", "CHART", "LIGHT", "O2" },
			{ "TILLER", "BRAKE", "MIC", "PA" },
		}, 1.3)
		local tiller = part(
			panels,
			"SetirRodaDepan",
			Vector3.new(0.15, 0.55, 0.55),
			L(side * 4.75, 11.95, -39.7) * CFrame.Angles(0, 0, math.rad(90)),
			rgb(25, 27, 30),
			M.SmoothPlastic,
			quiet
		)
		tiller.Shape = Enum.PartType.Cylinder
	end
	-- pedestal tengah: komputer terbang + tuas flap
	local ped = part(
		panels,
		"PanelPedestal",
		Vector3.new(1.6, 0.04, 1.6),
		L(0, 11.62, -37.7) * FLAT,
		dark,
		M.SmoothPlastic,
		quiet
	)
	instrumentPanel(ped, Enum.NormalId.Top, "FMS", "RTE ROBLOCK - KOTA", {
		{ "1", "2", "3", "EXEC" },
		{ "4", "5", "6", "PROG" },
		{ "FLAP", "GEAR", "SPD BRK", "TRIM" },
	}, 1.6)
	part(
		panels,
		"TuasFlap",
		Vector3.new(0.12, 0.5, 0.12),
		L(0.6, 11.85, -39.6),
		rgb(210, 212, 216),
		M.Metal,
		quiet
	)
	part(
		panels,
		"TuasRem",
		Vector3.new(0.12, 0.5, 0.12),
		L(-0.6, 11.85, -39.6),
		rgb(30, 30, 34),
		M.SmoothPlastic,
		quiet
	)

	-- Tanda sabuk pengaman + lampu kabin redup ---------------------------------------------
	local signs = folder(model, "TandaSabuk")
	for z = D.ROW1_Z - 2, D.CABIN_Z[2] - 6, 3 * D.PITCH do
		local p = part(
			signs,
			"Tanda",
			Vector3.new(1.7, 0.5, 0.08),
			L(0, 18.25, z),
			rgb(30, 30, 34),
			M.SmoothPlastic,
			{ CanCollide = false, CanQuery = false, CanTouch = false }
		)
		local t = label(
			p,
			Enum.NormalId.Back,
			"🔒 SABUK  🚭",
			rgb(90, 90, 90),
			Enum.Font.GothamBold,
			26
		)
		t.Name = "Teks"
	end
	local lights = folder(model, "LampuKabin")
	for _, z in { -37, -26, -14, -2, 10, 22 } do
		local p = invisible(lights, "Lampu", Vector3.new(0.4, 0.4, 0.4), L(0, 18.1, z), false)
		local l = Instance.new("PointLight")
		l.Brightness = if z < -34 then 0.25 else 0.4
		l.Range = 13
		l.Color = rgb(255, 238, 214)
		l.Shadows = false
		l.Parent = p
	end

	-- Tangga pesawat di pintu kiri ------------------------------------------------------------
	local stairs = Instance.new("Model")
	stairs.Name = "TanggaPesawat"
	stairs.Parent = model
	local sz = (dF + dB) / 2
	local width = 4.0
	local x0, x1 = -9.0, -11.8 -- bordes atas
	local runLen = 16
	local yellow, grey = rgb(245, 190, 40), rgb(120, 124, 132)
	part(
		stairs,
		"Bordes",
		Vector3.new(x0 - x1, 0.4, width),
		L((x0 + x1) / 2, D.FLOOR - 0.2, sz),
		grey,
		M.DiamondPlate
	)
	local steps = 23
	for i = 1, steps do
		local t = (i - 0.5) / steps
		local x = x1 - t * runLen
		local y = D.FLOOR * (1 - t)
		part(
			stairs,
			"Anak",
			Vector3.new(runLen / steps + 0.05, 0.25, width),
			L(x, y - 0.12, sz),
			grey,
			M.DiamondPlate,
			{
				CanCollide = false,
				CanQuery = false,
			}
		)
	end
	-- jalur miring tak terlihat (turun ke arah -X)
	local slope = math.sqrt(runLen ^ 2 + D.FLOOR ^ 2)
	local ang = math.atan2(D.FLOOR, runLen)
	local rampCf = L(x1 - runLen / 2, D.FLOOR / 2, sz) * CFrame.Angles(0, 0, ang)
	invisible(stairs, "Landai", Vector3.new(slope, 0.4, width), rampCf * CFrame.new(0, -0.25, 0))
	for _, side in { -1, 1 } do
		local zz = sz + side * (width / 2 - 0.1)
		part(
			stairs,
			"Pegangan",
			Vector3.new(slope, 0.18, 0.18),
			L(x1 - runLen / 2, D.FLOOR / 2 + 3, zz) * CFrame.Angles(0, 0, ang),
			yellow,
			M.Metal,
			{
				CanCollide = false,
			}
		)
		part(
			stairs,
			"PeganganAtas",
			Vector3.new(x0 - x1, 0.18, 0.18),
			L((x0 + x1) / 2, D.FLOOR + 3, zz),
			yellow,
			M.Metal,
			{
				CanCollide = false,
			}
		)
		for k = 0, 4 do
			local t = k / 4
			part(
				stairs,
				"Tiang",
				Vector3.new(0.18, 3, 0.18),
				L(x1 - t * runLen, D.FLOOR * (1 - t) + 1.5, zz),
				yellow,
				M.Metal,
				{
					CanCollide = false,
				}
			)
		end
	end
	part(
		stairs,
		"Rangka",
		Vector3.new(runLen * 0.8, 1.2, width - 0.6),
		L(x1 - runLen * 0.55, 1.0, sz),
		yellow,
		M.SmoothPlastic,
		{
			CanCollide = false,
		}
	)
	label(
		part(
			stairs,
			"PapanTangga",
			Vector3.new(6, 0.9, 0.1),
			L(x1 - runLen * 0.55, 2.2, sz - width / 2 + 0.25),
			yellow,
			M.SmoothPlastic,
			{
				CanCollide = false,
			}
		),
		Enum.NormalId.Front,
		"AWAN AIR",
		NAVY,
		Enum.Font.GothamBlack,
		30
	)

	-- Tulisan kecil di luar badan (tidak menembus badan) ------------------------------------------
	local deco = folder(model, "Tulisan")
	local function hullText(name, side, y, zc, w, h, text, color, font)
		local dy = y - D.ZC
		local r = D.RADIUS + 0.06
		local x = math.sqrt(r * r - dy * dy) * side
		local pos = L(x, y, zc).Position
		local normal = (BASE:VectorToWorldSpace(Vector3.new(x, dy, 0))).Unit
		local cf = CFrame.lookAt(pos, pos + normal)
		local p = part(deco, name, Vector3.new(w, h, 0.05), cf, nil, nil, {
			Transparency = 1,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
		})
		label(p, Enum.NormalId.Front, text, color, font, 200)
		return p
	end
	hullText("NamaKiri", -1, 16.9, -8, 15, 1.7, "AWAN AIR", NAVY)
	hullText("NamaKanan", 1, 16.9, -8, 15, 1.7, "AWAN AIR", NAVY)
	hullText(
		"TipeKiri",
		-1,
		13.25,
		-38.5,
		4.2,
		0.6,
		"Bowing 7R7",
		rgb(90, 96, 110),
		Enum.Font.GothamBold
	)
	hullText(
		"TipeKanan",
		1,
		13.25,
		-38.5,
		4.2,
		0.6,
		"Bowing 7R7",
		rgb(90, 96, 110),
		Enum.Font.GothamBold
	)
	hullText("RegKiri", -1, 13.6, 40, 3.6, 0.7, "PK-RBX", NAVY, Enum.Font.GothamBold)
	hullText("RegKanan", 1, 13.6, 40, 3.6, 0.7, "PK-RBX", NAVY, Enum.Font.GothamBold)

	model.Parent = gate
	return model
end
