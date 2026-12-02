--!strict
-- VehicleSoundController: suara mesin kendaraan (dibuat di client, tidak membebani server).
--   * satu loop mesin dari library Roblox (Roblox Resources "Car-Engine-Loop"), nada diatur dari kecepatan
--     lewat perpindahan gigi buatan sehingga terdengar seperti mobil balap
--   * pelan: volume puncak kecil supaya tidak mengganggu; hanya beberapa kendaraan terdekat yang berbunyi
--   * mesin yang ditingkatkan makin tinggi nadanya, knalpot besar makin dalam, knalpot "Letupan Api" menyemburkan api kecil
--   * animasi lampu RGB kolong (pelangi, kedip, napas, kejar) untuk kendaraan yang terlihat

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local VehicleConfig = require(Shared:WaitForChild("VehicleConfig"))
local ModConfig = require(Shared:WaitForChild("VehicleModConfig"))

local VehicleSoundController = {}

local TUNING = {
	maxSounds = 5, -- paling banyak sekian kendaraan berbunyi sekaligus
	hearRange = 150, -- stud dari kamera
	volume = 0.2, -- volume puncak (0 sampai 10; 0,5 = bawaan)
	idleVolume = 0.07,
	gears = 5,
	updateSeconds = 0.06,
}

-- nada dasar per kendaraan (1 = nada asli rekaman)
local BASE_PITCH: { [string]: number } = {
	lincah = 1.35,
	ojek = 1.3,
	kancil = 0.92,
	serasi = 0.98,
	jelajah = 0.82,
	kilat = 1.08,
	elegan = 0.88,
	innofa = 0.78,
	briyo = 1.02,
	afansa = 0.86,
	sienti = 0.9,
	serfi = 0.84,
	bus = 0.6,
	ambulans = 0.72,
	damkar = 0.58,
	damkarTangga = 0.55,
	patroli = 0.95,
	angkot = 0.7,
}

type Entry = {
	sound: Sound,
	lastSpeed: number,
	rpm: number,
	flame: { ParticleEmitter },
}

local entries: { [Model]: Entry } = {}
local glowCache: { [Model]: { parts: { BasePart }, light: PointLight?, at: number } } = {}
local accumulated = 0

local function makeSound(chassis: BasePart): Sound
	local s = Instance.new("Sound")
	s.Name = "EngineLoop"
	s.SoundId = ModConfig.SFX.engine
	s.Looped = true
	s.Volume = 0
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 14
	s.RollOffMaxDistance = 130
	s.Parent = chassis
	s:Play()
	return s
end

local function flameEmitters(model: Model): { ParticleEmitter }
	local list = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Attachment") and d.Name == "ExhaustTip" then
			local e = d:FindFirstChild("PopFlame")
			if e == nil then
				local pe = Instance.new("ParticleEmitter")
				pe.Name = "PopFlame"
				pe.Texture = "rbxasset://textures/particles/fire_main.dds"
				pe.Color =
					ColorSequence.new(Color3.fromRGB(255, 190, 60), Color3.fromRGB(255, 90, 30))
				pe.Size = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.9),
					NumberSequenceKeypoint.new(1, 0),
				})
				pe.Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.2),
					NumberSequenceKeypoint.new(1, 1),
				})
				pe.Lifetime = NumberRange.new(0.15, 0.3)
				pe.Speed = NumberRange.new(10, 16)
				pe.SpreadAngle = Vector2.new(8, 8)
				pe.EmissionDirection = Enum.NormalId.Back
				pe.LightEmission = 0.6
				pe.Rate = 0
				pe.Parent = d
				e = pe
			end
			table.insert(list, e :: ParticleEmitter)
		end
	end
	return list
end

local function stopEntry(model: Model)
	local e = entries[model]
	if e then
		e.sound:Destroy()
		entries[model] = nil
	end
end

local function updateSounds(dt: number)
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	local camPos = camera.CFrame.Position
	local candidates: { { model: Model, dist: number } } = {}
	for _, m in CollectionService:GetTagged(VehicleConfig.TAG_VEHICLE) do
		local model = m :: Instance
		if not model:IsA("Model") or not model:IsDescendantOf(Workspace) then
			continue
		end
		local chassis = model.PrimaryPart
		local seat = model:FindFirstChild("DriveSeat")
		if chassis == nil or seat == nil or not seat:IsA("VehicleSeat") or seat.Occupant == nil then
			stopEntry(model)
			continue
		end
		local dist = (chassis.Position - camPos).Magnitude
		if dist > TUNING.hearRange then
			stopEntry(model)
			continue
		end
		table.insert(candidates, { model = model, dist = dist })
	end
	table.sort(candidates, function(a, b)
		return a.dist < b.dist
	end)
	for i, c in candidates do
		if i > TUNING.maxSounds then
			stopEntry(c.model)
			continue
		end
		local model = c.model
		local chassis = model.PrimaryPart :: BasePart
		local def = VehicleConfig.get(model:GetAttribute(VehicleConfig.ATTR_VEHICLE_ID))
		if def == nil then
			continue
		end
		local e = entries[model]
		if e == nil then
			e = { sound = makeSound(chassis), lastSpeed = 0, rpm = 0.2, flame = {} }
			entries[model] = e
		end
		local entry = e :: Entry
		local tier = ModConfig.engineTier(model:GetAttribute(ModConfig.ATTR_ENGINE))
		local exhaust =
			ModConfig.find("exhaust", tostring(model:GetAttribute(ModConfig.ATTR_EXHAUST) or "0"))
		local exData = if exhaust then exhaust.data else nil
		local speed = (chassis.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
		local top = def.maxSpeed * tier.speed
		local ratio = math.clamp(speed / top, 0, 1)
		-- perpindahan gigi buatan: rpm naik di tiap gigi lalu turun saat ganti gigi
		local g = ratio * TUNING.gears
		local within = g - math.floor(g)
		local targetRpm = if speed < 2 then 0.18 else (0.42 + 0.58 * within)
		entry.rpm += (targetRpm - entry.rpm) * math.clamp(dt * 9, 0, 1)
		local pitch = (BASE_PITCH[def.id] or 0.9)
			* (0.55 + entry.rpm * 1.2)
			* (1 + tier.pitch + (if exData then (exData :: any).pitch or 0 else 0))
		entry.sound.PlaybackSpeed = math.clamp(pitch, 0.3, 3)
		local loud = if speed < 2
			then TUNING.idleVolume
			else TUNING.volume * (0.5 + 0.5 * entry.rpm)
		entry.sound.Volume += (loud - entry.sound.Volume) * math.clamp(dt * 8, 0, 1)

		-- letupan api saat gas dilepas
		if
			exData
			and (exData :: any).flame
			and entry.lastSpeed - speed > 6 * dt * 10
			and speed > 25
		then
			if #entry.flame == 0 then
				entry.flame = flameEmitters(model)
			end
			for _, pe in entry.flame do
				pe:Emit(4)
			end
		end
		entry.lastSpeed = speed
	end
end

-- ---------------------------------------------------------------- lampu RGB

local function glowFor(model: Model)
	local cache = glowCache[model]
	local now = os.clock()
	if cache == nil or now - cache.at > 1.5 then
		local parts: { BasePart } = {}
		local light: PointLight? = nil
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and d:GetAttribute("Glow") then
				if d.Name ~= "GlowCore" then
					table.insert(parts, d)
				end
				local l = d:FindFirstChildOfClass("PointLight")
				if l then
					light = l
				end
			end
		end
		cache = { parts = parts, light = light, at = now }
		glowCache[model] = cache
	end
	return cache
end

local CHASE_ORDER = { GlowFront = 0, GlowRight = 1, GlowRear = 2, GlowLeft = 3 }

local function updateGlow(t: number)
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	for _, m in CollectionService:GetTagged(VehicleConfig.TAG_VEHICLE) do
		local model = m :: Instance
		if not model:IsA("Model") then
			continue
		end
		local presetId = model:GetAttribute(ModConfig.ATTR_RGB)
		if type(presetId) ~= "string" then
			continue
		end
		local chassis = model.PrimaryPart
		if chassis == nil or (chassis.Position - camera.CFrame.Position).Magnitude > 200 then
			continue
		end
		local preset = ModConfig.find("rgb", presetId)
		if preset == nil or preset.data == nil then
			continue
		end
		local d = preset.data :: any
		local mode: string = d.mode
		if mode == "stat" then
			continue
		end
		local cache = glowFor(model)
		local color: Color3 = d.c1
		local perPart: { [string]: Color3 }? = nil
		if mode == "rainbow" then
			color = Color3.fromHSV((t * 0.2) % 1, 0.9, 1)
		elseif mode == "blink" then
			color = if (t * 3) % 2 < 1 then d.c1 else d.c2
		elseif mode == "pulse" then
			local k = 0.25 + 0.75 * (math.sin(t * 3) * 0.5 + 0.5)
			color = Color3.new(d.c1.R * k, d.c1.G * k, d.c1.B * k)
		elseif mode == "chase" then
			local step = math.floor(t * 5) % 4
			perPart = {}
			for name, order in CHASE_ORDER do
				(perPart :: any)[name] = if order == step then d.c1 else d.c2
			end
			color = d.c1
		end
		for _, p in cache.parts do
			p.Color = if perPart then (perPart[p.Name] or color) else color
		end
		if cache.light then
			cache.light.Color = color
		end
	end
end

function VehicleSoundController.init() end

function VehicleSoundController.start()
	RunService.Heartbeat:Connect(function(dt: number)
		accumulated += dt
		if accumulated >= TUNING.updateSeconds then
			local step = accumulated
			accumulated = 0
			local ok, err = pcall(updateSounds, step)
			if not ok then
				warn("[VehicleSound] " .. tostring(err))
			end
		end
		updateGlow(os.clock())
	end)
	CollectionService:GetInstanceRemovedSignal(VehicleConfig.TAG_VEHICLE)
		:Connect(function(model: Instance)
			if model:IsA("Model") then
				stopEntry(model)
				glowCache[model] = nil
			end
		end)
end

return VehicleSoundController
