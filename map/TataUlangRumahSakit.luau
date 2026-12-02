--!strict
--[[
	ROBLOCK CITY: tata ulang interior Rumah Sakit (Workspace.Map.Interiors.RumahSakit, y = 2000).

	Masalah lama: ranjang, Meja Dokter, troli obat, dan apotek berdesakan di sudut timur ruang tunggu, dan Apoteker
	berdiri hanya ~6 stud dari Meja Dokter. Skrip ini:
	  * memotong ranjang, Meja Dokter, dan troli obat dari mesh perabot gabungan (PerabotBaru, satu MeshPart per
	    bahan) dengan GeometryService:SubtractAsync; apotek, ruang tunggu, dan pendaftaran tetap.
	  * membuka dinding timur lama (z 154..176) ke sayap baru "Ruang Dokter" (x 74..110, Folder SayapDokter):
	    3 ranjang bertirai kaca, Meja Dokter + kursi periksa + troli obat (potongan mesh asli lewat IntersectAsync,
	    digeser), lampu redup, papan "PANDUAN DOKTER".
	  * Apoteker tetap di apotek (x ~64), Meja Dokter kini di x ~92: Apoteker berjalan ~35 stud mengantar obat.
	Koordinat dipakai juga oleh src/server/Services/ClinicService.luau (BEDS, DESK_*, PHARMACIST_*).

	Pakai (Studio, mode Edit): require(game.ServerStorage.MapBuilders.TataUlangRumahSakit)()
	Aman diulang: bagian asli disimpan sekali di ServerStorage.CadanganPeta.RumahSakitSebelumTataUlang dan
	dipulihkan dulu setiap dijalankan.
]]

local GeometryService = game:GetService("GeometryService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local rgb = Color3.fromRGB
local BACKUP_NAME = "RumahSakitSebelumTataUlang"
local WING = "SayapDokter"

-- geser potongan mesh asli ke sayap baru
local DESK_OFFSET = Vector3.new(34, 0, 6) -- Meja Dokter (58, 173) -> (92, 179)
local CART_OFFSET = Vector3.new(31, 0, 7) -- troli obat (~53, 175) -> (~84, 182)
local BED_X = { 80, 92, 104 } -- mesh ranjang timur asli berpusat di x 63, z 166 -> z 162
local BED_SOURCE_X = 63
local BED_DZ = -4

-- kotak potong (dunia): semua yang di sini dihapus dari mesh lama
local CUTS = {
	{ min = Vector3.new(49.6, 1999, 154), max = Vector3.new(68.4, 2016, 172.6) },
	{ min = Vector3.new(49.6, 1999, 172.6), max = Vector3.new(61.2, 2016, 177.2) },
}

local function box(minV: Vector3, maxV: Vector3): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = maxV - minV
	p.CFrame = CFrame.new((minV + maxV) / 2)
	return p
end

local function inBox(position: Vector3, minV: Vector3, maxV: Vector3): boolean
	return position.X >= minV.X
		and position.X <= maxV.X
		and position.Z >= minV.Z
		and position.Z <= maxV.Z
		and position.Y >= minV.Y
		and position.Y <= maxV.Y
end

local function P(
	parent: Instance,
	name: string,
	size: Vector3,
	position: Vector3,
	color: Color3,
	material: Enum.Material?,
	collide: boolean?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.Position = position
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = collide ~= false
	p.CastShadow = false
	p.Parent = parent
	return p
end

local function finishMesh(result: BasePart, template: BasePart)
	result.Name = template.Name
	result.Anchored = true
	result.CanCollide = false
	result.CanQuery = false
	result.CanTouch = false
	result.CastShadow = template.CastShadow
	result.Color = template.Color
	result.Material = template.Material
	result.Transparency = template.Transparency
	result.Reflectance = template.Reflectance
end

local CSG_OPTIONS = {
	CollisionFidelity = Enum.CollisionFidelity.Box,
	RenderFidelity = Enum.RenderFidelity.Precise,
	SplitApart = false,
}

-- potongan mesh asli di dalam kotak, digeser offset (satu bagian per bahan)
local function piece(
	meshes: { BasePart },
	minV: Vector3,
	maxV: Vector3,
	offset: Vector3,
	parent: Instance
)
	for _, mesh in meshes do
		local cutter = box(minV, maxV)
		local ok, result = pcall(function()
			return GeometryService:IntersectAsync(mesh, { cutter }, CSG_OPTIONS)
		end)
		cutter:Destroy()
		if ok and result and result[1] and result[1].Size.Magnitude > 0.05 then
			local part = result[1] :: BasePart
			finishMesh(part, mesh)
			part.CFrame = part.CFrame + offset
			part.Parent = parent
		end
	end
end

local function sign(
	parent: Instance,
	name: string,
	size: Vector3,
	position: Vector3,
	face: Enum.NormalId,
	label: string,
	color: Color3
)
	local part = P(parent, name, size, position, color, nil, false)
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
	l.TextColor3 = Color3.new(1, 1, 1)
	l.Text = label
	l.Parent = gui
	gui.Parent = part
	return part
end

local GUIDE_LINES = {
	"1. Duduk di Meja Dokter, tekan Panggil pasien (R)",
	"2. Pasien demam? Bawa dulu ke ranjang (E)",
	"3. Periksa pasien (E), lalu ketuk mini-game",
	"4. Apoteker mengantar obat ke Meja Dokter: ambil obatnya",
	"5. Berikan obat ke pasien. Makin cepat, makin banyak bintang!",
}

local function guideBoard(parent: Instance)
	local board = P(
		parent,
		"PapanPanduanDokter",
		Vector3.new(0.3, 7.5, 15),
		Vector3.new(109.8, 2008.2, 187),
		rgb(20, 70, 80),
		nil,
		false
	)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Panduan"
	gui.Face = Enum.NormalId.Left
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.04, 0)
	pad.PaddingRight = UDim.new(0.04, 0)
	pad.PaddingTop = UDim.new(0.04, 0)
	pad.PaddingBottom = UDim.new(0.04, 0)
	pad.Parent = gui
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0.02, 0)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = gui
	local title = Instance.new("TextLabel")
	title.LayoutOrder = 0
	title.Size = UDim2.fromScale(1, 0.2)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.TextColor3 = rgb(255, 220, 90)
	title.Text = "🩺 PANDUAN DOKTER"
	title.Parent = gui
	for index, line in GUIDE_LINES do
		local l = Instance.new("TextLabel")
		l.LayoutOrder = index
		l.Size = UDim2.fromScale(1, 0.13)
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.GothamBold
		l.TextScaled = true
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.TextColor3 = Color3.new(1, 1, 1)
		l.Text = line
		l.Parent = gui
	end
	gui.Parent = board
end

return function()
	local hospital = Workspace.Map.Interiors.RumahSakit
	local storage = ServerStorage:FindFirstChild("CadanganPeta") or Instance.new("Folder")
	storage.Name = "CadanganPeta"
	storage.Parent = ServerStorage

	-- 1. cadangan / pulihkan bagian asli
	local backup = storage:FindFirstChild(BACKUP_NAME) :: Folder?
	local MOVED = { "PerabotBaru", "KursiPeriksa", "DindingTimur", "PapanPeriksa" }
	if backup == nil then
		local b = Instance.new("Folder")
		b.Name = BACKUP_NAME
		for _, name in MOVED do
			(hospital:FindFirstChild(name) :: Instance):Clone().Parent = b
		end
		local hidden = Instance.new("Folder")
		hidden.Name = "Collider"
		hidden.Parent = b
		b.Parent = storage
		backup = b
	else
		for _, name in MOVED do
			local current = hospital:FindFirstChild(name)
			if current then
				current:Destroy()
			end
			((backup :: Folder):FindFirstChild(name) :: Instance):Clone().Parent = hospital
		end
		for _, part in ((backup :: Folder).Collider :: Folder):GetChildren() do
			part:Clone().Parent = hospital
		end
		((backup :: Folder).Collider :: Folder):ClearAllChildren()
		local oldWing = hospital:FindFirstChild(WING)
		if oldWing then
			oldWing:Destroy()
		end
	end
	local colliderBackup = (backup :: Folder).Collider :: Folder
	local originals: { BasePart } = {}
	for _, mesh in ((backup :: Folder).PerabotBaru :: Model):GetChildren() do
		if mesh:IsA("BasePart") then
			table.insert(originals, mesh)
		end
	end

	-- 2. buang ranjang, Meja Dokter, troli dari mesh gabungan
	local furniture = hospital.PerabotBaru :: Model
	for _, mesh in furniture:GetChildren() do
		if not mesh:IsA("BasePart") then
			continue
		end
		local cutters = {}
		for _, c in CUTS do
			table.insert(cutters, box(c.min, c.max))
		end
		local ok, result = pcall(function()
			return GeometryService:SubtractAsync(mesh, cutters, CSG_OPTIONS)
		end)
		for _, c in cutters do
			c:Destroy()
		end
		if ok and result and result[1] then
			local part = result[1] :: BasePart
			finishMesh(part, mesh)
			part.Parent = furniture
			mesh:Destroy()
		else
			warn("[TataUlangRS] gagal memotong " .. mesh.Name .. ": " .. tostring(result))
		end
		task.wait()
	end
	-- collider tak terlihat lama di area potong ikut disimpan lalu dihapus
	for _, part in hospital:GetChildren() do
		if part:IsA("BasePart") and part.Transparency >= 0.99 then
			for _, c in CUTS do
				if inBox(part.Position, c.min, c.max) then
					part.Parent = colliderBackup
					break
				end
			end
		end
	end

	-- 3. buka dinding timur lama di z 154..176
	local eastWall = hospital.DindingTimur :: Part
	eastWall.Size = Vector3.new(6, 28, 22)
	eastWall.Position = Vector3.new(71, 2008, 187)

	local wing = Instance.new("Folder")
	wing.Name = WING
	local floorColor = (hospital.Lantai :: Part).Color
	local wallColor = eastWall.Color
	local ceilingColor = (hospital.Plafon :: Part).Color
	local floor = P(
		wing,
		"Lantai",
		Vector3.new(48, 6, 56),
		Vector3.new(92, 1997, 176),
		floorColor,
		Enum.Material.CeramicTiles
	)
	floor.CastShadow = true
	P(wing, "Plafon", Vector3.new(48, 6, 56), Vector3.new(92, 2019, 176), ceilingColor).CastShadow =
		true
	P(wing, "DindingUtara", Vector3.new(48, 28, 6), Vector3.new(92, 2008, 151), wallColor).CastShadow =
		true
	P(wing, "DindingSelatan", Vector3.new(48, 28, 6), Vector3.new(92, 2008, 201), wallColor).CastShadow =
		true
	P(wing, "DindingTimur", Vector3.new(6, 28, 56), Vector3.new(113, 2008, 176), wallColor).CastShadow =
		true
	-- ambang atas bukaan + papan nama
	P(wing, "AmbangAtas", Vector3.new(6, 4, 22), Vector3.new(71, 2014, 165), wallColor)
	local teal = rgb(46, 170, 160)
	sign(
		wing,
		"PapanRuangDokter",
		Vector3.new(0.3, 2.4, 14),
		Vector3.new(67.8, 2013.8, 165),
		Enum.NormalId.Left,
		"RUANG DOKTER",
		teal
	)
	local stripe = hospital:FindFirstChild("GarisDinding") :: Part?
	local stripeColor = if stripe then stripe.Color else teal
	-- garis dinding timur lama hanya tersisa di belakang apotek
	for _, part in hospital:GetChildren() do
		if
			part.Name == "GarisDinding"
			and part:IsA("BasePart")
			and math.abs(part.Position.X - 67.85) < 0.1
		then
			part.Size = Vector3.new(0.2, 1.2, 22)
			part.Position = Vector3.new(67.85, 2004.5, 187)
		end
	end
	P(
		wing,
		"GarisDinding",
		Vector3.new(36, 1.2, 0.2),
		Vector3.new(92, 2004.5, 154.1),
		stripeColor,
		nil,
		false
	)
	P(
		wing,
		"GarisDinding",
		Vector3.new(36, 1.2, 0.2),
		Vector3.new(92, 2004.5, 197.9),
		stripeColor,
		nil,
		false
	)
	P(
		wing,
		"GarisDinding",
		Vector3.new(0.2, 1.2, 44),
		Vector3.new(109.9, 2004.5, 176),
		stripeColor,
		nil,
		false
	)
	-- papan RUANG PERIKSA pindah ke atas ranjang baru
	local periksa = hospital:FindFirstChild("PapanPeriksa") :: Part?
	if periksa then
		periksa.Position = Vector3.new(92, 2010.5, 154.2)
	end

	-- lampu redup (ruang tertutup: terang sedikit saja)
	local lampTemplate = hospital:FindFirstChild("LampuPlafon") :: Part?
	for _, x in { 83, 101 } do
		for _, z in { 165, 187 } do
			local lamp = if lampTemplate
				then lampTemplate:Clone()
				else P(
					wing,
					"LampuPlafon",
					Vector3.new(5, 0.4, 5),
					Vector3.zero,
					rgb(255, 246, 224)
				)
			lamp.Position = Vector3.new(x, 2015.8, z)
			local light = lamp:FindFirstChildOfClass("PointLight")
			if light then
				light.Brightness = 0.2
			end
			lamp.Parent = wing
		end
	end

	-- 4. perabot dari potongan mesh asli
	local furnitureWing = Instance.new("Model")
	furnitureWing.Name = "PerabotRuangDokter"
	furnitureWing.Parent = wing
	for _, x in BED_X do
		local offset = Vector3.new(x - BED_SOURCE_X, 0, BED_DZ)
		-- tirai kaca (sisi barat) + ranjang + tiang infus
		piece(
			originals,
			Vector3.new(59.4, 1999, 158.9),
			Vector3.new(68.2, 2016, 171.3),
			offset,
			furnitureWing
		)
		piece(
			originals,
			Vector3.new(66.2, 1999, 157.4),
			Vector3.new(68.2, 2016, 158.9),
			offset,
			furnitureWing
		)
		local bedCollider = P(
			wing,
			"RanjangCollider",
			Vector3.new(4.8, 2.6, 8.4),
			Vector3.new(x, 2001.3, 166 + BED_DZ),
			Color3.new(),
			nil,
			true
		)
		bedCollider.Transparency = 1
		task.wait()
	end
	piece(
		originals,
		Vector3.new(55.5, 1999, 171.4),
		Vector3.new(61.2, 2016, 177.2),
		DESK_OFFSET,
		furnitureWing
	)
	piece(
		originals,
		Vector3.new(49.6, 1999, 172.6),
		Vector3.new(55.5, 2016, 177.2),
		CART_OFFSET,
		furnitureWing
	)
	-- kursi periksa (model terpisah) ikut digeser bersama meja
	local chair = hospital:FindFirstChild("KursiPeriksa") :: Model?
	if chair then
		chair:PivotTo(chair:GetPivot() + DESK_OFFSET)
	end
	-- collider meja dan troli (mesh tidak bertabrakan)
	local deskCollider = P(
		wing,
		"MejaDokterCollider",
		Vector3.new(5.4, 3.4, 2.8),
		Vector3.new(92.2, 2001.7, 179),
		Color3.new(),
		nil,
		true
	)
	deskCollider.Transparency = 1
	local cartCollider = P(
		wing,
		"TroliCollider",
		Vector3.new(4, 3.4, 2.4),
		Vector3.new(84.5, 2001.7, 182),
		Color3.new(),
		nil,
		true
	)
	cartCollider.Transparency = 1

	-- 5. tanaman (potongan mesh pot asli di (63.7, 156.6)) dan papan panduan
	for _, at in { Vector3.new(77, 0, 195), Vector3.new(107, 0, 195), Vector3.new(52.5, 0, 156.6) } do
		piece(
			originals,
			Vector3.new(61.2, 1999, 154.3),
			Vector3.new(66.2, 2009, 158.85),
			Vector3.new(at.X - 63.7, 0, at.Z - 156.6),
			furnitureWing
		)
	end
	guideBoard(wing)

	hospital:SetAttribute("TataUlang", 1)
	wing.Parent = hospital
	return "ok"
end
