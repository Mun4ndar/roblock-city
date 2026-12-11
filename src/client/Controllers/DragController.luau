--!strict
-- DragController: tampilan Arena Drag Race di layar pemain (lihat DragService).
--   * spanduk besar di tengah atas: staging, hitung mundur lampu, GO, hasil (waktu, kecepatan, reaksi)
--   * stopwatch berjalan selama balapan (hanya tampilan; waktu resmi dari server)
--   * jendela kecil ganti nama paddock untuk ketua klub (nama disaring server)

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))
local DragConfig = require(Shared:WaitForChild("DragConfig"))

local HudController = require(script.Parent:WaitForChild("HudController"))

local player = Players.LocalPlayer

local DragController = {}

local gui: ScreenGui
local banner: Frame
local title: TextLabel
local detail: TextLabel
local renameFrame: Frame
local renameBox: TextBox
local scale: UIScale

local hideToken = 0
local raceStart: number? = nil

local AMBER = Color3.fromRGB(255, 186, 40)
local GREEN = Color3.fromRGB(90, 235, 120)
local RED = Color3.fromRGB(255, 96, 86)
local WHITE = Color3.fromRGB(240, 242, 248)

local function show(text: string, sub: string, color: Color3, seconds: number?)
	hideToken += 1
	local token = hideToken
	title.Text = text
	title.TextColor3 = color
	detail.Text = sub
	banner.Visible = true
	if seconds then
		task.delay(seconds, function()
			if token == hideToken then
				banner.Visible = false
			end
		end)
	end
end

local function onEvent(kind: any, data: any)
	if kind == "staged" then
		raceStart = nil
		show("JALUR " .. tostring(data), "Tahan mobil di kotak kuning", WHITE, nil)
	elseif kind == "wait" then
		local sub = if DragConfig.BOT_ENABLED
			then "Rival bot datang dalam " .. tostring(data) .. " detik"
			else "Mulai sendiri dalam " .. tostring(data) .. " detik"
		show("MENUNGGU LAWAN", sub, WHITE, 1.5)
	elseif kind == "opponent" then
		show("LAWAN DATANG", tostring(data) .. " sedang bersiap di jalur sebelah", WHITE, 1.5)
	elseif kind == "challenge" then
		show("ADA LAWAN", "Berhenti lurus di kotak kuning jalur " .. tostring(data), AMBER, 1.5)
	elseif kind == "ready" then
		show("SIAP", "Lihat lampu start", WHITE, nil)
	elseif kind == "amber" then
		show(string.rep("●  ", data), "Tunggu lampu hijau", AMBER, nil)
	elseif kind == "go" then
		raceStart = os.clock()
		show("GO!", "", GREEN, nil)
	elseif kind == "foul" then
		raceStart = nil
		show("START DULUAN", "Tunggu lampu hijau ya. Coba lagi!", RED, 4)
	elseif kind == "cancel" then
		raceStart = nil
		banner.Visible = false
	elseif kind == "result" and type(data) == "table" then
		raceStart = nil
		if data.foul then
			show("START DULUAN", "Tunggu lampu hijau ya. Coba lagi!", RED, 5)
		elseif data.dnf then
			show("TIDAK FINIS", "Coba lagi dari kotak staging", RED, 5)
		else
			local head = if data.solo
				then string.format("%.2f DETIK", data.et)
				elseif data.won then string.format("MENANG!  %.2f", data.et)
				elseif data.rival then string.format("HAMPIR!  %.2f", data.et)
				else string.format("FINIS  %.2f", data.et)
			local parts = { string.format("%d km/j", math.floor((data.speed or 0) + 0.5)) }
			if type(data.reaction) == "number" then
				table.insert(parts, string.format("reaksi %.2f", data.reaction))
			end
			if data.best then
				table.insert(parts, "REKOR PRIBADI")
			end
			if type(data.reward) == "number" and data.reward > 0 then
				table.insert(parts, "+$" .. tostring(data.reward))
			end
			if type(data.rival) == "string" and type(data.rivalEt) == "number" then
				HudController.toast(string.format("Waktu %s: %.2f dtk", data.rival, data.rivalEt))
			end
			show(
				head,
				table.concat(parts, "  •  "),
				if data.won or data.solo then GREEN else WHITE,
				7
			)
		end
	elseif kind == "rename" then
		renameBox.Text = if type(data) == "string" then data else ""
		renameFrame.Visible = true
	end
end

local function corner(parent: GuiObject, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function buildGui()
	gui = Instance.new("ScreenGui")
	gui.Name = "DragGui"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 12

	banner = Instance.new("Frame")
	banner.Name = "Banner"
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.new(0.5, 0, 0, 96)
	banner.Size = UDim2.fromOffset(380, 84)
	banner.BackgroundColor3 = Color3.fromRGB(14, 16, 22)
	banner.BackgroundTransparency = 0.2
	banner.Visible = false
	corner(banner, 12)
	scale = Instance.new("UIScale")
	scale.Parent = banner
	banner.Parent = gui

	title = Instance.new("TextLabel")
	title.Name = "Judul"
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(10, 6)
	title.Size = UDim2.new(1, -20, 0, 46)
	title.Font = Enum.Font.GothamBlack
	title.TextScaled = true
	title.TextColor3 = WHITE
	title.Text = ""
	title.Parent = banner

	detail = Instance.new("TextLabel")
	detail.Name = "Detail"
	detail.BackgroundTransparency = 1
	detail.Position = UDim2.fromOffset(10, 54)
	detail.Size = UDim2.new(1, -20, 0, 22)
	detail.Font = Enum.Font.GothamMedium
	detail.TextSize = 15
	detail.TextColor3 = Color3.fromRGB(200, 206, 220)
	detail.Text = ""
	detail.Parent = banner

	renameFrame = Instance.new("Frame")
	renameFrame.Name = "GantiNama"
	renameFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	renameFrame.Position = UDim2.fromScale(0.5, 0.45)
	renameFrame.Size = UDim2.fromOffset(340, 170)
	renameFrame.BackgroundColor3 = Color3.fromRGB(14, 16, 22)
	renameFrame.Visible = false
	corner(renameFrame, 14)
	local stroke = Instance.new("UIStroke")
	stroke.Color = AMBER
	stroke.Thickness = 2
	stroke.Parent = renameFrame
	renameFrame.Parent = gui

	local head = Instance.new("TextLabel")
	head.BackgroundTransparency = 1
	head.Position = UDim2.fromOffset(16, 10)
	head.Size = UDim2.new(1, -32, 0, 26)
	head.Font = Enum.Font.GothamBlack
	head.TextSize = 18
	head.TextXAlignment = Enum.TextXAlignment.Left
	head.TextColor3 = WHITE
	head.Text = "Nama Paddock"
	head.Parent = renameFrame

	renameBox = Instance.new("TextBox")
	renameBox.Name = "Nama"
	renameBox.Position = UDim2.fromOffset(16, 46)
	renameBox.Size = UDim2.new(1, -32, 0, 44)
	renameBox.BackgroundColor3 = Color3.fromRGB(36, 40, 52)
	renameBox.Font = Enum.Font.GothamBold
	renameBox.TextSize = 18
	renameBox.TextColor3 = WHITE
	renameBox.PlaceholderText = "3-18 huruf atau angka"
	renameBox.ClearTextOnFocus = false
	renameBox.Text = ""
	renameBox:SetAttribute("NoLoc", true)
	corner(renameBox, 8)
	renameBox.Parent = renameFrame

	local function button(
		name: string,
		label: string,
		right: boolean,
		color: Color3,
		textColor: Color3
	): TextButton
		local b = Instance.new("TextButton")
		b.Name = name
		b.Position = if right then UDim2.new(0.5, 6, 0, 104) else UDim2.new(0, 16, 0, 104)
		b.Size = UDim2.new(0.5, -22, 0, 48)
		b.BackgroundColor3 = color
		b.Font = Enum.Font.GothamBlack
		b.TextSize = 17
		b.TextColor3 = textColor
		b.Text = label
		corner(b, 8)
		b.Parent = renameFrame
		return b
	end
	local save = button("Simpan", "SIMPAN NAMA", false, AMBER, Color3.fromRGB(16, 18, 24))
	local cancel = button("Batal", "BATAL", true, Color3.fromRGB(36, 40, 52), WHITE)
	cancel.Activated:Connect(function()
		renameFrame.Visible = false
	end)
	local busy = false
	save.Activated:Connect(function()
		if busy then
			return
		end
		busy = true
		local ok, res = pcall(function(): any
			return Net.func("DragAction"):InvokeServer("rename", string.sub(renameBox.Text, 1, 40))
		end)
		busy = false
		if ok and type(res) == "table" then
			HudController.toast(tostring(res.message))
			if res.ok then
				renameFrame.Visible = false
			end
		else
			HudController.toast("Gagal terhubung, coba lagi.")
		end
	end)

	gui.Parent = player:WaitForChild("PlayerGui")
end

function DragController.init()
	buildGui()
end

function DragController.start()
	Net.event("DragEvent").OnClientEvent:Connect(onEvent)
	RunService.Heartbeat:Connect(function()
		local started = raceStart
		if started then
			local t = os.clock() - started
			if t > 0.8 then
				title.Text = string.format("%.2f", t)
				title.TextColor3 = WHITE
				detail.Text = string.format("Finis di %d stud", DragConfig.LENGTH)
			end
			if t > DragConfig.RACE_TIMEOUT + 2 then
				raceStart = nil
				banner.Visible = false
			end
		end
	end)
	local camera = Workspace.CurrentCamera
	local function updateScale()
		if camera then
			local k = math.clamp(camera.ViewportSize.Y / 560, 0.62, 1)
			scale.Scale = k
			banner.Position = UDim2.new(0.5, 0, 0, math.floor(96 * k + 8))
		end
	end
	updateScale()
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
	end
end

return DragController
