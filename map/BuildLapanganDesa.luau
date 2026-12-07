--!nocheck
--[[
	ROBLOCK CITY: Lapangan Terbang Desa -> Workspace.Map.Countryside.LapanganTerbangDesa.
	Landasan rumput kecil untuk pesawat kecil pekerjaan Pilot, di tanah kosong pedesaan barat Pertanian
	(x -1470..-1390, z 220..680, rata di y 0, tanpa bangunan). Landasan membujur utara-selatan (sumbu Z).
	Isi: landasan tanah berumput + garis putih, ujung bernomor, patok tepi, kantong angin, gubuk loket desa,
	hanggar terbuka, pagar kayu, lampu tepi (tag NightLight), papan nama.
	Papan "PESAWAT PILOT" dan titik muncul pesawat diatur PlaneConfig (HANGAR_POSITION / SPAWN).
	Aman dijalankan ulang. Pakai: require(ServerStorage.MapBuilders.BuildLapanganDesa)()
]]

local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local rgb = Color3.fromRGB
local M = Enum.Material

local CX = -1430 -- garis tengah landasan
local Z0, Z1 = 225, 670 -- ujung selatan / utara
local WIDTH = 30
local TOP = 0.4 -- permukaan landasan (sama dengan PlaneConfig.GROUND_Y)

return function()
	local countryside = Workspace.Map:FindFirstChild("Countryside")
	local old = countryside:FindFirstChild("LapanganTerbangDesa")
	if old then
		old:Destroy()
	end
	local root = Instance.new("Model")
	root.Name = "LapanganTerbangDesa"

	local function part(parent, name, size, cf, color, material, props)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.Size = size
		p.CFrame = cf
		p.Color = color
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
	local function folder(name)
		local f = Instance.new("Folder")
		f.Name = name
		f.Parent = root
		return f
	end
	local function sign(p, face, text, color, ppS)
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = ppS or 30
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = color or Color3.new(1, 1, 1)
		label.Text = text
		label.Parent = gui
		gui.Parent = p
		return label
	end

	-- Landasan ---------------------------------------------------------------
	local strip = folder("Landasan")
	local length = Z1 - Z0
	local mid = (Z0 + Z1) / 2
	-- bahu rumput tua lalu jalur tanah padat di tengah
	part(
		strip,
		"Bahu",
		Vector3.new(WIDTH + 10, 0.3, length + 10),
		CFrame.new(CX, TOP - 0.2, mid),
		rgb(96, 140, 70),
		M.Grass
	)
	part(
		strip,
		"Landasan",
		Vector3.new(WIDTH, 0.4, length),
		CFrame.new(CX, TOP - 0.2, mid),
		rgb(176, 150, 108),
		M.Ground
	)
	-- garis tengah putus-putus
	for z = Z0 + 40, Z1 - 40, 24 do
		part(
			strip,
			"GarisTengah",
			Vector3.new(0.8, 0.05, 10),
			CFrame.new(CX, TOP + 0.02, z),
			rgb(245, 245, 240)
		)
	end
	-- ambang dan nomor landasan di kedua ujung
	for _, e in { { Z0 + 6, 0, "02" }, { Z1 - 6, math.pi, "20" } } do
		for i = -3, 3 do
			if i ~= 0 then
				part(
					strip,
					"Ambang",
					Vector3.new(1.6, 0.05, 10),
					CFrame.new(CX + i * 3.4, TOP + 0.02, e[1]),
					rgb(245, 245, 240)
				)
			end
		end
		local num = part(
			strip,
			"Nomor",
			Vector3.new(10, 0.05, 7),
			CFrame.new(CX, TOP + 0.03, e[1] + (if e[2] == 0 then 14 else -14))
				* CFrame.Angles(0, e[2], 0),
			rgb(176, 150, 108),
			M.Ground,
			{ Transparency = 1 }
		)
		sign(num, Enum.NormalId.Top, e[3], rgb(245, 245, 240), 20)
	end
	-- patok tepi putih-oranye + lampu kecil
	local lamps = folder("LampuTepi")
	for z = Z0, Z1, 40 do
		for _, side in { -1, 1 } do
			local x = CX + side * (WIDTH / 2 + 2)
			part(lamps, "Patok", Vector3.new(1, 1.2, 1), CFrame.new(x, 0.6, z), rgb(245, 245, 240))
			local bulb = part(
				lamps,
				"Lampu",
				Vector3.new(0.7, 0.5, 0.7),
				CFrame.new(x, 1.45, z),
				rgb(255, 196, 80),
				M.Neon
			)
			CollectionService:AddTag(bulb, "NightLight")
		end
	end

	-- Kantong angin ----------------------------------------------------------
	local sock = folder("KantongAngin")
	local base = CFrame.new(CX + 30, 0, Z0 + 120)
	part(
		sock,
		"Tiang",
		Vector3.new(0.6, 16, 0.6),
		base * CFrame.new(0, 8, 0),
		rgb(220, 220, 225),
		M.Metal
	)
	for i = 0, 3 do
		local c = if i % 2 == 0 then rgb(255, 120, 30) else rgb(250, 250, 250)
		part(
			sock,
			"Kain",
			Vector3.new(1.6 - i * 0.25, 1.6 - i * 0.25, 1.6),
			base * CFrame.new(0, 15.3 - i * 0.12, 1 + i * 1.6),
			c,
			M.Fabric
		)
	end

	-- Gubuk loket desa (sisi timur landasan) ----------------------------------
	local hut = folder("Loket")
	local hb = CFrame.new(CX + 42, 0, Z0 + 70) * CFrame.Angles(0, math.pi / 2, 0) -- depan menghadap landasan (barat)
	local wood, wall = rgb(150, 104, 62), rgb(246, 236, 210)
	part(
		hut,
		"Lantai",
		Vector3.new(20, 1, 14),
		hb * CFrame.new(0, 0.5, 0),
		rgb(120, 84, 52),
		M.WoodPlanks
	)
	part(
		hut,
		"DindingBelakang",
		Vector3.new(20, 9, 0.6),
		hb * CFrame.new(0, 5.5, 6.7),
		wall,
		M.Plaster
	)
	part(
		hut,
		"DindingKiri",
		Vector3.new(0.6, 9, 14),
		hb * CFrame.new(-9.7, 5.5, 0),
		wall,
		M.Plaster
	)
	part(
		hut,
		"DindingKanan",
		Vector3.new(0.6, 9, 14),
		hb * CFrame.new(9.7, 5.5, 0),
		wall,
		M.Plaster
	)
	part(hut, "Meja", Vector3.new(12, 3.4, 2), hb * CFrame.new(0, 2.7, -3), wood, M.WoodPlanks)
	for _, x in { -9.5, 9.5 } do
		part(
			hut,
			"TiangDepan",
			Vector3.new(0.8, 9, 0.8),
			hb * CFrame.new(x, 5.5, -6.6),
			wood,
			M.Wood
		)
	end
	local roofA = part(
		hut,
		"Atap",
		Vector3.new(23, 0.6, 9),
		hb * CFrame.new(0, 11.4, -3.4) * CFrame.Angles(math.rad(-22), 0, 0),
		rgb(190, 72, 52),
		M.Slate
	)
	local roofB = part(
		hut,
		"Atap",
		Vector3.new(23, 0.6, 9),
		hb * CFrame.new(0, 11.4, 3.4) * CFrame.Angles(math.rad(22), 0, 0),
		rgb(190, 72, 52),
		M.Slate
	)
	roofA.CastShadow, roofB.CastShadow = true, true
	local board = part(
		hut,
		"PapanNama",
		Vector3.new(14, 2.6, 0.4),
		hb * CFrame.new(0, 9.6, -7.2),
		rgb(40, 70, 130)
	)
	sign(board, Enum.NormalId.Front, "LAPANGAN TERBANG DESA", nil, 30)
	sign(board, Enum.NormalId.Back, "LAPANGAN TERBANG DESA", nil, 30)
	part(hut, "Bangku", Vector3.new(8, 0.6, 2), hb * CFrame.new(0, 1.9, -9.5), wood, M.WoodPlanks)
	local lamp = part(
		hut,
		"LampuGubuk",
		Vector3.new(1, 0.4, 1),
		hb * CFrame.new(0, 10.2, 0),
		rgb(255, 220, 150),
		M.Neon
	)
	local light = Instance.new("PointLight")
	light.Brightness = 0.3
	light.Range = 18
	light.Color = rgb(255, 214, 160)
	light.Parent = lamp
	CollectionService:AddTag(lamp, "NightLight")

	-- Hanggar terbuka (atap melengkung sederhana) ------------------------------
	local hangar = folder("Hanggar")
	local gb = CFrame.new(CX + 44, 0, Z0 + 150) * CFrame.Angles(0, math.pi / 2, 0)
	part(
		hangar,
		"Lantai",
		Vector3.new(34, 0.4, 30),
		gb * CFrame.new(0, 0.2, 0),
		rgb(150, 150, 150),
		M.Concrete
	)
	for _, x in { -16, 16 } do
		for _, z in { -14, 0, 14 } do
			part(
				hangar,
				"Tiang",
				Vector3.new(1, 12, 1),
				gb * CFrame.new(x, 6, z),
				rgb(110, 116, 126),
				M.Metal
			)
		end
	end
	for i = -4, 4 do
		local a = i * math.rad(18)
		part(
			hangar,
			"Atap",
			Vector3.new(6, 0.5, 31),
			gb
				* CFrame.new(math.sin(a) * 18, 12 + math.cos(a) * 4 - 4, 0)
				* CFrame.Angles(0, 0, -a * 0.55),
			rgb(70, 120, 90),
			M.Metal
		)
	end
	local hboard = part(
		hangar,
		"Papan",
		Vector3.new(16, 2.4, 0.4),
		gb * CFrame.new(0, 13.6, -15.4),
		rgb(245, 245, 240)
	)
	sign(hboard, Enum.NormalId.Front, "HANGGAR DESA", rgb(40, 70, 130), 30)

	-- Pagar kayu di sisi timur ----------------------------------------------
	local fence = folder("Pagar")
	local fx = CX + 64
	for z = Z0, Z1, 12 do
		part(fence, "Tiang", Vector3.new(0.6, 3.4, 0.6), CFrame.new(fx, 1.7, z), wood, M.Wood)
	end
	for _, y in { 1.2, 2.6 } do
		part(
			fence,
			"Palang",
			Vector3.new(0.3, 0.4, Z1 - Z0),
			CFrame.new(fx, y, (Z0 + Z1) / 2),
			wood,
			M.Wood
		)
	end

	root.Parent = countryside
	return root
end
