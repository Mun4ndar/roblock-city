--!strict
-- HouseExtrasService: benda yang bisa dipakai di dalam rumah pemain. Tanpa UI baru: semuanya lewat
-- ProximityPrompt pada pelat kecil di dinding selatan, di kiri-kanan pintu keluar.
--   * saklar lampu : lampu ruang mati/nyala; layar pemain di dalam ikut digelapkan (atribut Player "RumahGelap")
--   * tirai        : dua panel kain menutup / membuka jendela utara
--   * kunci pintu  : menukar akses rumah (HouseService) antara "terkunci" dan pilihan sebelumnya
--   * warna dinding dan jenis lantai: ganti satu per satu; tersimpan di data pemain (houseStyle)
-- Saklar dan pengaturan khusus pemilik. Perabot bawaan juga bisa dipakai tamu yang diizinkan.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))
local SocialConfig = require(Shared:WaitForChild("SocialConfig"))
local HouseExtras = require(Shared:WaitForChild("HouseExtras"))
local HouseFurnish = require(Shared:WaitForChild("HouseFurnish"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local HouseService = require(script.Parent:WaitForChild("HouseService"))
local HouseThemes = require(script.Parent:WaitForChild("HouseThemes"))

local SocialService = require(script.Parent:WaitForChild("SocialService"))
local StoreService = require(script.Parent:WaitForChild("StoreService"))
local FoodService = require(script.Parent:WaitForChild("FoodService"))

local HouseExtrasService = {}
local used = Instance.new("BindableEvent")
HouseExtrasService.Used = used.Event

type Kitchen = {
	stove: Part,
	steam: ParticleEmitter,
	flame: Fire,
	plate: Part,
	label: TextLabel,
	eat: ProximityPrompt,
	cook: Player?,
	ready: number,
	cooldown: number,
	expires: number,
	eaten: { [Player]: boolean },
}

type Style = { wall: number, floor: number }

type Room = {
	owner: Player,
	kitchen: Kitchen?,
	template: string?,
	model: Model,
	origin: CFrame,
	lightsOn: boolean,
	curtainClosed: boolean,
	connections: { RBXScriptConnection },
	lampParts: { BasePart },
	curtains: { BasePart },
	lockLabel: TextLabel?,
	wallSwatch: BasePart?,
	floorSwatch: BasePart?,
	lampPrompt: ProximityPrompt?,
	curtainPrompt: ProximityPrompt?,
	lockPrompt: ProximityPrompt?,
	dark: { [Player]: boolean },
}

local REACH_MARGIN = 3 -- kelonggaran jarak prompt untuk jeda jaringan
local rooms: { [Model]: Room } = {}
local lastSnack: { [Player]: number } = {}
local lastUse: { [Player]: number } = {}
local notifyRemote: RemoteEvent

local USE_COOLDOWN = 0.25
local CURTAIN_TWEEN = TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- ---------------------------------------------------------------- data

local function notify(player: Player, message: string)
	notifyRemote:FireClient(player, message)
end

-- Pilihan pemain; kalau belum memilih, warna awal mengikuti tema tipe rumah (HouseThemes).
local function styleOf(player: Player, template: string?): Style
	local data: any = DataService.getData(player)
	local raw: any = if data then data.houseStyle else nil
	local themeWall, themeFloor = HouseThemes.defaults(template)
	local style: Style = { wall = themeWall or 1, floor = themeFloor or 1 }
	if type(raw) == "table" then
		if type(raw.wall) == "number" and HouseExtras.WALLS[raw.wall] then
			style.wall = raw.wall
		end
		if type(raw.floor) == "number" and HouseExtras.FLOORS[raw.floor] then
			style.floor = raw.floor
		end
	end
	return style
end

-- ---------------------------------------------------------------- bagian ruang

local function part(room: Room, name: string, size: Vector3, offset: CFrame, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CastShadow = false
	p.Size = size
	p.CFrame = room.origin * offset
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = room.model
	return p
end

local function inside(room: Room, position: Vector3): boolean
	local p = room.origin:PointToObjectSpace(position)
	return math.abs(p.X) <= 13 and math.abs(p.Z) <= 11 and p.Y >= 0 and p.Y <= 11
end

local function near(room: Room, player: Player, host: BasePart, distance: number): boolean
	local character = player.Character
	local root = if character then character.PrimaryPart else nil
	local human = if character then character:FindFirstChildOfClass("Humanoid") else nil
	return player.Parent == Players
		and rooms[room.model] == room
		and room.model.Parent ~= nil
		and HouseService.interiorOf(room.owner) == room.model
		and root ~= nil
		and human ~= nil
		and human.Health > 0
		and inside(room, root.Position)
		and (root.Position - host.Position).Magnitude <= distance
end

local function allowed(room: Room, player: Player): boolean
	local id = HouseService.houseIdOf(room.owner)
	return id ~= nil and SocialService.canEnter(player, id)
end

function HouseExtrasService.isHomeBed(player: Player, bed: BasePart): boolean
	local model = bed.Parent
	local room = if model and model:IsA("Model") then rooms[model] else nil
	return room ~= nil
		and bed.Name == "TempatTidur"
		and allowed(room, player)
		and near(room, player, bed, 8)
end

local function guarded(
	room: Room,
	host: BasePart,
	prompt: ProximityPrompt,
	handler: (Player) -> (),
	guests: boolean?
): (Player) -> ()
	return function(player: Player)
		local now = os.clock()
		if now - (lastUse[player] or -math.huge) < USE_COOLDOWN then
			return
		end
		lastUse[player] = now
		if
			not prompt.Enabled
			or not near(room, player, host, prompt.MaxActivationDistance + REACH_MARGIN)
		then
			return
		end
		if player ~= room.owner then
			if not guests then
				notify(player, "Hanya pemilik rumah yang bisa memakainya.")
				return
			end
			-- Pemeriksaan pertemanan dapat menunggu. Pastikan ruang dan jarak masih sah.
			if
				not allowed(room, player)
				or not prompt.Enabled
				or not near(room, player, host, prompt.MaxActivationDistance + REACH_MARGIN)
			then
				return
			end
		end
		handler(player)
	end
end

local function addPrompt(
	room: Room,
	host: BasePart,
	action: string,
	object: string,
	handler: (Player) -> (),
	guests: boolean?
): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = object
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 7
	prompt.RequiresLineOfSight = false
	prompt.Parent = host
	table.insert(
		room.connections,
		prompt.Triggered:Connect(guarded(room, host, prompt, handler, guests))
	)
	return prompt
end

local function icon(host: BasePart, text: string): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = host
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Text = text
	label.Parent = gui
	return label
end

-- ---------------------------------------------------------------- lampu

local function applyLights(room: Room)
	for _, lamp in room.lampParts do
		local light = lamp:FindFirstChildOfClass("PointLight")
		if light then
			light.Enabled = room.lightsOn
		end
		lamp.Material = if room.lightsOn then Enum.Material.Neon else Enum.Material.SmoothPlastic
		lamp.Color = if room.lightsOn
			then Color3.fromRGB(255, 226, 176)
			else Color3.fromRGB(150, 146, 138)
	end
	if room.lampPrompt then
		room.lampPrompt.ActionText = if room.lightsOn then "Matikan" else "Nyalakan"
	end
end

local function toggleLights(room: Room)
	room.lightsOn = not room.lightsOn
	applyLights(room)
	notify(room.owner, if room.lightsOn then "Lampu dinyalakan." else "Lampu dimatikan.")
end

-- ---------------------------------------------------------------- tirai

local function curtainGoal(index: number, closed: boolean): (Vector3, Vector3)
	local side = if index == 1 then -1 else 1
	if closed then
		return Vector3.new(4.7, 6.4, 0.3), Vector3.new(side * 2.35, 5.2, -10.5)
	end
	return Vector3.new(1.9, 6.4, 0.5), Vector3.new(side * 5.4, 5.2, -10.5)
end

local function applyCurtains(room: Room, animate: boolean)
	for index, panel in room.curtains do
		local size, position = curtainGoal(index, room.curtainClosed)
		local goal = { Size = size, CFrame = room.origin * CFrame.new(position) }
		if animate then
			TweenService:Create(panel, CURTAIN_TWEEN, goal):Play()
		else
			panel.Size = size
			panel.CFrame = goal.CFrame
		end
	end
	if room.curtainPrompt then
		room.curtainPrompt.ActionText = if room.curtainClosed then "Buka" else "Tutup"
	end
end

local function toggleCurtains(room: Room)
	room.curtainClosed = not room.curtainClosed
	applyCurtains(room, true)
	notify(room.owner, if room.curtainClosed then "Tirai ditutup." else "Tirai dibuka.")
end

-- ---------------------------------------------------------------- kunci pintu

local function applyLock(room: Room)
	local locked = room.owner:GetAttribute(SocialConfig.ATTR_ACCESS) == "locked"
	if room.lockLabel then
		room.lockLabel.Text = if locked then "🔒" else "🔓"
	end
	if room.lockPrompt then
		room.lockPrompt.ActionText = if locked then "Buka kunci" else "Kunci"
	end
end

local function toggleLock(room: Room)
	local locked = room.owner:GetAttribute(SocialConfig.ATTR_ACCESS) == "locked"
	local res = HouseService.setLocked(room.owner, not locked)
	notify(room.owner, res.message)
	applyLock(room)
end

-- ---------------------------------------------------------------- warna dinding dan lantai

local function applyStyle(room: Room)
	local style = styleOf(room.owner, room.template)
	local wall = HouseExtras.WALLS[style.wall]
	local floor = HouseExtras.FLOORS[style.floor]
	for _, name in HouseExtras.WALL_PARTS do
		local p = room.model:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			p.Color = wall.color
		end
	end
	for _, child in room.model:GetChildren() do
		if child.Name == "Sekat" and child:IsA("BasePart") then
			child.Color = wall.color
		end
	end
	local floorPart = room.model:FindFirstChild(HouseExtras.FLOOR_PART)
	if floorPart and floorPart:IsA("BasePart") then
		floorPart.Color = floor.color
		floorPart.Material = floor.material
	end
	if room.wallSwatch then
		room.wallSwatch.Color = wall.color
	end
	if room.floorSwatch then
		room.floorSwatch.Color = floor.color
	end
end

local function cycle(room: Room, key: "wall" | "floor")
	local style = styleOf(room.owner, room.template)
	local list = if key == "wall" then HouseExtras.WALLS else HouseExtras.FLOORS
	style[key] = style[key] % #list + 1
	local data: any = DataService.getData(room.owner)
	if data then
		data.houseStyle = style
	end
	applyStyle(room)
	local entry = list[style[key]]
	notify(room.owner, (if key == "wall" then "Dinding: " else "Lantai: ") .. entry.name)
end

-- ---------------------------------------------------------------- gelap saat lampu mati

local function setDark(room: Room, player: Player, dark: boolean)
	if (room.dark[player] == true) == dark then
		return
	end
	room.dark[player] = if dark then true else nil
	player:SetAttribute(HouseExtras.ATTR_DARK, dark)
end

local function scanDark(room: Room)
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = if character then character.PrimaryPart else nil
		setDark(room, player, root ~= nil and inside(room, root.Position) and not room.lightsOn)
	end
end

-- ---------------------------------------------------------------- membangun

local function destroyRoom(model: Model)
	local room = rooms[model]
	if room == nil then
		return
	end
	rooms[model] = nil
	room.kitchen = nil
	for _, connection in room.connections do
		connection:Disconnect()
	end
	for player in room.dark do
		if player.Parent then
			player:SetAttribute(HouseExtras.ATTR_DARK, false)
		end
	end
end

-- ---------------------------------------------------------------- perabot bawaan

-- Bahan dan kunci warna tiap objek mesh dari rumah_isi.py.
local FURNITURE_MATERIAL: { [string]: { material: Enum.Material, color: string?, transparency: number? } } =
	{
		IsiWood = { material = Enum.Material.WoodPlanks, color = "wood" },
		IsiDark = { material = Enum.Material.SmoothPlastic, color = "dark" },
		IsiFabric = { material = Enum.Material.Fabric, color = "fabric" },
		IsiAccent = { material = Enum.Material.Fabric, color = "accent" },
		IsiWhite = { material = Enum.Material.SmoothPlastic, color = "white" },
		IsiMetal = { material = Enum.Material.Metal, color = "metal" },
		IsiGlass = { material = Enum.Material.Glass, transparency = 0.35 },
		IsiScreen = { material = Enum.Material.SmoothPlastic },
		IsiLeaf = { material = Enum.Material.Grass, color = "leaf" },
		IsiWarm = { material = Enum.Material.SmoothPlastic, color = "warm" },
	}

-- Hidangan rumah gratis, jadi semangatnya singkat saja
-- supaya lapak makanan berbayar tetap berarti.
local HOME_MEAL_BUFF = 45
local SNACKS = { "susu_kotak", "roti", "es_krim" }
local DISHES = { "🍚 Nasi Goreng", "🍜 Mi Goreng", "🥣 Sop Ayam", "🍌 Pisang Goreng" }

local function takeSnack(room: Room, host: BasePart, player: Player)
	local now = os.clock()
	if now - (lastSnack[player] or -math.huge) < 20 then
		notify(player, "Tunggu 20 detik sebelum mengambil camilan lagi.")
		return
	end
	lastSnack[player] = now
	local ok, served = pcall(StoreService.serve, player, SNACKS[math.random(#SNACKS)], false)
	if ok and served and allowed(room, player) and near(room, player, host, 7) then
		used:Fire(player, "camilan")
	end
end

local function setCook(k: Kitchen, player: Player?)
	k.cook = player
	k.steam.Enabled = player ~= nil
	k.flame.Enabled = player ~= nil
end

local function showDish(k: Kitchen, visible: boolean)
	k.eat.Enabled = visible
	k.label.Visible = visible
	k.plate.Transparency = if visible then 0 else 1
	table.clear(k.eaten)
end

local function updateKitchen(room: Room, k: Kitchen, now: number)
	if k.eat.Enabled and now >= k.expires then
		showDish(k, false)
	end
	local player = k.cook
	if not player then
		return
	end
	if not near(room, player, k.stove, 5) then
		setCook(k, nil)
		if player.Parent == Players then
			notify(player, "Masak batal karena kamu menjauh.")
		end
	elseif now >= k.ready then
		-- Cek ulang izin tamu tanpa menyelesaikan masakan dua kali jika pemeriksaan menunggu.
		k.ready = math.huge
		local permitted = allowed(room, player)
		if room.kitchen ~= k or k.cook ~= player or k.ready ~= math.huge then
			return
		end
		setCook(k, nil)
		if not permitted or not near(room, player, k.stove, 5) then
			return
		end
		k.label.Text = DISHES[math.random(#DISHES)]
		k.expires = os.clock() + 60
		showDish(k, true)
		notify(player, "Hidangan siap di meja makan!")
		used:Fire(player, "masak")
	end
end

local function kitchen(room: Room, stove: HouseFurnish.Block, dining: HouseFurnish.Block)
	local burner = part(
		room,
		"Tungku",
		Vector3.new(0.6, 0.1, 0.6),
		CFrame.new(stove.x, stove.h + 0.1, stove.z),
		Color3.new()
	)
	burner.Transparency = 1
	local steam = Instance.new("ParticleEmitter")
	steam.Texture = "rbxasset://textures/particles/smoke_main.dds"
	steam.Lifetime = NumberRange.new(0.7, 1.1)
	steam.Speed = NumberRange.new(1.4, 2)
	steam.Rate = 9
	steam.Size = NumberSequence.new(0.35, 1.1)
	steam.Transparency = NumberSequence.new(0.55, 1)
	steam.Enabled = false
	steam.Parent = burner
	local flame = Instance.new("Fire")
	flame.Enabled = false
	flame.Size = 2
	flame.Heat = 2
	flame.Parent = burner

	local plate = part(
		room,
		"Hidangan",
		Vector3.new(0.15, 2, 2),
		CFrame.new(dining.x, dining.h + 0.12, dining.z) * CFrame.Angles(0, 0, math.pi / 2),
		Color3.fromRGB(250, 241, 210)
	)
	plate.Shape = Enum.PartType.Cylinder
	local sign = Instance.new("BillboardGui")
	sign.Size = UDim2.fromOffset(165, 32)
	sign.StudsOffset = Vector3.new(0, 1.8, 0)
	sign.MaxDistance = 22
	sign.Parent = plate
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.25
	label.Font = Enum.Font.GothamBold
	label.TextSize = 17
	label.Parent = sign
	local eat = addPrompt(room, plate, "Makan", "Meja Makan", function(player)
		local k = room.kitchen
		if not k or os.clock() >= k.expires or k.eaten[player] then
			return
		end
		k.eaten[player] = true
		FoodService.giveBuff(player, HOME_MEAL_BUFF)
		notify(player, "Enak! Kamu bisa berlari lebih cepat.")
		used:Fire(player, "makan")
	end, true)
	eat.KeyboardKeyCode = Enum.KeyCode.F
	eat.GamepadKeyCode = Enum.KeyCode.ButtonY
	eat.MaxActivationDistance = 4
	local k: Kitchen = {
		stove = burner,
		steam = steam,
		flame = flame,
		plate = plate,
		label = label,
		eat = eat,
		ready = 0,
		cooldown = 0,
		expires = 0,
		eaten = {},
	}
	room.kitchen = k
	showDish(k, false)
	local cook = addPrompt(room, burner, "Masak", "Kompor", function(player)
		local now = os.clock()
		if k.cook or k.eat.Enabled then
			notify(player, "Masih ada hidangan di kompor atau meja makan.")
			return
		end
		if now < k.cooldown then
			notify(player, "Tunggu 30 detik sebelum memasak lagi.")
			return
		end
		k.cooldown = now + 30
		k.ready = now + 6
		setCook(k, player)
		notify(player, "Tetap dekat kompor selama 6 detik, ya!")
	end, true)
	cook.MaxActivationDistance = 5
end

local function television(room: Room, tv: HouseFurnish.Block)
	-- Sisi depan layar menghadap sofa di arah +X.
	local screen = part(
		room,
		"LayarTV",
		Vector3.new(tv.hz * 1.68, 2.65, 0.08),
		CFrame.new(tv.x + tv.hx + 0.05, tv.h - 1.38, tv.z) * CFrame.Angles(0, -math.pi / 2, 0),
		Color3.fromRGB(18, 23, 32)
	)
	icon(screen, "")
	local light = Instance.new("SurfaceLight")
	light.Face = Enum.NormalId.Front
	light.Color = Color3.fromRGB(169, 218, 255)
	light.Range = 9
	light.Brightness = 0.65
	light.Enabled = false
	light.Parent = screen
	local channel = addPrompt(room, screen, "Ganti Saluran", "TV", function(player)
		local start = screen:GetAttribute(HouseExtras.TV_START)
		if type(start) == "number" then
			screen:SetAttribute(HouseExtras.TV_START, start - HouseExtras.TV_SECONDS)
			used:Fire(player, "tv")
		end
	end, true)
	channel.Enabled = false
	channel.KeyboardKeyCode = Enum.KeyCode.R
	channel.GamepadKeyCode = Enum.KeyCode.ButtonY
	channel.UIOffset = Vector2.new(0, 78)
	local toggle: ProximityPrompt
	toggle = addPrompt(room, screen, "Nyalakan TV", "TV", function(player)
		local on = not light.Enabled
		light.Enabled = on
		channel.Enabled = on
		screen:SetAttribute(HouseExtras.TV_START, if on then workspace:GetServerTimeNow() else nil)
		toggle.ActionText = if on then "Matikan TV" else "Nyalakan TV"
		if on then
			used:Fire(player, "tv")
		end
	end, true)
	screen:AddTag(HouseExtras.TV_TAG)
end

-- Perabot mesh dari Blender (kamar tidur, ruang tamu, dapur, ruang makan, kamar mandi), sekat kamar mandi,
-- ubin, dan tabrakan tak terlihat. Tata Rumah menghormati blokirnya lewat HouseDecor.fits (HouseFurnish.blocks).
local function furnish(room: Room)
	local template = room.template
	local colors = if template then HouseFurnish.COLORS[template] else nil
	if template == nil or colors == nil then
		return
	end
	local folder = Instance.new("Model")
	folder.Name = "PerabotBawaan"
	folder.Parent = room.model
	local assets = ServerStorage:FindFirstChild("AsetRumah")
	local source = if assets then assets:FindFirstChild(HouseFurnish.modelName(template)) else nil
	local ref = if source then source:FindFirstChild("IsiRef") else nil
	if source and ref and ref:IsA("BasePart") then
		local base = ref.CFrame * CFrame.new(0, -ref.Size.Y / 2, 0)
		for _, piece in source:GetChildren() do
			local spec = FURNITURE_MATERIAL[piece.Name]
			if piece:IsA("MeshPart") and spec then
				local clone = piece:Clone()
				clone.CFrame = room.origin * base:ToObjectSpace(piece.CFrame)
				clone.Anchored = true
				clone.CanCollide = false
				clone.CanTouch = false
				clone.CanQuery = false
				clone.CastShadow = false
				-- CollisionFidelity/RenderFidelity sudah diatur di templat (tidak bisa ditulis saat jalan)
				clone.Material = spec.material
				clone.Transparency = spec.transparency or 0
				if spec.color then
					clone.Color = (colors :: any)[spec.color]
				elseif piece.Name == "IsiGlass" then
					clone.Color = Color3.fromRGB(176, 214, 232)
				else
					clone.Color = Color3.fromRGB(16, 16, 20)
				end
				clone.Parent = folder
			end
		end
	else
		warn(`[HouseExtras] templat perabot {template} tidak ditemukan`)
	end
	-- tabrakan tak terlihat untuk perabot lantai (sekat punya Part sendiri)
	local blocks: { [string]: HouseFurnish.Block } = {}
	for _, block in HouseFurnish.blocks(template) do
		blocks[block.id] = block
		if block.low == nil and string.sub(block.id, 1, 5) ~= "sekat" then
			local solid = Instance.new("Part")
			solid.Name = "Tabrak_" .. block.id
			solid.Anchored = true
			solid.CanTouch = false
			solid.CanQuery = false
			solid.CastShadow = false
			solid.Transparency = 1
			solid.Size = Vector3.new(block.hx * 2, block.h, block.hz * 2)
			solid.CFrame = room.origin * CFrame.new(block.x, block.h / 2, block.z)
			solid.Parent = folder
		end
	end
	if ref and ref:IsA("BasePart") then
		local fridge = blocks.kulkas
		local handle = part(
			room,
			"GagangKulkas",
			Vector3.new(0.08, 0.6, 0.15),
			CFrame.new(fridge.x - fridge.hx, fridge.h / 2, fridge.z),
			Color3.new()
		)
		handle.Transparency = 1
		local snack = addPrompt(room, handle, "Ambil Camilan", "Kulkas", function(player)
			takeSnack(room, handle, player)
		end, true)
		snack.MaxActivationDistance = 4
		kitchen(room, blocks.kompor, blocks.mejaMakan)
		television(room, blocks.tv)
	end
	for _, partition in HouseFurnish.PARTITIONS do
		local p = Instance.new("Part")
		p.Name = partition.name
		p.Anchored = true
		p.CanCollide = partition.y0 == 0
		p.CastShadow = false
		p.Material = Enum.Material.Plaster
		p.Size = Vector3.new(partition.sx, partition.h, partition.sz)
		p.CFrame = room.origin
			* CFrame.new(partition.x, partition.y0 + partition.h / 2, partition.z)
		p.Parent = room.model
	end
	for _, tile in HouseFurnish.TILES do
		local p = Instance.new("Part")
		p.Name = tile.name
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CastShadow = false
		p.Material = Enum.Material.Marble
		p.Color = tile.color
		p.Size = Vector3.new(tile.sx, 0.08, tile.sz)
		p.CFrame = room.origin * CFrame.new(tile.x, 0.04, tile.z)
		p.Parent = folder
	end
end

local function build(owner: Player, model: Model, origin: CFrame)
	destroyRoom(model)
	-- tipe rumah di luar (atribut Templat dari map/StyleHouses) menentukan tema isi ruang
	local houseId = HouseService.houseIdOf(owner)
	local houses = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Neighborhoods")
	local houseModel = if houseId and houses
		then houses.Houses:FindFirstChild("Rumah" .. houseId)
		else nil
	local template = if houseModel then houseModel:GetAttribute("Templat") else nil
	local room: Room = {
		owner = owner,
		template = if type(template) == "string" then template else nil,
		model = model,
		origin = origin,
		lightsOn = true,
		curtainClosed = false,
		connections = {},
		lampParts = {},
		curtains = {},
		lockLabel = nil,
		wallSwatch = nil,
		floorSwatch = nil,
		lampPrompt = nil,
		curtainPrompt = nil,
		lockPrompt = nil,
		dark = {},
	}
	rooms[model] = room
	table.insert(
		room.connections,
		model.Destroying:Connect(function()
			destroyRoom(model)
		end)
	)

	for _, name in HouseExtras.LAMP_PARTS do
		local lamp = model:FindFirstChild(name)
		if lamp and lamp:IsA("BasePart") then
			table.insert(room.lampParts, lamp)
		end
	end

	-- pelat di dinding selatan (muka dalam di z = 11), menghadap ke tengah ruang
	local plateColor = Color3.fromRGB(246, 244, 238)
	local z = 10.85
	local plateSize = Vector3.new(1.1, 1.6, 0.2)

	local lock =
		part(room, "PelatKunci", plateSize, CFrame.new(-5.2, 4.4, z), Color3.fromRGB(90, 96, 104))
	room.lockLabel = icon(lock, "🔓")
	room.lockPrompt = addPrompt(room, lock, "Kunci", "Pintu rumah", function()
		toggleLock(room)
	end)

	local lamp = part(room, "SaklarLampu", plateSize, CFrame.new(5.2, 4.4, z), plateColor)
	icon(lamp, "💡")
	room.lampPrompt = addPrompt(room, lamp, "Matikan", "Saklar lampu", function()
		toggleLights(room)
	end)

	local wallPlate = part(room, "PelatDinding", plateSize, CFrame.new(7.5, 4.4, z), plateColor)
	local wallSwatch = part(
		room,
		"ContohDinding",
		Vector3.new(0.8, 0.8, 0.12),
		CFrame.new(7.5, 4.4, z - 0.12),
		Color3.new(1, 1, 1)
	)
	room.wallSwatch = wallSwatch
	addPrompt(room, wallPlate, "Ganti warna", "Dinding", function()
		cycle(room, "wall")
	end)

	local floorPlate = part(room, "PelatLantai", plateSize, CFrame.new(9.8, 4.4, z), plateColor)
	local floorSwatch = part(
		room,
		"ContohLantai",
		Vector3.new(0.8, 0.8, 0.12),
		CFrame.new(9.8, 4.4, z - 0.12),
		Color3.new(1, 1, 1)
	)
	room.floorSwatch = floorSwatch
	addPrompt(room, floorPlate, "Ganti lantai", "Lantai", function()
		cycle(room, "floor")
	end)

	-- tirai: batang di atas jendela utara + dua panel kain
	local rod = part(
		room,
		"BatangTirai",
		Vector3.new(11.4, 0.3, 0.3),
		CFrame.new(0, 8.5, -10.4),
		Color3.fromRGB(120, 88, 60)
	)
	rod.Material = Enum.Material.Wood
	for index = 1, 2 do
		local panel = part(
			room,
			"Tirai" .. index,
			Vector3.new(1.9, 6.4, 0.5),
			CFrame.new(0, 5.2, -10.5),
			HouseExtras.CURTAIN_COLOR
		)
		panel.Material = Enum.Material.Fabric
		table.insert(room.curtains, panel)
	end
	room.curtainPrompt = addPrompt(room, rod, "Tutup", "Tirai", function()
		toggleCurtains(room)
	end)

	HouseThemes.build(room.template, model, origin)
	furnish(room)
	-- pencahayaan lebih redup: jendela tidak menyala putih (bukan Neon), plafon sedikit gelap
	local windowPane = model:FindFirstChild("ruang10")
	if windowPane and windowPane:IsA("BasePart") then
		windowPane.Material = Enum.Material.SmoothPlastic
		windowPane.Color = Color3.fromRGB(128, 176, 208)
	end
	local ceiling = model:FindFirstChild("ruang2")
	if ceiling and ceiling:IsA("BasePart") then
		ceiling.Color = Color3.fromRGB(226, 222, 214)
	end
	owner:SetAttribute("RumahTemplat", room.template or "")
	applyStyle(room)
	applyLights(room)
	applyCurtains(room, false)
	applyLock(room)
	-- label kunci mengikuti perubahan akses dari panel Sosial
	table.insert(
		room.connections,
		owner:GetAttributeChangedSignal(SocialConfig.ATTR_ACCESS):Connect(function()
			applyLock(room)
		end)
	)
end

-- ---------------------------------------------------------------- bootstrap

function HouseExtrasService.init()
	notifyRemote = Net.event(Net.Names.Notify)
end

function HouseExtrasService.start()
	HouseService.InteriorBuilt:Connect(function(owner: Player, model: Model, origin: CFrame)
		if owner.Parent == nil then
			return
		end
		build(owner, model, origin)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		for _, room in rooms do
			room.dark[player] = nil
			local k = room.kitchen
			if k then
				k.eaten[player] = nil
				if k.cook == player then
					setCook(k, nil)
				end
			end
		end
		lastSnack[player] = nil
		lastUse[player] = nil
	end)
	-- layar gelap hanya dihitung ulang beberapa kali per detik
	local elapsed = 0
	local nextScan = 0
	RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		if elapsed < 0.1 then
			return
		end
		elapsed = 0
		local now = os.clock()
		local scan = now >= nextScan
		if scan then
			nextScan = now + 0.5
		end
		for _, room in rooms do
			local k = room.kitchen
			if k and (k.cook or k.eat.Enabled) then
				updateKitchen(room, k, now)
			end
			if
				scan
				and rooms[room.model] == room
				and (not room.lightsOn or next(room.dark) ~= nil)
			then
				scanDark(room)
			end
		end
	end)
end

return HouseExtrasService
