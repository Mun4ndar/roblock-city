--!strict
-- HouseExtrasService: benda yang bisa dipakai di dalam rumah pemain. Tanpa UI baru: semuanya lewat
-- ProximityPrompt pada pelat kecil di dinding selatan, di kiri-kanan pintu keluar.
--   * saklar lampu : lampu ruang mati/nyala; layar pemain di dalam ikut digelapkan (atribut Player "RumahGelap")
--   * tirai        : dua panel kain menutup / membuka jendela utara
--   * kunci pintu  : menukar akses rumah (SocialService) antara "terkunci" dan pilihan sebelumnya
--   * warna dinding dan jenis lantai: ganti satu per satu; tersimpan di data pemain (houseStyle)
-- Hanya pemilik rumah yang boleh memakainya. Semua keputusan di server.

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

local HouseExtrasService = {}

type Style = { wall: number, floor: number }

type Room = {
	owner: Player,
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

local rooms: { [Model]: Room } = {}
local previousAccess: { [Player]: string } = {}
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

local function guarded(room: Room, handler: () -> ()): (Player) -> ()
	return function(player: Player)
		if player ~= room.owner then
			notify(player, "Hanya pemilik rumah yang bisa memakainya.")
			return
		end
		local now = os.clock()
		if now - (lastUse[player] or 0) < USE_COOLDOWN then
			return
		end
		lastUse[player] = now
		handler()
	end
end

local function addPrompt(
	room: Room,
	host: BasePart,
	action: string,
	object: string,
	handler: () -> ()
): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = object
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 7
	prompt.RequiresLineOfSight = false
	prompt.Parent = host
	table.insert(room.connections, prompt.Triggered:Connect(guarded(room, handler)))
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
	local owner = room.owner
	local mode = owner:GetAttribute(SocialConfig.ATTR_ACCESS)
	local ok: boolean, message: string
	if mode == "locked" then
		ok, message = SocialService.setHouseAccess(
			owner,
			previousAccess[owner] or SocialConfig.DEFAULT_ACCESS
		)
		if ok then
			message = "Pintu dibuka kuncinya. Akses rumah kembali seperti semula."
		end
	else
		if type(mode) == "string" then
			previousAccess[owner] = mode
		end
		ok, message = SocialService.setHouseAccess(owner, "locked")
		if ok then
			message = "Pintu dikunci. Hanya kamu yang bisa masuk."
		end
	end
	notify(owner, message)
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
	local center = room.origin.Position
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = if character then character.PrimaryPart else nil
		local inside = false
		if root then
			local delta = root.Position - center
			inside = math.abs(delta.Y) < 30 and Vector3.new(delta.X, 0, delta.Z).Magnitude < 40
		end
		setDark(room, player, inside and not room.lightsOn)
	end
end

-- ---------------------------------------------------------------- membangun

local function destroyRoom(model: Model)
	local room = rooms[model]
	if room == nil then
		return
	end
	rooms[model] = nil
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
	for _, block in HouseFurnish.blocks(template) do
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
		previousAccess[player] = nil
		lastUse[player] = nil
	end)
	-- layar gelap hanya dihitung ulang beberapa kali per detik
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		if elapsed < 0.5 then
			return
		end
		elapsed = 0
		for _, room in rooms do
			if not room.lightsOn or next(room.dark) ~= nil then
				scanDark(room)
			end
		end
	end)
end

return HouseExtrasService
