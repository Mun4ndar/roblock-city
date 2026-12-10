--!strict
--[[
	BagController: pengganti hotbar Roblox. Semua barang pemain (Payung, Bola Karet, Mobil Mainan,
	makanan, gadget) masuk ke satu tombol 🎒 Tas di bawah layar. Ketuk Tas -> daftar perlengkapan,
	ketuk barang -> dipakai (ketuk lagi -> disimpan). Di PC tombol B membuka/menutup Tas.

	Selama pemain di dalam pesawat (atribut lokal "DiPesawat" pada LocalPlayer, diisi AirlineController)
	tombol Tas disembunyikan dan barang yang sedang dipegang disimpan, muncul lagi setelah turun.
]]

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Util = script.Parent.Parent:WaitForChild("Util")
local UiScale = require(Util:WaitForChild("UiScale"))

local BagController = {}

local player = Players.LocalPlayer
local rgb = Color3.fromRGB

local gui: ScreenGui
local bagButton: TextButton
local badge: TextLabel
local caption: TextLabel
local panel: Frame
local grid: ScrollingFrame
local emptyLabel: TextLabel

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function humanoid(): Humanoid?
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

local function equippedTool(): Tool?
	local character = player.Character
	return character and character:FindFirstChildOfClass("Tool")
end

local function allTools(): { Tool }
	local list: { Tool } = {}
	local backpack = player:FindFirstChildOfClass("Backpack")
	local held = equippedTool()
	if held then
		table.insert(list, held)
	end
	if backpack then
		for _, child in backpack:GetChildren() do
			if child:IsA("Tool") then
				table.insert(list, child)
			end
		end
	end
	table.sort(list, function(a, b)
		return a.Name < b.Name
	end)
	return list
end

-- Hotbar bawaan Roblox dimatikan; fitur lain (foto, bengkel) boleh menyalakan CoreGui lagi,
-- jadi dimatikan ulang tiap kali dicek.
local function hideCoreBackpack()
	pcall(function()
		if StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Backpack) then
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
		end
	end)
end

local function refreshButton()
	local count = #allTools()
	badge.Text = tostring(count)
	badge.Visible = count > 0
	local held = equippedTool()
	caption.Text = if held then held.Name else "Tas"
end

local function closePanel()
	panel.Visible = false
end

local function refreshPanel()
	for _, child in grid:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local tools = allTools()
	emptyLabel.Visible = #tools == 0
	local held = equippedTool()
	for i, tool in tools do
		local item = Instance.new("TextButton")
		item.Name = "Barang"
		item.LayoutOrder = i
		item.AutoButtonColor = true
		item.BackgroundColor3 = if tool == held then rgb(60, 150, 90) else rgb(48, 56, 72)
		item.Font = Enum.Font.FredokaOne
		item.TextColor3 = Color3.new(1, 1, 1)
		item.TextScaled = true
		item.TextWrapped = true
		item.Text = if tool.TextureId ~= "" then "" else tool.Name
		corner(item, 10)
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = 16
		limit.Parent = item
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 4)
		pad.PaddingRight = UDim.new(0, 4)
		pad.Parent = item
		if tool.TextureId ~= "" then
			local icon = Instance.new("ImageLabel")
			icon.BackgroundTransparency = 1
			icon.Size = UDim2.new(1, 0, 0.62, 0)
			icon.Image = tool.TextureId
			icon.ScaleType = Enum.ScaleType.Fit
			icon.Parent = item
			local name = Instance.new("TextLabel")
			name.BackgroundTransparency = 1
			name.Position = UDim2.fromScale(0, 0.62)
			name.Size = UDim2.fromScale(1, 0.38)
			name.Font = Enum.Font.FredokaOne
			name.TextColor3 = Color3.new(1, 1, 1)
			name.TextScaled = true
			name.Text = tool.Name
			name.Parent = item
		end
		if tool == held then
			local mark = Instance.new("TextLabel")
			mark.BackgroundTransparency = 1
			mark.AnchorPoint = Vector2.new(1, 0)
			mark.Position = UDim2.new(1, -2, 0, 0)
			mark.Size = UDim2.fromOffset(22, 18)
			mark.Font = Enum.Font.FredokaOne
			mark.TextColor3 = rgb(200, 255, 210)
			mark.TextSize = 14
			mark.Text = "✔"
			mark.Parent = item
		end
		item.Activated:Connect(function()
			local hum = humanoid()
			if hum == nil or hum.Health <= 0 then
				return
			end
			if equippedTool() == tool then
				hum:UnequipTools()
			elseif tool.Parent ~= nil then
				hum:EquipTool(tool)
			end
			closePanel()
			task.defer(refreshButton)
		end)
		item.Parent = grid
	end
end

local function togglePanel()
	if panel.Visible then
		closePanel()
		return
	end
	hideCoreBackpack()
	refreshPanel()
	panel.Visible = true
end

local function applyHidden()
	local onPlane = player:GetAttribute("DiPesawat") == true
	gui.Enabled = not onPlane
	if onPlane then
		closePanel()
		local hum = humanoid()
		if hum then
			hum:UnequipTools()
		end
	end
end

local function buildGui()
	gui = Instance.new("ScreenGui")
	gui.Name = "Tas"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 3
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	bagButton = Instance.new("TextButton")
	bagButton.Name = "TombolTas"
	bagButton.AnchorPoint = Vector2.new(0.5, 1)
	bagButton.Position = UDim2.new(0.5, 0, 1, -8)
	bagButton.Size = UDim2.fromOffset(62, 62)
	bagButton.BackgroundColor3 = rgb(150, 92, 50)
	bagButton.AutoButtonColor = true
	bagButton.Font = Enum.Font.FredokaOne
	bagButton.TextSize = 30
	bagButton.Text = "🎒"
	bagButton.TextColor3 = Color3.new(1, 1, 1)
	corner(bagButton, 31)
	local stroke = Instance.new("UIStroke")
	stroke.Color = rgb(255, 230, 190)
	stroke.Thickness = 2
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = bagButton
	bagButton.Parent = gui
	UiScale.attach(bagButton)

	badge = Instance.new("TextLabel")
	badge.Name = "Jumlah"
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.Position = UDim2.new(1, -6, 0, 6)
	badge.Size = UDim2.fromOffset(22, 22)
	badge.BackgroundColor3 = rgb(230, 60, 70)
	badge.Font = Enum.Font.FredokaOne
	badge.TextColor3 = Color3.new(1, 1, 1)
	badge.TextSize = 13
	badge.Text = "0"
	badge.Visible = false
	corner(badge, 11)
	badge.Parent = bagButton

	caption = Instance.new("TextLabel")
	caption.Name = "Keterangan"
	caption.AnchorPoint = Vector2.new(0.5, 0)
	caption.Position = UDim2.new(0.5, 0, 1, -16)
	caption.Size = UDim2.fromOffset(110, 16)
	caption.BackgroundTransparency = 1
	caption.Font = Enum.Font.FredokaOne
	caption.TextColor3 = Color3.new(1, 1, 1)
	caption.TextStrokeColor3 = rgb(40, 25, 15)
	caption.TextStrokeTransparency = 0.2
	caption.TextScaled = true
	caption.Text = "Tas"
	caption.Parent = bagButton

	panel = Instance.new("Frame")
	panel.Name = "IsiTas"
	panel.AnchorPoint = Vector2.new(0.5, 1)
	panel.Position = UDim2.new(0.5, 0, 1, -80)
	panel.Size = UDim2.fromOffset(330, 200)
	panel.BackgroundColor3 = rgb(28, 32, 44)
	panel.BackgroundTransparency = 0.08
	panel.Visible = false
	corner(panel, 16)
	panel.Parent = gui
	UiScale.attach(panel)

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(14, 6)
	title.Size = UDim2.new(1, -60, 0, 26)
	title.Font = Enum.Font.FredokaOne
	title.TextColor3 = rgb(255, 225, 170)
	title.TextSize = 18
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = "🎒 Perlengkapanku"
	title.Parent = panel

	local close = Instance.new("TextButton")
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -8, 0, 6)
	close.Size = UDim2.fromOffset(28, 28)
	close.BackgroundColor3 = rgb(200, 70, 70)
	close.Font = Enum.Font.FredokaOne
	close.TextColor3 = Color3.new(1, 1, 1)
	close.TextSize = 16
	close.Text = "✕"
	corner(close, 14)
	close.Parent = panel
	close.Activated:Connect(closePanel)

	grid = Instance.new("ScrollingFrame")
	grid.Name = "Daftar"
	grid.BackgroundTransparency = 1
	grid.BorderSizePixel = 0
	grid.Position = UDim2.fromOffset(10, 38)
	grid.Size = UDim2.new(1, -20, 1, -46)
	grid.ScrollBarThickness = 4
	grid.AutomaticCanvasSize = Enum.AutomaticSize.Y
	grid.CanvasSize = UDim2.new()
	grid.Parent = panel
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(96, 62)
	layout.CellPadding = UDim2.fromOffset(6, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid

	emptyLabel = Instance.new("TextLabel")
	emptyLabel.BackgroundTransparency = 1
	emptyLabel.Position = UDim2.fromOffset(10, 60)
	emptyLabel.Size = UDim2.new(1, -20, 0, 60)
	emptyLabel.Font = Enum.Font.FredokaOne
	emptyLabel.TextColor3 = rgb(200, 205, 215)
	emptyLabel.TextSize = 15
	emptyLabel.TextWrapped = true
	emptyLabel.Text = "Tas masih kosong. Beli payung, mainan, atau jajanan di toko!"
	emptyLabel.Visible = false
	emptyLabel.Parent = panel

	bagButton.Activated:Connect(togglePanel)
	gui.Parent = player:WaitForChild("PlayerGui")
end

local function watchContainer(container: Instance)
	container.ChildAdded:Connect(function(child)
		if child:IsA("Tool") then
			task.defer(refreshButton)
			if panel.Visible then
				task.defer(refreshPanel)
			end
		end
	end)
	container.ChildRemoved:Connect(function(child)
		if child:IsA("Tool") then
			task.defer(refreshButton)
			if panel.Visible then
				task.defer(refreshPanel)
			end
		end
	end)
end

function BagController.init()
	buildGui()
end

function BagController.start()
	hideCoreBackpack()
	player.ChildAdded:Connect(function(child)
		if child:IsA("Backpack") then
			watchContainer(child)
			task.defer(refreshButton)
		end
	end)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if backpack then
		watchContainer(backpack)
	end
	player.CharacterAdded:Connect(function(character)
		watchContainer(character)
		closePanel()
		task.defer(refreshButton)
	end)
	if player.Character then
		watchContainer(player.Character)
	end
	player:GetAttributeChangedSignal("DiPesawat"):Connect(applyHidden)
	applyHidden()
	refreshButton()
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or input.KeyCode ~= Enum.KeyCode.B or not gui.Enabled then
			return
		end
		togglePanel()
	end)
	-- fitur lain kadang menyalakan semua CoreGui lagi (mode foto): matikan hotbar bawaan kembali
	task.spawn(function()
		while true do
			task.wait(2)
			hideCoreBackpack()
		end
	end)
end

return BagController
