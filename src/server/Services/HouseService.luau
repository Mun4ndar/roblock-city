--!strict
-- HouseService: rumah pemain di perumahan (Workspace.Map.Neighborhoods.Houses).
--   * rumah dikenali dari peta saat server mulai (nomor, tipe, titik pusat)
--   * beli/jual/cat/hiasan halaman: semuanya divalidasi di sini, client hanya meminta
--   * kepemilikan tersimpan di PlayerData.house; kalau rumahnya sedang ditempati
--     pemain lain di server ini, pemain mendapat rumah pengganti setipe
--   * tampilan rumah (cat, hiasan, papan nama) hanya dipasang selama pemiliknya ada

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ServerStorage = game:GetService("ServerStorage")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))
local Types = require(Shared:WaitForChild("Types"))
local Format = require(Shared:WaitForChild("Format"))
local HouseConfig = require(Shared:WaitForChild("HouseConfig"))
local HouseFurnish = require(Shared:WaitForChild("HouseFurnish"))
local SocialConfig = require(Shared:WaitForChild("SocialConfig"))
local DayNightConfig = require(Shared:WaitForChild("DayNightConfig"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local EconomyService = require(script.Parent:WaitForChild("EconomyService"))
local PortalService = require(script.Parent:WaitForChild("PortalService"))
local HotelService = require(script.Parent:WaitForChild("HotelService"))

type HouseData = Types.HouseData
type HouseResult = Types.HouseResult

type House = {
	id: number,
	model: Model,
	base: CFrame, -- pusat rumah di tanah; depan rumah = -Z
	tier: string,
	owner: Player?,
	locked: boolean,
	guests: { [number]: boolean },
	groups: { [string]: { BasePart } }, -- bagian cat -> part
	original: { [BasePart]: Color3 },
	items: { [number]: Model },
	interior: Model?,
	sign: BillboardGui?,
	upgrade: Model?, -- halaman belakang hasil upgrade (HouseConfig.UPGRADES)
	hidden: { { inst: Instance, parent: Instance } }, -- hiasan peta yang disimpan selama upgrade terpasang
	-- tanah asli + rumput part di bawah kolam (dikembalikan saat upgrade dilepas)
	terrain: {
		region: Region3,
		materials: { { { Enum.Material } } },
		occupancy: { { { number } } },
		hidden: { { part: BasePart, transparency: number, collide: boolean } },
	}?,
	level: number, -- tingkat upgrade yang sedang terpasang
	defaultDesign: string?,
	defaultShell: { BasePart },
	shell: { BasePart },
	retiring: { BasePart }?,
	skin: string?,
	upper: Model?, -- kamar atas (di atas ruang dalam), dimasuki lewat pintu tangga
}

local HouseService = {}

local CALL_COOLDOWN = 0.35
local FOUNDATION_HEIGHT = 0.8
local TWO_STORY_HEIGHT = 12
local DOOR_FRONT = CFrame.new(-3, 4, -13) * CFrame.Angles(0, math.pi, 0)

local houses: { [number]: House } = {}
local byPlayer: { [Player]: House } = {}
local lastCall: { [Player]: number } = {}
local lastDesign: { [Player]: number } = {}
local lastHome: { [Player]: number } = {}
local itemFolder: Folder
local storedFolder: Folder -- tempat sementara hiasan peta yang tertutup halaman belakang
-- Hiasan peta yang boleh disimpan saat halaman belakang terpasang: { inst, pos } (dihitung sekali).
local sceneryCache: { { inst: Instance, pos: Vector3 } }? = nil

-- Terpicu (pemilik, model ruang dalam, CFrame tengah lantai) setiap ruang dalam selesai dibangun;
-- HouseDecorService memasang perabot pemilik ke dalamnya.
local interiorBuilt = Instance.new("BindableEvent")
HouseService.InteriorBuilt = interiorBuilt.Event

local designChanged = Instance.new("BindableEvent")
HouseService.DesignChanged = designChanged.Event -- (pemilik, id desain)

local guestsCleared = Instance.new("BindableEvent")
HouseService.GuestsCleared = guestsCleared.Event

local function clearGuests(player: Player, house: House)
	house.guests = {}
	guestsCleared:Fire(player)
end

-- Ruang dalam hanya kulit (lantai, dinding, plafon, lampu, jendela); perabot ditata pemain (HouseDecor).
local shellSpecs: { HouseConfig.PartSpec } =
	table.move(HouseConfig.INTERIOR, 1, HouseConfig.INTERIOR_SHELL_COUNT, 1, {})

-- ---------------------------------------------------------------- util

local function result(ok: boolean, message: string): HouseResult
	return { ok = ok, message = message }
end

local function allowCall(player: Player): boolean
	local now = os.clock()
	local last = lastCall[player]
	if last and now - last < CALL_COOLDOWN then
		return false
	end
	lastCall[player] = now
	return true
end

local function isInteger(value: any, min: number, max: number): boolean
	return type(value) == "number"
		and value == value
		and math.floor(value) == value
		and value >= min
		and value <= max
end

local function emptyHouse(): HouseData
	return { id = 0, tier = "", boughtAt = 0, locked = false, paint = {}, items = {} }
end

-- Data lama/rusak dirapikan supaya sisa kode boleh percaya pada bentuknya.
local function sanitize(data: Types.PlayerData): HouseData
	local hd: any = data.house
	if type(hd) ~= "table" or type(hd.id) ~= "number" or HouseConfig.tier(hd.tier) == nil then
		data.house = emptyHouse()
		return data.house
	end
	if type(hd.design) ~= "string" or not HouseConfig.design(hd.design) then
		hd.design = nil
	end
	if type(hd.paint) ~= "table" then
		hd.paint = {}
	end
	if type(hd.items) ~= "table" then
		hd.items = {}
	end
	if type(hd.locked) ~= "boolean" then
		hd.locked = false
	end
	if not isInteger(hd.level, 0, #HouseConfig.UPGRADES) then
		hd.level = 0
	end
	return hd
end

local function publish(player: Player)
	local data = DataService.getData(player)
	if data == nil then
		return
	end
	local hd = data.house
	local house = byPlayer[player]
	local pos = if house then (house.base * DOOR_FRONT).Position else Vector3.zero
	local view: HouseConfig.HouseView = {
		id = hd.id,
		design = if house then house.model:GetAttribute("Templat") else nil,
		hasGarage = house ~= nil and house.model:FindFirstChild("Garage") ~= nil,
		live = if house then house.id else 0,
		tier = hd.tier,
		locked = if house then house.locked else hd.locked == true,
		paint = hd.paint,
		items = hd.items,
		pos = { math.round(pos.X), math.round(pos.Y), math.round(pos.Z) },
		level = hd.level or 0,
	}
	player:SetAttribute(HouseConfig.ATTR_PLAYER, HttpService:JSONEncode(view))
end

-- ---------------------------------------------------------------- tampilan rumah

-- Rakit daftar part (hiasan halaman atau isi rumah) ke dalam model.
-- alwaysLit = true: lampunya menyala terus (ruang dalam), bukan hanya malam hari.
local function buildParts(
	model: Model,
	origin: CFrame,
	specs: { HouseConfig.PartSpec },
	prefix: string,
	alwaysLit: boolean
)
	for index, spec in specs do
		local part = Instance.new("Part")
		part.Name = prefix .. tostring(index)
		part.Anchored = true
		part.CanCollide = spec.collide ~= false
		part.CastShadow = spec.collide ~= false
		part.Shape = spec.shape or Enum.PartType.Block
		part.Size = spec.size
		part.CFrame = origin * spec.offset
		part.Color = spec.color
		part.Material = spec.material or Enum.Material.SmoothPlastic
		part.Transparency = spec.transparency or 0
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		if spec.light then
			local light = Instance.new("PointLight")
			-- Lampu ruang dalam harus redup (ruang tertutup cepat silau); lampu taman boleh terang.
			light.Range = if alwaysLit then 26 else 18
			light.Brightness = if alwaysLit then 0.3 else 2
			light.Color = spec.color
			light.Shadows = false
			light.Parent = part
			if not alwaysLit then
				CollectionService:AddTag(part, DayNightConfig.TAG_LIGHT)
			end
		end
		if spec.bounce then
			-- Pantulan dihitung di client pemilik karakter (lihat HouseUiController).
			part:SetAttribute(HouseConfig.ATTR_BOUNCE, spec.bounce)
			CollectionService:AddTag(part, HouseConfig.TAG_BOUNCE)
		end
		part.Parent = model
	end
end

local function buildItem(house: House, slotIndex: number, def: HouseConfig.ItemDef)
	local slot = HouseConfig.YARD_SLOTS[slotIndex]
	local model = Instance.new("Model")
	model.Name = `Hiasan_{house.id}_{slotIndex}_{def.id}`
	buildParts(model, house.base * slot.offset, def.parts, def.id, false)
	model.Parent = itemFolder
	house.items[slotIndex] = model
end

-- ---------------------------------------------------------------- lantai dua

-- Tingkat upgrade yang membuka lantai dua (HouseConfig.UPGRADES, story = true).
local STORY_LEVEL = math.huge
for _, upgrade in HouseConfig.UPGRADES do
	if upgrade.story then
		STORY_LEVEL = math.min(STORY_LEVEL, upgrade.level)
	end
end
local STORY_PAINT =
	{ ShellWall = "wall", ShellBrick = "wall", ShellRoof = "roof", ShellDoor = "door" }
local SHELL_MATERIAL: { [string]: Enum.Material } = {
	ShellStone = Enum.Material.Concrete,
	ShellBrick = Enum.Material.Brick,
	ShellWood = Enum.Material.WoodPlanks,
	ShellLeaf = Enum.Material.Grass,
}
local SHELL_TRIM = Color3.fromRGB(246, 246, 242)

-- Pintu tangga (dinding selatan, menghadap ke dalam) dengan papan penunjuk di atasnya.
local function stairDoor(model: Instance, origin: CFrame, name: string, label: string): Part
	local door = Instance.new("Part")
	door.Name = name
	door.Anchored = true
	door.Size = Vector3.new(4.4, 7.4, 0.4)
	door.CFrame = origin * HouseConfig.STAIR_DOOR
	door.Color = Color3.fromRGB(150, 100, 60)
	door.Material = Enum.Material.Wood
	door.Parent = model
	local sign = Instance.new("Part")
	sign.Name = name .. "Papan"
	sign.Anchored = true
	sign.CanCollide = false
	sign.Size = Vector3.new(4.4, 1.1, 0.2)
	sign.CFrame = door.CFrame * CFrame.new(0, 4.45, -0.1)
	sign.Color = Color3.fromRGB(70, 52, 42)
	sign.Material = Enum.Material.Wood
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(1, 1)
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.TextColor3 = Color3.fromRGB(255, 240, 205)
	text.Text = label
	text.Parent = gui
	gui.Parent = sign
	sign.Parent = model
	return door
end

local function upperOrigin(house: House): CFrame
	local position = house.base.Position
	return CFrame.new(position.X, HouseConfig.INTERIOR_HEIGHT + HouseConfig.UPPER_LIFT, position.Z)
end

-- Pemindahan harus selesai sebelum lantai dilepas, termasuk saat jeda portal masih aktif.
local function moveOccupants(center: Vector3, radius: number, destination: CFrame)
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = if character then character.PrimaryPart else nil
		if character and root and (root.Position - center).Magnitude < radius then
			if player:GetAttribute("HotelTidur") then
				HotelService.wake(player, true)
			end
			local human = character:FindFirstChildOfClass("Humanoid")
			if human and human.SeatPart then
				local weld = human.SeatPart:FindFirstChild("SeatWeld")
				if
					weld
					and weld:IsA("Weld")
					and weld.Part1
					and weld.Part1:IsDescendantOf(character)
				then
					weld:Destroy()
				end
				human.Sit = false
			end
			character:PivotTo(destination)
			root.AssemblyLinearVelocity = Vector3.zero
		end
	end
end

local function clearUpper(house: House, leaving: boolean?)
	local interior = house.interior
	local up = if interior then interior:FindFirstChild("TanggaNaik") else nil
	if up and up:IsA("BasePart") then
		PortalService.removePortal(up)
		local sign = interior and interior:FindFirstChild("TanggaNaikPapan")
		if sign then
			sign:Destroy()
		end
		up:Destroy()
	end
	local upper = house.upper
	if upper == nil then
		return
	end
	house.upper = nil
	local down = upper:FindFirstChild("TanggaTurun")
	if down and down:IsA("BasePart") then
		PortalService.removePortal(down)
	end
	local center = upperOrigin(house).Position
	local destination = if interior and not leaving
		then CFrame.new(center - Vector3.new(0, HouseConfig.UPPER_LIFT - 3, -4))
		else house.base * DOOR_FRONT
	moveOccupants(center, 30, destination)
	upper:Destroy()
end

-- Kamar atas + pintu tangga di ruang bawah, bila Lantai Dua terpasang dan ruang bawah sudah ada.
local function buildUpper(house: House)
	clearUpper(house)
	local interior = house.interior
	if interior == nil or house.level < STORY_LEVEL then
		return
	end
	local origin = upperOrigin(house)
	local model = Instance.new("Model")
	model.Name = `KamarAtas_{house.id}`
	buildParts(model, origin, shellSpecs, "atas", true)
	buildParts(model, origin, HouseConfig.UPPER_ROOM, "perabotAtas", true)
	local down = stairDoor(model, origin, "TanggaTurun", "⬇ Lantai 1")
	model.Parent = itemFolder
	house.upper = model
	local below = origin - Vector3.new(0, HouseConfig.UPPER_LIFT, 0)
	local up = stairDoor(interior, below, "TanggaNaik", "⬆ Lantai 2")
	PortalService.addPortal(
		up,
		`rumah{house.id}TanggaBawah`,
		`rumah{house.id}TanggaAtas`,
		"Naik tangga"
	)
	PortalService.addPortal(
		down,
		`rumah{house.id}TanggaAtas`,
		`rumah{house.id}TanggaBawah`,
		"Turun tangga"
	)
end

-- Simpan kulit bawaan alamat. Klon dari pergantian sebelumnya boleh dibuang setelah masa tunggu.
local function retire(house: House, parts: { BasePart })
	for _, part in parts do
		part:RemoveTag(HouseConfig.STORY_OLD_TAG)
		part:RemoveTag(HouseConfig.STORY_NEW_TAG)
		if parts == house.defaultShell then
			part.Parent = storedFolder
		else
			local slot = STORY_PAINT[part.Name]
			if slot then
				local group = house.groups[slot]
				local index = table.find(group, part)
				if index then
					table.remove(group, index)
				end
			end
			house.original[part] = nil
			part:Destroy()
		end
	end
end

local function compatible(house: House, id: string): boolean
	local design = HouseConfig.design(id)
	local folder = ServerStorage:FindFirstChild("AsetRumah")
	local template = if folder then folder:FindFirstChild(id) else nil
	return template ~= nil
		and (
			not house.model:FindFirstChild("Garage")
			or not ((design and design.noGarage) or template:GetAttribute("NoGarage"))
		)
end

-- Templat tetap id dasar untuk HouseFurnish dan HouseThemes. skin mencatat varian luar.
local function applyStory(house: House, design: string?, on: boolean): boolean
	if not house.owner then
		if house.retiring then
			retire(house, house.retiring)
		end
		house.retiring = nil
		if house.shell ~= house.defaultShell then
			retire(house, house.shell)
		end
		for _, part in house.defaultShell do
			part:RemoveTag(HouseConfig.STORY_NEW_TAG)
			part.Parent = house.model
		end
		house.shell = house.defaultShell
		house.skin = house.defaultDesign
		house.model:SetAttribute("Templat", house.defaultDesign)
		return true
	end
	if not design then
		return false
	end
	local variantName = if on then HouseConfig.STORY_VARIANT[design] or design else design
	if house.skin == variantName then
		return true
	end
	local old = house.shell
	if house.retiring or #old == 0 then
		return false
	end
	local folder = ServerStorage:FindFirstChild("AsetRumah")
	local template = if folder then folder:FindFirstChild(design) else nil
	local variant = if folder then folder:FindFirstChild(variantName) else nil
	local ref = if variant then variant:FindFirstChild("ShellRef") else nil
	if not template or not variant or not ref or not ref:IsA("BasePart") then
		return false
	end
	local looks: { [string]: BasePart } = {}
	for _, part in house.defaultShell do
		looks[part.Name] = part
	end
	local origin = ref.CFrame * CFrame.new(0, -ref.Size.Y / 2, 0)
	local added: { BasePart } = {}
	for _, piece in variant:GetChildren() do
		if piece:IsA("MeshPart") and piece ~= ref then
			local clone = piece:Clone()
			clone.CFrame = house.base * origin:ToObjectSpace(piece.CFrame)
			clone.Anchored = true
			clone.CanCollide = false
			clone.CanTouch = false
			clone.CanQuery = false
			clone.DoubleSided = true -- jangan sampai ada dinding tembus pandang
			local look = looks[piece.Name]
			if look then
				clone.Color = house.original[look] or look.Color
				clone.Material = look.Material
				clone.MaterialVariant = look.MaterialVariant
				clone.Reflectance = look.Reflectance
				clone.CastShadow = look.CastShadow
				for _, tag in look:GetTags() do
					CollectionService:AddTag(clone, tag)
				end
			else
				clone.Color = SHELL_TRIM
				clone.Material = SHELL_MATERIAL[piece.Name] or Enum.Material.SmoothPlastic
				clone.CastShadow = false
				if piece.Name == "ShellGlass" then
					clone.Color = Color3.fromRGB(150, 205, 235)
					clone.Reflectance = 0.28
					clone:AddTag("NightWindow")
				end
			end
			clone:SetAttribute("HouseShell", true)
			clone:SetAttribute("LantaiDua", variantName ~= design)

			local color = template:GetAttribute(piece.Name:sub(6) .. "Color")
			if typeof(color) == "Color3" then
				clone.Color = color
			end
			local material = template:GetAttribute(piece.Name:sub(6) .. "Material")
			if type(material) == "string" then
				pcall(function()
					clone.Material = (Enum.Material :: any)[material]
				end)
			end
			table.insert(added, clone)
		end
	end
	if #added == 0 then
		return false
	end
	for _, clone in added do
		local slot = STORY_PAINT[clone.Name]
		if slot then
			table.insert(house.groups[slot], clone)
			house.original[clone] = clone.Color
		end
	end
	house.shell = added
	house.retiring = old
	house.skin = variantName
	house.model:SetAttribute("Templat", design)
	for _, part in old do
		part:AddTag(HouseConfig.STORY_OLD_TAG)
	end
	for _, clone in added do
		clone:AddTag(HouseConfig.STORY_NEW_TAG)
		clone.Parent = house.model
	end
	task.delay(HouseConfig.STORY_HOLD, function()
		if house.shell ~= added then
			return
		end
		retire(house, old)
		house.retiring = nil
		for _, clone in added do
			clone:RemoveTag(HouseConfig.STORY_NEW_TAG)
		end
	end)
	return true
end

-- Isi rumah: ruang berperabot tepat di atas rumah (jauh di langit), dimasuki lewat pintu (PortalService).
local function clearInterior(house: House)
	clearUpper(house, true)
	local door = house.model:FindFirstChild("Door")
	if door and door:IsA("BasePart") then
		PortalService.removePortal(door)
	end
	local interior = house.interior
	if interior then
		-- Siapa pun yang masih di dalam dikembalikan ke depan rumah supaya tidak jatuh.
		local pos = house.base.Position
		moveOccupants(
			Vector3.new(pos.X, HouseConfig.INTERIOR_HEIGHT, pos.Z),
			25,
			house.base * DOOR_FRONT
		)
		interior:Destroy()
		house.interior = nil
	end
end

-- Kasur bawaan (HouseFurnish "ranjang": tengah x -9.8 z -5.0, kepala di dinding barat): pelat tidur tak
-- terlihat bertag HotelBed, jadi tidur/bangun memakai sistem kasur hotel (HotelService, HotelController).
local BED_CENTER = Vector3.new(-9.8, 0, -5.0)
local BED_TOP: { [string]: number } = { rumah_j = 1.75, rumah_l = 1.95 } -- tinggi kasur; tipe lain 1.95

local function addBed(model: Model, origin: CFrame, template: any)
	local top = if type(template) == "string" then BED_TOP[template] or 1.95 else 1.95
	local plate = Instance.new("Part")
	plate.Name = "TempatTidur"
	plate.Anchored = true
	plate.CanCollide = false
	plate.CanQuery = true
	plate.Transparency = 1
	plate.Size = Vector3.new(4.4, 0.2, 6.2) -- X = lebar kasur, Z = panjang (arah kepala)
	-- sumbu Z lokal = arah kepala (barat, -X ruang); HotelService membaringkan badan 0,4 stud ke arah kepala
	local pos = BED_CENTER + Vector3.new(0.4, top - 0.1, 0)
	plate.CFrame = origin * CFrame.fromMatrix(pos, Vector3.zAxis, Vector3.yAxis, -Vector3.xAxis)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Tidur"
	prompt.ActionText = "Tidur"
	prompt.ObjectText = "Kasur"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0.4
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Parent = plate
	plate.Parent = model
	CollectionService:AddTag(plate, "HotelBed")
end

local function buildInterior(house: House)
	clearInterior(house)
	local position = house.base.Position
	local origin = CFrame.new(position.X, HouseConfig.INTERIOR_HEIGHT, position.Z)
	local model = Instance.new("Model")
	model.Name = `IsiRumah_{house.id}`
	buildParts(model, origin, shellSpecs, "ruang", true)
	local exit = Instance.new("Part")
	exit.Name = "PintuKeluar"
	exit.Anchored = true
	exit.Size = Vector3.new(4.4, 7.4, 0.4)
	exit.CFrame = origin * HouseConfig.INTERIOR_DOOR
	exit.Color = Color3.fromRGB(120, 80, 50)
	exit.Material = Enum.Material.Wood
	exit.Parent = model
	addBed(model, origin, house.model:GetAttribute("Templat"))
	model.Parent = itemFolder
	house.interior = model
	if house.owner then
		interiorBuilt:Fire(house.owner, model, origin)
	end
	buildUpper(house)

	local door = house.model:FindFirstChild("Door")
	if door and door:IsA("BasePart") then
		PortalService.addPortal(door, `rumah{house.id}Luar`, `rumah{house.id}Dalam`, "Masuk")
		PortalService.addPortal(exit, `rumah{house.id}Dalam`, `rumah{house.id}Luar`, "Keluar")
	end
end

local function clearItem(house: House, slotIndex: number)
	local model = house.items[slotIndex]
	if model then
		model:Destroy()
		house.items[slotIndex] = nil
	end
end

local function applyPaint(house: House, hd: HouseData?)
	for slot, parts in house.groups do
		local palette = HouseConfig.PAINT[slot]
		local index = if hd then hd.paint[slot] else nil
		local color: Color3? = if type(index) == "number" then palette[index] else nil
		for _, part in parts do
			if color == nil then
				part.Color = house.original[part]
			elseif part.Name == "Garage" or part.Name == "ShellGarage" then
				part.Color = color:Lerp(Color3.new(1, 1, 1), 0.25)
			else
				part.Color = color
			end
		end
	end
end

-- Pohon, bangku, semak, dan bunga peta di sekitar rumah (kandidat yang disimpan saat upgrade).
local function scenery(): { { inst: Instance, pos: Vector3 } }
	if sceneryCache then
		return sceneryCache
	end
	local list: { { inst: Instance, pos: Vector3 } } = {}
	local function add(inst: Instance)
		if inst:IsA("Model") then
			local cf, _ = inst:GetBoundingBox()
			table.insert(list, { inst = inst, pos = cf.Position })
		elseif inst:IsA("BasePart") then
			table.insert(list, { inst = inst, pos = inst.Position })
		end
	end
	local map = Workspace:FindFirstChild("Map")
	if map then
		local yard = map:FindFirstChild("HalamanHiasan")
		if yard then
			for _, group in yard:GetChildren() do
				for _, child in group:GetChildren() do
					add(child)
				end
			end
		end
		local sceneryFolder = map:FindFirstChild("Scenery")
		local perumahan = if sceneryFolder then sceneryFolder:FindFirstChild("Perumahan") else nil
		if perumahan then
			for _, inst in perumahan:GetDescendants() do
				if
					(inst:IsA("Model") or inst:IsA("BasePart"))
					and inst.Parent
					and inst.Parent:IsA("Folder")
				then
					add(inst)
				end
			end
		end
		for _, inst in map:GetDescendants() do
			if inst.Name == "PohonRindang" and inst:IsA("Model") then
				add(inst)
			end
		end
	end
	sceneryCache = list
	return list
end

local function restoreScenery(house: House)
	for _, entry in house.hidden do
		if entry.inst.Parent == storedFolder then
			entry.inst.Parent = entry.parent
		end
	end
	table.clear(house.hidden)
end

local function hideScenery(house: House)
	local zone = HouseConfig.UPGRADE_ZONE
	for _, entry in scenery() do
		local inst = entry.inst
		local parent = inst.Parent
		if parent and parent ~= storedFolder then
			local p = house.base:PointToObjectSpace(entry.pos)
			if p.X > zone.minX and p.X < zone.maxX and p.Z > zone.minZ and p.Z < zone.maxZ then
				table.insert(house.hidden, { inst = inst, parent = parent })
				inst.Parent = storedFolder
			end
		end
	end
end

-- Halaman belakang sesuai tingkat upgrade (nil/0 = kosong, peta kembali seperti semula).
-- Kolam berair sungguhan (Terrain Water, bisa berenang). Tanah di lubang disimpan lalu dikosongkan; rumput part
-- halaman yang menutupi lubang disembunyikan dan diganti potongan di sekelilingnya. Semua dikembalikan saat lepas.
local VOXEL = 4
local CORNERS = {
	Vector3.new(-1, -1, -1),
	Vector3.new(1, -1, -1),
	Vector3.new(-1, 1, -1),
	Vector3.new(1, 1, -1),
	Vector3.new(-1, -1, 1),
	Vector3.new(1, -1, 1),
	Vector3.new(-1, 1, 1),
	Vector3.new(1, 1, 1),
}

local function restoreTerrain(house: House)
	local saved = house.terrain
	if saved == nil then
		return
	end
	house.terrain = nil
	workspace.Terrain:WriteVoxels(saved.region, VOXEL, saved.materials, saved.occupancy)
	for _, entry in saved.hidden do
		entry.part.Transparency = entry.transparency
		entry.part.CanCollide = entry.collide
	end
end

-- Kotak dunia (sumbu-sejajar) dari kotak berputar.
local function worldBounds(cf: CFrame, size: Vector3): (Vector3, Vector3)
	local lo = Vector3.one * math.huge
	local hi = -lo
	for _, corner in CORNERS do
		local point = cf:PointToWorldSpace(corner * size / 2)
		lo = lo:Min(point)
		hi = hi:Max(point)
	end
	return lo, hi
end

-- Rumput part tipis di atas lubang: sembunyikan, ganti empat potongan di sekeliling lubang (anak `model`).
local function cutLawn(house: House, hole: CFrame, holeSize: Vector3, model: Model, hidden: { any })
	local map = workspace:FindFirstChild("Map")
	local zone = if map then map:FindFirstChild("Neighborhoods") else nil
	local landscaping = if zone then zone:FindFirstChild("HouseLandscaping") else nil
	local yard = if landscaping
		then landscaping:FindFirstChild("Halaman_" .. house.model.Name)
		else nil
	if yard == nil then
		return
	end
	for _, part in yard:GetDescendants() do
		if not part:IsA("BasePart") or part.Transparency >= 1 then
			continue
		end
		-- sudut lubang dalam ruang part
		local lo = Vector3.one * math.huge
		local hi = -lo
		for _, corner in CORNERS do
			local point =
				part.CFrame:PointToObjectSpace(hole:PointToWorldSpace(corner * holeSize / 2))
			lo = lo:Min(point)
			hi = hi:Max(point)
		end
		local half = part.Size / 2
		local x0, x1 = math.max(lo.X, -half.X), math.min(hi.X, half.X)
		local z0, z1 = math.max(lo.Z, -half.Z), math.min(hi.Z, half.Z)
		if x0 >= x1 or z0 >= z1 or part.Position.Y < hole.Position.Y - holeSize.Y / 2 then
			continue
		end
		table.insert(
			hidden,
			{ part = part, transparency = part.Transparency, collide = part.CanCollide }
		)
		part.Transparency = 1
		part.CanCollide = false
		if part.Size.Y > 0.3 then
			continue -- hiasan kecil (batu, bedeng) cukup disembunyikan
		end
		local pieces = {
			{ -half.X, x0, -half.Z, half.Z },
			{ x1, half.X, -half.Z, half.Z },
			{ x0, x1, -half.Z, z0 },
			{ x0, x1, z1, half.Z },
		}
		for _, r in pieces do
			if r[2] - r[1] > 0.05 and r[4] - r[3] > 0.05 then
				local piece = part:Clone()
				piece:ClearAllChildren()
				piece.Name = part.Name .. "Potong"
				piece.Transparency = 0
				piece.CanCollide = part.CanCollide
				piece.Size = Vector3.new(r[2] - r[1], part.Size.Y, r[4] - r[3])
				piece.CFrame = part.CFrame * CFrame.new((r[1] + r[2]) / 2, 0, (r[3] + r[4]) / 2)
				piece.Parent = model
			end
		end
	end
end

local function fillWater(
	house: House,
	water: {
		offset: CFrame,
		size: Vector3,
		clear: { offset: CFrame, size: Vector3 },
	},
	model: Model
)
	local hole = house.base * water.clear.offset
	local lo, hi = worldBounds(hole, water.clear.size)
	local pad = Vector3.one * VOXEL
	local region = Region3.new(lo - pad, hi + pad):ExpandToGrid(VOXEL)
	local materials, occupancy = workspace.Terrain:ReadVoxels(region, VOXEL)
	local hidden = {}
	house.terrain = {
		region = region,
		materials = materials :: any,
		occupancy = occupancy :: any,
		hidden = hidden,
	}
	cutLawn(house, hole, water.clear.size, model, hidden)
	workspace.Terrain:FillBlock(hole, water.clear.size, Enum.Material.Air)
	workspace.Terrain:FillBlock(house.base * water.offset, water.size, Enum.Material.Water)
end

local function applyUpgrade(house: House, hd: HouseData?)
	if house.upgrade then
		house.upgrade:Destroy()
		house.upgrade = nil
	end
	restoreTerrain(house)
	local level = if hd then hd.level or 0 else 0
	house.level = level
	local design = if hd then hd.design else nil
	if
		not design
		or not compatible(house, design)
		or not applyStory(house, design, level >= STORY_LEVEL)
	then
		applyStory(house, house.defaultDesign, level >= STORY_LEVEL)
	end
	applyPaint(house, hd)
	buildUpper(house)
	if level <= 0 then
		restoreScenery(house)
		return
	end
	if #house.hidden == 0 then
		hideScenery(house)
	end
	local model = Instance.new("Model")
	model.Name = `HalamanBelakang_{house.id}`
	for _, upgrade in HouseConfig.UPGRADES do
		if upgrade.level <= level then
			buildParts(model, house.base, upgrade.parts, upgrade.id, false)
			if upgrade.water then
				fillWater(house, upgrade.water, model)
			end
		end
	end
	model.Parent = itemFolder
	house.upgrade = model
end

local function applyItems(house: House, hd: HouseData?)
	for slotIndex in HouseConfig.YARD_SLOTS do
		clearItem(house, slotIndex)
		local itemId = if hd then hd.items[tostring(slotIndex)] else nil
		local def = if type(itemId) == "string" then HouseConfig.item(itemId) else nil
		if def then
			buildItem(house, slotIndex, def)
		end
	end
end

local function setSign(house: House, owner: Player?)
	if house.sign then
		house.sign:Destroy()
		house.sign = nil
	end
	local door = house.model:FindFirstChild("Door")
	if owner == nil or door == nil then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "PapanNama"
	gui.Size = UDim2.fromScale(12, 1.8)
	gui.StudsOffset = Vector3.new(0, 6, 3) -- maju ke arah kamera supaya tidak terpotong dinding
	gui.MaxDistance = 80
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	local status = if house.locked then " 🔒" else " 🔓"
	label.Text = (if owner:GetAttribute("VIP") == true then "⭐ " else "")
		.. "Rumah "
		.. owner.DisplayName
		.. status
	label.Parent = gui
	gui.Parent = door
	house.sign = gui
end

-- house.locked di model adalah status efektif. Data menyimpan pilihan setelah pesta.
function HouseService.refreshAccess(player: Player)
	local data: any = DataService.getData(player)
	if not data then
		return
	end
	local s = data.social
	local mode = if type(s) == "table" then s.access else nil
	if not SocialConfig.validAccess(mode) then
		mode = SocialConfig.DEFAULT_ACCESS
	end
	local house = byPlayer[player]
	local untilTime = player:GetAttribute(SocialConfig.ATTR_PARTY)
	if type(untilTime) == "number" and untilTime > os.time() then
		mode = "open"
	elseif data.house.locked then
		mode = "locked"
	end
	player:SetAttribute(SocialConfig.ATTR_ACCESS, mode)
	if not house then
		return
	end
	house.locked = mode == "locked"
	house.model:SetAttribute("HouseLocked", house.locked)
	local door = house.model:FindFirstChild("Door")
	if door and door:IsA("BasePart") then
		door:SetAttribute("PortalOwnerId", player.UserId)
		door:SetAttribute("PortalLocked", house.locked)
	end
	setSign(house, player)
	publish(player)
end

local function claim(player: Player, house: House, hd: HouseData)
	house.owner = player
	byPlayer[player] = house
	house.model:SetAttribute(HouseConfig.ATTR_OWNER_ID, player.UserId)
	house.model:SetAttribute(HouseConfig.ATTR_OWNER_NAME, player.DisplayName)
	local data: any = DataService.getData(player)
	if data and type(data.social) == "table" and data.social.access == "locked" then
		hd.locked = true
		data.social.access = SocialConfig.DEFAULT_ACCESS
	end
	applyItems(house, hd)
	applyUpgrade(house, hd)
	HouseService.refreshAccess(player)
	buildInterior(house)
end

local function release(player: Player)
	local house = byPlayer[player]
	if house == nil then
		return
	end
	byPlayer[player] = nil
	house.owner = nil
	clearGuests(player, house)
	house.locked = false
	house.model:SetAttribute(HouseConfig.ATTR_OWNER_ID, 0)
	house.model:SetAttribute(HouseConfig.ATTR_OWNER_NAME, "")
	house.model:SetAttribute("HouseLocked", false)
	local door = house.model:FindFirstChild("Door")
	if door and door:IsA("BasePart") then
		door:SetAttribute("PortalOwnerId", 0)
		door:SetAttribute("PortalLocked", false)
	end
	applyItems(house, nil)
	applyUpgrade(house, nil)
	clearInterior(house)
	setSign(house, nil)
end

-- Rumah kosong setipe yang paling dekat dengan rumah asli pemain.
local function findSubstitute(tier: string, near: Vector3): House?
	local best: House? = nil
	local bestDistance = math.huge
	for _, house in houses do
		if house.owner == nil and house.tier == tier then
			local distance = (house.base.Position - near).Magnitude
			if distance < bestDistance then
				best, bestDistance = house, distance
			end
		end
	end
	return best
end

-- Rumah pertama gratis: pemain yang belum pernah menerimanya otomatis mendapat Rumah Mungil
-- kosong yang paling dekat dengan titik lahir. Dijual lagi tidak menghasilkan uang (harga 0).
local function grantStarter(player: Player, data: Types.PlayerData)
	if data.starterHouse == true then
		return
	end
	data.starterHouse = true
	if data.house.id ~= 0 then
		return
	end
	local spawn = Workspace:FindFirstChildWhichIsA("SpawnLocation", true)
	local house =
		findSubstitute(HouseConfig.STARTER_TIER, if spawn then spawn.Position else Vector3.zero)
	if house == nil then
		data.starterHouse = nil -- belum ada rumah kosong, coba lagi saat masuk berikutnya
		return
	end
	local hd = emptyHouse()
	hd.id = house.id
	hd.tier = house.tier
	hd.boughtAt = os.time()
	data.house = hd
	claim(player, house, hd)
	task.delay(5, function()
		if player.Parent then
			EconomyService.notify(
				player,
				"Selamat datang! Kamu dapat Rumah Mungil GRATIS. Tekan tombol Pulang untuk ke sana."
			)
		end
	end)
end

local function onProfileLoaded(player: Player)
	local data = DataService.getData(player)
	if not data then
		return
	end
	local hd = sanitize(data)
	if hd.id ~= 0 then
		local house = houses[hd.id]
		if house and house.owner == nil and house.tier == hd.tier then
			claim(player, house, hd)
		else
			local near = if house then house.base.Position else Vector3.zero
			local substitute = findSubstitute(hd.tier, near)
			if substitute then
				claim(player, substitute, hd)
				EconomyService.notify(
					player,
					"Rumahmu sedang ditempati, kamu dapat rumah pengganti dulu ya."
				)
			end
		end
	end
	grantStarter(player, data)
	if not byPlayer[player] then
		HouseService.refreshAccess(player)
		publish(player)
	end
end

-- ---------------------------------------------------------------- remote handler

local function buy(player: Player, houseId: any): HouseResult
	if not isInteger(houseId, 1, 100000) then
		return result(false, "Rumah tidak dikenal.")
	end
	local house = houses[houseId]
	local data = DataService.getData(player)
	if house == nil or data == nil then
		return result(false, "Rumah tidak dikenal.")
	end
	if data.house.id ~= 0 then
		return result(false, "Kamu sudah punya rumah. Jual dulu rumah lamamu kalau mau pindah.")
	end
	if house.owner ~= nil then
		return result(false, "Rumah ini sudah ada pemiliknya.")
	end
	local character = player.Character
	local root = if character then character.PrimaryPart else nil
	if
		root == nil
		or (root.Position - house.base.Position).Magnitude > HouseConfig.BUY_DISTANCE
	then
		return result(false, "Datangi dulu rumahnya ya.")
	end
	local tier = HouseConfig.tier(house.tier) :: HouseConfig.Tier
	if not EconomyService.trySpend(player, tier.price, "house:" .. tier.id) then
		return result(false, "Uangmu belum cukup. Harganya " .. Format.money(tier.price) .. ".")
	end
	local hd = emptyHouse()
	hd.id = house.id
	hd.tier = house.tier
	hd.boughtAt = os.time()
	data.house = hd
	claim(player, house, hd)
	return result(true, "Selamat! " .. HouseConfig.address(house.id) .. " sekarang milikmu.")
end

local function sell(player: Player): HouseResult
	local data = DataService.getData(player)
	if data == nil or data.house.id == 0 then
		return result(false, "Kamu belum punya rumah.")
	end
	local refund = HouseConfig.sellPrice(data.house.tier)
		+ HouseConfig.upgradeRefund(data.house.level or 0)
	release(player)
	data.house = emptyHouse()
	HouseService.refreshAccess(player)
	if refund > 0 then
		EconomyService.addMoney(player, refund, "house:sell")
	end
	publish(player)
	return result(true, "Rumah terjual. Kamu dapat " .. Format.money(refund) .. ".")
end

local function paint(player: Player, slot: any, index: any): HouseResult
	local data = DataService.getData(player)
	local house = byPlayer[player]
	if data == nil or data.house.id == 0 or house == nil then
		return result(false, "Kamu belum punya rumah.")
	end
	local palette = if type(slot) == "string" then HouseConfig.PAINT[slot] else nil
	if palette == nil or not isInteger(index, 0, #palette) then
		return result(false, "Pilihan cat tidak dikenal.")
	end
	local hd = data.house
	if (hd.paint[slot] or 0) == index then
		return result(true, "Warnanya sudah itu.")
	end
	if
		index ~= 0 and not EconomyService.trySpend(player, HouseConfig.PAINT_PRICE, "house:paint")
	then
		return result(
			false,
			"Uangmu belum cukup untuk cat (" .. Format.money(HouseConfig.PAINT_PRICE) .. ")."
		)
	end
	hd.paint[slot] = index
	applyPaint(house, hd)
	publish(player)
	return result(true, if index == 0 then "Warna asli dikembalikan." else "Cat baru terpasang!")
end

local function setItem(player: Player, slotIndex: any, itemId: any): HouseResult
	local data = DataService.getData(player)
	local house = byPlayer[player]
	if data == nil or data.house.id == 0 or house == nil then
		return result(false, "Kamu belum punya rumah.")
	end
	if not isInteger(slotIndex, 1, #HouseConfig.YARD_SLOTS) or type(itemId) ~= "string" then
		return result(false, "Pilihan hiasan tidak dikenal.")
	end
	local hd = data.house
	local key = tostring(slotIndex)
	if itemId == "" then
		hd.items[key] = nil
		clearItem(house, slotIndex)
		publish(player)
		return result(true, "Hiasan disimpan ke gudang.")
	end
	local def = HouseConfig.item(itemId)
	if def == nil then
		return result(false, "Pilihan hiasan tidak dikenal.")
	end
	if hd.items[key] == itemId then
		return result(true, "Hiasan itu sudah terpasang di sana.")
	end
	if not EconomyService.trySpend(player, def.price, "house:item:" .. def.id) then
		return result(false, "Uangmu belum cukup. Harganya " .. Format.money(def.price) .. ".")
	end
	hd.items[key] = itemId
	clearItem(house, slotIndex)
	buildItem(house, slotIndex, def)
	publish(player)
	return result(true, def.name .. " terpasang di halaman!")
end

local function goHome(player: Player): HouseResult
	local house = byPlayer[player]
	if house == nil then
		return result(false, "Kamu belum punya rumah.")
	end
	local now = os.clock()
	local last = lastHome[player]
	if last and now - last < HouseConfig.HOME_COOLDOWN then
		local left = math.ceil(HouseConfig.HOME_COOLDOWN - (now - last))
		return result(false, `Tunggu {left} detik lagi sebelum pulang.`)
	end
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if character == nil or humanoid == nil or humanoid.Health <= 0 then
		return result(false, "Belum bisa pulang sekarang.")
	end
	lastHome[player] = now
	if humanoid.SeatPart then
		humanoid.Sit = false
		task.wait(0.15)
	end
	character:PivotTo(house.base * DOOR_FRONT)
	return result(true, "Selamat datang di rumah!")
end

local function changeDesign(player: Player, id: any): HouseResult
	local data = DataService.getData(player)
	local house = byPlayer[player]
	if not data or data.house.id == 0 or not house or house.owner ~= player then
		return result(false, "Kamu belum punya rumah.")
	end
	if type(id) ~= "string" or not HouseConfig.design(id) then
		return result(false, "Desain tidak dikenal.")
	end
	if house.model:GetAttribute("Templat") == id then
		return result(false, "Desain ini sudah terpasang.")
	end
	if house.retiring then
		return result(false, "Tunggu sampai rumah selesai berganti bentuk.")
	end
	local untilTime = player:GetAttribute(SocialConfig.ATTR_PARTY)
	if type(untilTime) == "number" and untilTime > os.time() then
		return result(false, "Tunggu sampai pesta selesai.")
	end
	local now = os.clock()
	local last = lastDesign[player]
	if last and now - last < HouseConfig.DESIGN_COOLDOWN then
		return result(false, "Tunggu 60 detik setelah ganti desain.")
	end
	local folder = ServerStorage:FindFirstChild("AsetRumah")
	if
		not folder
		or not folder:FindFirstChild(id)
		or not folder:FindFirstChild(HouseFurnish.modelName(id))
	then
		return result(false, "Desain ini belum tersedia.")
	end
	if not compatible(house, id) then
		return result(false, "Tidak muat di rumah bergarasi.")
	end
	if not applyStory(house, id, house.level >= STORY_LEVEL) then
		return result(false, "Desain ini belum tersedia.")
	end
	lastDesign[player] = now
	data.house.design = id
	applyPaint(house, data.house)
	buildInterior(house)
	publish(player)
	designChanged:Fire(player, id)
	return result(true, "Desain rumahmu sudah diganti!")
end

-- Beli tingkat upgrade berikutnya (berurutan: taman dulu, lalu kolam, lalu gazebo).
local function buyUpgrade(player: Player): HouseResult
	local data = DataService.getData(player)
	local house = byPlayer[player]
	if data == nil or data.house.id == 0 or house == nil then
		return result(false, "Kamu belum punya rumah.")
	end
	local hd = data.house
	local nextUpgrade = HouseConfig.upgrade((hd.level or 0) + 1)
	if nextUpgrade == nil then
		return result(false, "Rumahmu sudah di tingkat tertinggi.")
	end
	if nextUpgrade.story and house.retiring then
		return result(false, "Tunggu sampai rumah selesai berganti bentuk.")
	end
	if
		not EconomyService.trySpend(player, nextUpgrade.price, "house:upgrade:" .. nextUpgrade.id)
	then
		return result(
			false,
			"Uangmu belum cukup. Harganya " .. Format.money(nextUpgrade.price) .. "."
		)
	end
	hd.level = nextUpgrade.level
	applyUpgrade(house, hd)
	publish(player)
	return result(
		true,
		nextUpgrade.done or (nextUpgrade.name .. " sudah jadi! Lihat di belakang rumahmu.")
	)
end

function HouseService.setLocked(player: Player, locked: any): HouseResult
	if type(locked) ~= "boolean" then
		return result(false, "Pilihan tidak dikenal.")
	end
	local data = DataService.getData(player)
	local house = byPlayer[player]
	if not data or not house then
		return result(false, "Kamu belum punya rumah.")
	end
	local untilTime = player:GetAttribute(SocialConfig.ATTR_PARTY)
	if locked and type(untilTime) == "number" and untilTime > os.time() then
		return result(false, "Rumah tetap terbuka selama pesta.")
	end
	data.house.locked = locked
	if locked then
		clearGuests(player, house)
	end
	HouseService.refreshAccess(player)
	return result(
		true,
		if locked
			then "Rumah dikunci. Hanya kamu yang bisa masuk."
			else "Pintu dibuka kuncinya. Akses rumah kembali seperti semula."
	)
end

-- Izin hanya berlaku untuk satu masa kepemilikan, sampai dikunci lagi.
function HouseService.guestsOf(owner: Player): { [number]: boolean }?
	local house = byPlayer[owner]
	return if house then house.guests else nil
end

-- ---------------------------------------------------------------- API server

-- Studio saja (DebugService "rumahlevel"): pasang tingkat upgrade tanpa membayar, untuk uji.
function HouseService.debugSetLevel(player: Player, level: number): boolean
	local data = DataService.getData(player)
	local house = byPlayer[player]
	if
		data == nil
		or house == nil
		or house.retiring
		or not isInteger(level, 0, #HouseConfig.UPGRADES)
	then
		return false
	end
	data.house.level = level
	applyUpgrade(house, data.house)
	publish(player)
	return true
end

-- Rumah yang ditempati pemain di server ini (untuk sistem lain, mis. misi).
-- Pemilik rumah bernomor `id` di server ini, atau nil.
function HouseService.ownerOf(id: number): Player?
	local house = houses[id]
	return if house then house.owner else nil
end

function HouseService.houseIdOf(player: Player): number?
	local house = byPlayer[player]
	return if house then house.id else nil
end

-- Titik di depan pintu rumah (menghadap keluar).
function HouseService.doorFront(id: number): CFrame?
	local house = houses[id]
	return if house then house.base * DOOR_FRONT else nil
end

-- Ruang dalam rumah pemain (model + CFrame tengah lantai), atau nil bila belum punya rumah.
function HouseService.interiorOf(player: Player): (Model?, CFrame?)
	local house = byPlayer[player]
	if house == nil or house.interior == nil then
		return nil, nil
	end
	local position = house.base.Position
	return house.interior, CFrame.new(position.X, HouseConfig.INTERIOR_HEIGHT, position.Z)
end

function HouseService.getHomePosition(player: Player): Vector3?
	local house = byPlayer[player]
	return if house then (house.base * DOOR_FRONT).Position else nil
end

-- ---------------------------------------------------------------- bootstrap

local function registerHouse(model: Model)
	local id = tonumber(model.Name:match("^Rumah(%d+)$"))
	local body = model:FindFirstChild("Body")
	local door = model:FindFirstChild("Door")
	if id == nil or houses[id] ~= nil or body == nil or door == nil then
		return
	end
	if not body:IsA("BasePart") or not door:IsA("BasePart") then
		return
	end
	local garage = model:FindFirstChild("Garage")
	local stories = if body.Size.Y > TWO_STORY_HEIGHT then 2 else 1
	local house: House = {
		id = id,
		model = model,
		base = body.CFrame * CFrame.new(0, -body.Size.Y / 2 - FOUNDATION_HEIGHT, 0),
		tier = HouseConfig.tierFor(stories, garage ~= nil),
		owner = nil,
		locked = false,
		guests = {},
		groups = { wall = {}, roof = {}, door = {} },
		original = {},
		items = {},
		interior = nil,
		sign = nil,
		upgrade = nil,
		hidden = {},
		terrain = nil,
		level = 0,
		defaultDesign = model:GetAttribute("Templat"),
		defaultShell = {},
		shell = {},
		skin = model:GetAttribute("Templat"),
		retiring = nil,
		upper = nil,
	}
	-- Shell* = part rumah modern dari map/StyleHouses.luau (part lama tetap ada tapi disembunyikan).
	local slotByName = {
		Body = "wall",
		Garage = "wall",
		RoofFront = "roof",
		RoofBack = "roof",
		Door = "door",
		ShellWall = "wall",
		ShellBrick = "wall",
		ShellGarage = "wall",
		ShellRoof = "roof",
		ShellDoor = "door",
	}
	for _, child in model:GetChildren() do
		if
			child:IsA("BasePart")
			and child:GetAttribute("HouseShell")
			and child.Name ~= "ShellGarage"
			and child.Name ~= "ShellGarageDoor"
		then
			table.insert(house.defaultShell, child)
		end
		local slot = slotByName[child.Name]
		if slot and child:IsA("BasePart") then
			table.insert(house.groups[slot], child)
			house.original[child] = child.Color
		end
	end
	house.shell = house.defaultShell
	houses[id] = house

	model:SetAttribute(HouseConfig.ATTR_ID, id)
	model:SetAttribute(HouseConfig.ATTR_TIER, house.tier)
	model:SetAttribute(HouseConfig.ATTR_OWNER_ID, 0)
	model:SetAttribute(HouseConfig.ATTR_OWNER_NAME, "")
	model:SetAttribute("HouseLocked", false)
	if door:IsA("BasePart") then
		door:SetAttribute("PortalOwnerId", 0)
		door:SetAttribute("PortalLocked", false)
	end
	CollectionService:AddTag(model, HouseConfig.TAG_HOUSE)

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "LihatRumah"
	prompt.ActionText = "Lihat rumah"
	prompt.ObjectText = HouseConfig.address(id)
	prompt.HoldDuration = 0.25
	prompt.MaxActivationDistance = 11
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute(HouseConfig.ATTR_PROMPT, id)
	prompt.Parent = door
end

local function bind(name: string, handler: (Player, ...any) -> HouseResult)
	Net.func(name).OnServerInvoke = function(player: Player, ...: any)
		if not allowCall(player) then
			return result(false, "Pelan-pelan ya, coba lagi sebentar.")
		end
		local ok, value = pcall(handler, player, ...)
		if ok then
			return value
		end
		warn(`[House] {name} error: {tostring(value)}`)
		return result(false, "Terjadi kesalahan, coba lagi nanti.")
	end
end

function HouseService.init()
	itemFolder = Instance.new("Folder")
	itemFolder.Name = "HiasanRumah"
	itemFolder.Parent = Workspace
	storedFolder = Instance.new("Folder")
	storedFolder.Name = "HiasanPetaTersimpan"
	storedFolder.Parent = game:GetService("ServerStorage")

	local map = Workspace:FindFirstChild("Map")
	local zone = if map then map:FindFirstChild("Neighborhoods") else nil
	local folder = if zone then zone:FindFirstChild("Houses") else nil
	if folder then
		for _, child in folder:GetChildren() do
			if child:IsA("Model") then
				registerHouse(child)
			end
		end
	else
		warn("[House] Workspace.Map.Neighborhoods.Houses tidak ditemukan")
	end

	bind(Net.Names.HouseBuy, buy)
	bind(Net.Names.HouseSell, sell)
	bind(Net.Names.HousePaint, paint)
	bind(Net.Names.HouseItem, setItem)
	bind(Net.Names.HouseGoHome, goHome)
	bind(Net.Names.HouseLock, HouseService.setLocked)
	bind(Net.Names.HouseDesign, changeDesign)
	bind(Net.Names.HouseUpgrade, buyUpgrade)
end

function HouseService.start()
	DataService.ProfileLoaded:Connect(onProfileLoaded)
	for _, player in Players:GetPlayers() do
		local data = DataService.getData(player)
		if
			data
			and byPlayer[player] == nil
			and player:GetAttribute(HouseConfig.ATTR_PLAYER) == nil
		then
			onProfileLoaded(player)
		end
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		release(player)
		lastCall[player] = nil
		lastDesign[player] = nil
		lastHome[player] = nil
	end)
end

return HouseService
