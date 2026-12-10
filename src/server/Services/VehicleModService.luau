--!strict
-- VehicleModService: Bengkel Modifikasi (gaya Los Santos Customs).
--   * server-authoritative: client hanya mengirim "kategori:pilihan"; harga, kepemilikan, jarak ke bengkel,
--     dan cooldown dicek di sini; uang lewat EconomyService; data tersimpan di PlayerData.vehicles[id]
--   * pratinjau (VehicleModPreview) hanya mengubah tampilan mobil sementara, tanpa biaya dan tanpa menyimpan
--   * semua tampilan dibangun dari satu fungsi apply(model, def, owned), dipakai saat mobil keluar,
--     saat pasang, dan saat pratinjau

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Assets = game:GetService("ReplicatedStorage"):WaitForChild("Assets")
local Format = require(Shared:WaitForChild("Format"))
local VehicleConfig = require(Shared:WaitForChild("VehicleConfig"))
local VehicleBuilder = require(Shared:WaitForChild("VehicleBuilder"))
local ModConfig = require(Shared:WaitForChild("VehicleModConfig"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local EconomyService = require(script.Parent:WaitForChild("EconomyService"))

local VehicleModService = {}

export type ModResult = { ok: boolean, message: string, sfx: string? }

local MOD_FLAG = ModConfig.TAG_MOD_PART
local hooks: { getSpawned: (Player) -> Model?, publish: (Player) -> () }? = nil

local function result(ok: boolean, message: string, sfx: string?): ModResult
	return { ok = ok, message = message, sfx = sfx }
end

-- ---------------------------------------------------------------- pembangun bagian

local function weld(model: Model, part: BasePart, to: BasePart?)
	local base = to or model.PrimaryPart
	if base == nil then
		return
	end
	local w = Instance.new("WeldConstraint")
	w.Part0 = base
	w.Part1 = part
	w.Parent = part
end

local function newPart(
	model: Model,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material,
	shape: Enum.PartType?
): Part
	local p = Instance.new("Part")
	p.Name = name
	if shape then
		p.Shape = shape
	end
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = false
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
	p.CastShadow = false
	p.CollisionGroup = VehicleBuilder.GROUP_BODY
	p:SetAttribute(MOD_FLAG, true)
	weld(model, p, nil)
	p.Parent = model
	return p
end

-- silinder yang sumbunya sejajar sumbu Z mobil
local function zCylinder(
	model: Model,
	name: string,
	dia: number,
	length: number,
	cf: CFrame,
	color: Color3,
	material: Enum.Material
): Part
	return newPart(
		model,
		name,
		Vector3.new(length, dia, dia),
		cf * CFrame.Angles(0, math.rad(90), 0),
		color,
		material,
		Enum.PartType.Cylinder
	)
end

local function clearModParts(model: Model)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute(MOD_FLAG) then
			d:Destroy()
		end
	end
end

local DARK = Color3.fromRGB(22, 23, 27)
local CHROME = Color3.fromRGB(196, 202, 212)

local function buildSpoiler(model: Model, base: CFrame, mount: any, id: string)
	local lib = Assets:FindFirstChild("Mods")
	local folder = if lib then lib:FindFirstChild("Spoilers") else nil
	local template = if folder then folder:FindFirstChild(id) else nil
	if template == nil or not template:IsA("MeshPart") then
		return
	end
	local scale = (mount.width * 0.92) / 6
	local offset = template:GetAttribute("Offset") :: Vector3
	local clone = template:Clone()
	clone.Name = "ModSpoiler"
	clone.Size = template.Size * Vector3.new(scale, 1, 1)
	clone.CFrame = base * CFrame.new(mount.spoiler + offset * Vector3.new(0, 1, 1))
	clone.Anchored = false
	clone.Massless = true
	clone.CanCollide = false
	clone.CanTouch = false
	clone.CanQuery = false
	clone.CastShadow = true
	clone.CollisionGroup = VehicleBuilder.GROUP_BODY
	clone:SetAttribute(MOD_FLAG, true)
	weld(model, clone, nil)
	clone.Parent = model
end

-- Lampu biled: lensa proyektor + cincin menyala, ditempel tipis di muka lampu depan (titik pasang = permukaan lampu).
local function buildLights(model: Model, base: CFrame, mount: any, item: ModConfig.Item)
	local d = item.data :: any
	local ring: Color3 = d.ring
	local lens = Color3.fromRGB(235, 242, 255)
	for _, sx in { -1, 1 } do
		-- permukaan lampu menyapu ke belakang ke arah luar: `rake` = dz/dx di titik pasang, lensa ikut miring
		local rake: number = mount.rake or 0
		local front = base
			* CFrame.new(mount.head.X * sx, mount.head.Y, mount.head.Z - 0.08)
			* CFrame.Angles(0, -math.atan(rake) * sx, 0)
		if d.kind == "twin" then
			for _, ox in { -0.36, 0.36 } do
				zCylinder(
					model,
					"BiledRing",
					0.5,
					0.06,
					front * CFrame.new(ox, 0, 0.03),
					ring,
					Enum.Material.Neon
				)
				zCylinder(
					model,
					"BiledLens",
					0.36,
					0.1,
					front * CFrame.new(ox, 0, -0.02),
					lens,
					Enum.Material.Glass
				)
			end
		elseif d.kind == "quad" then
			for _, ox in { -0.34, 0.34 } do
				for _, oy in { -0.14, 0.14 } do
					zCylinder(
						model,
						"BiledLens",
						0.24,
						0.1,
						front * CFrame.new(ox, oy, -0.02),
						lens,
						Enum.Material.Glass
					)
				end
			end
			newPart(
				model,
				"BiledBar",
				Vector3.new(1.2, 0.06, 0.06),
				front * CFrame.new(0, 0.32, 0),
				ring,
				Enum.Material.Neon
			)
		else
			zCylinder(
				model,
				"BiledRing",
				0.66,
				0.06,
				front * CFrame.new(0, 0, 0.03),
				ring,
				Enum.Material.Neon
			)
			zCylinder(
				model,
				"BiledLens",
				0.48,
				0.1,
				front * CFrame.new(0, 0, -0.02),
				lens,
				Enum.Material.Glass
			)
		end
	end
end

local function buildGlow(model: Model, base: CFrame, mount: any, preset: ModConfig.Item)
	local d = preset.data :: any
	local color: Color3 = d.c1
	local w, l, y = mount.width - 1.8, mount.length - 3.6, mount.glow
	local function strip(name: string, size: Vector3, pos: Vector3)
		local p = newPart(model, name, size, base * CFrame.new(pos), color, Enum.Material.Neon)
		p:SetAttribute("Glow", true)
		return p
	end
	strip("GlowFront", Vector3.new(w, 0.14, 0.22), Vector3.new(0, y, -l / 2))
	strip("GlowRear", Vector3.new(w, 0.14, 0.22), Vector3.new(0, y, l / 2))
	strip("GlowLeft", Vector3.new(0.22, 0.14, l), Vector3.new(-w / 2, y, 0))
	strip("GlowRight", Vector3.new(0.22, 0.14, l), Vector3.new(w / 2, y, 0))
	-- cahaya lembut ke tanah (redup supaya tidak menyilaukan)
	local core = newPart(
		model,
		"GlowCore",
		Vector3.new(0.4, 0.2, 0.4),
		base * CFrame.new(0, y + 0.1, 0),
		color,
		Enum.Material.SmoothPlastic
	)
	core.Transparency = 1
	core:SetAttribute("Glow", true)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Brightness = 0.9
	light.Range = 14
	light.Shadows = false
	light.Parent = core
end

local function buildExhaust(model: Model, base: CFrame, mount: any, item: ModConfig.Item)
	local d = item.data :: any
	local dia: number = d.dia
	local positions: { Vector3 } = {}
	if d.side then
		table.insert(positions, Vector3.new(mount.width / 2 - 0.15, mount.glow + 0.35, mount.exh.Z))
		table.insert(
			positions,
			Vector3.new(-(mount.width / 2 - 0.15), mount.glow + 0.35, mount.exh.Z)
		)
	elseif d.count == 2 then
		table.insert(positions, mount.exh)
		table.insert(positions, Vector3.new(-mount.exh.X, mount.exh.Y, mount.exh.Z))
	else
		table.insert(positions, Vector3.new(0, mount.exh.Y, mount.exh.Z))
	end
	for _, pos in positions do
		local cf = base * CFrame.new(pos.X, pos.Y, pos.Z - 0.2)
		zCylinder(model, "ExhaustPipe", dia, 1.0, cf, CHROME, Enum.Material.Metal)
		local inner = zCylinder(
			model,
			"ExhaustInner",
			dia * 0.62,
			1.02,
			cf * CFrame.new(0, 0, 0.02),
			DARK,
			Enum.Material.SmoothPlastic
		)
		local tip = Instance.new("Attachment")
		tip.Name = "ExhaustTip"
		tip.Position = Vector3.new(0, 0, 0)
		tip.Orientation = Vector3.new(0, 0, 0)
		tip.Parent = inner
	end
end

-- ---------------------------------------------------------------- apply

-- Mengganti velg: bagian velg bawaan disembunyikan dan diganti klon model dari ReplicatedStorage.Assets.Mods.
local function applyRims(model: Model, style: string)
	local lib = Assets:FindFirstChild("Mods")
	local folder = if lib then lib:FindFirstChild("Rims") else nil
	local wheels = model:FindFirstChild("Wheels")
	if wheels == nil then
		return
	end
	for _, wheel in wheels:GetChildren() do
		if not wheel:IsA("BasePart") then
			continue
		end
		-- roda mesh: "Rim" yang dicari adalah MeshPart (roda kotak bawaan juga punya Part bernama Rim)
		local orig: Instance? = nil
		for _, child in wheel:GetChildren() do
			if child:IsA("MeshPart") and child.Name == "Rim" then
				orig = child
			end
		end
		local old = wheel:FindFirstChild("RimMod")
		local template = if folder and style ~= "0" then folder:FindFirstChild(style) else nil
		if orig == nil or not orig:IsA("MeshPart") then
			continue
		end
		if template == nil then
			if old then
				old:Destroy()
			end
			orig.Transparency = 0
		elseif old == nil or old:GetAttribute("Style") ~= style then
			if old then
				old:Destroy()
			end
			local clone = template:Clone() :: MeshPart
			clone.Name = "RimMod"
			clone:SetAttribute("Style", style)
			-- ukuran dari ban (velg bawaan model unduhan bisa memuat cakram/tromol sehingga kotaknya melebar)
			local tire = wheel:FindFirstChild("Tire")
			if tire and tire:IsA("BasePart") then
				local dia = math.min(tire.Size.Y, tire.Size.Z) * 0.68
				clone.Size = Vector3.new(tire.Size.X * 1.03, dia, dia)
				clone.CFrame = tire.CFrame
			else
				clone.Size = orig.Size
				clone.CFrame = orig.CFrame
			end
			clone.Anchored = false
			clone.Massless = true
			clone.CanCollide = false
			clone.CanTouch = false
			clone.CanQuery = false
			clone.CollisionGroup = VehicleBuilder.GROUP_WHEEL
			local w = Instance.new("WeldConstraint")
			w.Part0 = wheel
			w.Part1 = clone
			w.Parent = clone
			clone.Parent = wheel
			orig.Transparency = 1
		end
	end
end

function VehicleModService.apply(model: Model, def: VehicleConfig.VehicleDef, owned: any)
	-- cat dan warna velg (semua mobil)
	local paint = if owned.paint then VehicleConfig.PAINTS[owned.paint] else nil
	local rim = if owned.rim then VehicleConfig.RIMS[owned.rim] else nil
	local rimStyle = tostring(owned.rs or "0")
	if ModConfig.canMod(def.id) then
		applyRims(model, rimStyle)
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local role = d:GetAttribute("Paint")
			if role == "body" then
				VehicleBuilder.tint(d, paint or def.color)
			elseif role == "rim" then
				d.Color = rim
					or (d:GetAttribute("RimDefault") :: Color3?)
					or Color3.fromRGB(200, 204, 212)
			end
		end
	end
	local mount = ModConfig.MOUNTS[def.id]
	if mount == nil then
		return
	end
	clearModParts(model)
	local base = model:GetPivot()

	-- mesin dan suara
	model:SetAttribute(ModConfig.ATTR_ENGINE, tonumber(owned.en) or 0)
	model:SetAttribute(ModConfig.ATTR_EXHAUST, tostring(owned.ex or "0"))

	-- spoiler
	local spoilerId = tostring(owned.sp or "0")
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("ModSlot") == "Spoiler" then
			d.Transparency = if spoilerId == "0" then 0 else 1
		end
	end
	if spoilerId ~= "0" and spoilerId ~= "off" then
		buildSpoiler(model, base, mount, spoilerId)
	end

	-- kaca film
	local tint = ModConfig.find("tint", tostring(owned.ti or 0))
	if tint then
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and d.Name == "ShellGlass" then
				d.Color = (tint.data :: any).color
			end
		end
	end

	-- lampu biled
	local light = ModConfig.find("light", tostring(owned.li or "0"))
	if light and light.id ~= "0" then
		buildLights(model, base, mount, light)
		model:SetAttribute("HeadlightColor", (light.data :: any).ring)
	else
		model:SetAttribute("HeadlightColor", nil)
	end

	-- lampu RGB kolong
	local preset = ModConfig.find("rgb", tostring(owned.rg or "0"))
	if preset and preset.id ~= "0" then
		buildGlow(model, base, mount, preset)
		model:SetAttribute(ModConfig.ATTR_RGB, preset.id)
	else
		model:SetAttribute(ModConfig.ATTR_RGB, nil)
	end

	-- knalpot
	local exhaust = ModConfig.find("exhaust", tostring(owned.ex or "0"))
	if exhaust and exhaust.id ~= "0" then
		buildExhaust(model, base, mount, exhaust)
	end
end

-- ---------------------------------------------------------------- remote

local VALUE_NUMERIC = { paint = true, rimcolor = true, engine = true, tint = true }

local function parse(choice: any): (string?, string?)
	if type(choice) ~= "string" or #choice > 40 then
		return nil, nil
	end
	local cat, itemId = choice:match("^(%a+):([%w_]+)$")
	if cat == nil or itemId == nil then
		return nil, nil
	end
	return ModConfig.normalizeCategory(cat), itemId
end

local function context(player: Player): (Model?, VehicleConfig.VehicleDef?, any, string?)
	local model = if hooks then hooks.getSpawned(player) else nil
	local data = DataService.getData(player)
	if data == nil or model == nil or model.Parent == nil then
		return nil, nil, nil, "Keluarkan dulu mobilmu, lalu bawa ke Bengkel."
	end
	local def = VehicleConfig.get(model:GetAttribute(VehicleConfig.ATTR_VEHICLE_ID))
	local owned = if def then data.vehicles[def.id] else nil
	if def == nil or owned == nil then
		return nil, nil, nil, "Mobil dinas tidak bisa dimodifikasi."
	end
	if
		(model:GetPivot().Position - VehicleConfig.MOD_POSITION).Magnitude > VehicleConfig.MOD_RANGE
	then
		return nil, nil, nil, "Bawa mobilmu ke Halaman Bengkel dulu ya."
	end
	return model, def, owned, nil
end

local function valueFor(cat: string, item: ModConfig.Item): any
	if item.id == "0" then
		return nil
	end
	if VALUE_NUMERIC[cat] then
		return tonumber(item.id)
	end
	return item.id
end

function VehicleModService.handle(player: Player, choice: any): ModResult
	local model, def, owned, err = context(player)
	if model == nil or def == nil then
		return result(false, err or "Tidak bisa memodifikasi sekarang.", "error")
	end
	local cat, itemId = parse(choice)
	local item = if cat and itemId then ModConfig.find(cat, itemId) else nil
	if cat == nil or item == nil then
		return result(false, "Pilihan modifikasi tidak dikenal.", "error")
	end
	local catDef
	for _, c in ModConfig.CATEGORIES do
		if c.id == cat then
			catDef = c
		end
	end
	if catDef and catDef.racing and not ModConfig.canMod(def.id) then
		return result(false, `{def.name} belum bisa dipasangi bagian ini.`, "error")
	end
	if ModConfig.current(owned, cat) == item.id then
		return result(true, "Itu sudah terpasang.", "click")
	end
	local key = cat .. ":" .. item.id
	owned.un = owned.un or {}
	local paid = item.price > 0 and not owned.un[key]
	if paid and not EconomyService.trySpend(player, item.price, "vehicle:mod:" .. cat) then
		return result(
			false,
			"Uangmu belum cukup. Harganya " .. Format.money(item.price) .. ".",
			"error"
		)
	end
	if item.price > 0 then
		owned.un[key] = true
	end
	owned[ModConfig.FIELD[cat]] = valueFor(cat, item)
	VehicleModService.apply(model, def, owned)
	if hooks then
		hooks.publish(player)
	end
	if item.id == "0" then
		return result(true, "Dikembalikan ke standar.", "swap")
	end
	return result(
		true,
		if paid then `Dibeli dan terpasang: {item.name}` else `Terpasang: {item.name}`,
		if paid then "buy" else "swap"
	)
end

-- Pratinjau: tampilan sementara tanpa biaya. choice = "kategori:pilihan" atau "reset" (kembali ke yang tersimpan).
function VehicleModService.preview(player: Player, choice: any): ModResult
	local model, def, owned, err = context(player)
	if model == nil or def == nil then
		return result(false, err or "", nil)
	end
	if choice == "reset" then
		VehicleModService.apply(model, def, owned)
		return result(true, "", nil)
	end
	local cat, itemId = parse(choice)
	local item = if cat and itemId then ModConfig.find(cat, itemId) else nil
	if cat == nil or item == nil then
		return result(false, "", nil)
	end
	if not ModConfig.canMod(def.id) and cat ~= "paint" and cat ~= "rimcolor" then
		return result(false, "", nil)
	end
	local temp = table.clone(owned)
	temp[ModConfig.FIELD[cat]] = valueFor(cat, item)
	VehicleModService.apply(model, def, temp)
	return result(true, "", nil)
end

-- Dipanggil VehicleService.init.
function VehicleModService.init(getSpawned: (Player) -> Model?, publish: (Player) -> ())
	hooks = { getSpawned = getSpawned, publish = publish }
end

return VehicleModService
