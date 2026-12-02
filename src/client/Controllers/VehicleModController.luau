--!nonstrict
-- VehicleModController: Bengkel Modifikasi bergaya Los Santos Customs.
--   * menu vertikal di kiri: kategori -> daftar pilihan (harga di kanan), kamera mengorbit ke bagian mobil
--   * pilihan langsung dipratinjau di mobil (server, tanpa biaya) lalu dibeli/dipasang dengan satu tombol
--   * semua harga, kepemilikan, jarak, dan uang dicek server (VehicleModService); client hanya menampilkan
--   * layar sentuh: baris besar, tombol PASANG/BELI lebar, geser di area kosong untuk memutar kamera
--   * gaya GTA hanya untuk menu ini; tombol HUD lain tidak diubah

local ContextActionService = game:GetService("ContextActionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))
local Format = require(Shared:WaitForChild("Format"))
local VehicleConfig = require(Shared:WaitForChild("VehicleConfig"))
local ModConfig = require(Shared:WaitForChild("VehicleModConfig"))

local HudController = require(script.Parent:WaitForChild("HudController"))

local player = Players.LocalPlayer

local VehicleModController = {}

local C = {
	panel = Color3.fromRGB(14, 16, 22),
	row = Color3.fromRGB(30, 34, 44),
	rowSelected = Color3.fromRGB(245, 245, 248),
	text = Color3.fromRGB(235, 238, 245),
	textDark = Color3.fromRGB(16, 18, 24),
	subtle = Color3.fromRGB(150, 158, 175),
	accent = Color3.fromRGB(255, 176, 40),
	good = Color3.fromRGB(110, 225, 140),
	bad = Color3.fromRGB(255, 110, 110),
	bar = Color3.fromRGB(60, 66, 82),
}

local gui: ScreenGui
local panel: Frame
local header: TextLabel
local subHeader: TextLabel
local moneyLabel: TextLabel
local list: ScrollingFrame
local footer: Frame
local descLabel: TextLabel
local statsFrame: Frame
local actionButton: TextButton
local backButton: TextButton
local scale: UIScale
local sounds: { [string]: Sound } = {}

local isOpen = false
local busy = false
local catIndex = 0 -- 0 = daftar kategori
local itemIndex = 1
local cats: { any } = {} -- kategori yang tersedia untuk mobil ini
local vehicle: Model? = nil
local def: any = nil
local activePrompt: ProximityPrompt? = nil

-- kamera orbit
local cam =
	{ yaw = math.rad(135), pitch = math.rad(14), dist = 26, height = 3, tx = 0, ty = 0, tz = 0 }
local camGoal = { yaw = math.rad(135), pitch = math.rad(14), dist = 26, height = 3 }
local camFocus: Vector3 = Vector3.zero
local savedCamType: Enum.CameraType? = nil
local renderConn: RBXScriptConnection? = nil
local dragging = false
local controlsDisabled = false
local savedWalk = 16
-- di HP tombol Roblox (menu, chat) menutupi pojok kiri atas: isi panel diturunkan
local TOP = if UserInputService.TouchEnabled then 84 else 10
local hiddenGuis: { any } = {}
local backpackWas = false
local savedJump = 50

local previewToken = 0

-- Selama menu terbuka, karakter pemain dan tiang/lift bengkel di sekitar mobil disembunyikan DI LAYAR PEMAIN INI
-- saja supaya kamera orbit tidak terhalang (pemain lain tetap melihat semuanya).
local HIDE_NAMES =
	{ TiangLift = true, KpLiftBlue = true, KpRubber = true, Tiang = true, KpPost = true }
local hidden: { BasePart } = {}

local function setObstaclesHidden(hide: boolean)
	if not hide then
		for _, p in hidden do
			if p.Parent then
				p.LocalTransparencyModifier = 0
			end
		end
		table.clear(hidden)
		return
	end
	local function add(p: Instance)
		if p:IsA("BasePart") then
			p.LocalTransparencyModifier = 1
			table.insert(hidden, p)
		end
	end
	local character = player.Character
	if character then
		for _, d in character:GetDescendants() do
			add(d)
		end
	end
	local map = Workspace:FindFirstChild("Map")
	local blender = if map then map:FindFirstChild("BangunanBlender") else nil
	local canopy = if blender then blender:FindFirstChild("KanopiBengkel") else nil
	if canopy then
		for _, d in canopy:GetDescendants() do
			if HIDE_NAMES[d.Name] then
				add(d)
			end
		end
	end
end

local function corner(parent: GuiObject, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function play(name: string)
	local s = sounds[name]
	if s then
		s:Stop()
		s:Play()
	end
end

-- ---------------------------------------------------------------- data mobil

local function myVehicle(): Model?
	local folder = Workspace:FindFirstChild("Vehicles")
	if folder then
		for _, model in folder:GetChildren() do
			if
				model:IsA("Model")
				and model:GetAttribute(VehicleConfig.ATTR_OWNER) == player.UserId
			then
				return model
			end
		end
	end
	return nil
end

local function modEntry(vehicleId: string): any
	local raw = player:GetAttribute(VehicleConfig.ATTR_MODS)
	if type(raw) == "string" then
		local ok, value = pcall(function()
			return HttpService:JSONDecode(raw)
		end)
		if ok and type(value) == "table" and type(value[vehicleId]) == "table" then
			return value[vehicleId]
		end
	end
	return {}
end

local function isUnlocked(entry: any, cat: string, itemId: string): boolean
	for _, key in entry.un or {} do
		if key == cat .. ":" .. itemId then
			return true
		end
	end
	return false
end

local function availableCats(): { any }
	local out = {}
	for _, c in ModConfig.CATEGORIES do
		if not c.racing or ModConfig.canMod(def.id) then
			table.insert(out, c)
		end
	end
	return out
end

local function currentItems(): { any }
	if catIndex == 0 then
		return {}
	end
	return ModConfig.items(cats[catIndex].id)
end

-- ---------------------------------------------------------------- kamera

local FOCUS = {
	side = { yaw = 125, pitch = 12, dist = 21, height = 3 },
	front = { yaw = 200, pitch = 10, dist = 17, height = 3 },
	rear = { yaw = 20, pitch = 12, dist = 17, height = 4 },
	wheel = { yaw = 70, pitch = 4, dist = 11, height = 1.5 },
	under = { yaw = 150, pitch = 3, dist = 23, height = 0.5 },
}

local function wheelPoint(): Vector3?
	if vehicle == nil then
		return nil
	end
	local wheels = vehicle:FindFirstChild("Wheels")
	if wheels then
		local pivot = vehicle:GetPivot()
		for _, w in wheels:GetChildren() do
			if w:IsA("BasePart") then
				local rel = pivot:PointToObjectSpace(w.Position)
				if rel.X > 0 and rel.Z < 0 then
					return w.Position
				end
			end
		end
	end
	return nil
end

local function setFocus(name: string)
	local f = FOCUS[name] or FOCUS.side
	camGoal.yaw = math.rad(f.yaw)
	camGoal.pitch = math.rad(f.pitch)
	camGoal.dist = f.dist
	camGoal.height = f.height
	if name == "wheel" then
		camFocus = wheelPoint() or camFocus
	elseif vehicle then
		camFocus = vehicle:GetPivot().Position + Vector3.new(0, 2.5, 0)
	end
end

local function updateCamera(dt: number)
	local camera = Workspace.CurrentCamera
	if camera == nil or vehicle == nil or vehicle.Parent == nil then
		return
	end
	local k = math.clamp(dt * 5, 0, 1)
	cam.yaw += (camGoal.yaw - cam.yaw) * k
	cam.pitch += (camGoal.pitch - cam.pitch) * k
	cam.dist += (camGoal.dist - cam.dist) * k
	cam.height += (camGoal.height - cam.height) * k
	local pivot = vehicle:GetPivot()
	-- fokus melayang halus ke titik sasaran
	local target = camFocus
	cam.tx += (target.X - cam.tx) * k
	cam.ty += (target.Y - cam.ty) * k
	cam.tz += (target.Z - cam.tz) * k
	local center = Vector3.new(cam.tx, cam.ty, cam.tz)
	local rot = CFrame.new(center)
		* pivot.Rotation
		* CFrame.Angles(0, cam.yaw, 0)
		* CFrame.Angles(-cam.pitch, 0, 0)
	local position = (rot * CFrame.new(0, 0, cam.dist)).Position
		+ Vector3.new(0, cam.height * 0.4, 0)
	-- tarik kamera masuk bila terhalang dinding atau alat bengkel (mobil dan pemain diabaikan)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = { vehicle }
	if player.Character then
		table.insert(ignore, player.Character)
	end
	for _, p in hidden do
		table.insert(ignore, p)
	end
	params.FilterDescendantsInstances = ignore
	local dir = position - center
	local hit = Workspace:Raycast(center, dir, params)
	if hit then
		position = center + dir.Unit * math.max(4, (hit.Position - center).Magnitude - 1)
	end
	camera.CFrame = CFrame.lookAt(position, center)
		* CFrame.new(-(position - center).Magnitude * 0.16, 0, 0)
end

-- ---------------------------------------------------------------- UI isi

local refresh: () -> ()

local function clearList()
	for _, c in list:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
end

local function schedulePreview()
	previewToken += 1
	local token = previewToken
	task.delay(0.18, function()
		if token ~= previewToken or not isOpen then
			return
		end
		local choice = "reset"
		if catIndex > 0 then
			local item = currentItems()[itemIndex]
			if item then
				choice = cats[catIndex].id .. ":" .. item.id
			end
		end
		pcall(function()
			Net.func(Net.Names.VehicleModPreview):InvokeServer(choice)
		end)
	end)
end

local function makeRow(
	index: number,
	name: string,
	right: string,
	rightColor: Color3?,
	swatch: Color3?,
	selected: boolean
): TextButton
	local b = Instance.new("TextButton")
	b.Name = "Row" .. index
	b.LayoutOrder = index
	b.Size = UDim2.new(1, -8, 0, 46)
	b.BackgroundColor3 = if selected then C.rowSelected else C.row
	b.BackgroundTransparency = if selected then 0 else 0.1
	b.AutoButtonColor = false
	b.Text = ""
	b.BorderSizePixel = 0
	corner(b, 6)
	if selected then
		local bar = Instance.new("Frame")
		bar.Size = UDim2.new(0, 5, 1, 0)
		bar.BackgroundColor3 = C.accent
		bar.BorderSizePixel = 0
		bar.Parent = b
	end
	local x = 14
	if swatch then
		local s = Instance.new("Frame")
		s.Position = UDim2.new(0, 14, 0.5, -14)
		s.Size = UDim2.fromOffset(28, 28)
		s.BackgroundColor3 = swatch
		s.BorderSizePixel = 0
		corner(s, 6)
		local st = Instance.new("UIStroke")
		st.Color = Color3.fromRGB(120, 126, 140)
		st.Thickness = 1
		st.Parent = s
		s.Parent = b
		x = 52
	end
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = UDim2.fromOffset(x, 0)
	l.Size = UDim2.new(1, -x - 110, 1, 0)
	l.Font = Enum.Font.GothamBold
	l.TextSize = 17
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextColor3 = if selected then C.textDark else C.text
	l.Text = string.upper(name)
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Parent = b
	local r = Instance.new("TextLabel")
	r.BackgroundTransparency = 1
	r.AnchorPoint = Vector2.new(1, 0)
	r.Position = UDim2.new(1, -12, 0, 0)
	r.Size = UDim2.new(0, 100, 1, 0)
	r.Font = Enum.Font.GothamBold
	r.TextSize = 15
	r.TextXAlignment = Enum.TextXAlignment.Right
	r.TextColor3 = rightColor or (if selected then C.textDark else C.subtle)
	r.Text = right
	r.Parent = b
	return b
end

local function statBar(parent: Frame, y: number, title: string, value: number)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Position = UDim2.fromOffset(0, y)
	t.Size = UDim2.new(0.5, 0, 0, 16)
	t.Font = Enum.Font.GothamMedium
	t.TextSize = 13
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextColor3 = C.subtle
	t.Text = title
	t.Parent = parent
	local back = Instance.new("Frame")
	back.Position = UDim2.new(0.38, 0, 0, y + 3)
	back.Size = UDim2.new(0.62, 0, 0, 10)
	back.BackgroundColor3 = C.bar
	back.BorderSizePixel = 0
	corner(back, 5)
	back.Parent = parent
	local fill = Instance.new("Frame")
	fill.Size = UDim2.new(math.clamp(value, 0.04, 1), 0, 1, 0)
	fill.BackgroundColor3 = C.accent
	fill.BorderSizePixel = 0
	corner(fill, 5)
	fill.Parent = back
end

local function itemStatus(item: any, entry: any, cat: string): (string, Color3?, boolean)
	local equipped = ModConfig.current(entry, cat) == item.id
	if equipped then
		return "TERPASANG", C.good, true
	end
	if item.price == 0 or isUnlocked(entry, cat, item.id) then
		return if item.price == 0 then "GRATIS" else "DIMILIKI", nil, false
	end
	return Format.money(item.price), nil, false
end

function refresh()
	if not isOpen or vehicle == nil then
		return
	end
	clearList()
	statsFrame:ClearAllChildren()
	local entry = modEntry(def.id)
	moneyLabel.Text = Format.money(tonumber(player:GetAttribute("Money")) or 0)
	if catIndex == 0 then
		header.Text = "BENGKEL MODIFIKASI"
		subHeader.Text = string.upper(def.name)
		for i, c in cats do
			local b = makeRow(i, c.name, ">", nil, nil, i == itemIndex)
			b.Parent = list
			b.Activated:Connect(function()
				play("click")
				if itemIndex == i then
					VehicleModController.openCategory(i)
				else
					itemIndex = i
					setFocus(cats[i].focus)
					refresh()
				end
			end)
		end
		descLabel.Text = "Pilih kategori. Ketuk dua kali atau tekan Enter untuk membuka."
		actionButton.Text = "BUKA KATEGORI"
		actionButton.BackgroundColor3 = C.accent
		backButton.Text = "TUTUP BENGKEL"
	else
		local cat = cats[catIndex]
		header.Text = string.upper(cat.name)
		subHeader.Text = string.upper(def.name)
		local items = ModConfig.items(cat.id)
		for i, item in items do
			local right, rcolor = itemStatus(item, entry, cat.id)
			local b = makeRow(i, item.name, right, rcolor, item.color, i == itemIndex)
			b.Parent = list
			b.Activated:Connect(function()
				play("click")
				if itemIndex == i then
					VehicleModController.confirm()
				else
					itemIndex = i
					schedulePreview()
					refresh()
				end
			end)
		end
		local item = items[itemIndex]
		if item then
			descLabel.Text = item.desc
			local _, _, equipped = itemStatus(item, entry, cat.id)
			if cat.id == "engine" then
				local d = item.data
				statBar(statsFrame, 0, "KECEPATAN", (d.speed - 1) / 0.3 + 0.08)
				statBar(statsFrame, 20, "PERCEPATAN", (d.accel - 1) / 0.9 + 0.08)
			end
			if equipped then
				actionButton.Text = "TERPASANG"
				actionButton.BackgroundColor3 = C.bar
			elseif item.price == 0 or isUnlocked(entry, cat.id, item.id) then
				actionButton.Text = "PASANG KE MOBIL"
				actionButton.BackgroundColor3 = C.accent
			else
				actionButton.Text = "BELI  " .. Format.money(item.price)
				actionButton.BackgroundColor3 = C.accent
			end
		end
		backButton.Text = "KEMBALI KE MENU"
	end
	-- gulir agar baris terpilih terlihat
	local row = list:FindFirstChild("Row" .. itemIndex)
	if row then
		local top = row.AbsolutePosition.Y - list.AbsolutePosition.Y + list.CanvasPosition.Y
		if top < list.CanvasPosition.Y then
			list.CanvasPosition = Vector2.new(0, math.max(0, top - 4))
		elseif top + 46 > list.CanvasPosition.Y + list.AbsoluteSize.Y then
			list.CanvasPosition = Vector2.new(0, top + 50 - list.AbsoluteSize.Y)
		end
	end
end

function VehicleModController.openCategory(i: number)
	catIndex = i
	itemIndex = 1
	-- mulai dari pilihan yang sedang terpasang
	local entry = modEntry(def.id)
	local items = ModConfig.items(cats[i].id)
	local current = ModConfig.current(entry, cats[i].id)
	for n, item in items do
		if item.id == current then
			itemIndex = n
		end
	end
	setFocus(cats[i].focus)
	list.CanvasPosition = Vector2.zero
	refresh()
	schedulePreview()
end

function VehicleModController.back()
	if catIndex == 0 then
		VehicleModController.close()
		return
	end
	local old = catIndex
	catIndex = 0
	itemIndex = old
	setFocus("side")
	list.CanvasPosition = Vector2.zero
	play("click")
	refresh()
	schedulePreview()
end

function VehicleModController.confirm()
	if busy or not isOpen then
		return
	end
	if catIndex == 0 then
		play("click")
		VehicleModController.openCategory(itemIndex)
		return
	end
	local item = currentItems()[itemIndex]
	if item == nil then
		return
	end
	busy = true
	local ok, value = pcall(function()
		return Net.func(Net.Names.VehicleMod):InvokeServer(cats[catIndex].id .. ":" .. item.id)
	end)
	busy = false
	if ok and type(value) == "table" then
		HudController.toast(tostring(value.message))
		play(if value.ok then (value.sfx or "swap") else "error")
	else
		HudController.toast("Gagal terhubung, coba lagi.")
	end
	refresh()
end

function VehicleModController.moveSelection(delta: number)
	local count = if catIndex == 0 then #cats else #currentItems()
	if count == 0 then
		return
	end
	itemIndex = ((itemIndex - 1 + delta) % count) + 1
	play("click")
	if catIndex == 0 then
		setFocus(cats[itemIndex].focus)
	else
		schedulePreview()
	end
	refresh()
end

-- ---------------------------------------------------------------- buka / tutup

local function lockControls(lock: boolean)
	if lock == controlsDisabled then
		return
	end
	controlsDisabled = lock
	pcall(function()
		local scripts = player:FindFirstChild("PlayerScripts")
		local module = if scripts then scripts:FindFirstChild("PlayerModule") else nil
		if module then
			local controls = require(module):GetControls()
			if lock then
				controls:Disable()
			else
				controls:Enable()
			end
		end
	end)
	local character = player.Character
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	if hum then
		if lock then
			savedWalk = hum.WalkSpeed
			savedJump = hum.JumpPower
			if hum.SeatPart == nil then
				hum.WalkSpeed = 0
				hum.JumpPower = 0
			end
		else
			hum.WalkSpeed = if savedWalk > 0 then savedWalk else 16
			hum.JumpPower = if savedJump > 0 then savedJump else 50
		end
	end
	if lock then
		ContextActionService:BindActionAtPriority(
			"BengkelSink",
			function()
				return Enum.ContextActionResult.Sink
			end,
			false,
			Enum.ContextActionPriority.High.Value + 10,
			Enum.KeyCode.W,
			Enum.KeyCode.A,
			Enum.KeyCode.S,
			Enum.KeyCode.D,
			Enum.KeyCode.Space,
			Enum.KeyCode.Thumbstick1,
			Enum.KeyCode.ButtonA
		)
	else
		ContextActionService:UnbindAction("BengkelSink")
	end
end

-- Selama menu bengkel terbuka, HUD lain (peta kecil, panel kerja, tombol samping, hotbar, label nama)
-- disembunyikan supaya mobil terlihat utuh; dikembalikan saat menu ditutup.
local function setHudHidden(hide: boolean)
	if hide then
		local playerGui = player:FindFirstChildOfClass("PlayerGui")
		if playerGui then
			for _, g in playerGui:GetChildren() do
				if g:IsA("ScreenGui") and g ~= gui and g.Enabled then
					g.Enabled = false
					table.insert(hiddenGuis, g)
				end
			end
		end
		local character = player.Character
		if character then
			for _, d in character:GetDescendants() do
				if d:IsA("BillboardGui") and d.Enabled then
					d.Enabled = false
					table.insert(hiddenGuis, d)
				end
			end
		end
		local shopPart = if activePrompt then activePrompt.Parent else nil
		local sign = if shopPart then shopPart:FindFirstChildOfClass("BillboardGui") else nil
		if sign and sign.Enabled then
			sign.Enabled = false
			table.insert(hiddenGuis, sign)
		end
		local ok, was = pcall(function()
			return StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Backpack)
		end)
		backpackWas = ok and was == true
		if backpackWas then
			pcall(function()
				StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
			end)
		end
	else
		for _, g in hiddenGuis do
			if g.Parent then
				g.Enabled = true
			end
		end
		table.clear(hiddenGuis)
		if backpackWas then
			backpackWas = false
			pcall(function()
				StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, true)
			end)
		end
	end
end

function VehicleModController.close()
	if not isOpen then
		return
	end
	isOpen = false
	previewToken += 1
	pcall(function()
		Net.func(Net.Names.VehicleModPreview):InvokeServer("reset")
	end)
	gui.Enabled = false
	if renderConn then
		renderConn:Disconnect()
		renderConn = nil
	end
	ContextActionService:UnbindAction("BengkelNav")
	local camera = Workspace.CurrentCamera
	if camera then
		camera.CameraType = savedCamType or Enum.CameraType.Custom
		local character = player.Character
		local hum = character and character:FindFirstChildOfClass("Humanoid")
		if hum then
			camera.CameraSubject = hum
		end
	end
	lockControls(false)
	setObstaclesHidden(false)
	setHudHidden(false)
	if activePrompt then
		activePrompt.Enabled = true
		activePrompt = nil
	end
end

function VehicleModController.open(prompt: ProximityPrompt?)
	if isOpen then
		return
	end
	vehicle = myVehicle()
	def = if vehicle
		then VehicleConfig.get(vehicle:GetAttribute(VehicleConfig.ATTR_VEHICLE_ID))
		else nil
	if vehicle == nil or def == nil then
		HudController.toast(
			"Keluarkan dulu mobilmu dari menu Kendaraan, lalu parkir di Halaman Bengkel ini."
		)
		return
	end
	if
		(vehicle:GetPivot().Position - VehicleConfig.MOD_POSITION).Magnitude
		> VehicleConfig.MOD_RANGE
	then
		HudController.toast("Bawa mobilmu ke Halaman Bengkel dulu ya.")
		return
	end
	cats = availableCats()
	isOpen = true
	catIndex = 0
	itemIndex = 1
	activePrompt = prompt
	if prompt then
		prompt.Enabled = false -- tombol E hilang selama menu terbuka
	end
	gui.Enabled = true
	lockControls(true)
	setObstaclesHidden(true)
	setHudHidden(true)
	local camera = Workspace.CurrentCamera
	savedCamType = camera.CameraType
	camera.CameraType = Enum.CameraType.Scriptable
	local center = vehicle:GetPivot().Position + Vector3.new(0, 2.5, 0)
	camFocus = center
	cam.tx, cam.ty, cam.tz = center.X, center.Y, center.Z
	setFocus("side")
	renderConn = RunService.RenderStepped:Connect(updateCamera)
	ContextActionService:BindActionAtPriority(
		"BengkelNav",
		function(_, state, input)
			if state ~= Enum.UserInputState.Begin then
				return Enum.ContextActionResult.Sink
			end
			local k = input.KeyCode
			if k == Enum.KeyCode.Up or k == Enum.KeyCode.DPadUp then
				VehicleModController.moveSelection(-1)
			elseif k == Enum.KeyCode.Down or k == Enum.KeyCode.DPadDown then
				VehicleModController.moveSelection(1)
			elseif k == Enum.KeyCode.Return or k == Enum.KeyCode.ButtonA then
				VehicleModController.confirm()
			elseif
				k == Enum.KeyCode.Backspace
				or k == Enum.KeyCode.ButtonB
				or k == Enum.KeyCode.Escape
			then
				VehicleModController.back()
			end
			return Enum.ContextActionResult.Sink
		end,
		false,
		Enum.ContextActionPriority.High.Value + 20,
		Enum.KeyCode.Up,
		Enum.KeyCode.Down,
		Enum.KeyCode.Return,
		Enum.KeyCode.Backspace,
		Enum.KeyCode.Escape,
		Enum.KeyCode.DPadUp,
		Enum.KeyCode.DPadDown,
		Enum.KeyCode.ButtonA,
		Enum.KeyCode.ButtonB
	)
	play("click")
	refresh()
end

-- ---------------------------------------------------------------- GUI

local function buildGui()
	gui = Instance.new("ScreenGui")
	gui.Name = "BengkelGui"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 30
	gui.Enabled = false

	for name, id in ModConfig.SFX do
		if name ~= "engine" then
			local s = Instance.new("Sound")
			s.Name = name
			s.SoundId = id
			s.Volume = 0.45
			s.Parent = gui
			sounds[name] = s
		end
	end
	sounds.error = sounds.click

	panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.Size = UDim2.new(0, 330, 1, 0)
	panel.BackgroundColor3 = C.panel
	panel.BackgroundTransparency = 0.04
	panel.BorderSizePixel = 0
	panel.Parent = gui
	scale = Instance.new("UIScale")
	scale.Parent = panel

	local accent = Instance.new("Frame")
	accent.Size = UDim2.new(0, 6, 1, 0)
	accent.Position = UDim2.new(1, -6, 0, 0)
	accent.BackgroundColor3 = C.accent
	accent.BorderSizePixel = 0
	accent.Parent = panel

	header = Instance.new("TextLabel")
	header.BackgroundTransparency = 1
	header.Position = UDim2.fromOffset(16, TOP)
	header.Size = UDim2.new(1, -84, 0, 30)
	header.Font = Enum.Font.GothamBlack
	header.TextSize = 19
	header.TextXAlignment = Enum.TextXAlignment.Left
	header.TextColor3 = C.text
	header.Text = "BENGKEL MODIFIKASI"
	header.Parent = panel

	subHeader = Instance.new("TextLabel")
	subHeader.BackgroundTransparency = 1
	subHeader.Position = UDim2.fromOffset(16, TOP + 28)
	subHeader.Size = UDim2.new(1, -30, 0, 18)
	subHeader.Font = Enum.Font.GothamBold
	subHeader.TextSize = 13
	subHeader.TextXAlignment = Enum.TextXAlignment.Left
	subHeader.TextColor3 = C.accent
	subHeader.Text = ""
	subHeader.Parent = panel

	moneyLabel = Instance.new("TextLabel")
	moneyLabel.BackgroundTransparency = 1
	moneyLabel.Position = UDim2.fromOffset(16, TOP + 48)
	moneyLabel.Size = UDim2.new(1, -30, 0, 20)
	moneyLabel.Font = Enum.Font.GothamBold
	moneyLabel.TextSize = 15
	moneyLabel.TextXAlignment = Enum.TextXAlignment.Left
	moneyLabel.TextColor3 = C.good
	moneyLabel.Text = ""
	moneyLabel.Parent = panel

	local close = Instance.new("TextButton")
	close.Name = "Close"
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -16, 0, TOP + 2)
	close.Size = UDim2.fromOffset(52, 40)
	close.BackgroundColor3 = Color3.fromRGB(70, 36, 40)
	close.Font = Enum.Font.GothamBlack
	close.TextSize = 18
	close.TextColor3 = Color3.new(1, 1, 1)
	close.Text = "X"
	close.AutoButtonColor = true
	corner(close, 8)
	close.Parent = panel
	close.Activated:Connect(function()
		VehicleModController.close()
	end)

	list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromOffset(12, TOP + 76)
	list.Size = UDim2.new(1, -30, 1, -(TOP + 76) - 210)
	list.ScrollBarThickness = 5
	list.ScrollBarImageColor3 = C.accent
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 5)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	footer = Instance.new("Frame")
	footer.Name = "Footer"
	footer.AnchorPoint = Vector2.new(0, 1)
	footer.Position = UDim2.new(0, 12, 1, -10)
	footer.Size = UDim2.new(1, -30, 0, 184)
	footer.BackgroundTransparency = 1
	footer.Parent = panel

	descLabel = Instance.new("TextLabel")
	descLabel.BackgroundTransparency = 1
	descLabel.Size = UDim2.new(1, 0, 0, 40)
	descLabel.Font = Enum.Font.GothamMedium
	descLabel.TextSize = 14
	descLabel.TextWrapped = true
	descLabel.TextXAlignment = Enum.TextXAlignment.Left
	descLabel.TextYAlignment = Enum.TextYAlignment.Top
	descLabel.TextColor3 = C.subtle
	descLabel.Text = ""
	descLabel.Parent = footer

	statsFrame = Instance.new("Frame")
	statsFrame.Name = "Stats"
	statsFrame.BackgroundTransparency = 1
	statsFrame.Position = UDim2.fromOffset(0, 42)
	statsFrame.Size = UDim2.new(1, 0, 0, 40)
	statsFrame.Parent = footer

	actionButton = Instance.new("TextButton")
	actionButton.Name = "Action"
	actionButton.Position = UDim2.fromOffset(0, 88)
	actionButton.Size = UDim2.new(1, 0, 0, 52)
	actionButton.BackgroundColor3 = C.accent
	actionButton.Font = Enum.Font.GothamBlack
	actionButton.TextSize = 20
	actionButton.TextColor3 = C.textDark
	actionButton.Text = "PASANG KE MOBIL"
	corner(actionButton, 8)
	actionButton.Parent = footer
	actionButton.Activated:Connect(function()
		VehicleModController.confirm()
	end)

	backButton = Instance.new("TextButton")
	backButton.Name = "Back"
	backButton.Position = UDim2.fromOffset(0, 144)
	backButton.Size = UDim2.new(1, 0, 0, 38)
	backButton.BackgroundColor3 = C.row
	backButton.Font = Enum.Font.GothamBold
	backButton.TextSize = 16
	backButton.TextColor3 = C.text
	backButton.Text = "KEMBALI KE MENU"
	corner(backButton, 8)
	backButton.Parent = footer
	backButton.Activated:Connect(function()
		VehicleModController.back()
	end)

	gui.Parent = player:WaitForChild("PlayerGui")
end

local function updateScale()
	local camera = Workspace.CurrentCamera
	if camera and scale then
		-- tinggi layar HP landscape ~360: menu menyusut supaya seluruh tombol muat
		local k = math.clamp(camera.ViewportSize.Y / 560, 0.62, 1)
		scale.Scale = k
		panel.Size = UDim2.new(0, 330, 1 / k, 0)
		-- di HP isi panel mulai di bawah tombol Roblox (sekitar 62 piksel layar, apa pun skalanya);
		-- uang dan nama mobil satu baris supaya daftar pilihan muat lebih banyak
		local top = if UserInputService.TouchEnabled then math.ceil(62 / k) else TOP
		header.Position = UDim2.fromOffset(16, top)
		moneyLabel.Position = UDim2.fromOffset(16, top + 28)
		moneyLabel.Size = UDim2.fromOffset(96, 20)
		subHeader.Position = UDim2.fromOffset(114, top + 29)
		subHeader.Size = UDim2.new(1, -114 - 76, 0, 18)
		local closeButton = panel:FindFirstChild("Close")
		if closeButton and closeButton:IsA("GuiObject") then
			closeButton.Position = UDim2.new(1, -16, 0, top + 2)
		end
		list.Position = UDim2.fromOffset(12, top + 56)
		list.Size = UDim2.new(1, -30, 1, -(top + 56) - 194)
	end
end

function VehicleModController.init()
	buildGui()
end

function VehicleModController.start()
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
		if prompt:GetAttribute(VehicleConfig.ATTR_MOD_PROMPT) then
			VehicleModController.open(prompt)
		end
	end)
	player:GetAttributeChangedSignal(VehicleConfig.ATTR_MODS):Connect(refresh)
	player:GetAttributeChangedSignal("Money"):Connect(function()
		if isOpen then
			moneyLabel.Text = Format.money(tonumber(player:GetAttribute("Money")) or 0)
		end
	end)
	-- geser di area kosong (kanan panel) untuk memutar kamera; gulir untuk zoom
	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if not isOpen or processed then
			return
		end
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			dragging = true
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			dragging = false
		end
	end)
	UserInputService.InputChanged:Connect(function(input: InputObject, processed: boolean)
		if not isOpen then
			return
		end
		if
			dragging
			and (
				input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch
			)
		then
			camGoal.yaw -= input.Delta.X * 0.008
			camGoal.pitch =
				math.clamp(camGoal.pitch + input.Delta.Y * 0.006, math.rad(-5), math.rad(55))
		elseif input.UserInputType == Enum.UserInputType.MouseWheel and not processed then
			camGoal.dist = math.clamp(camGoal.dist - input.Position.Z * 2, 8, 40)
		end
	end)
	local camera = Workspace.CurrentCamera
	updateScale()
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
	end
	-- menutup otomatis kalau mobil hilang atau pemain pergi jauh
	task.spawn(function()
		while true do
			task.wait(0.5)
			if isOpen and (vehicle == nil or vehicle.Parent == nil) then
				VehicleModController.close()
			end
		end
	end)
end

return VehicleModController
