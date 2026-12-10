--!strict
-- ShopDisplayService: manekin berpakaian di Butik Baju + NPC pekerja kantor/ruko (kasir, petugas).
-- Penanda dipasang map/BuildKompleks.luau: Part bertag "ManekinSlot" (atribut Index) dan "KompleksNpc"
-- (atribut Peran, Seragam, Nama). Pakaian = Classic Shirt/Pants dari Shared.UniformClothing, jadi manekin
-- menampilkan persis baju yang dijual FashionConfig. Menekan tombol manekin membuka panel Costume (FashionController).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FashionConfig = require(Shared:WaitForChild("FashionConfig"))
local UniformClothing = require(Shared:WaitForChild("UniformClothing"))
local Format = require(Shared:WaitForChild("Format"))

local ShopDisplayService = {}

local rgb = Color3.fromRGB
local MANNEQUIN_SKIN = rgb(228, 220, 204)
local SKINS = { rgb(224, 172, 120), rgb(198, 142, 98), rgb(240, 196, 150), rgb(160, 110, 76) }

local function cf(...: number): CFrame
	return CFrame.new(...)
end

local function part(
	model: Model,
	name: string,
	size: Vector3,
	color: Color3,
	material: Enum.Material?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanQuery = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = model
	return p
end

local function joint(name: string, a: BasePart, b: BasePart, c0: CFrame, c1: CFrame)
	local j = Instance.new("Motor6D")
	j.Name = name
	j.Part0 = a
	j.Part1 = b
	j.C0 = c0
	j.C1 = c1
	j.Parent = a
end

-- Rig R6 statis (semua bagian Anchored) di titik lantai `floor`, menghadap `yaw`.
local function buildRig(
	name: string,
	floor: Vector3,
	yaw: number,
	skin: Color3,
	clothingKey: string?
): Model
	local model = Instance.new("Model")
	model.Name = name
	local base = CFrame.new(floor + Vector3.new(0, 3, 0)) * CFrame.Angles(0, yaw, 0)
	local hrp = part(model, "HumanoidRootPart", Vector3.new(2, 2, 1), skin)
	hrp.Transparency = 1
	hrp.CanCollide = false
	hrp.CFrame = base
	local torso = part(model, "Torso", Vector3.new(2, 2, 1), skin)
	torso.CFrame = base
	local head = part(model, "Head", Vector3.new(2, 1, 1), skin)
	head.CFrame = base * cf(0, 1.5, 0)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Head
	mesh.Scale = Vector3.new(1.25, 1.25, 1.25)
	mesh.Parent = head
	local face = Instance.new("Decal")
	face.Name = "face"
	face.Texture = "rbxasset://textures/face.png"
	face.Parent = head
	local la = part(model, "Left Arm", Vector3.new(1, 2, 1), skin)
	la.CFrame = base * cf(-1.5, 0, 0)
	local ra = part(model, "Right Arm", Vector3.new(1, 2, 1), skin)
	ra.CFrame = base * cf(1.5, 0, 0)
	local ll = part(model, "Left Leg", Vector3.new(1, 2, 1), skin)
	ll.CFrame = base * cf(-0.5, -2, 0)
	local rl = part(model, "Right Leg", Vector3.new(1, 2, 1), skin)
	rl.CFrame = base * cf(0.5, -2, 0)
	joint(
		"RootJoint",
		hrp,
		torso,
		cf(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0),
		cf(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0)
	)
	joint(
		"Neck",
		torso,
		head,
		cf(0, 1, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0),
		cf(0, -0.5, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0)
	)
	joint(
		"Right Shoulder",
		torso,
		ra,
		cf(1, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0),
		cf(-0.5, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0)
	)
	joint(
		"Left Shoulder",
		torso,
		la,
		cf(-1, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0),
		cf(0.5, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0)
	)
	joint(
		"Right Hip",
		torso,
		rl,
		cf(1, -1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0),
		cf(0.5, 1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0)
	)
	joint(
		"Left Hip",
		torso,
		ll,
		cf(-1, -1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0),
		cf(-0.5, 1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0)
	)
	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R6
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.WalkSpeed = 0
	humanoid.Parent = model
	model.PrimaryPart = hrp
	local clothing = if clothingKey then UniformClothing[clothingKey] else nil
	if clothing then
		local shirt = Instance.new("Shirt")
		shirt.Name = "SeragamBaju"
		shirt.ShirtTemplate = clothing.shirt
		shirt.Parent = model
		local pants = Instance.new("Pants")
		pants.Name = "SeragamCelana"
		pants.PantsTemplate = clothing.pants
		pants.Parent = model
		model:SetAttribute("Seragam", clothingKey)
	end
	model:SetAttribute("TanpaSeragam", true) -- NpcOutfitService jangan menimpa
	return model
end

local function tag(model: Model, title: string, subtitle: string?, maxDistance: number)
	local head = model:FindFirstChild("Head") :: BasePart
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromOffset(190, if subtitle then 48 else 28)
	gui.StudsOffset = Vector3.new(0, 2.4, 0)
	gui.MaxDistance = maxDistance
	gui.AlwaysOnTop = false
	gui.Parent = head
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.Text = if subtitle then title .. "\n" .. subtitle else title
	label.Parent = gui
end

local function dressMannequin(slot: BasePart)
	local index = slot:GetAttribute("Index")
	local outfitId = if type(index) == "number" then FashionConfig.DISPLAY[index] else nil
	local outfit = if outfitId then FashionConfig.get(outfitId) else nil
	if outfit == nil then
		return
	end
	local yaw = (slot:GetAttribute("Menghadap") :: number?) or 0
	local floor = slot.Position + Vector3.new(0, 0.1, 0)
	local model = buildRig("Manekin_" .. outfit.id, floor, yaw, MANNEQUIN_SKIN, outfit.id)
	tag(model, outfit.name, Format.money(outfit.price), 46)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Lihat & beli"
	prompt.ObjectText = outfit.name
	prompt.HoldDuration = 0.2
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute(FashionConfig.ATTR_PROMPT, true)
	prompt.Parent = model:FindFirstChild("Torso")
	model.Parent = slot.Parent
end

local HAIR = { rgb(40, 30, 24), rgb(70, 48, 34), rgb(22, 22, 26) }

local function spawnNpc(slot: BasePart)
	local who = (slot:GetAttribute("Nama") :: string?) or "Petugas"
	local role = (slot:GetAttribute("Peran") :: string?) or "Petugas"
	local outfit = slot:GetAttribute("Seragam") :: string?
	local yaw = (slot:GetAttribute("Menghadap") :: number?) or 0
	local seed = #who + #role
	local model =
		buildRig(who, slot.Position + Vector3.new(0, 0.1, 0), yaw, SKINS[seed % #SKINS + 1], outfit)
	model:SetAttribute("Jabatan", role)
	local head = model:FindFirstChild("Head") :: BasePart
	local hair = Instance.new("Part")
	hair.Name = "Rambut"
	hair.Shape = Enum.PartType.Ball
	hair.Size = Vector3.new(1.35, 0.8, 1.35)
	hair.Color = HAIR[seed % #HAIR + 1]
	hair.Material = Enum.Material.Fabric
	hair.Anchored = false
	hair.Massless = true
	hair.CanCollide = false
	hair.CanQuery = false
	hair.CFrame = head.CFrame * CFrame.new(0, 0.38, 0.12)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = head
	weld.Part1 = hair
	weld.Parent = hair
	hair.Parent = model
	tag(model, who, role, 60)
	model.Parent = slot.Parent
end

function ShopDisplayService.init() end

function ShopDisplayService.start()
	local built: { [Instance]: boolean } = {}
	local function onSlot(slot: Instance)
		if built[slot] or not slot:IsA("BasePart") then
			return
		end
		built[slot] = true
		task.defer(dressMannequin, slot)
	end
	local function onNpc(slot: Instance)
		if built[slot] or not slot:IsA("BasePart") then
			return
		end
		built[slot] = true
		task.defer(spawnNpc, slot)
	end
	for _, slot in CollectionService:GetTagged("ManekinSlot") do
		onSlot(slot)
	end
	CollectionService:GetInstanceAddedSignal("ManekinSlot"):Connect(onSlot)
	for _, slot in CollectionService:GetTagged("KompleksNpc") do
		onNpc(slot)
	end
	CollectionService:GetInstanceAddedSignal("KompleksNpc"):Connect(onNpc)
end

return ShopDisplayService
