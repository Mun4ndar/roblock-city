--!nocheck
--[[
	ROBLOCK CITY: Arena Drag Race -> Workspace.Map.ArenaDrag (lahan kosong di selatan Jalan Lingkar, z 885..1010).
	Properti mesh dari Blender: tools/blender/arena_drag.py (asset 134433980487950 -> ServerStorage.ArenaDragMentah),
	satu MeshPart per bahan bernama <Prop>_<Bahan>, titik asal tiap properti = <Prop>_Ref. Depan properti = -Z.
	Angka lintasan dari Shared.DragConfig. Lintasan mengarah ke +X; garis start di DragConfig.ORIGIN.
	Isi: Lintasan (aspal, garis, pembatas), Tribun x4 (dengan kursi), Pohon lampu start (tag DragLamp), Menara timer
	dan Gerbang finis (layar bertag DragScreen), Paddock x8 (papan nama bertag DragPaddock), Tongkrongan (warung kopi,
	bangku, musik pelan), lampu jalan (tag NightLight), jalan masuk dari Jalan Lingkar.
	Aman dijalankan ulang. Pakai: require(ServerStorage.MapBuilders.BuildArenaDrag)()
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local rgb = Color3.fromRGB
local M = Enum.Material

local LOOK = {
	Beton = { rgb(168, 170, 176), M.Concrete },
	Kursi = { rgb(44, 96, 200), M.SmoothPlastic },
	Baja = { rgb(72, 78, 90), M.Metal },
	Atap = { rgb(34, 60, 128), M.Metal },
	Aksen = { rgb(250, 184, 44), M.SmoothPlastic },
	Tiang = { rgb(60, 64, 74), M.Metal },
	Kotak = { rgb(20, 21, 25), M.SmoothPlastic },
	Kaca = { rgb(90, 130, 160), M.Glass },
	Papan = { rgb(18, 19, 24), M.SmoothPlastic },
	Layar = { rgb(12, 14, 20), M.SmoothPlastic },
	Pintu = { rgb(50, 54, 64), M.Metal },
	Lantai = { rgb(126, 128, 134), M.Concrete },
	Dinding = { rgb(232, 234, 238), M.Fabric },
	Perkakas = { rgb(200, 44, 44), M.Metal },
	Ban = { rgb(22, 22, 26), M.SmoothPlastic },
	Kayu = { rgb(150, 104, 62), M.Wood },
	Roda = { rgb(28, 28, 32), M.SmoothPlastic },
	Terpal = { rgb(40, 112, 200), M.Fabric },
	Logam = { rgb(190, 194, 204), M.Metal },
	Gelas = { rgb(220, 235, 245), M.Glass },
	Bara = { rgb(255, 128, 48), M.Neon },
	Merah = { rgb(214, 48, 44), M.SmoothPlastic },
}
local LAMP_OFF = rgb(46, 46, 52)
local TENT_COLORS = { rgb(214, 48, 44), rgb(40, 112, 200), rgb(250, 184, 44), rgb(60, 170, 100), rgb(150, 90, 210), rgb(240, 120, 40), rgb(40, 170, 170), rgb(235, 90, 150) }

local function build()
	local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("DragConfig"))
	local raw = ServerStorage:FindFirstChild("ArenaDragMentah")
	assert(raw, "ServerStorage.ArenaDragMentah tidak ada (insert asset 134433980487950)")
	local map = Workspace:WaitForChild("Map")
	local old = map:FindFirstChild("ArenaDrag")
	if old then
		old:Destroy()
	end
	local root = Instance.new("Folder")
	root.Name = "ArenaDrag"

	local O = Config.ORIGIN
	local ZC = O.Z
	local LEN = Config.LENGTH
	local X_END = LEN + Config.SHUTDOWN

	local function folder(name: string, parent: Instance?): Folder
		local f = Instance.new("Folder")
		f.Name = name
		f.Parent = parent or root
		return f
	end

	local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, props: { [string]: any }?): Part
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

	-- ------------------------------------------------ properti mesh
	local groups: { [string]: { BasePart } } = {}
	local refs: { [string]: CFrame } = {}
	for _, d in raw:GetChildren() do
		if d:IsA("BasePart") then
			local prop, mat = string.match(d.Name, "^(%a+)_(%w+)")
			if prop then
				if mat == "Ref" then
					refs[prop] = d.CFrame * CFrame.new(0, -0.1, 0)
				else
					groups[prop] = groups[prop] or {}
					table.insert(groups[prop], d)
				end
			end
		end
	end

	-- Menaruh properti: ground = CFrame di tanah, -Z = depan. scale mengalikan ukuran (opsional, Vector3).
	local function place(prop: string, ground: CFrame, parent: Instance, name: string?, scale: Vector3?): Model
		local model = Instance.new("Model")
		model.Name = name or prop
		local ref = refs[prop]
		assert(ref and groups[prop], "properti tidak ada: " .. prop)
		for _, src in groups[prop] do
			local _, mat = string.match(src.Name, "^(%a+)_(%w+)")
			local c = src:Clone()
			for _, k in c:GetChildren() do
				k:Destroy()
			end
			local rel = ref:ToObjectSpace(src.CFrame)
			if scale then
				c.Size = src.Size * scale
				rel = CFrame.new(rel.Position * scale) * rel.Rotation
			end
			c.Name = mat
			c.CFrame = ground * rel
			c.Anchored = true
			c.CanCollide = false
			c.CanTouch = false
			c.CastShadow = c.Size.Magnitude > 6
			local key = if string.sub(mat, 1, 5) == "Lampu" then nil else mat
			local look = if key then LOOK[key] else nil
			if look then
				c.Color = look[1]
				c.Material = look[2]
			else
				c.Color = LAMP_OFF
				c.Material = M.SmoothPlastic
			end
			c.Parent = model
		end
		model.Parent = parent
		return model
	end

	local function solid(parent: Instance, size: Vector3, cf: CFrame): Part
		return part(parent, "Fisik", size, cf, rgb(255, 255, 255), M.SmoothPlastic, { Transparency = 1, CastShadow = false, CanQuery = false })
	end

	-- SurfaceGui di sisi part yang menghadap `dir`.
	local function screen(p: BasePart, dir: Vector3, pps: number): SurfaceGui
		local best, bestDot = Enum.NormalId.Front, -2
		for _, id in Enum.NormalId:GetEnumItems() do
			local n = p.CFrame:VectorToWorldSpace(Vector3.FromNormalId(id))
			local dot = n:Dot(dir)
			if dot > bestDot then
				best, bestDot = id, dot
			end
		end
		local gui = Instance.new("SurfaceGui")
		gui.Name = "Layar"
		gui.Face = best
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = pps
		gui.LightInfluence = 0
		gui.Brightness = 1
		gui.Parent = p
		return gui
	end

	local function text(parent: Instance, name: string, str: string, pos: UDim2, size: UDim2, color: Color3, font: Enum.Font?): TextLabel
		local l = Instance.new("TextLabel")
		l.Name = name
		l.BackgroundTransparency = 1
		l.Position = pos
		l.Size = size
		l.Font = font or Enum.Font.GothamBlack
		l.TextScaled = true
		l.TextColor3 = color
		l.Text = str
		l.Parent = parent
		return l
	end

	-- ------------------------------------------------ lintasan
	local track = folder("Lintasan")
	local ASPHALT = rgb(52, 54, 60)
	local x0 = -150
	local stripLen = X_END - x0
	part(track, "Aspal", Vector3.new(stripLen, 0.4, 44), CFrame.new(x0 + stripLen / 2, 0.2, ZC), ASPHALT, M.Asphalt)
	-- karet hitam di awal lintasan dan kotak burnout basah
	for lane = 1, 2 do
		local z = Config.laneZ(lane)
		part(track, "Karet", Vector3.new(170, 0.05, 9), CFrame.new(70, 0.42, z), rgb(24, 24, 28), M.SmoothPlastic, { CanCollide = false, Transparency = 0.25 })
		part(track, "KotakBurnout", Vector3.new(26, 0.05, 13), CFrame.new(-60, 0.42, z), rgb(30, 44, 60), M.SmoothPlastic, { CanCollide = false, Reflectance = 0.25 })
		local stage = part(track, "Staging" .. lane, Vector3.new(Config.STAGE_DEPTH, 0.05, 14), CFrame.new(-Config.STAGE_DEPTH / 2, 0.43, z), rgb(250, 200, 60), M.SmoothPlastic, { CanCollide = false, Transparency = 0.65 })
		stage:SetAttribute("Lane", lane)
	end
	local WHITE = rgb(240, 240, 240)
	local function line(name: string, size: Vector3, pos: Vector3, color: Color3?)
		part(track, name, size, CFrame.new(pos), color or WHITE, M.SmoothPlastic, { CanCollide = false, CastShadow = false })
	end
	line("GarisStart", Vector3.new(1.2, 0.05, 40), Vector3.new(0, 0.43, ZC))
	line("GarisTengah", Vector3.new(LEN + 40, 0.05, 0.6), Vector3.new(LEN / 2, 0.43, ZC))
	line("TepiUtara", Vector3.new(stripLen, 0.05, 0.5), Vector3.new(x0 + stripLen / 2, 0.43, ZC - 20))
	line("TepiSelatan", Vector3.new(stripLen, 0.05, 0.5), Vector3.new(x0 + stripLen / 2, 0.43, ZC + 20))
	-- garis finis kotak-kotak
	for i = 0, 19 do
		for j = 0, 1 do
			local dark = (i + j) % 2 == 0
			line("Finis", Vector3.new(2, 0.05, 2), Vector3.new(LEN - 1 + j * 2, 0.43, ZC - 19 + i * 2), if dark then rgb(20, 20, 24) else WHITE)
		end
	end
	-- penanda jarak tiap 150 stud
	for _, d in { 150, 300, 450 } do
		line("Penanda", Vector3.new(0.6, 0.05, 40), Vector3.new(d, 0.43, ZC), rgb(250, 200, 60))
	end
	-- jalan kembali + sambungan ujung
	part(track, "JalanKembali", Vector3.new(stripLen, 0.4, 16), CFrame.new(x0 + stripLen / 2, 0.2, ZC + 36), ASPHALT, M.Asphalt)
	part(track, "SambungTimur", Vector3.new(26, 0.4, 66), CFrame.new(X_END + 13, 0.2, ZC + 11), ASPHALT, M.Asphalt)
	line("GarisKembali", Vector3.new(stripLen, 0.05, 0.4), Vector3.new(x0 + stripLen / 2, 0.43, ZC + 36), rgb(250, 200, 60))
	-- pelataran paddock + jalan masuk dari Jalan Lingkar (tepi selatan jalan lingkar di z ~868)
	part(track, "Pelataran", Vector3.new(260, 0.4, 122), CFrame.new(-280, 0.2, ZC + 7), rgb(112, 114, 120), M.Concrete)
	part(track, "JalanMasuk", Vector3.new(26, 0.4, 24), CFrame.new(-120, 0.2, 878), ASPHALT, M.Asphalt)
	part(track, "JalanMasuk2", Vector3.new(30, 0.4, 60), CFrame.new(-135, 0.2, 916), ASPHALT, M.Asphalt)
	part(track, "TembokUjung", Vector3.new(2, 4, 70), CFrame.new(X_END + 27, 2, ZC + 11), rgb(214, 48, 44), M.Concrete)

	-- pembatas beton (mesh 12 stud direntangkan jadi 48) di kedua sisi lintasan dan antara lintasan dan jalan kembali
	local walls = folder("Pembatas")
	local function wallRow(z: number, fromX: number, toX: number)
		local x = fromX
		while x < toX - 1 do
			local m = place("Pagar", CFrame.new(x + 24, 0.4, z), walls, "Pagar", Vector3.new(4, 1, 1))
			local beton = m:FindFirstChild("Beton")
			if beton then
				beton.CanCollide = true
			end
			x += 48
		end
	end
	wallRow(ZC - 23, 12, X_END)
	wallRow(ZC + 24, 12, X_END - 40)

	-- ------------------------------------------------ pohon lampu start
	local tree = place("Pohon", CFrame.new(10, 0.4, ZC) * CFrame.Angles(0, math.rad(90), 0), root, "PohonStart")
	for _, p in tree:GetChildren() do
		local lamp = string.match(p.Name, "^Lampu(%a+)[LR]$")
		if lamp then
			p:SetAttribute("Lamp", lamp)
			p:SetAttribute("Lane", if p.Position.Z < ZC then 1 else 2)
			p.CastShadow = false
			CollectionService:AddTag(p, Config.TAG_LAMP)
		end
	end
	solid(tree, Vector3.new(1.2, 10, 3.6), CFrame.new(10, 5.4, ZC))

	-- ------------------------------------------------ tribun (utara lintasan, menghadap selatan)
	local stands = folder("Tribun")
	for i = 0, 3 do
		local cx = 60 + i * 46
		local ground = CFrame.new(cx, 0, ZC - 30) * CFrame.Angles(0, math.pi, 0)
		-- model Blender tribun menghadap -Z lokal: putar 180 derajat supaya kursinya sejajar
		-- dengan collider/Seat di bawah (deretan naik menjauhi lintasan, menghadap lintasan)
		local m = place("Tribun", ground * CFrame.Angles(0, math.pi, 0), stands, "Tribun" .. (i + 1))
		for t = 0, 5 do
			solid(m, Vector3.new(40, 1.6 + t * 1.5, 2.6), ground * CFrame.new(0, (1.6 + t * 1.5) / 2, t * 2.6))
			if t % 2 == 0 then
				for s = -2, 2 do
					local seat = Instance.new("Seat")
					seat.Name = "Kursi"
					seat.Anchored = true
					seat.Transparency = 1
					seat.Size = Vector3.new(2, 0.4, 1.6)
					seat.CFrame = ground * CFrame.new(s * 7, 1.6 + t * 1.5 + 0.45, t * 2.6 - 0.2)
					seat.Parent = m
				end
			end
		end
		solid(m, Vector3.new(40, 12.5, 1), ground * CFrame.new(0, 6.25, 16.2))
	end

	-- ------------------------------------------------ menara timer + gerbang finis
	local tower = place("Menara", CFrame.new(LEN - 60, 0, ZC - 34) * CFrame.Angles(0, math.pi, 0), root, "MenaraTimer")
	solid(tower, Vector3.new(14, 14, 10), CFrame.new(LEN - 60, 7, ZC - 34))
	local function scoreboard(p: BasePart, dir: Vector3, kind: string, pps: number)
		p:SetAttribute("Screen", kind)
		CollectionService:AddTag(p, Config.TAG_SCREEN)
		local gui = screen(p, dir, pps)
		if kind == "menara" then
			text(gui, "Judul", "ARENA DRAG ROBLOCK", UDim2.fromScale(0.02, 0.02), UDim2.fromScale(0.96, 0.16), rgb(255, 196, 60))
			text(gui, "Jalur1", "JALUR 1\n-", UDim2.fromScale(0.02, 0.2), UDim2.fromScale(0.47, 0.34), rgb(120, 220, 255), Enum.Font.GothamBold)
			text(gui, "Jalur2", "JALUR 2\n-", UDim2.fromScale(0.51, 0.2), UDim2.fromScale(0.47, 0.34), rgb(255, 150, 150), Enum.Font.GothamBold)
			local board = text(gui, "Papan", "Belum ada catatan waktu", UDim2.fromScale(0.02, 0.56), UDim2.fromScale(0.96, 0.42), rgb(235, 238, 245), Enum.Font.GothamMedium)
			board.TextXAlignment = Enum.TextXAlignment.Left
			board.TextYAlignment = Enum.TextYAlignment.Top
		else
			text(gui, "Judul", "FINIS", UDim2.fromScale(0.02, 0.05), UDim2.fromScale(0.96, 0.9), rgb(255, 196, 60))
		end
	end
	scoreboard(tower:FindFirstChild("Layar"), Vector3.new(0, 0, 1), "menara", 30)
	local gate = place("Gerbang", CFrame.new(LEN, 0.4, ZC) * CFrame.Angles(0, math.rad(90), 0), root, "GerbangFinis")
	scoreboard(gate:FindFirstChild("Layar"), Vector3.new(-1, 0, 0), "gerbang", 30)
	for _, sz in { -21, 21 } do
		solid(gate, Vector3.new(2.6, 13, 2.6), CFrame.new(LEN, 6.9, ZC + sz))
	end

	-- ------------------------------------------------ paddock klub (dua deret mengapit plaza tongkrongan)
	local paddocks = folder("Paddock")
	local H = Config.HANGOUT
	local index = 0
	for row = 1, 2 do
		for col = 0, 3 do
			index += 1
			local cx = -170 - col * 30
			local cz = if row == 1 then ZC - 35 else ZC + 50
			local ground = CFrame.new(cx, 0.4, cz) * CFrame.Angles(0, if row == 1 then math.pi else 0, 0)
			local m = place("Tenda", ground, paddocks, "Paddock" .. index)
			local accent = TENT_COLORS[index]
			for _, p in m:GetChildren() do
				if p.Name == "Atap" or p.Name == "Aksen" then
					p.Color = accent
					p.Material = M.Fabric
				end
			end
			local front = ground:VectorToWorldSpace(Vector3.new(0, 0, -1))
			local sign = m:FindFirstChild("Layar")
			sign:SetAttribute("Index", index)
			CollectionService:AddTag(sign, Config.TAG_PADDOCK)
			local gui = screen(sign, front, 30)
			text(gui, "Nama", "PADDOCK " .. index, UDim2.fromScale(0.03, 0.08), UDim2.fromScale(0.94, 0.6), rgb(255, 255, 255))
			text(gui, "Info", "Kosong: untuk klub (kru)", UDim2.fromScale(0.03, 0.68), UDim2.fromScale(0.94, 0.28), rgb(255, 196, 60), Enum.Font.GothamMedium)
			local prompt = Instance.new("ProximityPrompt")
			prompt.Name = "PaddockPrompt"
			prompt.ActionText = "Pakai paddock"
			prompt.ObjectText = "Paddock " .. index
			prompt.HoldDuration = 0.2
			prompt.MaxActivationDistance = 14
			prompt.RequiresLineOfSight = false
			prompt:SetAttribute("PaddockIndex", index)
			local anchor = part(m, "TitikPrompt", Vector3.new(1, 1, 1), ground * CFrame.new(0, 3.5, -9), rgb(255, 255, 255), M.SmoothPlastic, { Transparency = 1, CanCollide = false, CanQuery = false })
			prompt.Parent = anchor
			-- dinding belakang dan lemari jadi penabrak
			solid(m, Vector3.new(24.4, 7.8, 0.4), ground * CFrame.new(0, 4.1, 10.6))
			solid(m, Vector3.new(4, 3.2, 2), ground * CFrame.new(10, 1.85, 8.8))
		end
	end

	-- ------------------------------------------------ tongkrongan: warung kopi, bangku, musik
	local hang = folder("Tongkrongan")
	local benchTemplate = nil
	local third = ServerStorage:FindFirstChild("AsetPihakKetiga")
	if third then
		benchTemplate = third:FindFirstChild("BangkuTaman")
	end
	local function warung(cf: CFrame, title: string, n: number)
		local m = place("Warung", cf, hang, "Warung" .. n)
		local gui = screen(m:FindFirstChild("Layar"), cf:VectorToWorldSpace(Vector3.new(0, 0, -1)), 40)
		text(gui, "Nama", title, UDim2.fromScale(0.03, 0.05), UDim2.fromScale(0.94, 0.9), rgb(255, 230, 150))
		solid(m, Vector3.new(9, 3.3, 3.2), cf * CFrame.new(0, 1.65, 0))
		local seat = Instance.new("Seat")
		seat.Name = "Bangku"
		seat.Anchored = true
		seat.Transparency = 1
		seat.Size = Vector3.new(7.6, 0.4, 1.2)
		seat.CFrame = cf * CFrame.new(0, 1.35, -4.2) * CFrame.Angles(0, math.pi, 0)
		seat.Parent = m
		-- lampu gantung hangat, redup
		local bulb = part(m, "LampuWarung", Vector3.new(0.5, 0.5, 0.5), cf * CFrame.new(0, 6.2, -1), rgb(255, 214, 150), M.Neon, { Shape = Enum.PartType.Ball, CanCollide = false, CastShadow = false })
		local light = Instance.new("PointLight")
		light.Color = rgb(255, 200, 130)
		light.Brightness = 0.9
		light.Range = 18
		light.Shadows = false
		light.Enabled = false
		light.Parent = bulb
		CollectionService:AddTag(bulb, "NightLight")
	end
	warung(CFrame.new(H.X - 20, 0.4, H.Z + 6) * CFrame.Angles(0, math.pi, 0), "WARKOP PITSTOP", 1)
	warung(CFrame.new(H.X + 14, 0.4, H.Z + 6) * CFrame.Angles(0, math.pi, 0), "ANGKRINGAN START", 2)
	if benchTemplate then
		for i, pos in { Vector3.new(H.X - 34, 0.4, H.Z - 12), Vector3.new(H.X - 10, 0.4, H.Z - 14), Vector3.new(H.X + 12, 0.4, H.Z - 12), Vector3.new(H.X + 34, 0.4, H.Z - 14) } do
			local b = benchTemplate:Clone()
			b.Name = "Bangku" .. i
			local _, size = b:GetBoundingBox()
			b:PivotTo(CFrame.new(pos + Vector3.new(0, size.Y / 2, 0)) * b:GetPivot().Rotation)
			b.Parent = hang
		end
	end
	local speaker = part(hang, "Speaker", Vector3.new(2, 3, 2), CFrame.new(H.X - 3, 1.9, H.Z + 8), rgb(26, 27, 32), M.SmoothPlastic)
	local music = Instance.new("Sound")
	music.Name = "MusikSantai"
	music.SoundId = "rbxassetid://" .. Config.MUSIC[1]
	music.Volume = Config.MUSIC_VOLUME
	music.Looped = false
	music.RollOffMode = Enum.RollOffMode.InverseTapered
	music.RollOffMinDistance = 20
	music.RollOffMaxDistance = 95
	music.Parent = speaker
	-- papan selamat datang
	local board = part(hang, "PapanArena", Vector3.new(20, 6, 0.6), CFrame.new(-122, 7, 902), rgb(18, 19, 24), M.SmoothPlastic)
	for _, sx in { -8, 8 } do
		part(hang, "TiangPapan", Vector3.new(0.6, 6, 0.6), CFrame.new(-122 + sx, 3.2, 902), rgb(72, 78, 90), M.Metal)
	end
	local bgui = screen(board, Vector3.new(0, 0, -1), 30)
	text(bgui, "Judul", "ARENA DRAG ROBLOCK", UDim2.fromScale(0.03, 0.06), UDim2.fromScale(0.94, 0.5), rgb(255, 196, 60))
	text(bgui, "Info", "Balap 2 jalur  •  Paddock klub  •  Tongkrongan", UDim2.fromScale(0.03, 0.58), UDim2.fromScale(0.94, 0.32), rgb(235, 238, 245), Enum.Font.GothamMedium)

	-- ------------------------------------------------ lampu jalan (menyala malam, redup)
	local lamps = folder("Lampu")
	local function lamp(pos: Vector3)
		part(lamps, "TiangLampu", Vector3.new(0.5, 15, 0.5), CFrame.new(pos + Vector3.new(0, 7.5, 0)), rgb(72, 78, 90), M.Metal, { CastShadow = false })
		local head = part(lamps, "KepalaLampu", Vector3.new(2.4, 0.4, 1.2), CFrame.new(pos + Vector3.new(0, 15, 0)), rgb(250, 244, 220), M.SmoothPlastic, { CanCollide = false, CastShadow = false })
		local light = Instance.new("SpotLight")
		light.Face = Enum.NormalId.Bottom
		light.Angle = 110
		light.Brightness = 1.1
		light.Range = 44
		light.Color = rgb(255, 236, 200)
		light.Shadows = false
		light.Enabled = false
		light.Parent = head
		CollectionService:AddTag(head, "NightLight")
	end
	for x = -100, X_END, 120 do
		lamp(Vector3.new(x, 0.4, ZC + 27))
	end
	for _, p in { Vector3.new(H.X - 45, 0.4, H.Z), Vector3.new(H.X, 0.4, H.Z - 18), Vector3.new(H.X + 45, 0.4, H.Z), Vector3.new(-140, 0.4, 900) } do
		lamp(p)
	end

	root.Parent = map
	local count = 0
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			count += 1
		end
	end
	return count
end

return build
