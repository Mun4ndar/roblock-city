--!strict
-- HouseDecorController: mode Tata Rumah. Muncul tombol "Tata Rumah" saat pemain ada di dalam rumahnya;
-- kamera berpindah ke atas ruangan, pemain memilih perabot dari katalog lalu mengetuk lantai untuk
-- menaruhnya (seret untuk menggeser, Putar, Taruh, Batal). Perabot terpasang bisa diketuk untuk dipindah.
-- Client hanya MEMINTA lewat remote HouseDecor; server memeriksa harga, gudang, posisi, dan jarak.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))
local Format = require(Shared:WaitForChild("Format"))
local Types = require(Shared:WaitForChild("Types"))
local HouseConfig = require(Shared:WaitForChild("HouseConfig"))
local HouseDecor = require(Shared:WaitForChild("HouseDecor"))
local HouseFurnish = require(Shared:WaitForChild("HouseFurnish"))

local HudController = require(script.Parent:WaitForChild("HudController"))
local UiScale = require(script.Parent.Parent:WaitForChild("Util"):WaitForChild("UiScale"))

type Piece = HouseDecor.Piece
type Selection = {
	mode: string,
	id: string,
	u: number?,
	x: number,
	z: number,
	r: number,
	ok: boolean,
}

local player = Players.LocalPlayer

local HouseDecorController = {}

local COLORS = {
	panel = Color3.fromRGB(255, 255, 255),
	card = Color3.fromRGB(240, 244, 250),
	text = Color3.fromRGB(40, 48, 60),
	subtle = Color3.fromRGB(110, 120, 135),
	accent = Color3.fromRGB(46, 170, 150),
	buy = Color3.fromRGB(255, 184, 0),
	close = Color3.fromRGB(235, 90, 90),
	good = Color3.fromRGB(80, 200, 120),
	bad = Color3.fromRGB(235, 80, 80),
}

local CAMERA_HEIGHT = 31
local HIDDEN_SHELL = { "ruang2", "ruang7", "ruang8", "ruang9" } -- plafon dan lampunya, disembunyikan saat menata

local gui: ScreenGui
local enterButton: TextButton
local ui: Frame -- seluruh antarmuka mode tata
local catalog: Frame
local tabsRow: Frame
local cardScroll: ScrollingFrame
local actionRow: Frame
local hint: TextLabel
local bottom: Frame
local scales: { UIScale } = {}

local editing = false
local busy = false
local category = HouseDecor.CATEGORIES[1].id
local selection: Selection? = nil
local ghost: Model? = nil
local hiddenModel: Model? = nil
local dragging = false
local pendingBuy = ""
local pendingUntil = 0
local origin: CFrame? = nil
local ceiling: { BasePart } = {}
local savedCamera: { type: Enum.CameraType, fov: number }? = nil
local refresh: () -> ()

-- ---------------------------------------------------------------- data

local function getState(): ({ [string]: number }, { Piece })
	local owned: { [string]: number } = {}
	local placed: { Piece } = {}
	local raw = player:GetAttribute("HouseDecor")
	if type(raw) == "string" then
		local ok, value = pcall(function(): any
			return HttpService:JSONDecode(raw)
		end)
		if ok and type(value) == "table" then
			if type(value.owned) == "table" then
				owned = value.owned
			end
			if type(value.placed) == "table" then
				for _, row in value.placed do
					if type(row) == "table" then
						table.insert(
							placed,
							{ id = row[1], x = row[2], z = row[3], r = row[4], u = row[5] }
						)
					end
				end
			end
		end
	end
	return owned, placed
end

local function availableOf(id: string): number
	local owned, placed = getState()
	local used = 0
	for _, piece in placed do
		if piece.id == id then
			used += 1
		end
	end
	return (owned[id] or 0) - used
end

-- Ruang dalam rumah pemain: model, tengah lantai.
local function findInterior(): (Model?, CFrame?)
	local raw = player:GetAttribute(HouseConfig.ATTR_PLAYER)
	if type(raw) ~= "string" then
		return nil, nil
	end
	local ok, view = pcall(function(): any
		return HttpService:JSONDecode(raw)
	end)
	if not ok or type(view) ~= "table" or type(view.live) ~= "number" or view.live == 0 then
		return nil, nil
	end
	local folder = Workspace:FindFirstChild("HiasanRumah")
	local model = if folder then folder:FindFirstChild(`IsiRumah_{view.live}`) else nil
	local floor = if model then model:FindFirstChild("ruang1") else nil
	if model and model:IsA("Model") and floor and floor:IsA("BasePart") then
		return model, CFrame.new(floor.Position + Vector3.new(0, 3, 0))
	end
	return nil, nil
end

local function isInside(): (Model?, CFrame?)
	local model, center = findInterior()
	local character = player.Character
	local root = if character then character.PrimaryPart else nil
	if model == nil or center == nil or root == nil then
		return nil, nil
	end
	local offset = root.Position - center.Position
	if Vector3.new(offset.X, 0, offset.Z).Magnitude <= 22 and math.abs(offset.Y) < 20 then
		return model, center
	end
	return nil, nil
end

-- ---------------------------------------------------------------- gambar bayangan

local function destroyGhost()
	if ghost then
		ghost:Destroy()
		ghost = nil
	end
end

local function setHidden(model: Model?, hidden: boolean)
	if model == nil then
		return
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Name ~= "Pilih" then
			part.LocalTransparencyModifier = if hidden then 1 else 0
		end
	end
end

local function makeGhost(id: string): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local templates = if assets then assets:FindFirstChild(HouseDecor.TEMPLATE_FOLDER) else nil
	local template = if templates then templates:FindFirstChild(id) else nil
	local def = HouseDecor.item(id)
	if def == nil then
		return nil
	end
	local model: Model
	if template and template:IsA("Model") then
		model = template:Clone()
	else
		model = Instance.new("Model")
		local box = Instance.new("Part")
		box.Anchored = true
		box.CanCollide = false
		box.Size = Vector3.new(def.w, def.h, def.d)
		box.CFrame = CFrame.new(0, def.h / 2, 0)
		box.Parent = model
		model.WorldPivot = CFrame.new()
	end
	model.Name = "BayanganDekor"
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.Anchored = true
		end
	end
	local light = Instance.new("Highlight")
	light.Name = "Sorot"
	light.FillTransparency = 0.55
	light.OutlineTransparency = 0
	light.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	light.FillColor = COLORS.good
	light.OutlineColor = COLORS.good
	light.Adornee = model
	light.Parent = model
	model.Parent = Workspace
	return model
end

-- Perabot bawaan rumah ini (server menaruh tipe rumah di atribut Player "RumahTemplat").
local function fixedBlocks(): { HouseDecor.Fixed }
	local template = Players.LocalPlayer:GetAttribute("RumahTemplat")
	return HouseFurnish.blocks(
		if type(template) == "string" and template ~= "" then template else nil
	)
end

local function placedList(): { Piece }
	local _, placed = getState()
	return placed
end

-- Hitung ulang pose bayangan dari titik lantai (stud, relatif tengah ruang) dan putaran.
local function updatePose(localX: number, localZ: number)
	local sel = selection
	local center = origin
	local def = if sel then HouseDecor.item(sel.id) else nil
	if sel == nil or def == nil or center == nil then
		return
	end
	local x, z, r = HouseDecor.resolve(def, localX, localZ, sel.r)
	sel.x, sel.z, sel.r = x, z, r
	sel.ok = HouseDecor.fits(def, x, z, r, placedList(), sel.u, fixedBlocks())
	if ghost then
		ghost:PivotTo(
			center * CFrame.new(x, def.mountY or 0, z) * CFrame.Angles(0, r * math.pi / 2, 0)
		)
		local light = ghost:FindFirstChild("Sorot")
		if light and light:IsA("Highlight") then
			local color = if sel.ok then COLORS.good else COLORS.bad
			light.FillColor = color
			light.OutlineColor = color
		end
	end
end

local function clearSelection()
	selection = nil
	destroyGhost()
	setHidden(hiddenModel, false)
	hiddenModel = nil
	pendingBuy = ""
	if refresh then
		refresh()
	end
end

local function selectPiece(id: string, uid: number?, x: number, z: number, r: number)
	destroyGhost()
	setHidden(hiddenModel, false)
	hiddenModel = nil
	selection =
		{ mode = if uid then "move" else "new", id = id, u = uid, x = x, z = z, r = r, ok = true }
	ghost = makeGhost(id)
	updatePose(x, z)
	if uid then
		local interior = findInterior()
		local dekor = if interior then interior:FindFirstChild("Dekor") else nil
		local model = if dekor then dekor:FindFirstChild(`Dekor_{uid}`) else nil
		if model and model:IsA("Model") then
			hiddenModel = model
			setHidden(model, true)
		end
	end
	pendingBuy = ""
	refresh()
end

-- ---------------------------------------------------------------- panggilan server

local function call(...: any): Types.HouseResult?
	if busy then
		return nil
	end
	busy = true
	local args = table.pack(...)
	local ok, value = pcall(function(): any
		return Net.func(Net.Names.HouseDecor):InvokeServer(table.unpack(args, 1, args.n))
	end)
	local res: Types.HouseResult = if ok
			and type(value) == "table"
			and type(value.message) == "string"
		then value
		else { ok = false, message = "Gagal terhubung, coba lagi." }
	HudController.toast(res.message)
	busy = false
	return res
end

local function confirmPlace()
	local sel = selection
	if sel == nil then
		return
	end
	if not sel.ok then
		HudController.toast("Belum bisa di sini. Geser ke tempat yang kosong (hijau).")
		return
	end
	local res
	if sel.mode == "new" then
		res = call("place", sel.id, sel.x, sel.z, sel.r)
	else
		res = call("move", sel.u, sel.x, sel.z, sel.r)
	end
	if res and res.ok then
		clearSelection()
	end
end

local function storeSelected()
	local sel = selection
	if sel and sel.mode == "move" then
		local res = call("remove", sel.u)
		if res and res.ok then
			clearSelection()
		end
	end
end

local function sellSelected()
	local sel = selection
	if sel and sel.mode == "new" then
		local res = call("sell", sel.id)
		if res and res.ok then
			clearSelection()
		end
	end
end

-- ---------------------------------------------------------------- input

local function floorPoint(position: Vector2): (number?, number?)
	local camera = Workspace.CurrentCamera
	local center = origin
	if camera == nil or center == nil then
		return nil, nil
	end
	local ray = camera:ViewportPointToRay(position.X, position.Y)
	if math.abs(ray.Direction.Y) < 1e-4 then
		return nil, nil
	end
	local t = (center.Position.Y - ray.Origin.Y) / ray.Direction.Y
	if t <= 0 then
		return nil, nil
	end
	local hit = ray.Origin + ray.Direction * t
	return hit.X - center.Position.X, hit.Z - center.Position.Z
end

local function pick(position: Vector2)
	local camera = Workspace.CurrentCamera
	local interior = findInterior()
	local dekor = if interior then interior:FindFirstChild("Dekor") else nil
	if camera == nil or dekor == nil then
		return
	end
	local ray = camera:ViewportPointToRay(position.X, position.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { dekor }
	local hit = Workspace:Raycast(ray.Origin, ray.Direction * 200, params)
	local model = if hit then hit.Instance:FindFirstAncestorOfClass("Model") else nil
	local uid = if model then model:GetAttribute(HouseDecor.ATTR_UID) else nil
	local id = if model then model:GetAttribute(HouseDecor.ATTR_ID) else nil
	if type(uid) ~= "number" or type(id) ~= "string" then
		return
	end
	for _, piece in placedList() do
		if piece.u == uid then
			selectPiece(id, uid, piece.x / 2, piece.z / 2, piece.r)
			return
		end
	end
end

local function onPointer(position: Vector2)
	if selection then
		local x, z = floorPoint(position)
		if x and z then
			updatePose(x, z)
		end
	else
		pick(position)
	end
end

local function rotateSelected()
	local sel = selection
	if sel then
		sel.r = (sel.r + 1) % 4
		updatePose(sel.x, sel.z)
	end
end

-- ---------------------------------------------------------------- antarmuka

local function corner(parent: GuiObject, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function newLabel(props: { [string]: any }): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamMedium
	l.TextColor3 = COLORS.text
	l.TextSize = 14
	l.TextWrapped = true
	for key, value in props do
		(l :: any)[key] = value
	end
	return l
end

local function newButton(props: { [string]: any }): TextButton
	local b = Instance.new("TextButton")
	b.Font = Enum.Font.FredokaOne
	b.TextSize = 17
	b.TextColor3 = Color3.new(1, 1, 1)
	b.BackgroundColor3 = COLORS.accent
	b.AutoButtonColor = true
	for key, value in props do
		(b :: any)[key] = value
	end
	corner(b, 10)
	return b
end

local function clearChildren(parent: Instance)
	for _, child in parent:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local function buildCards()
	local keep = cardScroll.CanvasPosition
	clearChildren(cardScroll)
	local money = player:GetAttribute("Money")
	local order = 0
	for _, def in HouseDecor.ITEMS do
		if def.cat == category then
			order += 1
			local have = availableOf(def.id)
			local affordable = type(money) == "number" and money >= def.price
			local selected = selection ~= nil and selection.id == def.id
			local confirming = pendingBuy == def.id and pendingUntil > os.clock()
			local card = newButton({
				Name = "Kartu_" .. def.id,
				LayoutOrder = order,
				Size = UDim2.fromOffset(112, 104),
				Text = "",
				BackgroundColor3 = if selected then COLORS.accent else COLORS.card,
			})
			newLabel({
				Position = UDim2.fromOffset(0, 4),
				Size = UDim2.new(1, 0, 0, 34),
				Font = Enum.Font.FredokaOne,
				TextSize = 28,
				Text = def.icon,
			}).Parent =
				card
			newLabel({
				Position = UDim2.fromOffset(4, 38),
				Size = UDim2.new(1, -8, 0, 32),
				TextSize = 12,
				Font = Enum.Font.GothamBold,
				TextColor3 = if selected then Color3.new(1, 1, 1) else COLORS.text,
				Text = def.name,
			}).Parent =
				card
			local footer = newLabel({
				Position = UDim2.new(0, 0, 1, -28),
				Size = UDim2.new(1, 0, 0, 24),
				Font = Enum.Font.FredokaOne,
				TextSize = 14,
			})
			if confirming then
				footer.Text = "Ketuk lagi: beli"
				footer.TextColor3 = COLORS.close
			elseif have > 0 then
				footer.Text = "Gudang: " .. have
				footer.TextColor3 = if selected then Color3.new(1, 1, 1) else COLORS.accent
			else
				footer.Text = Format.money(def.price)
				footer.TextColor3 = if affordable
					then Color3.fromRGB(190, 120, 0)
					else COLORS.subtle
			end
			footer.Parent = card
			card.Parent = cardScroll
			card.Activated:Connect(function()
				if availableOf(def.id) > 0 then
					selectPiece(def.id, nil, 0, 0, 0)
				elseif pendingBuy == def.id and pendingUntil > os.clock() then
					pendingBuy = ""
					local res = call("buy", def.id)
					if res and res.ok then
						selectPiece(def.id, nil, 0, 0, 0)
					else
						refresh()
					end
				else
					pendingBuy = def.id
					pendingUntil = os.clock() + 4
					refresh()
					task.delay(4.1, function()
						if editing and pendingBuy == def.id and pendingUntil <= os.clock() then
							pendingBuy = ""
							refresh()
						end
					end)
				end
			end)
		end
	end
	cardScroll.CanvasPosition = keep
end

local function buildTabs()
	clearChildren(tabsRow)
	for index, cat in HouseDecor.CATEGORIES do
		local active = cat.id == category
		local tab = newButton({
			Name = "Tab_" .. cat.id,
			LayoutOrder = index,
			Size = UDim2.fromOffset(124, 34),
			TextSize = 15,
			Text = cat.icon .. " " .. cat.name,
			BackgroundColor3 = if active then COLORS.accent else COLORS.card,
			TextColor3 = if active then Color3.new(1, 1, 1) else COLORS.text,
		})
		tab.Parent = tabsRow
		tab.Activated:Connect(function()
			category = cat.id
			refresh()
		end)
	end
end

local function buildActions()
	clearChildren(actionRow)
	local sel = selection
	if sel == nil then
		return
	end
	local function add(name: string, text: string, color: Color3, order: number, onClick: () -> ())
		local b = newButton({
			Name = name,
			LayoutOrder = order,
			Size = UDim2.fromOffset(112, 46),
			TextSize = 17,
			Text = text,
			BackgroundColor3 = color,
		})
		b.Parent = actionRow
		b.Activated:Connect(onClick)
	end
	add("Putar", "⟳ Putar", COLORS.accent, 1, rotateSelected)
	add("Taruh", "✓ Taruh", COLORS.good, 2, confirmPlace)
	if sel.mode == "move" then
		add("Simpan", "📦 Simpan", COLORS.buy, 3, storeSelected)
	else
		add("Jual", "💰 Jual", COLORS.buy, 3, sellSelected)
	end
	add("Batal", "✗ Batal", COLORS.close, 4, clearSelection)
end

function refresh()
	if not editing then
		return
	end
	buildTabs()
	buildCards()
	buildActions()
	-- ada perabot terpilih: katalog disembunyikan supaya ruangan terlihat penuh
	catalog.Visible = selection == nil
	hint.Position = UDim2.new(0.5, 0, 0, if selection then 124 else 20)
	hint.Text = if selection
		then "Ketuk atau seret di lantai untuk menggeser. Hijau = muat, merah = tidak muat."
		else "Pilih perabot di bawah, atau ketuk perabot di ruangan untuk memindahkannya."
end

local function updateScale()
	local camera = Workspace.CurrentCamera
	if camera then
		local size = camera.ViewportSize
		local value = math.clamp(math.min(size.X / 760, size.Y / 480), 0.62, 1)
		for _, scale in scales do
			scale.Scale = value
		end
	end
end

local function buildGui()
	gui = Instance.new("ScreenGui")
	gui.Name = "HouseDecorUi"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 6

	enterButton = newButton({
		Name = "TataRumah",
		Size = UDim2.fromOffset(132, 42),
		TextSize = 16,
		Text = "🛋️ Tata Rumah",
		Visible = false,
	})
	corner(enterButton, 12)
	-- Di atas tombol Kendaraan (tepi kiri): di bawah Rumah tombol ini menimpa joystick di HP.
	UiScale.sideButton(enterButton, -1)
	enterButton.Parent = gui

	ui = Instance.new("Frame")
	ui.Name = "ModeTata"
	ui.BackgroundTransparency = 1
	ui.Size = UDim2.fromScale(1, 1)
	ui.Visible = false
	ui.Parent = gui

	-- wadah bawah: petunjuk, tombol aksi, dan katalog (satu skala)
	bottom = Instance.new("Frame")
	bottom.Name = "Bawah"
	bottom.BackgroundTransparency = 1
	bottom.AnchorPoint = Vector2.new(0.5, 1)
	bottom.Position = UDim2.new(0.5, 0, 1, -8)
	bottom.Size = UDim2.fromOffset(720, 224)
	local bottomScale = Instance.new("UIScale")
	bottomScale.Parent = bottom
	table.insert(scales, bottomScale)
	bottom.Parent = ui

	-- petunjuk
	hint = newLabel({
		Name = "Petunjuk",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 20),
		Size = UDim2.fromOffset(600, 38),
		BackgroundTransparency = 0.15,
		BackgroundColor3 = COLORS.panel,
		TextSize = 14,
		Font = Enum.Font.GothamBold,
	})
	corner(hint, 12)
	hint.Parent = bottom

	local done = newButton({
		Name = "Selesai",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 12),
		Size = UDim2.fromOffset(120, 46),
		BackgroundColor3 = COLORS.close,
		Text = "Selesai",
	})
	done.Parent = bottom
	done.Activated:Connect(function()
		HouseDecorController.exit()
	end)

	-- baris tombol aksi (muncul saat ada perabot terpilih)
	actionRow = Instance.new("Frame")
	actionRow.Name = "Aksi"
	actionRow.BackgroundTransparency = 1
	actionRow.AnchorPoint = Vector2.new(0.5, 0)
	actionRow.Position = UDim2.new(0.5, 0, 0, 176)
	actionRow.Size = UDim2.fromOffset(480, 46)
	local actionLayout = Instance.new("UIListLayout")
	actionLayout.FillDirection = Enum.FillDirection.Horizontal
	actionLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	actionLayout.Padding = UDim.new(0, 8)
	actionLayout.SortOrder = Enum.SortOrder.LayoutOrder
	actionLayout.Parent = actionRow
	actionRow.Parent = bottom

	-- katalog di bawah
	catalog = Instance.new("Frame")
	catalog.Name = "Katalog"
	catalog.AnchorPoint = Vector2.new(0.5, 0)
	catalog.Position = UDim2.new(0.5, 0, 0, 64)
	catalog.Size = UDim2.new(1, 0, 0, 160)
	catalog.BackgroundColor3 = COLORS.panel
	catalog.BackgroundTransparency = 0.05
	corner(catalog, 16)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = COLORS.accent
	stroke.Parent = catalog
	catalog.Parent = bottom

	tabsRow = Instance.new("Frame")
	tabsRow.Name = "Tab"
	tabsRow.BackgroundTransparency = 1
	tabsRow.Position = UDim2.fromOffset(10, 8)
	tabsRow.Size = UDim2.new(1, -20, 0, 36)
	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.Padding = UDim.new(0, 8)
	tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tabLayout.Parent = tabsRow
	tabsRow.Parent = catalog

	cardScroll = Instance.new("ScrollingFrame")
	cardScroll.Name = "Kartu"
	cardScroll.BackgroundTransparency = 1
	cardScroll.BorderSizePixel = 0
	cardScroll.Position = UDim2.fromOffset(10, 50)
	cardScroll.Size = UDim2.new(1, -20, 1, -56)
	cardScroll.ScrollBarThickness = 6
	cardScroll.ScrollingDirection = Enum.ScrollingDirection.X
	cardScroll.AutomaticCanvasSize = Enum.AutomaticSize.X
	cardScroll.CanvasSize = UDim2.new()
	local cardLayout = Instance.new("UIListLayout")
	cardLayout.FillDirection = Enum.FillDirection.Horizontal
	cardLayout.Padding = UDim.new(0, 8)
	cardLayout.SortOrder = Enum.SortOrder.LayoutOrder
	cardLayout.Parent = cardScroll
	cardScroll.Parent = catalog

	gui.Parent = player:WaitForChild("PlayerGui")
end

-- ---------------------------------------------------------------- masuk / keluar mode

-- Karakter diam selama menata (tanpa menyentuh modul kontrol bawaan).
local frozen: { speed: number, jump: number, useHeight: boolean }? = nil

local function setControls(enabled: boolean)
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if humanoid == nil then
		return
	end
	if not enabled then
		if frozen == nil then
			frozen = {
				speed = humanoid.WalkSpeed,
				jump = if humanoid.UseJumpPower then humanoid.JumpPower else humanoid.JumpHeight,
				useHeight = not humanoid.UseJumpPower,
			}
		end
		humanoid.WalkSpeed = 0
		if humanoid.UseJumpPower then
			humanoid.JumpPower = 0
		else
			humanoid.JumpHeight = 0
		end
	elseif frozen then
		humanoid.WalkSpeed = frozen.speed
		if frozen.useHeight then
			humanoid.JumpHeight = frozen.jump
		else
			humanoid.JumpPower = frozen.jump
		end
		frozen = nil
	end
end

function HouseDecorController.exit()
	if not editing then
		return
	end
	editing = false
	clearSelection()
	ui.Visible = false
	for _, part in ceiling do
		part.LocalTransparencyModifier = 0
	end
	table.clear(ceiling)
	local camera = Workspace.CurrentCamera
	if camera and savedCamera then
		camera.CameraType = savedCamera.type
		camera.FieldOfView = savedCamera.fov
	end
	savedCamera = nil
	setControls(true)
end

function HouseDecorController.enter()
	if editing then
		return
	end
	local model, center = isInside()
	local camera = Workspace.CurrentCamera
	if model == nil or center == nil or camera == nil then
		HudController.toast("Masuk ke dalam rumahmu dulu untuk menata.")
		return
	end
	origin = center
	editing = true
	savedCamera = { type = camera.CameraType, fov = camera.FieldOfView }
	setControls(false)
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 60
	local eye = center.Position + Vector3.new(0, CAMERA_HEIGHT, 5)
	camera.CFrame =
		CFrame.lookAt(eye, Vector3.new(eye.X, center.Position.Y, eye.Z), Vector3.new(0, 0, -1))
	table.clear(ceiling)
	for _, name in HIDDEN_SHELL do
		local part = model:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			part.LocalTransparencyModifier = 1
			table.insert(ceiling, part)
		end
	end
	ui.Visible = true
	enterButton.Visible = false
	refresh()
end

-- ---------------------------------------------------------------- bootstrap

function HouseDecorController.init()
	buildGui()
end

function HouseDecorController.start()
	enterButton.Activated:Connect(HouseDecorController.enter)

	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if not editing then
			return
		end
		if input.KeyCode == Enum.KeyCode.R and not processed then
			rotateSelected()
			return
		end
		if processed then
			return
		end
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			dragging = true
			onPointer(Vector2.new(input.Position.X, input.Position.Y))
		end
	end)
	UserInputService.InputChanged:Connect(function(input: InputObject, processed: boolean)
		if not editing or processed then
			return
		end
		local moved = input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch
		if
			moved
			and selection
			and (dragging or input.UserInputType == Enum.UserInputType.MouseMovement)
		then
			local x, z = floorPoint(Vector2.new(input.Position.X, input.Position.Y))
			if x and z then
				updatePose(x, z)
			end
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

	player:GetAttributeChangedSignal("HouseDecor"):Connect(refresh)
	player:GetAttributeChangedSignal("Money"):Connect(refresh)

	-- tombol hanya muncul di dalam rumah sendiri; keluar ruangan/mati = keluar mode
	task.spawn(function()
		while true do
			task.wait(0.4)
			local model = isInside()
			if editing then
				if model == nil then
					HouseDecorController.exit()
				end
			else
				enterButton.Visible = model ~= nil
			end
		end
	end)

	updateScale()
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
	end
	RunService.RenderStepped:Connect(function()
		-- jaga kamera tetap di atas ruangan selama menata (skrip kamera lain bisa menimpa)
		local cam = Workspace.CurrentCamera
		if editing and cam and origin and cam.CameraType ~= Enum.CameraType.Scriptable then
			cam.CameraType = Enum.CameraType.Scriptable
		end
	end)
end

return HouseDecorController
