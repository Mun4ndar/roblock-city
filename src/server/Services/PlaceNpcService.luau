--!strict
--[[
	PlaceNpcService: penjaga dan pengunjung NPC di interior kota (perpustakaan, bioskop, kantor pos, aula, bengkel,
	lobi apartemen/kantor/hotel, pujasera, terminal bandara, kantor damkar) dan bangunan Kompleks (Pos Polisi,
	Kantor Pekerjaan, Toko Kota, Butik). Data di Shared.PlaceNpcConfig.

	Ringan untuk HP:
	  * NPC dibuat hanya saat ada pemain dalam radius kelompok dan dihapus lagi saat semua pemain menjauh.
	  * Satu rig R15 dasar dibuat sekali, lalu di-clone (tanpa yield per NPC); semua NPC diam di tempat (Anchored),
	    animasi idle/duduk, tanpa skrip per-NPC; satu loop per layanan.
	  * Tanpa tabrakan (pemain tidak tersangkut), prompt "Sapa" (E) per NPC, sapaan otomatis saat didekati.
	Pakaian: Classic Shirt/Pants dari Shared.UniformClothing (atribut "Seragam" diisi supaya NpcOutfitService tidak menimpa).
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local UniformClothing = require(Shared:WaitForChild("UniformClothing"))
local Config = require(Shared:WaitForChild("PlaceNpcConfig"))

local PlaceNpcService = {}

local rgb = Color3.fromRGB

local ANIM_IDLE = "rbxassetid://180435571" -- animasi bawaan rig R6 (klasik)
local ANIM_SIT = "rbxassetid://178130996"
local ANIM_WAVE = "rbxassetid://128777973"

local CHECK_SECONDS = 2
local TICK_SECONDS = 0.7
local GREET_DISTANCE = 12
local REGREET_SECONDS = 25 -- pemain yang tetap di dekat NPC disapa lagi sesudah jeda ini
local FORGET_DISTANCE = 18
local TURN_DISTANCE = 14
local SIT_OFFSET = 1.3
local FOLDER_NAME = "NpcTempat"
local DESK_LIFT = 0 -- (dulu 1.4 untuk menutupi NPC yang tenggelam; kini tinggi sudah benar) petugas meja berdiri agak naik supaya dada dan kepala terlihat di atas meja tinggi

local DIRECTIONS: { [string]: Vector3 } = {
	N = Vector3.new(0, 0, -1),
	S = Vector3.new(0, 0, 1),
	E = Vector3.new(1, 0, 0),
	W = Vector3.new(-1, 0, 0),
}

type RuntimeSpot = {
	name: string,
	role: string,
	woman: boolean,
	child: boolean,
	glasses: boolean,
	position: Vector3, -- tinggi permukaan tempat berdiri / duduk
	direction: Vector3,
	sitting: boolean,
	typing: boolean,
	outfit: string?,
}

type Active = {
	model: Model,
	root: BasePart,
	base: CFrame,
	sitting: boolean,
	role: Config.Role,
	roleKey: string,
	name: string,
	lines: number,
	say: ((string, number) -> ())?,
	greeted: boolean,
	greetedAt: number,
	nextLook: number,
	lastTrigger: number,
	wave: AnimationTrack?,
}

type Cluster = {
	id: string,
	center: () -> Vector3?,
	radius: number,
	resolve: () -> { RuntimeSpot },
	active: { Active },
	spawned: boolean,
	hideNear: Vector3?,
	hideRadius: number?,
}

local clusters: { Cluster } = {}
local prototype: Model? = nil
local container: Folder? = nil

-- ---------------------------------------------------------------- pencarian di peta
local function mapPath(path: string): Instance?
	local node: Instance? = Workspace:FindFirstChild("Map")
	for _, part in string.split(path, ".") do
		if node == nil then
			return nil
		end
		node = node:FindFirstChild(part)
	end
	return node
end

local function floorOrigin(folder: Instance): Vector3?
	local floor = folder:FindFirstChild("Lantai")
	if floor and floor:IsA("BasePart") then
		return floor.Position + Vector3.new(0, floor.Size.Y / 2, 0)
	end
	return nil
end

local function groundY(x: number, z: number, y0: number): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = {}
	if container then
		table.insert(ignore, container)
	end
	params.FilterDescendantsInstances = ignore
	local hit = Workspace:Raycast(Vector3.new(x, y0 + 4, z), Vector3.new(0, -9, 0), params)
	if hit and hit.Position.Y > y0 - 1 and hit.Position.Y < y0 + 3.5 then
		return hit.Position.Y
	end
	return y0
end

local function directionOf(spot: Config.Spot, from: Vector3, origin: Vector3): Vector3
	if spot.faceTo then
		local target = origin + Vector3.new(spot.faceTo.X, 0, spot.faceTo.Y)
		local d = Vector3.new(target.X - from.X, 0, target.Z - from.Z)
		if d.Magnitude > 0.1 then
			return d.Unit
		end
	end
	return DIRECTIONS[spot.face or "S"] or DIRECTIONS.S
end

-- kursi: sandaran terdekat (SandaranKursi/SandaranBioskop) menentukan arah hadap
local function seatFacing(seat: BasePart, folder: Instance): Vector3?
	local best: BasePart? = nil
	local bestDistance = 2.2
	for _, d in folder:GetChildren() do
		if
			d:IsA("BasePart")
			and string.sub(d.Name, 1, 8) == "Sandaran"
			and d.Name ~= "SandaranTangan"
		then
			local flat =
				Vector3.new(d.Position.X - seat.Position.X, 0, d.Position.Z - seat.Position.Z)
			if flat.Magnitude < bestDistance then
				best, bestDistance = d, flat.Magnitude
			end
		end
	end
	if best then
		local away =
			Vector3.new(seat.Position.X - best.Position.X, 0, seat.Position.Z - best.Position.Z)
		if away.Magnitude > 0.2 then
			if math.abs(away.X) > math.abs(away.Z) then
				return Vector3.new(math.sign(away.X), 0, 0)
			end
			return Vector3.new(0, 0, math.sign(away.Z))
		end
	end
	return nil
end

local function resolveFolder(group: Config.Group): { RuntimeSpot }
	local result: { RuntimeSpot } = {}
	local folder = if group.folder == "" then Workspace else mapPath(group.folder)
	if folder == nil then
		return result
	end
	local origin = group.origin or floorOrigin(folder)
	if origin == nil then
		return result
	end
	local used: { [Instance]: boolean } = {}
	for _, spot in group.spots do
		local position: Vector3? = nil
		local direction: Vector3 = DIRECTIONS.S
		local sitting = false
		if spot.seat then
			local target = origin + Vector3.new(spot.seat.near.X, 0, spot.seat.near.Y)
			local best: BasePart? = nil
			local bestDistance = math.huge
			for _, d in folder:GetChildren() do
				if d:IsA("BasePart") and d.Name == spot.seat.part and not used[d] then
					local flat =
						Vector3.new(d.Position.X - target.X, 0, d.Position.Z - target.Z).Magnitude
					if flat < bestDistance then
						best, bestDistance = d, flat
					end
				end
			end
			if best and bestDistance < 14 then
				used[best] = true
				local seatPos =
					Vector3.new(best.Position.X, best.Position.Y + best.Size.Y / 2, best.Position.Z)
				direction = seatFacing(best, folder) or directionOf(spot, seatPos, origin)
				if spot.typing then
					-- petugas meja: berdiri di samping kursi (kalau duduk, badannya tertutup meja tinggi)
					local x, z = seatPos.X + 3.2, seatPos.Z
					position = Vector3.new(x, groundY(x, z, origin.Y) + DESK_LIFT, z)
				else
					position = seatPos
					sitting = true
				end
			end
		elseif spot.at then
			local x, z = origin.X + spot.at.X, origin.Z + spot.at.Y
			position = Vector3.new(x, groundY(x, z, origin.Y), z)
			direction = directionOf(spot, position, origin)
		end
		if position then
			table.insert(result, {
				name = spot.name,
				role = spot.role,
				woman = spot.woman == true,
				child = spot.child == true,
				glasses = spot.glasses == true,
				position = position,
				direction = direction,
				sitting = sitting,
				typing = false,
				outfit = nil,
			})
		end
	end
	return result
end

-- ---------------------------------------------------------------- Kompleks (titik bertanda di peta)
local function isWoman(name: string): boolean
	return string.sub(name, 1, 3) == "Bu "
		or string.sub(name, 1, 5) == "Mbak "
		or string.sub(name, 1, 4) == "Kak "
end

local function kompleksMarkers(root: Instance): { BasePart }
	local list: { BasePart } = {}
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") and (string.sub(d.Name, 1, 4) == "Npc_" or d.Name == "Slot_kasir") then
			table.insert(list, d)
		end
	end
	return list
end

-- sudah ada NPC lain (layanan toko/Kompleks) di titik itu: jangan dobel
local function alreadyStaffed(marker: BasePart): boolean
	local parent = marker.Parent
	if parent then
		for _, d in parent:GetChildren() do
			if d:IsA("Model") and d:FindFirstChildOfClass("Humanoid") then
				local p = d:GetPivot().Position
				local flat = Vector3.new(p.X - marker.Position.X, 0, p.Z - marker.Position.Z)
				if flat.Magnitude < 3 then
					return true
				end
			end
		end
	end
	return false
end

local function resolveKompleks(root: Instance): { RuntimeSpot }
	local result: { RuntimeSpot } = {}
	for _, marker in kompleksMarkers(root) do
		if alreadyStaffed(marker) then
			continue
		end
		local name: string
		local role: string
		local outfit: string? = nil
		if marker.Name == "Slot_kasir" then
			name, role = Config.KASIR_BUTIK.name, Config.KASIR_BUTIK.role
		else
			local nameAttr = marker:GetAttribute("Nama")
			local roleAttr = marker:GetAttribute("Peran")
			local outfitAttr = marker:GetAttribute("Seragam")
			name = if type(nameAttr) == "string"
				then nameAttr
				else (string.gsub(string.sub(marker.Name, 5), "~", " "))
			role = if type(roleAttr) == "string" then roleAttr else "Petugas Piket"
			if type(outfitAttr) == "string" and UniformClothing[outfitAttr] then
				outfit = outfitAttr
			end
		end
		local look = marker.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		local direction = if flat.Magnitude > 0.1 then flat.Unit else DIRECTIONS.S
		local ground = groundY(marker.Position.X, marker.Position.Z, marker.Position.Y - 0.2)
		table.insert(result, {
			name = name,
			role = role,
			woman = isWoman(name),
			child = false,
			glasses = false,
			position = Vector3.new(marker.Position.X, ground, marker.Position.Z),
			direction = direction,
			sitting = false,
			typing = false,
			outfit = outfit,
		})
	end
	return result
end

-- ---------------------------------------------------------------- pembuatan NPC
local function ensurePrototype(): Model?
	if prototype then
		return prototype
	end
	local ok, model = pcall(function(): Model
		return Players:CreateHumanoidModelFromDescription(
			Instance.new("HumanoidDescription"),
			Enum.HumanoidRigType.R6
		)
	end)
	if not ok or typeof(model) ~= "Instance" then
		warn("[PlaceNpc] gagal membuat rig dasar: " .. tostring(model))
		return nil
	end
	for _, child in model:GetChildren() do
		if
			child:IsA("LuaSourceContainer")
			or child:IsA("BodyColors")
			or child:IsA("Shirt")
			or child:IsA("Pants")
			or child:IsA("Accessory")
		then
			child:Destroy()
		end
	end
	local head = model:FindFirstChild("Head")
	if head then
		for _, d in head:GetChildren() do
			if d:IsA("Decal") then
				d:Destroy()
			end
		end
		local face = Instance.new("Decal")
		face.Name = "face"
		face.Texture = "rbxasset://textures/face.png"
		face.Face = Enum.NormalId.Front
		face.Parent = head
	end
	prototype = model
	return model
end

local function hash(text: string): number
	local h = 7
	for i = 1, #text do
		h = (h * 31 + string.byte(text, i)) % 100003
	end
	return h
end

local function attach(
	model: Model,
	to: BasePart,
	name: string,
	size: Vector3,
	offset: CFrame,
	color: Color3,
	shape: Enum.PartType?,
	material: Enum.Material?
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = shape or Enum.PartType.Block
	part.Size = size
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Massless = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.CFrame = to.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = to
	weld.Part1 = part
	weld.Parent = part
	part.Parent = model
	return part
end

local function addHair(model: Model, head: BasePart, spot: RuntimeSpot, hair: Color3, seed: number)
	local ball = Enum.PartType.Ball
	if spot.woman then
		local style = seed % 3
		if style == 0 then
			-- kerudung
			local color = ({
				rgb(240, 240, 235),
				rgb(120, 60, 120),
				rgb(40, 110, 120),
				rgb(200, 90, 110),
			})[seed % 4 + 1]
			attach(
				model,
				head,
				"Kerudung",
				Vector3.new(1.62, 1.55, 1.6),
				CFrame.new(0, 0.12, 0.1),
				color,
				ball,
				Enum.Material.Fabric
			)
			attach(
				model,
				head,
				"KerudungBawah",
				Vector3.new(1.5, 0.9, 1.1),
				CFrame.new(0, -0.55, 0.28),
				color,
				ball,
				Enum.Material.Fabric
			)
		elseif style == 1 then
			attach(
				model,
				head,
				"Rambut",
				Vector3.new(1.4, 1.2, 1.4),
				CFrame.new(0, 0.36, 0.08),
				hair,
				ball
			)
			attach(
				model,
				head,
				"RambutPanjang",
				Vector3.new(1.3, 1.5, 0.5),
				CFrame.new(0, -0.3, 0.62),
				hair
			)
		else
			attach(
				model,
				head,
				"Rambut",
				Vector3.new(1.4, 1.2, 1.4),
				CFrame.new(0, 0.36, 0.08),
				hair,
				ball
			)
			attach(
				model,
				head,
				"Sanggul",
				Vector3.new(0.7, 0.7, 0.7),
				CFrame.new(0, 0.72, 0.58),
				hair,
				ball
			)
		end
	else
		attach(
			model,
			head,
			"Rambut",
			Vector3.new(1.4, 1.2, 1.4),
			CFrame.new(0, 0.36, 0.08),
			hair,
			ball
		)
		attach(model, head, "Poni", Vector3.new(1.3, 0.35, 0.6), CFrame.new(0, 0.62, -0.46), hair)
	end
end

local function addHat(model: Model, head: BasePart, kind: string, color: Color3)
	local w = 1.6
	if kind == "helm" then
		attach(
			model,
			head,
			"Helm",
			Vector3.new(w * 1.1, w * 0.95, w * 1.1),
			CFrame.new(0, 0.2, 0.02),
			color,
			Enum.PartType.Ball
		)
		local brim = attach(
			model,
			head,
			"HelmLidah",
			Vector3.new(0.08, w * 0.9, w * 0.9),
			CFrame.new(0, 0.1, -w * 0.45) * CFrame.Angles(0, 0, math.rad(90)),
			color,
			Enum.PartType.Cylinder
		)
		brim.Material = Enum.Material.SmoothPlastic
	else
		attach(
			model,
			head,
			"KasketKubah",
			Vector3.new(w * 1.1, w * 0.85, w * 1.1),
			CFrame.new(0, 0.3, 0.02),
			color,
			Enum.PartType.Ball,
			Enum.Material.Fabric
		)
		attach(
			model,
			head,
			"KasketLidah",
			Vector3.new(0.07, w * 0.75, w * 0.75),
			CFrame.new(0, 0.2, -w * 0.5) * CFrame.Angles(0, 0, math.rad(90)),
			color,
			Enum.PartType.Cylinder
		)
	end
end

local function bubbleFor(head: BasePart, name: string): (string, number) -> ()
	local gui = Instance.new("BillboardGui")
	gui.Name = "Sapaan"
	gui.Adornee = head
	-- ukuran dalam stud: mengecil saat jauh (dulu piksel tetap, tampak besar dan terlihat dari balik dinding kaca)
	gui.Size = UDim2.fromScale(4.6, 1.2)
	gui.StudsOffset = Vector3.new(0, 2.2, 0)
	gui.MaxDistance = 22
	gui.AlwaysOnTop = false
	gui.LightInfluence = 0
	gui.Enabled = false
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = rgb(255, 255, 255)
	frame.BackgroundTransparency = 0.05
	frame.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.25, 0)
	corner.Parent = frame
	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.fromScale(0.92, 0.3)
	nameLabel.Position = UDim2.fromScale(0.04, 0.04)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Font = Enum.Font.FredokaOne
	nameLabel.TextScaled = true
	nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	nameLabel.TextColor3 = rgb(35, 110, 210)
	nameLabel.Text = name
	nameLabel.Parent = frame
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(0.92, 0.58)
	label.Position = UDim2.fromScale(0.04, 0.36)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = rgb(40, 60, 80)
	label.Parent = frame
	frame.Parent = gui
	gui.Parent = head
	local token = 0
	return function(text: string, seconds: number)
		token += 1
		local mine = token
		label.Text = text
		gui.Enabled = true
		task.delay(seconds, function()
			if token == mine then
				gui.Enabled = false
			end
		end)
	end
end

local function loadTrack(
	animator: Animator,
	id: string,
	priority: Enum.AnimationPriority,
	looped: boolean
): AnimationTrack
	local animation = Instance.new("Animation")
	animation.AnimationId = id
	local track = animator:LoadAnimation(animation)
	track.Priority = priority
	track.Looped = looped
	return track
end

local function lookAt(position: Vector3, direction: Vector3): CFrame
	return CFrame.lookAt(position, position + Vector3.new(direction.X, 0, direction.Z))
end

local function sayLine(npc: Active, index: number?)
	if npc.say == nil then
		local head = npc.model:FindFirstChild("Head")
		if head and head:IsA("BasePart") then
			npc.say = bubbleFor(head, npc.name)
		end
	end
	local say = npc.say
	if say == nil then
		return
	end
	local lines = npc.role.lines
	if index == nil then
		npc.lines = npc.lines % #lines + 1
		index = npc.lines
	end
	say((lines[index :: number] or lines[1])[1], 5)
end

local function spawnNpc(spot: RuntimeSpot): Active?
	local proto = ensurePrototype()
	local folder = container
	if proto == nil or folder == nil then
		return nil
	end
	local role = Config.ROLES[spot.role]
	if role == nil then
		role = Config.ROLES["Petugas Piket"]
	end
	local roleDef = role :: Config.Role
	local model = proto:Clone()
	model.Name = spot.name
	model:SetAttribute("Jabatan", roleDef.title[1])
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local head = model:FindFirstChild("Head") :: BasePart
	local rootPart = model:FindFirstChild("HumanoidRootPart") :: BasePart
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.BreakJointsOnDeath = false

	local seed = hash(spot.name)
	local skin = Config.SKINS[seed % #Config.SKINS + 1]
	local hair = Config.HAIRS[(seed // 7) % #Config.HAIRS + 1]
	local outfitKey = spot.outfit
		or (if spot.woman and roleDef.outfitWoman then roleDef.outfitWoman else roleDef.outfit)
	local clothing = UniformClothing[outfitKey]
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
			part.Color = if string.match(part.Name, "Foot$") then rgb(48, 40, 38) else skin
			part.Material = Enum.Material.SmoothPlastic
		end
	end
	if clothing then
		local shirt = Instance.new("Shirt")
		shirt.Name = "SeragamBaju"
		shirt.ShirtTemplate = clothing.shirt
		shirt.Parent = model
		local pants = Instance.new("Pants")
		pants.Name = "SeragamCelana"
		pants.PantsTemplate = clothing.pants
		pants.Parent = model
	end
	model:SetAttribute("Seragam", outfitKey)

	addHair(model, head, spot, hair, seed)
	if roleDef.hat then
		addHat(model, head, roleDef.hat, roleDef.hatColor or rgb(30, 40, 70))
	end
	if spot.glasses then
		for _, dx in { -0.26, 0.26 } do
			local lens = attach(
				model,
				head,
				"Kacamata",
				Vector3.new(0.34, 0.34, 0.05),
				CFrame.new(dx, 0.08, -0.62),
				rgb(30, 30, 34),
				Enum.PartType.Cylinder
			)
			lens.CFrame = head.CFrame
				* CFrame.new(dx, 0.08, -0.62)
				* CFrame.Angles(0, math.rad(90), 0)
			lens.Transparency = 0.5
		end
	end

	local scale = if spot.child then 0.78 else 1
	if spot.child then
		model:ScaleTo(scale)
	end

	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
			d.CastShadow = false
		end
	end

	local y = spot.position.Y
	if spot.sitting then
		y += SIT_OFFSET * scale
	else
		y += (2 + rootPart.Size.Y / 2) * scale
	end
	local base = lookAt(Vector3.new(spot.position.X, y, spot.position.Z), spot.direction)
	-- rig R6 bawaan memakai Head sebagai PrimaryPart: tanpa baris ini PivotTo menaruh KEPALA di tinggi
	-- badan sehingga NPC tenggelam 1,5 stud (kaki masuk lantai, tertutup meja, duduk menembus kursi)
	model.PrimaryPart = rootPart
	model:PivotTo(base)
	rootPart.Anchored = true
	model.Parent = folder

	local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = humanoid
	local idleId = if spot.sitting then ANIM_SIT else ANIM_IDLE
	local idle = loadTrack(animator, idleId, Enum.AnimationPriority.Action, true)
	idle:Play(0)
	idle.TimePosition = (seed % 10) / 10 * math.max(idle.Length, 0.1) -- NPC tidak bergerak serempak
	local wave: AnimationTrack? =
		loadTrack(animator, ANIM_WAVE, Enum.AnimationPriority.Action2, false)

	local npc: Active = {
		model = model,
		root = rootPart,
		base = base,
		sitting = spot.sitting,
		role = roleDef,
		roleKey = spot.role,
		name = spot.name,
		lines = seed % #roleDef.lines,
		say = nil,
		greeted = false,
		greetedAt = 0,
		nextLook = os.clock() + (seed % 50) / 10,
		lastTrigger = 0,
		wave = wave,
	}

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Sapa"
	prompt.ActionText = "Sapa"
	prompt.ObjectText = roleDef.title[1]
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Parent = rootPart
	prompt.Triggered:Connect(function(player: Player)
		if os.clock() - npc.lastTrigger < 1.2 then
			return
		end
		npc.lastTrigger = os.clock()
		local character = player.Character
		local theirRoot = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if theirRoot and theirRoot:IsA("BasePart") and not npc.sitting then
			local here = npc.model:GetPivot().Position
			npc.model:PivotTo(
				CFrame.lookAt(here, Vector3.new(theirRoot.Position.X, here.Y, theirRoot.Position.Z))
			)
		end
		if npc.wave then
			npc.wave:Play(0.2)
		end
		sayLine(npc, nil)
	end)
	return npc
end

-- ---------------------------------------------------------------- siklus hidup
local function playersNear(center: Vector3, radius: number): boolean
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if root and root:IsA("BasePart") and (root.Position - center).Magnitude <= radius then
			return true
		end
	end
	return false
end

local function despawn(cluster: Cluster)
	for _, npc in cluster.active do
		npc.model:Destroy()
	end
	table.clear(cluster.active)
	cluster.spawned = false
end

local function spawnCluster(cluster: Cluster)
	cluster.spawned = true
	for _, spot in cluster.resolve() do
		local npc = spawnNpc(spot)
		if npc then
			table.insert(cluster.active, npc)
		end
	end
end

local function tickCluster(cluster: Cluster)
	local hideNear = cluster.hideNear
	if hideNear and container then
		local hide = playersNear(hideNear, cluster.hideRadius or 24)
		for _, npc in cluster.active do
			npc.model.Parent = if hide then nil else container
		end
	end
	for _, npc in cluster.active do
		if npc.model.Parent == nil then
			continue
		end
		local pivot = npc.model:GetPivot().Position
		local nearest: Player? = nil
		local nearestDistance = math.huge
		local nearestRoot: BasePart? = nil
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
			if root and root:IsA("BasePart") then
				local distance = (root.Position - pivot).Magnitude
				if distance < nearestDistance then
					nearest, nearestDistance, nearestRoot = player, distance, root
				end
			end
		end
		local now = os.clock()
		if
			nearest
			and nearestRoot
			and nearestDistance < GREET_DISTANCE
			and (not npc.greeted or now - npc.greetedAt > REGREET_SECONDS)
		then
			npc.greeted = true
			npc.greetedAt = now
			if npc.wave then
				npc.wave:Play(0.2)
			end
			sayLine(npc, 1)
		elseif nearestDistance > FORGET_DISTANCE and npc.greeted then
			npc.greeted = false
			if not npc.sitting then
				npc.model:PivotTo(npc.base)
			end
		end
		if not npc.sitting and nearestDistance >= TURN_DISTANCE and now > npc.nextLook then
			-- tidak diam seperti patung: sesekali menoleh ke kiri/kanan lalu kembali
			npc.nextLook = now + 3 + math.random() * 4
			local turn = if math.random() < 0.35 then 0 else (math.random() * 2 - 1) * math.rad(35)
			npc.model:PivotTo(npc.base * CFrame.Angles(0, turn, 0))
		end
		if nearestRoot and not npc.sitting and nearestDistance < TURN_DISTANCE then
			local here = npc.base.Position
			npc.model:PivotTo(
				CFrame.lookAt(
					here,
					Vector3.new(nearestRoot.Position.X, here.Y, nearestRoot.Position.Z)
				)
			)
		end
	end
end

local function folderCenter(path: string, origin: Vector3?): Vector3?
	if origin then
		return origin
	end
	local folder = mapPath(path)
	return if folder then floorOrigin(folder) else nil
end

local function kompleksCenter(root: Instance): Vector3?
	local markers = kompleksMarkers(root)
	if #markers == 0 then
		return nil
	end
	local sum = Vector3.zero
	for _, m in markers do
		sum += m.Position
	end
	return sum / #markers
end

function PlaceNpcService.init()
	local folder = Workspace:FindFirstChild(FOLDER_NAME) or Instance.new("Folder")
	folder.Name = FOLDER_NAME
	folder.Parent = Workspace
	container = folder :: Folder

	for _, group in Config.GROUPS do
		table.insert(clusters, {
			id = group.folder,
			center = function()
				local c = folderCenter(group.folder, group.origin)
				return if c then c + Vector3.new(0, 4, 0) else nil
			end,
			radius = group.radius,
			resolve = function()
				return resolveFolder(group)
			end,
			active = {},
			spawned = false,
			hideNear = group.hideNear,
			hideRadius = group.hideRadius,
		})
	end
	local kompleks = mapPath(Config.KOMPLEKS_PATH)
	if kompleks then
		for _, building in kompleks:GetChildren() do
			if #kompleksMarkers(building) > 0 then
				table.insert(clusters, {
					id = "Kompleks." .. building.Name,
					center = function()
						return kompleksCenter(building)
					end,
					radius = Config.KOMPLEKS_RADIUS,
					resolve = function()
						return resolveKompleks(building)
					end,
					active = {},
					spawned = false,
				})
			end
		end
	end
end

function PlaceNpcService.start()
	task.spawn(function()
		ensurePrototype()
		while true do
			for _, cluster in clusters do
				local center = cluster.center()
				if center then
					if not cluster.spawned and playersNear(center, cluster.radius) then
						spawnCluster(cluster)
					elseif cluster.spawned and not playersNear(center, cluster.radius * 1.35) then
						despawn(cluster)
					end
				end
			end
			task.wait(CHECK_SECONDS)
		end
	end)
	task.spawn(function()
		while true do
			for _, cluster in clusters do
				if cluster.spawned then
					tickCluster(cluster)
				end
			end
			task.wait(TICK_SECONDS)
		end
	end)
	local _ = CollectionService
end

return PlaceNpcService
