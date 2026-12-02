--!strict
--[[
	ROBLOCK CITY: taman tempat pemain pertama muncul (Workspace.Map.Residential.Park, pusat (40, 274),
	rumput 80x80) disusun ulang supaya rapi dan simetris (2026-12-02).

	Pakai (mode Edit): require(game.ServerStorage.MapBuilders.RapikanTamanSpawn)()
	Aman dijalankan ulang. Hasil di Workspace.Map.Residential.Park.Rapi.

	Tata letak (simetris di empat lengan jalan setapak):
	  * pelataran bundar berbingkai di sekeliling air mancur (Map.Fountains, tidak diubah)
	  * 4 titik spawn di jalan setapak, 20 stud dari pusat, bebas dari benda lain
	  * per lengan: lampu taman di kiri (24 stud), dua bangku saling berhadapan (31 stud),
	    tempat sampah di kanan (35,5 stud); bingkai jalan setapak dari batu
	  * 4 pohon di tengah tiap petak rumput, masing-masing di atas bedeng tanah dengan lingkaran bunga
	  * semak di empat sudut luar

	Barang lama yang menumpuk (pohon acak, bunga dan rumput hias tersebar, taman tambahan
	ParkRefresh.TamanNatural2 dengan kolam kecil, bedeng kosong, bangku lama, air mancur kotak tak
	terlihat, tempat sampah) tidak dihapus tetapi dipindah ke ServerStorage.CadanganPeta.TamanSpawnLama.
	Lampu jalan di trotoar dan papan info di sisi utara tidak disentuh.
]]

local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local rgb = Color3.fromRGB

local CENTER = Vector3.new(40, 0, 274)
local HALF = 40 -- setengah sisi rumput taman
local LAWN_TOP = 1.2
local PATH_TOP = 1.26
local PATH_HALF = 3

local PLAZA_RADIUS = 15
local SPAWN_D = 20
local LAMP_D = 24
local BENCH_D = 31
local BIN_D = 35.5
local TREE_OFFSET = 20
local TREE_HEIGHT = 26

local PAVER = rgb(222, 205, 170)
local CURB = rgb(176, 168, 152)
local SOIL = rgb(92, 66, 46)
local LAMP_METAL = rgb(48, 50, 54)
local LAMP_GLOW = rgb(255, 226, 170)
local BIN_COLOR = rgb(62, 98, 70)

-- Arah tiap lengan: sumbu sepanjang lengan dan sumbu menyamping (ke kiri saat berjalan keluar).
local ARMS = {
	{ along = Vector3.new(0, 0, -1), side = Vector3.new(-1, 0, 0) }, -- utara
	{ along = Vector3.new(1, 0, 0), side = Vector3.new(0, 0, -1) }, -- timur
	{ along = Vector3.new(0, 0, 1), side = Vector3.new(1, 0, 0) }, -- selatan
	{ along = Vector3.new(-1, 0, 0), side = Vector3.new(0, 0, 1) }, -- barat
}

local function inside(position: Vector3, margin: number): boolean
	return math.abs(position.X - CENTER.X) <= HALF + margin
		and math.abs(position.Z - CENTER.Z) <= HALF + margin
end

local function pivotOf(inst: Instance): Vector3?
	if inst:IsA("Model") then
		return inst:GetPivot().Position
	elseif inst:IsA("BasePart") then
		return inst.Position
	end
	return nil
end

local function part(props: { [string]: any }, parent: Instance): BasePart
	local shape = props.Shape
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CastShadow = false
	if shape then
		p.Shape = shape
	end
	for key, value in props do
		if key ~= "Shape" then
			(p :: any)[key] = value
		end
	end
	p.Parent = parent
	return p
end

-- Silinder pipih (sumbu silinder Roblox = X, jadi diputar 90 derajat di Z).
local function disc(
	name: string,
	center: Vector3,
	diameter: number,
	thickness: number,
	props: { [string]: any },
	parent: Instance
)
	local p = part(props, parent)
	p.Name = name
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(thickness, diameter, diameter)
	p.CFrame = CFrame.new(center) * CFrame.Angles(0, 0, math.rad(90))
	return p
end

-- Yaw supaya lookVector model menghadap arah `dir` (datar).
local function faceYaw(dir: Vector3): number
	return math.atan2(-dir.X, -dir.Z)
end

local function placeModel(model: Model, ground: Vector3, yaw: number)
	local cf, size = model:GetBoundingBox()
	local pivot = model:GetPivot()
	-- jarak dari pivot ke dasar kotak pembatas, supaya model berdiri tepat di tanah
	local bottomOffset = pivot.Position.Y - (cf.Position.Y - size.Y / 2)
	local flat = CFrame.new(pivot.Position) * CFrame.Angles(0, yaw, 0)
	model:PivotTo(flat)
	cf, size = model:GetBoundingBox()
	local dx = model:GetPivot().Position - cf.Position
	model:PivotTo(
		CFrame.new(ground.X + dx.X, ground.Y + bottomOffset, ground.Z + dx.Z)
			* CFrame.Angles(0, yaw, 0)
	)
end

local function findTemplate(paths: { string }): Instance?
	for _, path in paths do
		local node: Instance? = game
		for _, segment in string.split(path, ".") do
			node = if node then node:FindFirstChild(segment) else nil
		end
		if node then
			return node
		end
	end
	return nil
end

-- 1. Pindahkan barang lama di dalam taman ke cadangan.
local function stashOld(map: Instance, backup: Folder): number
	local moved = 0
	local function take(inst: Instance)
		inst.Parent = backup
		moved += 1
	end
	local residential = map:FindFirstChild("Residential")
	local park = residential and residential:FindFirstChild("Park")
	local props = residential and residential:FindFirstChild("Props")
	if park then
		for _, name in { "FlowerBed1", "FlowerBed2", "AirMancur", "Benches" } do
			local x = park:FindFirstChild(name)
			if x then
				take(x)
			end
		end
	end
	local folders: { Instance } = {}
	if props then
		for _, name in { "Trees", "Furniture" } do
			local f = props:FindFirstChild(name)
			if f then
				table.insert(folders, f)
			end
		end
	end
	for _, name in { "PenggantiBulat", "BungaToko" } do
		local f = map:FindFirstChild(name)
		if f then
			table.insert(folders, f)
		end
	end
	for _, f in folders do
		for i, child in f:GetChildren() do
			if i % 400 == 0 then
				task.wait()
			end
			local position = pivotOf(child)
			if position and inside(position, 2) then
				take(child)
			end
		end
	end
	local refresh = map:FindFirstChild("ParkRefresh")
	local extra = refresh and refresh:FindFirstChild("TamanNatural2")
	if extra then
		take(extra)
	end
	return moved
end

local function lamp(position: Vector3, toPath: Vector3, parent: Instance)
	local model = Instance.new("Model")
	model.Name = "LampuTaman"
	local base = Vector3.new(position.X, LAWN_TOP, position.Z)
	part({
		Name = "Kaki",
		Size = Vector3.new(1.1, 0.6, 1.1),
		Position = base + Vector3.new(0, 0.3, 0),
		Color = LAMP_METAL,
		Material = Enum.Material.Metal,
	}, model)
	part({
		Name = "Tiang",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(9, 0.45, 0.45),
		CFrame = CFrame.new(base + Vector3.new(0, 5.1, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = LAMP_METAL,
		Material = Enum.Material.Metal,
	}, model)
	part({
		Name = "Tudung",
		Size = Vector3.new(1.6, 0.3, 1.6),
		Position = base + Vector3.new(0, 11.25, 0),
		Color = LAMP_METAL,
		Material = Enum.Material.Metal,
		CanCollide = false,
	}, model)
	local glow = part({
		Name = "Lampu",
		Size = Vector3.new(1.2, 1.5, 1.2),
		Position = base + Vector3.new(0, 10.35, 0),
		Color = LAMP_GLOW,
		Material = Enum.Material.Neon,
		CanCollide = false,
		CanQuery = false,
	}, model)
	local light = Instance.new("PointLight")
	light.Range = 22
	light.Brightness = 1.6
	light.Color = LAMP_GLOW
	light.Shadows = false
	light.Parent = glow
	CollectionService:AddTag(glow, "NightLight")
	model.WorldPivot = CFrame.lookAt(base, base + toPath)
	model.Parent = parent
end

local function bin(position: Vector3, parent: Instance)
	disc("TempatSampah", Vector3.new(position.X, LAWN_TOP + 1.25, position.Z), 1.8, 2.5, {
		Color = BIN_COLOR,
		Material = Enum.Material.Metal,
	}, parent)
end

local function flowerRing(
	center: Vector3,
	radius: number,
	count: number,
	templates: { Instance },
	parent: Instance
)
	if #templates == 0 then
		return
	end
	for i = 1, count do
		local a = (i - 1) / count * math.pi * 2
		local template = templates[(i - 1) % #templates + 1]
		local flower = template:Clone()
		local spot = center + Vector3.new(math.cos(a) * radius, 0, math.sin(a) * radius)
		if flower:IsA("Model") then
			placeModel(flower, Vector3.new(spot.X, LAWN_TOP + 0.15, spot.Z), a)
		elseif flower:IsA("BasePart") then
			flower.Position = Vector3.new(spot.X, LAWN_TOP + 0.15 + flower.Size.Y / 2, spot.Z)
		end
		flower.Parent = parent
	end
end

return function(): string
	local map = Workspace:FindFirstChild("Map")
	local residential = map and map:FindFirstChild("Residential")
	local park = residential and residential:FindFirstChild("Park")
	local spawns = residential and residential:FindFirstChild("Spawns")
	if map == nil or park == nil or spawns == nil then
		return "Workspace.Map.Residential.Park/Spawns tidak ditemukan"
	end

	local cadangan = ServerStorage:FindFirstChild("CadanganPeta")
	if cadangan == nil then
		cadangan = Instance.new("Folder")
		cadangan.Name = "CadanganPeta"
		cadangan.Parent = ServerStorage
	end
	local backup = (cadangan :: Instance):FindFirstChild("TamanSpawnLama") :: Folder?
	if backup == nil then
		local f = Instance.new("Folder")
		f.Name = "TamanSpawnLama"
		f.Parent = cadangan
		backup = f
	end

	-- Templat diambil sebelum barang lama dipindah (bangku lama ikut jadi templat bila perlu).
	local benchTemplate = findTemplate({
		"ServerStorage.CadanganPeta.TamanSpawnLama.Benches.Bangku1",
		"Workspace.Map.Residential.Park.Benches.Bangku1",
	})
	local treeTemplate =
		findTemplate({ "ServerStorage.AsetAlam.Pohon1", "ServerStorage.AsetAlam.Pohon2" })
	local bushTemplate =
		findTemplate({ "ServerStorage.AsetPihakKetiga.SemakBulat", "ServerStorage.AsetAlam.Semak" })
	local flowerTemplates: { Instance } = {}
	local bungaToko = ServerStorage:FindFirstChild("AsetPihakKetiga")
		and (ServerStorage :: any).AsetPihakKetiga:FindFirstChild("BungaToko")
	if bungaToko then
		for _, c in bungaToko:GetChildren() do
			if c:IsA("Model") or c:IsA("BasePart") then
				table.insert(flowerTemplates, c)
			end
			if #flowerTemplates >= 3 then
				break
			end
		end
	end

	local moved = stashOld(map, backup :: Folder)

	local old = park:FindFirstChild("Rapi")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Rapi"

	-- 2. Pelataran bundar + bingkai.
	disc(
		"BingkaiPelataran",
		Vector3.new(CENTER.X, PATH_TOP - 0.02, CENTER.Z),
		PLAZA_RADIUS * 2 + 1.6,
		0.12,
		{
			Color = CURB,
			Material = Enum.Material.Concrete,
		},
		folder
	)
	disc("Pelataran", Vector3.new(CENTER.X, PATH_TOP + 0.01, CENTER.Z), PLAZA_RADIUS * 2, 0.12, {
		Color = PAVER,
		Material = Enum.Material.Sand,
	}, folder)

	-- 3. Bingkai jalan setapak, lampu, bangku, tempat sampah per lengan.
	local armLength = HALF - PLAZA_RADIUS
	for _, arm in ARMS do
		for _, s in { -1, 1 } do
			local mid = CENTER
				+ arm.along * (PLAZA_RADIUS + armLength / 2)
				+ arm.side * s * (PATH_HALF + 0.3)
			local long = math.abs(arm.along.X) > 0
			part({
				Name = "BingkaiJalan",
				Size = if long
					then Vector3.new(armLength, 0.14, 0.6)
					else Vector3.new(0.6, 0.14, armLength),
				Position = Vector3.new(mid.X, PATH_TOP - 0.01, mid.Z),
				Color = CURB,
				Material = Enum.Material.Concrete,
			}, folder)
		end

		local lampSpot = CENTER + arm.along * LAMP_D + arm.side * (PATH_HALF + 1.6)
		lamp(lampSpot, -arm.side, folder)

		if benchTemplate and benchTemplate:IsA("Model") then
			for _, s in { -1, 1 } do
				local b = benchTemplate:Clone()
				b.Name = "Bangku"
				local spot = CENTER + arm.along * BENCH_D + arm.side * s * (PATH_HALF + 2)
				placeModel(b, Vector3.new(spot.X, LAWN_TOP, spot.Z), faceYaw(-arm.side * s))
				b.Parent = folder
			end
		end

		bin(CENTER + arm.along * BIN_D - arm.side * (PATH_HALF + 1.6), folder)
	end

	-- 4. Pohon di tengah tiap petak rumput dengan bedeng dan lingkaran bunga, semak di sudut.
	local corners = {
		Vector3.new(-1, 0, -1),
		Vector3.new(1, 0, -1),
		Vector3.new(1, 0, 1),
		Vector3.new(-1, 0, 1),
	}
	for i, c in corners do
		local spot = CENTER + c * TREE_OFFSET
		disc("Bedeng", Vector3.new(spot.X, LAWN_TOP + 0.04, spot.Z), 13, 0.1, {
			Color = SOIL,
			Material = Enum.Material.Ground,
		}, folder)
		if treeTemplate and treeTemplate:IsA("Model") then
			local tree = treeTemplate:Clone()
			tree.Name = "PohonTaman"
			local _, size = tree:GetBoundingBox()
			if size.Y > 0 then
				tree:ScaleTo(tree:GetScale() * TREE_HEIGHT / size.Y)
			end
			placeModel(tree, Vector3.new(spot.X, LAWN_TOP, spot.Z), math.rad(i * 90 + 20))
			tree.Parent = folder
		end
		flowerRing(spot, 5.2, 10, flowerTemplates, folder)
		if bushTemplate and (bushTemplate:IsA("Model") or bushTemplate:IsA("BasePart")) then
			local bush = bushTemplate:Clone()
			local corner = CENTER + c * (HALF - 4)
			if bush:IsA("Model") then
				bush:ScaleTo(bush:GetScale() * 0.6)
				placeModel(bush, Vector3.new(corner.X, LAWN_TOP, corner.Z), math.rad(i * 45))
			else
				(bush :: BasePart).Position =
					Vector3.new(corner.X, LAWN_TOP + (bush :: BasePart).Size.Y / 2, corner.Z)
			end
			bush.Parent = folder
		end
	end

	-- 5. Titik spawn: rapi di jalan setapak, sewarna batu jalan.
	for _, s in spawns:GetChildren() do
		if s:IsA("SpawnLocation") then
			local index = tonumber(string.match(s.Name, "%d+")) or 1
			-- urutan lama: 1 selatan (+Z), 2 utara, 3 timur, 4 barat
			local dir = ({
				Vector3.new(0, 0, 1),
				Vector3.new(0, 0, -1),
				Vector3.new(1, 0, 0),
				Vector3.new(-1, 0, 0),
			})[index] or Vector3.new(0, 0, 1)
			s.Size = Vector3.new(5.6, 0.2, 5.6)
			s.CFrame = CFrame.new(CENTER + dir * SPAWN_D + Vector3.new(0, PATH_TOP + 0.1, 0))
			s.Color = rgb(236, 228, 210)
			s.Material = Enum.Material.Sand
		end
	end

	folder.Parent = park
	return string.format("dipindah ke cadangan: %d, benda baru: %d", moved, #folder:GetChildren())
end
