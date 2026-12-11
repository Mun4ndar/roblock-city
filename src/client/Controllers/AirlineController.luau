--!strict
--[[
	AirlineController: sisi client pesawat AWAN AIR (lihat AirlineService).

	* Pemandangan terbang: saat pemain ada di dalam kabin dan pesawat sedang "terbang", sebuah kotak lokal
	  mengelilingi pesawat. Dinding depan/kiri/kanan kotak memakai ViewportFrame berisi dunia virtual
	  (landasan, hutan, sawah, bukit, rumah, laut, awan) yang dirender dari titik mata di kabin, jadi yang
	  terlihat lewat kaca kokpit dan jendela penumpang adalah pemandangan terbang yang bergerak.
	  Benda asli di dalam kotak (apron, kendaraan darat) disembunyikan lokal sampai mendarat.
	* Layar kokpit (PFD, ND, EICAS) digambar di SurfaceGui milik pemain.
	* Tombol pilot (kursi Kapten), info penerbangan, subtitle Indonesia.
	* Suara: kabin & mesin (ProSoundEffects berlisensi), ATC/pengumuman lewat AudioTextToSpeech (Inggris).
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local AirlineConfig = require(Shared:WaitForChild("AirlineConfig"))
local Net = require(Shared:WaitForChild("Net"))

local AirlineController = {}

local player = Players.LocalPlayer
local rgb = Color3.fromRGB

local K_SPEED = 0.5 -- stud virtual per detik per knot
local K_ALT = 0.03 -- stud virtual per kaki
local EYE = Vector3.new(0, 13.6, -5) -- titik proyeksi dinding samping (tengah kabin, lokal pesawat)
-- titik proyeksi dinding depan: di atas mata pilot, karena kaca kokpit lebih tinggi dari mata pilot yang duduk;
-- cakrawala jadi tampak di tengah kaca sehingga landasan, hutan, dan daratan terlihat di kaca kokpit
local EYE_COCKPIT = Vector3.new(0, 25, -37.5)
local BOX_MIN = Vector3.new(-50, 0.2, -95)
local BOX_MAX = Vector3.new(50, 58, 105)
local TILE = 6000
local GROUND = Color3.fromRGB(64, 126, 60)
local PPS = 4 -- piksel per stud SurfaceGui dinding

local actionRemote: RemoteEvent
local model: Model? = nil
local base = CFrame.new()
local inside = false
local flying = false

-- ---------------------------------------------------------------- dunia virtual
local function vpart(
	parent: Instance,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	shape: Enum.PartType?,
	material: Enum.Material?
)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end

local function buildRunway(parent: Instance, length: number, withTerminal: boolean)
	local rw = Instance.new("Model")
	rw.Name = "Landasan"
	-- asal = ujung awal landasan, membentang ke -Z
	vpart(rw, Vector3.new(64, 0.4, length), CFrame.new(0, 0.25, -length / 2), rgb(70, 72, 78))
	vpart(
		rw,
		Vector3.new(90, 0.2, length + 200),
		CFrame.new(0, 0.12, -length / 2),
		rgb(150, 170, 120)
	)
	for z = 40, length - 40, 60 do
		vpart(rw, Vector3.new(1.2, 0.2, 26), CFrame.new(0, 0.5, -z), rgb(245, 245, 245))
	end
	for _, zz in { 8, length - 8 } do
		for x = -26, 26, 6 do
			vpart(rw, Vector3.new(3, 0.2, 14), CFrame.new(x, 0.5, -zz), rgb(245, 245, 245))
		end
	end
	for z = 0, length, 80 do
		for _, x in { -33, 33 } do
			vpart(
				rw,
				Vector3.new(1.2, 1.2, 1.2),
				CFrame.new(x, 0.8, -z),
				rgb(255, 230, 150),
				nil,
				Enum.Material.Neon
			)
		end
	end
	-- lampu pendekatan sebelum ujung landasan
	for i = 1, 8 do
		vpart(
			rw,
			Vector3.new(14, 1, 1),
			CFrame.new(0, 1, 40 * i),
			rgb(255, 250, 220),
			nil,
			Enum.Material.Neon
		)
	end
	if withTerminal then
		vpart(rw, Vector3.new(260, 40, 70), CFrame.new(-190, 20, -400), rgb(170, 210, 235))
		vpart(rw, Vector3.new(16, 80, 16), CFrame.new(-120, 40, -700), rgb(240, 240, 240))
		vpart(rw, Vector3.new(30, 14, 30), CFrame.new(-120, 86, -700), rgb(120, 190, 220))
		for i = 0, 3 do
			vpart(
				rw,
				Vector3.new(36, 10, 50),
				CFrame.new(-110, 5, -250 - i * 70),
				rgb(245, 245, 250)
			)
		end
	end
	rw.WorldPivot = CFrame.new()
	rw.Parent = parent
	return rw
end

-- satu ubin pemandangan sepanjang TILE (z 0 .. -TILE), dibuat dengan seed tetap supaya semua viewport sama
local function buildTile(parent: Instance, offsetZ: number)
	local tile = Instance.new("Model")
	tile.Name = "Ubin"
	local r = Random.new(20261207)
	local greens = { rgb(46, 110, 52), rgb(58, 128, 60), rgb(38, 96, 46) }
	-- sawah & ladang (petak berwarna)
	for _ = 1, 26 do
		local x = r:NextNumber(-2600, 2400)
		if math.abs(x) > 80 then
			local z = -r:NextNumber(0, TILE)
			local c = ({
				rgb(120, 170, 70),
				rgb(170, 190, 90),
				rgb(96, 150, 70),
				rgb(190, 170, 110),
			})[r:NextInteger(1, 4)]
			vpart(
				tile,
				Vector3.new(r:NextNumber(120, 380), 0.3, r:NextNumber(120, 380)),
				CFrame.new(x, 0.3, z + offsetZ),
				c
			)
		end
	end
	-- hutan: gerombol pohon
	for _ = 1, 14 do
		local cx = r:NextNumber(-2400, 2200)
		if math.abs(cx) < 140 then
			cx += 300
		end
		local cz = -r:NextNumber(0, TILE)
		for _ = 1, 6 do
			local x = cx + r:NextNumber(-90, 90)
			local z = cz + r:NextNumber(-90, 90)
			local h = r:NextNumber(18, 34)
			vpart(
				tile,
				Vector3.new(3, h * 0.5, 3),
				CFrame.new(x, h * 0.25, z + offsetZ),
				rgb(96, 70, 44)
			)
			vpart(
				tile,
				Vector3.new(h * 0.9, h * 0.9, h * 0.9),
				CFrame.new(x, h * 0.75, z + offsetZ),
				greens[r:NextInteger(1, 3)],
				Enum.PartType.Ball
			)
		end
	end
	-- bukit
	for _ = 1, 6 do
		local x = ({ -1, 1 })[r:NextInteger(1, 2)] * r:NextNumber(500, 2600)
		local z = -r:NextNumber(0, TILE)
		local s = r:NextNumber(300, 700)
		vpart(
			tile,
			Vector3.new(s, s * 0.5, s),
			CFrame.new(x, 0, z + offsetZ),
			rgb(70, 120, 64),
			Enum.PartType.Ball
		)
	end
	-- desa kecil
	for _ = 1, 4 do
		local cx = ({ -1, 1 })[r:NextInteger(1, 2)] * r:NextNumber(200, 1500)
		local cz = -r:NextNumber(0, TILE)
		for _ = 1, 6 do
			local w = r:NextNumber(12, 22)
			local x = cx + r:NextNumber(-70, 70)
			local z = cz + r:NextNumber(-70, 70)
			vpart(tile, Vector3.new(w, 8, w), CFrame.new(x, 4, z + offsetZ), rgb(240, 236, 224))
			vpart(
				tile,
				Vector3.new(w + 2, 3, w + 2),
				CFrame.new(x, 9.5, z + offsetZ),
				rgb(190, 80, 60)
			)
		end
	end
	-- sungai (potongan <= 2048 stud, batas ukuran Part) + danau
	for k = 0, 2 do
		vpart(
			tile,
			Vector3.new(40, 0.4, TILE / 3 + 20),
			CFrame.new(-900 + k * 60, 0.35, -(k + 0.5) * TILE / 3 + offsetZ)
				* CFrame.Angles(0, 0.03, 0),
			rgb(70, 140, 200)
		)
	end
	for _ = 1, 3 do
		local x = ({ -1, 1 })[r:NextInteger(1, 2)] * r:NextNumber(600, 2200)
		local s = r:NextNumber(200, 500)
		vpart(
			tile,
			Vector3.new(s * 1.4, 0.4, s),
			CFrame.new(x, 0.4, -r:NextNumber(0, TILE) + offsetZ),
			rgb(60, 130, 195)
		)
	end
	-- awan (di 450..800 kaki-virtual: dilewati saat naik/turun)
	for _ = 1, 26 do
		local x = r:NextNumber(-2600, 2600)
		local z = -r:NextNumber(0, TILE)
		local y = r:NextNumber(450, 800)
		for k = 1, 3 do
			local s = r:NextNumber(60, 140)
			vpart(
				tile,
				Vector3.new(s * 1.6, s * 0.6, s),
				CFrame.new(x + k * s * 0.5, y + r:NextNumber(-10, 10), z + offsetZ),
				rgb(250, 250, 252),
				Enum.PartType.Ball
			)
		end
	end
	tile.Parent = parent
end

local template: Model? = nil
local function worldTemplate(): Model
	if template then
		return template
	end
	local w = Instance.new("Model")
	w.Name = "DuniaVirtual"
	-- tanah: kisi 5x5 petak 2048 (ukuran Part paling besar), ikut kamera; lebih jauh = latar viewport
	local ground = Instance.new("Model")
	ground.Name = "Tanah"
	for i = -2, 2 do
		for j = -2, 2 do
			vpart(ground, Vector3.new(2048, 2, 2048), CFrame.new(i * 2048, -1, j * 2048), GROUND)
		end
	end
	ground.WorldPivot = CFrame.new()
	ground.Parent = w
	for i = -1, 1 do
		buildTile(w, i * TILE)
	end
	local depart = buildRunway(w, 2600, true)
	depart.Name = "LandasanBerangkat"
	local arrive = buildRunway(w, 2600, true)
	arrive.Name = "LandasanTiba"
	template = w
	return w
end

-- ---------------------------------------------------------------- kotak pemandangan
type Wall = {
	n: Vector3,
	d: number,
	u0: number,
	u1: number,
	v0: number,
	v1: number,
	vp: ViewportFrame?,
	cam: Camera?,
	world: Model?,
	part: BasePart?,
}
local box: Model? = nil
-- titik proyeksi dinding kiri/kanan: tengah kabin untuk penumpang; di kokpit sama dengan dinding depan
-- supaya cakrawala di kaca depan samping & jendela samping kokpit sejajar dengan kaca depan tengah
local sideEye = EYE
local walls: { Wall } = {}
local hidden: { [BasePart]: number } = {}
local hiddenGuis: { [LayerCollector]: boolean } = {}
local floorPart: BasePart? = nil

local vz = 0 -- posisi virtual (z mutlak)
local eyeY = 5
local pitchNow, bankNow = 0, 0
local arriveZ: number? = nil

local function wrapOffset(): number
	return math.floor((vz + TILE / 2) / TILE) * TILE
end

local function makeWall(parentBox: Model, n: Vector3, withViewport: boolean, eye: Vector3): Wall
	local rel = { min = BOX_MIN - eye, max = BOX_MAX - eye }
	local up = Vector3.yAxis
	local right = n:Cross(up)
	local d: number
	if n.X ~= 0 then
		d = if n.X > 0 then rel.max.X else -rel.min.X
	else
		d = if n.Z > 0 then rel.max.Z else -rel.min.Z
	end
	-- rentang u (kanan penonton) dan v (atas)
	local u0, u1
	if right.X ~= 0 then
		local x0, x1 = rel.min.X * right.X, rel.max.X * right.X
		u0, u1 = math.min(x0, x1), math.max(x0, x1)
	else
		local z0, z1 = rel.min.Z * right.Z, rel.max.Z * right.Z
		u0, u1 = math.min(z0, z1), math.max(z0, z1)
	end
	local v0, v1 = rel.min.Y, rel.max.Y
	local wall: Wall = { n = n, d = d, u0 = u0, u1 = u1, v0 = v0, v1 = v1 }

	local centerLocal = eye + n * d + right * ((u0 + u1) / 2) + up * ((v0 + v1) / 2)
	local p = Instance.new("Part")
	p.Name = "Dinding"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = Vector3.new(u1 - u0, v1 - v0, 0.2)
	local worldCenter = base:PointToWorldSpace(centerLocal)
	local worldN = base:VectorToWorldSpace(n)
	p.CFrame = CFrame.lookAt(worldCenter, worldCenter - worldN)
	p.Color = rgb(140, 190, 235)
	p.Material = Enum.Material.SmoothPlastic
	p.Parent = parentBox
	wall.part = p

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PPS
	gui.LightInfluence = 0
	gui.ClipsDescendants = true
	gui.Adornee = p
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")
	gui.Name = "MaskapaiDinding"
	p:SetAttribute("Gui", true)
	-- kalau dinding dihapus, gui ikut dihapus
	p.Destroying:Connect(function()
		gui:Destroy()
	end)

	local U = math.max(math.abs(u0), math.abs(u1))
	local V = math.max(math.abs(v0), math.abs(v1))
	if withViewport then
		local vp = Instance.new("ViewportFrame")
		vp.Size = UDim2.fromOffset(2 * U * PPS, 2 * V * PPS)
		vp.Position = UDim2.fromOffset((-U - u0) * PPS, (v1 - V) * PPS)
		vp.BackgroundColor3 = rgb(110, 170, 230)
		vp.Ambient = rgb(150, 150, 155)
		vp.LightColor = rgb(255, 250, 240)
		vp.LightDirection = Vector3.new(-0.3, -1, -0.4)
		local grad = Instance.new("UIGradient")
		grad.Rotation = 90
		grad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, rgb(60, 120, 210)),
			ColorSequenceKeypoint.new(0.49, rgb(200, 225, 245)),
			ColorSequenceKeypoint.new(0.5, rgb(150, 185, 150)),
			ColorSequenceKeypoint.new(0.53, rgb(74, 142, 70)),
			ColorSequenceKeypoint.new(1, rgb(74, 142, 70)),
		})
		grad.Parent = vp
		local cam = Instance.new("Camera")
		cam.FieldOfView = math.deg(2 * math.atan(V / d))
		cam.Parent = vp
		vp.CurrentCamera = cam
		local world = worldTemplate():Clone()
		world.Parent = vp
		vp.Parent = gui
		wall.vp = vp
		wall.cam = cam
		wall.world = world
	else
		-- dinding belakang: langit di atas cakrawala, tanah di bawah
		local skyFrame = Instance.new("Frame")
		skyFrame.Size = UDim2.new(1, 0, v1 / (v1 - v0), 0)
		skyFrame.BackgroundColor3 = rgb(170, 205, 240)
		skyFrame.BorderSizePixel = 0
		skyFrame.Parent = gui
		local ground = Instance.new("Frame")
		ground.Name = "Tanah"
		ground.Position = UDim2.fromScale(0, v1 / (v1 - v0))
		ground.Size = UDim2.new(1, 0, -v0 / (v1 - v0), 0)
		ground.BackgroundColor3 = rgb(64, 126, 60)
		ground.BorderSizePixel = 0
		ground.Parent = gui
	end
	return wall
end

local function hideRealWorld()
	if model == nil or box == nil then
		return
	end
	local center = base:PointToWorldSpace((BOX_MIN + BOX_MAX) / 2)
	local size = BOX_MAX - BOX_MIN
	local params = OverlapParams.new()
	local exclude: { Instance } = { model, box }
	for _, plr in Players:GetPlayers() do
		if plr.Character then
			table.insert(exclude, plr.Character)
		end
	end
	params.FilterDescendantsInstances = exclude
	params.FilterType = Enum.RaycastFilterType.Exclude
	local function hide(part: BasePart)
		if hidden[part] == nil then
			hidden[part] = part.LocalTransparencyModifier
			part.LocalTransparencyModifier = 1
			-- tulisan papan (SurfaceGui/BillboardGui) tetap tergambar walau Part disembunyikan
			for _, gui in part:GetChildren() do
				if
					(gui:IsA("SurfaceGui") or gui:IsA("BillboardGui"))
					and hiddenGuis[gui] == nil
				then
					hiddenGuis[gui] = gui.Enabled
					gui.Enabled = false
				end
			end
		end
	end
	for _, part in
		Workspace:GetPartBoundsInBox(CFrame.new(center), size + Vector3.new(0, 4, 0), params)
	do
		hide(part)
	end
	-- bagian bandara dengan CanQuery = false tidak ikut GetPartBoundsInBox: periksa manual
	local map = Workspace:FindFirstChild("Map")
	local airport = map and map:FindFirstChild("Airport")
	local m = model
	if airport and m then
		local lo = center - size / 2
		local hi = center + size / 2
		for i, d in airport:GetDescendants() do
			if d:IsA("BasePart") and not d:IsDescendantOf(m) then
				local half = d.Size.Magnitude / 2
				local p = d.Position
				if
					p.X + half > lo.X
					and p.X - half < hi.X
					and p.Z + half > lo.Z
					and p.Z - half < hi.Z
					and p.Y - half < hi.Y
				then
					hide(d)
				end
			end
			if i % 2000 == 0 then
				task.wait()
			end
		end
	end
end

local function showRealWorld()
	for part, value in hidden do
		if part.Parent then
			part.LocalTransparencyModifier = value
		end
	end
	table.clear(hidden)
	for gui, enabled in hiddenGuis do
		if gui.Parent then
			gui.Enabled = enabled
		end
	end
	table.clear(hiddenGuis)
end

local function destroyBox()
	if box then
		box:Destroy()
		box = nil
	end
	table.clear(walls)
	floorPart = nil
	showRealWorld()
end

local function buildBox()
	destroyBox()
	local m = Instance.new("Model")
	m.Name = "KotakPemandangan"
	box = m
	table.insert(walls, makeWall(m, Vector3.new(0, 0, -1), true, EYE_COCKPIT))
	table.insert(walls, makeWall(m, Vector3.new(-1, 0, 0), true, sideEye))
	table.insert(walls, makeWall(m, Vector3.new(1, 0, 0), true, sideEye))
	table.insert(walls, makeWall(m, Vector3.new(0, 0, 1), false, EYE))
	local size = BOX_MAX - BOX_MIN
	local center = (BOX_MIN + BOX_MAX) / 2
	local floor = Instance.new("Part")
	floor.Name = "Lantai"
	floor.Anchored = true
	floor.CanCollide = false
	floor.CanQuery = false
	floor.CanTouch = false
	floor.Size = Vector3.new(size.X, 0.2, size.Z)
	floor.CFrame = base * CFrame.new(center.X, BOX_MIN.Y, center.Z)
	floor.Color = rgb(70, 72, 78)
	floor.Material = Enum.Material.SmoothPlastic
	floor.Parent = m
	floorPart = floor
	local roof = floor:Clone()
	roof.Name = "Atap"
	roof.CFrame = base * CFrame.new(center.X, BOX_MAX.Y, center.Z)
	roof.Color = rgb(70, 130, 215)
	roof.Parent = m
	m.Parent = Workspace.CurrentCamera
	hideRealWorld()
end

local function placeRunways()
	for _, wall in walls do
		local world = wall.world
		if world then
			local off = wrapOffset()
			local dep = world:FindFirstChild("LandasanBerangkat") :: Model?
			local arr = world:FindFirstChild("LandasanTiba") :: Model?
			if dep then
				dep:PivotTo(CFrame.new(0, 0, 60 - off))
			end
			if arr then
				arr:PivotTo(CFrame.new(0, if arriveZ then 0 else -5000, (arriveZ or 0) - off))
			end
		end
	end
end

local function setSideEye(eye: Vector3)
	if eye == sideEye then
		return
	end
	sideEye = eye
	local m = box
	if m == nil or #walls < 3 then
		return
	end
	for i, n in { [2] = Vector3.new(-1, 0, 0), [3] = Vector3.new(1, 0, 0) } do
		local old = walls[i].part
		if old then
			old:Destroy()
		end
		walls[i] = makeWall(m, n, true, sideEye)
	end
	placeRunways()
end

local lastOffset = 0
local function updateViewports(dt: number)
	if model == nil then
		return
	end
	local speed = (model:GetAttribute("Speed") :: number?) or 0
	local alt = (model:GetAttribute("Alt") :: number?) or 0
	local pitch = (model:GetAttribute("Pitch") :: number?) or 0
	local bank = (model:GetAttribute("Bank") :: number?) or 0
	vz -= speed * K_SPEED * dt
	local targetY = 5 + alt * K_ALT
	eyeY += (targetY - eyeY) * math.min(dt * 1.5, 1)
	pitchNow += (pitch - pitchNow) * math.min(dt * 2, 1)
	bankNow += (bank - bankNow) * math.min(dt * 1.5, 1)
	local off = wrapOffset()
	if off ~= lastOffset then
		lastOffset = off
		placeRunways()
	end
	local eye = Vector3.new(0, eyeY, vz - off)
	local shake = Vector3.zero
	if model:GetAttribute("Guncang") == true then
		shake =
			Vector3.new(math.noise(os.clock() * 6, 1) * 1.5, math.noise(os.clock() * 7, 2) * 2.5, 0)
	end
	local orient = CFrame.Angles(math.rad(pitchNow), 0, math.rad(bankNow))
	local gx, gz = math.round(eye.X / 2048) * 2048, math.round(eye.Z / 2048) * 2048
	for _, wall in walls do
		local ground = wall.world and wall.world:FindFirstChild("Tanah") :: Model?
		if ground and (ground:GetAttribute("GX") ~= gx or ground:GetAttribute("GZ") ~= gz) then
			ground:SetAttribute("GX", gx)
			ground:SetAttribute("GZ", gz)
			ground:PivotTo(CFrame.new(gx, 0, gz))
		end
		if wall.cam then
			wall.cam.CFrame = CFrame.new(eye + shake)
				* orient
				* CFrame.lookAt(Vector3.zero, wall.n, Vector3.yAxis)
		end
	end
	if floorPart then
		floorPart.Color = if eyeY < 12 then rgb(70, 72, 78) else GROUND
	end
end

-- ---------------------------------------------------------------- suara
local cabinSound: Sound? = nil
local engineSound: Sound? = nil
local radioSound: Sound? = nil
local pullUpSound: Sound? = nil
local tts: Instance? = nil

local function makeSound(id: string, looped: boolean): Sound
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Looped = looped
	s.Volume = 0
	s.Parent = SoundService
	return s
end

local function ensureSounds()
	if cabinSound then
		return
	end
	cabinSound = makeSound(AirlineConfig.SOUNDS.cabin, true)
	engineSound = makeSound(AirlineConfig.SOUNDS.engineUp, true)
	radioSound = makeSound(AirlineConfig.SOUNDS.radio, false)
	pullUpSound = makeSound(AirlineConfig.SOUNDS.pullUp, false)
end

-- Tiap ucapan memakai AudioTextToSpeech baru (lebih andal daripada mengganti Text pada instance yang sama).
local function speakTts(kind: string, text: string)
	task.spawn(function()
		pcall(function()
			if tts then
				tts:Destroy()
				tts = nil
			end
			local speech = Instance.new("AudioTextToSpeech") :: any
			speech.Name = "SuaraPesawat"
			speech.VoiceId = AirlineConfig.VOICE[kind] or "1"
			speech.Volume = if kind == "gpws" then 1.2 else 1
			speech.Speed = if kind == "atc" then 1.1 else 1
			speech.Text = text
			local out = Instance.new("AudioDeviceOutput")
			out.Parent = speech
			local wire = Instance.new("Wire")
			wire.SourceInstance = speech
			wire.TargetInstance = out
			wire.Parent = speech
			speech.Parent = SoundService
			tts = speech
			speech:LoadAsync()
			if tts ~= speech then
				return
			end
			speech:Play()
			local length = speech.TimeLength
			task.delay(math.max(length, 1) + 1, function()
				if tts == speech then
					tts = nil
				end
				speech:Destroy()
			end)
		end)
	end)
end

-- ---------------------------------------------------------------- UI
local screen: ScreenGui
local infoLabel: TextLabel
local subtitle: TextLabel
local pilotPanel: Frame
local pilotButton: TextButton
local pilotHint: TextLabel
local pilotStatus: TextLabel
local subtitleToken = 0

local function corner(inst: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = inst
end

-- Tata letak dihitung ulang sesuai ukuran layar. Di HP (layar pendek) semua panel dikecilkan dan
-- ditaruh di ruang kosong: info di kiri atas (di bawah tombol Roblox, kiri kartu pekerjaan),
-- subtitle di bawah tombol "Berhenti kerja", panel pilot di bawah tengah (kiri peta mini).
local subtitleLimit: UITextSizeConstraint
local function layoutUi()
	if screen == nil then
		return
	end
	local cam = Workspace.CurrentCamera
	local vs = if cam then cam.ViewportSize else Vector2.new(1280, 720)
	local compact = vs.Y < 520
	if compact then
		infoLabel.AnchorPoint = Vector2.new(0, 0)
		infoLabel.Position = UDim2.fromOffset(40, 62)
		infoLabel.Size = UDim2.fromOffset(math.min(180, vs.X * 0.24), 20)
		subtitle.AnchorPoint = Vector2.new(0.5, 0)
		subtitle.Position = UDim2.new(0.5, 0, 0, 130)
		subtitle.Size = UDim2.new(0.46, 0, 0, 32)
		subtitleLimit.MaxTextSize = 13
		pilotPanel.AnchorPoint = Vector2.new(1, 1)
		pilotPanel.Position = UDim2.new(1, -300, 1, -8)
		pilotPanel.Size = UDim2.fromOffset(200, 90)
		pilotStatus.Size = UDim2.new(1, -12, 0, 16)
		pilotStatus.Position = UDim2.fromOffset(6, 3)
		pilotButton.Size = UDim2.new(1, -12, 0, 40)
		pilotButton.Position = UDim2.fromOffset(6, 22)
		pilotHint.Size = UDim2.new(1, -12, 0, 24)
		pilotHint.Position = UDim2.fromOffset(6, 64)
	else
		infoLabel.AnchorPoint = Vector2.new(0, 0)
		infoLabel.Position = UDim2.fromOffset(60, 110)
		infoLabel.Size = UDim2.fromOffset(340, 26)
		subtitle.AnchorPoint = Vector2.new(0.5, 1)
		subtitle.Position = UDim2.new(0.5, 0, 1, -150)
		subtitle.Size = UDim2.new(0.5, 0, 0, 46)
		subtitleLimit.MaxTextSize = 18
		pilotPanel.AnchorPoint = Vector2.new(1, 1)
		pilotPanel.Position = UDim2.new(1, -16, 1, -230)
		pilotPanel.Size = UDim2.fromOffset(240, 132)
		pilotStatus.Size = UDim2.new(1, -16, 0, 22)
		pilotStatus.Position = UDim2.fromOffset(8, 5)
		pilotButton.Size = UDim2.new(1, -16, 0, 58)
		pilotButton.Position = UDim2.fromOffset(8, 30)
		pilotHint.Size = UDim2.new(1, -16, 0, 34)
		pilotHint.Position = UDim2.fromOffset(8, 92)
	end
end

local function buildUi()
	screen = Instance.new("ScreenGui")
	screen.Name = "MaskapaiUi"
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = true
	screen.Parent = player:WaitForChild("PlayerGui")

	infoLabel = Instance.new("TextLabel")
	infoLabel.Name = "Info"
	infoLabel.AnchorPoint = Vector2.new(0.5, 0)
	infoLabel.Position = UDim2.new(0.5, 0, 0, 52)
	infoLabel.Size = UDim2.fromOffset(420, 30)
	infoLabel.BackgroundColor3 = rgb(15, 40, 70)
	infoLabel.BackgroundTransparency = 0.25
	infoLabel.TextColor3 = rgb(255, 255, 255)
	infoLabel.Font = Enum.Font.GothamBold
	infoLabel.TextScaled = true
	infoLabel.Visible = false
	infoLabel.Parent = screen
	corner(infoLabel, 10)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.PaddingTop = UDim.new(0, 4)
	pad.PaddingBottom = UDim.new(0, 4)
	pad.Parent = infoLabel

	subtitle = Instance.new("TextLabel")
	subtitle.Name = "Subtitle"
	subtitle.AnchorPoint = Vector2.new(0.5, 1)
	subtitle.Position = UDim2.new(0.5, 0, 1, -150)
	subtitle.Size = UDim2.new(0.6, 0, 0, 52)
	subtitle.BackgroundColor3 = rgb(0, 0, 0)
	subtitle.BackgroundTransparency = 0.4
	subtitle.TextColor3 = rgb(255, 255, 255)
	subtitle.Font = Enum.Font.GothamMedium
	subtitle.TextScaled = true
	subtitle.TextWrapped = true
	subtitle.Visible = false
	subtitle.Parent = screen
	corner(subtitle, 10)
	subtitleLimit = Instance.new("UITextSizeConstraint")
	subtitleLimit.MaxTextSize = 18
	subtitleLimit.Parent = subtitle

	pilotPanel = Instance.new("Frame")
	pilotPanel.Name = "PanelPilot"
	pilotPanel.AnchorPoint = Vector2.new(1, 1)
	pilotPanel.Position = UDim2.new(1, -16, 1, -200)
	pilotPanel.Size = UDim2.fromOffset(260, 150)
	pilotPanel.BackgroundColor3 = rgb(20, 30, 50)
	pilotPanel.BackgroundTransparency = 0.15
	pilotPanel.Visible = false
	pilotPanel.Parent = screen
	corner(pilotPanel, 14)

	pilotStatus = Instance.new("TextLabel")
	pilotStatus.Size = UDim2.new(1, -16, 0, 26)
	pilotStatus.Position = UDim2.fromOffset(8, 6)
	pilotStatus.BackgroundTransparency = 1
	pilotStatus.TextColor3 = rgb(200, 230, 255)
	pilotStatus.Font = Enum.Font.GothamBold
	pilotStatus.TextScaled = true
	pilotStatus.Parent = pilotPanel

	pilotButton = Instance.new("TextButton")
	pilotButton.Name = "Tombol"
	pilotButton.Size = UDim2.new(1, -16, 0, 64)
	pilotButton.Position = UDim2.fromOffset(8, 36)
	pilotButton.BackgroundColor3 = rgb(40, 170, 90)
	pilotButton.TextColor3 = rgb(255, 255, 255)
	pilotButton.Font = Enum.Font.GothamBlack
	pilotButton.TextScaled = true
	pilotButton.AutoButtonColor = true
	pilotButton.Parent = pilotPanel
	corner(pilotButton, 12)

	pilotHint = Instance.new("TextLabel")
	pilotHint.Size = UDim2.new(1, -16, 0, 40)
	pilotHint.Position = UDim2.fromOffset(8, 104)
	pilotHint.BackgroundTransparency = 1
	pilotHint.TextColor3 = rgb(255, 255, 255)
	pilotHint.Font = Enum.Font.Gotham
	pilotHint.TextScaled = true
	pilotHint.TextWrapped = true
	pilotHint.Parent = pilotPanel

	layoutUi()
	local camV = Workspace.CurrentCamera
	if camV then
		camV:GetPropertyChangedSignal("ViewportSize"):Connect(layoutUi)
	end

	pilotButton.Activated:Connect(function()
		local key = pilotButton:GetAttribute("Aksi")
		if type(key) == "string" and key ~= "" then
			actionRemote:FireServer(key)
		end
	end)
end

local function showSubtitle(kind: string, text: string)
	local tag = ({ atc = "📻 ", pilot = "👨‍✈️ ", pramugari = "🔔 ", gpws = "⚠️ " })[kind]
		or ""
	subtitle.Text = tag .. text
	subtitle.Visible = true
	subtitleToken += 1
	local token = subtitleToken
	task.delay(math.clamp(#text / 14, 4, 12), function()
		if subtitleToken == token then
			subtitle.Visible = false
		end
	end)
end

local function formatNumber(n: number): string
	local s = tostring(math.floor(n + 0.5))
	local out = s:reverse():gsub("(%d%d%d)", "%1."):reverse()
	if out:sub(1, 1) == "." then
		out = out:sub(2)
	end
	return out
end

-- ---------------------------------------------------------------- layar kokpit
type Screens = {
	pfdSky: Frame?,
	pfdText: TextLabel?,
	nd: TextLabel?,
	eicas: TextLabel?,
	guis: { SurfaceGui },
	conns: { RBXScriptConnection },
}
local screens: Screens = { guis = {}, conns = {} }

local function clearScreens()
	for _, g in screens.guis do
		g:Destroy()
	end
	for _, c in screens.conns do
		c:Disconnect()
	end
	screens = { guis = {}, conns = {} }
end

local function screenGui(part: BasePart): SurfaceGui
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Back
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 120
	g.LightInfluence = 0
	g.Brightness = 1.4
	g.Adornee = part
	g.ResetOnSpawn = false
	g.ClipsDescendants = true
	g.Parent = player:WaitForChild("PlayerGui")
	table.insert(screens.guis, g)
	return g
end

local function textOn(parent: Instance, text: string, color: Color3): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.TextColor3 = color
	t.Font = Enum.Font.Code
	t.TextScaled = true
	t.TextWrapped = true
	t.Text = text
	t.ZIndex = 3
	t.Parent = parent
	return t
end

local function buildScreens()
	clearScreens()
	if model == nil then
		return
	end
	local cockpit = model:FindFirstChild("Kokpit")
	if cockpit == nil then
		return
	end
	for _, name in { "LayarPFD", "LayarPFD2" } do
		local part = cockpit:FindFirstChild(name) :: BasePart?
		if part then
			local g = screenGui(part)
			local bg = Instance.new("Frame")
			bg.Size = UDim2.fromScale(1, 1)
			bg.BackgroundColor3 = rgb(10, 10, 14)
			bg.Parent = g
			local sky = Instance.new("Frame")
			sky.AnchorPoint = Vector2.new(0.5, 0.5)
			sky.Size = UDim2.fromScale(2, 2)
			sky.Position = UDim2.fromScale(0.5, 0.5)
			sky.BackgroundColor3 = rgb(40, 120, 220)
			sky.BorderSizePixel = 0
			sky.Parent = bg
			local ground = Instance.new("Frame")
			ground.Size = UDim2.fromScale(1, 0.5)
			ground.Position = UDim2.fromScale(0, 0.5)
			ground.BackgroundColor3 = rgb(150, 90, 40)
			ground.BorderSizePixel = 0
			ground.Parent = sky
			local horizon = Instance.new("Frame")
			horizon.Size = UDim2.new(1, 0, 0, 2)
			horizon.Position = UDim2.fromScale(0, 0.5)
			horizon.BackgroundColor3 = rgb(255, 255, 255)
			horizon.BorderSizePixel = 0
			horizon.Parent = sky
			local wings = Instance.new("Frame")
			wings.AnchorPoint = Vector2.new(0.5, 0.5)
			wings.Position = UDim2.fromScale(0.5, 0.5)
			wings.Size = UDim2.fromScale(0.5, 0.04)
			wings.BackgroundColor3 = rgb(255, 210, 40)
			wings.ZIndex = 2
			wings.Parent = bg
			local t = textOn(bg, "", rgb(255, 255, 255))
			t.TextYAlignment = Enum.TextYAlignment.Top
			t.Size = UDim2.fromScale(1, 0.3)
			if name == "LayarPFD" then
				screens.pfdSky = sky
				screens.pfdText = t
			else
				local other = sky
				local otherText = t
				-- PFD kopilot meniru PFD kapten
				table.insert(
					screens.conns,
					RunService.RenderStepped:Connect(function()
						if screens.pfdSky and other.Parent then
							other.Position = screens.pfdSky.Position
							other.Rotation = screens.pfdSky.Rotation
							otherText.Text = if screens.pfdText then screens.pfdText.Text else ""
						end
					end)
				)
			end
		end
	end
	for _, name in { "LayarND", "LayarND2" } do
		local part = cockpit:FindFirstChild(name) :: BasePart?
		if part then
			local g = screenGui(part)
			local bg = Instance.new("Frame")
			bg.Size = UDim2.fromScale(1, 1)
			bg.BackgroundColor3 = rgb(6, 8, 12)
			bg.Parent = g
			local ring = Instance.new("Frame")
			ring.AnchorPoint = Vector2.new(0.5, 0.5)
			ring.Position = UDim2.fromScale(0.5, 0.62)
			ring.Size = UDim2.fromScale(0.7, 0.7)
			ring.BackgroundTransparency = 1
			ring.Parent = bg
			local aspect = Instance.new("UIAspectRatioConstraint")
			aspect.Parent = ring
			corner(ring, 999)
			local stroke = Instance.new("UIStroke")
			stroke.Color = rgb(255, 255, 255)
			stroke.Thickness = 2
			stroke.Parent = ring
			local route = Instance.new("Frame")
			route.AnchorPoint = Vector2.new(0.5, 1)
			route.Position = UDim2.fromScale(0.5, 0.62)
			route.Size = UDim2.new(0, 3, 0.4, 0)
			route.BackgroundColor3 = rgb(255, 80, 220)
			route.BorderSizePixel = 0
			route.Parent = bg
			local t = textOn(bg, "", rgb(80, 255, 120))
			t.TextYAlignment = Enum.TextYAlignment.Top
			t.Size = UDim2.fromScale(1, 0.25)
			if name == "LayarND" then
				screens.nd = t
			else
				table.insert(
					screens.conns,
					RunService.RenderStepped:Connect(function()
						if screens.nd and t.Parent then
							t.Text = screens.nd.Text
						end
					end)
				)
			end
		end
	end
	local eicasPart = cockpit:FindFirstChild("LayarEICAS") :: BasePart?
	if eicasPart then
		local g = screenGui(eicasPart)
		local bg = Instance.new("Frame")
		bg.Size = UDim2.fromScale(1, 1)
		bg.BackgroundColor3 = rgb(6, 8, 12)
		bg.Parent = g
		local t = textOn(bg, "", rgb(240, 240, 240))
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.TextYAlignment = Enum.TextYAlignment.Top
		screens.eicas = t
	end
end

local function updateScreens()
	if model == nil then
		return
	end
	local alt = (model:GetAttribute("Alt") :: number?) or 0
	local speed = (model:GetAttribute("Speed") :: number?) or 0
	local pitch = (model:GetAttribute("Pitch") :: number?) or 0
	local bank = (model:GetAttribute("Bank") :: number?) or 0
	local phase = (model:GetAttribute("Phase") :: string?) or "parkir"
	local warning = (model:GetAttribute("Warning") :: string?) or ""
	if screens.pfdSky then
		screens.pfdSky.Position = UDim2.fromScale(0.5, 0.5 + pitch / 60)
		screens.pfdSky.Rotation = -bank
	end
	if screens.pfdText then
		local warn = if warning ~= "" and os.clock() % 0.8 < 0.5 then `  ⚠ {warning}` else ""
		screens.pfdText.Text = `SPD {math.floor(speed)}  ALT {formatNumber(alt)}{warn}`
	end
	if screens.nd then
		local dist = if phase == "parkir"
			then 0
			else math.max(0, 120 - (AirlineConfig.phaseIndex(phase) - 1) * 15)
		screens.nd.Text = `HDG 200  KOTA ROBLOCK  {dist} NM`
	end
	if screens.eicas then
		local gear = if model:GetAttribute("Gear") == false
			then "RODA NAIK"
			else "RODA TURUN ▼▼▼"
		local belt = if model:GetAttribute("Seatbelt") == true then "SABUK: ON" else "SABUK: OFF"
		local n1 = if phase == "parkir"
			then 0
			elseif phase == "jelajah" then 86
			else math.min(30 + speed / 3, 98)
		local label = AirlineConfig.PHASE_LABEL[phase] or phase
		screens.eicas.Text = `N1 {math.floor(n1)}% | {math.floor(n1)}%\n{gear}\n{belt}\n{label}`
	end
end

-- ---------------------------------------------------------------- loop
local savedZoom: number? = nil
local lastSpeech = 0

local function isInside(): boolean
	if model == nil then
		return false
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root == nil then
		return false
	end
	local minV = model:GetAttribute("CabinMin")
	local maxV = model:GetAttribute("CabinMax")
	if typeof(minV) ~= "Vector3" or typeof(maxV) ~= "Vector3" then
		return false
	end
	local p = base:PointToObjectSpace(root.Position)
	return p.X > minV.X
		and p.X < maxV.X
		and p.Y > minV.Y
		and p.Y < maxV.Y + 2
		and p.Z > minV.Z
		and p.Z < maxV.Z
end

local function seatedAsCaptain(): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	return seat ~= nil
		and seat.Name == "KursiKapten"
		and model ~= nil
		and seat:IsDescendantOf(model)
end

-- Kamera kokpit: duduk di kursi kapten/kopilot -> sudut pandang orang pertama dengan pandangan lebih
-- lebar, supaya kamera tidak terjebak di belakang kepala pilot dan kokpit tidak terasa sempit.
local COCKPIT_FOV = 85
local cockpitCam = false
local savedFov: number? = nil
local savedMinZoom: number? = nil

local function seatedInCockpit(): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	return seat ~= nil
		and (seat.Name == "KursiKapten" or seat.Name == "KursiKopilot")
		and model ~= nil
		and seat:IsDescendantOf(model)
end

local function setCockpitCam(now: boolean)
	if now == cockpitCam then
		return
	end
	cockpitCam = now
	local cam = Workspace.CurrentCamera
	if now then
		savedFov = if cam then cam.FieldOfView else nil
		savedMinZoom = player.CameraMinZoomDistance
		player.CameraMode = Enum.CameraMode.LockFirstPerson
		if cam then
			cam.FieldOfView = COCKPIT_FOV
		end
	else
		player.CameraMode = Enum.CameraMode.Classic
		if cam and savedFov then
			cam.FieldOfView = savedFov
		end
		-- dorong kamera keluar dari kepala, lalu kembalikan batas zoom semula
		local minZoom = savedMinZoom or 0.5
		player.CameraMinZoomDistance = math.min(6, player.CameraMaxZoomDistance)
		task.delay(0.2, function()
			player.CameraMinZoomDistance = minZoom
		end)
		savedFov = nil
		savedMinZoom = nil
	end
end

local function onSpeech()
	if model == nil then
		return
	end
	local raw = model:GetAttribute("Ucap")
	if type(raw) ~= "string" then
		return
	end
	local ok, data = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	if not ok or type(data) ~= "table" or data.n == lastSpeech then
		return
	end
	lastSpeech = data.n
	if not inside then
		return
	end
	showSubtitle(data.k, data.id)
	if data.k == "atc" and radioSound then
		radioSound.Volume = 0.5
		radioSound.TimePosition = 0
		radioSound:Play()
		local squelch = radioSound
		task.delay(0.7, function()
			squelch:Stop()
		end)
		task.delay(0.35, function()
			speakTts(data.k, data.en)
		end)
	elseif data.k == "gpws" and string.find(data.en, "Pull up", 1, true) and pullUpSound then
		-- peringatan darat memakai rekaman suara asli, bukan TTS
		pullUpSound.Volume = 1
		pullUpSound.TimePosition = 0
		pullUpSound:Play()
	else
		speakTts(data.k, data.en)
	end
end

local function updateUi()
	if model == nil then
		infoLabel.Visible = false
		pilotPanel.Visible = false
		return
	end
	local phase = (model:GetAttribute("Phase") :: string?) or "parkir"
	local alt = (model:GetAttribute("Alt") :: number?) or 0
	local speed = (model:GetAttribute("Speed") :: number?) or 0
	if inside then
		local label = AirlineConfig.PHASE_LABEL[phase] or phase
		if phase == "parkir" then
			local wait = model:GetAttribute("Berangkat")
			if type(wait) == "number" and wait >= 0 then
				infoLabel.Text = `✈️ AWAN AIR 123 • Berangkat dalam {wait} detik`
			else
				infoLabel.Text = "✈️ AWAN AIR 123 • Duduk di kursi untuk terbang"
			end
		else
			local belt = if model:GetAttribute("Seatbelt") == true then " • 🔒 Sabuk" else ""
			infoLabel.Text =
				`✈️ {label} • {formatNumber(alt)} kaki • {math.floor(speed)} knot{belt}`
		end
		infoLabel.Visible = true
	else
		infoLabel.Visible = false
	end
	local captain = seatedAsCaptain()
	if captain or seatedInCockpit() then
		pilotPanel.Visible = true
		local need = (model:GetAttribute("Perlu") :: string?) or ""
		if phase == "parkir" then
			need = if captain then "MULAI" else ""
		end
		local stars = (model:GetAttribute("Bintang") :: number?) or 5
		pilotStatus.Text = `{AirlineConfig.PHASE_LABEL[phase] or phase}  {string.rep(
			"⭐",
			if phase == "parkir" then 0 else stars
		)}`
		local def = AirlineConfig.BUTTON[need]
		if def then
			pilotButton.Text = def.text
			pilotButton:SetAttribute("Aksi", need)
			pilotButton.Visible = true
			pilotHint.Text = def.hint
			local warn = need == "PULL_UP" or need == "GEAR_DOWN"
			local blink = os.clock() % 0.6 < 0.3
			pilotButton.BackgroundColor3 = if warn
				then (if blink then rgb(220, 40, 40) else rgb(150, 20, 20))
				elseif need == "MULAI" then rgb(40, 170, 90)
				else rgb(30, 120, 220)
		else
			pilotButton.Visible = false
			pilotButton:SetAttribute("Aksi", "")
			pilotHint.Text = if phase == "parkir"
				then "Kamu Kopilot. Tunggu Kapten menekan MULAI."
				else "Autopilot menyala. Tunggu aba-aba berikutnya."
		end
	else
		pilotPanel.Visible = false
	end
end

local function setInside(now: boolean)
	if now == inside then
		return
	end
	inside = now
	-- peta kecil & Tas disembunyikan selama di dalam pesawat (MinimapController, BagController)
	player:SetAttribute("DiPesawat", now)
	if now then
		ensureSounds()
		savedZoom = player.CameraMaxZoomDistance
		player.CameraMaxZoomDistance = math.min(player.CameraMaxZoomDistance, 7)
		buildScreens()
	else
		if savedZoom then
			player.CameraMaxZoomDistance = savedZoom
			savedZoom = nil
		end
		clearScreens()
		subtitle.Visible = false
	end
end

local function setFlying(now: boolean)
	if now == flying then
		return
	end
	flying = now
	if now then
		vz = 0
		eyeY = 5
		arriveZ = nil
		lastOffset = 0
		buildBox()
		placeRunways()
	else
		destroyBox()
	end
end

local function findModel(): Model?
	local node: Instance? = Workspace
	for _, name in AirlineConfig.MODEL_PATH do
		node = node and node:FindFirstChild(name)
	end
	return if node and node:IsA("Model") then node else nil
end

local speechConn: RBXScriptConnection? = nil
local phaseConn: RBXScriptConnection? = nil

local function bindModel(m: Model?)
	if m == model then
		return
	end
	if speechConn then
		speechConn:Disconnect()
		speechConn = nil
	end
	if phaseConn then
		phaseConn:Disconnect()
		phaseConn = nil
	end
	setFlying(false)
	setInside(false)
	model = m
	if m then
		local b = m:GetAttribute("Base")
		base = if typeof(b) == "CFrame" then b else m:GetPivot()
		local raw = m:GetAttribute("Ucap")
		if type(raw) == "string" then
			local ok, data = pcall(function()
				return HttpService:JSONDecode(raw)
			end)
			if ok and type(data) == "table" then
				lastSpeech = data.n
			end
		end
		speechConn = m:GetAttributeChangedSignal("Ucap"):Connect(onSpeech)
		phaseConn = m:GetAttributeChangedSignal("Phase"):Connect(function()
			if m:GetAttribute("Phase") == "pendekatan" then
				-- landasan tiba ditaruh supaya roda menyentuh ujungnya saat ketinggian mencapai nol
				arriveZ = vz - 197 * K_SPEED * 22 + 120
				placeRunways()
			end
		end)
	end
end

function AirlineController.init()
	actionRemote = Net.event(Net.Names.MaskapaiAksi)
end

function AirlineController.start()
	buildUi()
	local acc = 0
	local shaking = false
	local hideTimer = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc > 1 then
			acc = 0
			bindModel(findModel())
		end
		if model and model.Parent == nil then
			bindModel(nil)
		end
		setInside(isInside())
		setCockpitCam(inside and seatedInCockpit())
		if flying then
			local root = player.Character
				and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local inCockpit = inside
				and root ~= nil
				and base:PointToObjectSpace(root.Position).Z < -30.7
			setSideEye(if inCockpit then EYE_COCKPIT else EYE)
		end
		local phase = if model then model:GetAttribute("Phase") else nil
		local inFlight = phase ~= nil and phase ~= "parkir" and phase ~= "persiapan"
		setFlying(inside and inFlight)
		if flying then
			updateViewports(dt)
			hideTimer += dt
			if hideTimer > 3 then
				hideTimer = 0
				task.spawn(hideRealWorld)
			end
		end
		if inside then
			updateScreens()
		end
		updateUi()
		-- suara kabin & mesin
		if cabinSound and engineSound then
			local speed = if model then (model:GetAttribute("Speed") :: number?) or 0 else 0
			local on = inside and phase ~= nil and phase ~= "parkir"
			local cabinVol = if on then 0.35 else 0
			local engineVol = if on and phase ~= "persiapan"
				then math.clamp(0.15 + speed / 400, 0.15, 0.55)
				else 0
			cabinSound.Volume += (cabinVol - cabinSound.Volume) * math.min(dt * 2, 1)
			engineSound.Volume += (engineVol - engineSound.Volume) * math.min(dt * 2, 1)
			if cabinSound.Volume > 0.01 and not cabinSound.IsPlaying then
				cabinSound:Play()
				engineSound:Play()
			elseif
				cabinSound.Volume <= 0.01
				and engineSound.Volume <= 0.01
				and cabinSound.IsPlaying
			then
				cabinSound:Stop()
				engineSound:Stop()
			end
		end
		-- guncangan kamera
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			if inside and model and model:GetAttribute("Guncang") == true then
				local t = os.clock()
				humanoid.CameraOffset =
					Vector3.new(math.noise(t * 9, 1) * 0.25, math.noise(t * 11, 2) * 0.3, 0)
				shaking = true
			elseif shaking then
				humanoid.CameraOffset = Vector3.zero
				shaking = false
			end
		end
	end)
end

return AirlineController
