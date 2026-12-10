--!strict
-- HudController: menampilkan saldo uang + tombol hadiah harian.
-- Client hanya MEMBACA saldo (atribut "Money" yang diset server) dan MEMINTA
-- hadiah; keputusan & jumlah sepenuhnya di server.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))
local Format = require(Shared:WaitForChild("Format"))
local Types = require(Shared:WaitForChild("Types"))

local player = Players.LocalPlayer

local UiScale = require(script.Parent.Parent:WaitForChild("Util"):WaitForChild("UiScale"))

local HudController = {}

local COLORS = {
	panel = Color3.fromRGB(255, 255, 255),
	text = Color3.fromRGB(40, 48, 60),
	money = Color3.fromRGB(46, 160, 67),
	button = Color3.fromRGB(255, 184, 0),
	toastBg = Color3.fromRGB(40, 48, 60),
}

local gui: ScreenGui
local moneyLabel: TextLabel
local rewardButton: TextButton
local toastLabel: TextLabel

local displayedMoney = 0
local tweenValue: NumberValue
local busy = false

-- ---------------------------------------------------------------- builder UI

local function corner(parent: GuiObject, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function buildGui()
	gui = Instance.new("ScreenGui")
	gui.Name = "Hud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	-- Panel uang kecil di pojok kanan atas supaya tidak menghalangi pandangan (kiri atas dipakai
	-- tombol Roblox, tengah atas dipakai panel tugas).
	local panel = Instance.new("Frame")
	panel.Name = "MoneyPanel"
	panel.AnchorPoint = Vector2.new(1, 0)
	panel.Position = UDim2.new(1, -8, 0, 4)
	UiScale.attach(panel)
	panel.Size = UDim2.fromOffset(150, 34)
	panel.BackgroundColor3 = COLORS.panel
	panel.BackgroundTransparency = 0.2
	corner(panel, 14)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = COLORS.money
	stroke.Parent = panel
	panel.Parent = gui

	moneyLabel = Instance.new("TextLabel")
	moneyLabel.Name = "Amount"
	moneyLabel.BackgroundTransparency = 1
	moneyLabel.Size = UDim2.new(1, -20, 1, 0)
	moneyLabel.Position = UDim2.fromOffset(10, 0)
	moneyLabel.Font = Enum.Font.FredokaOne
	moneyLabel.TextScaled = true
	moneyLabel.TextColor3 = COLORS.money
	moneyLabel.TextXAlignment = Enum.TextXAlignment.Left
	moneyLabel.Text = "..."
	local textLimit = Instance.new("UITextSizeConstraint")
	textLimit.MaxTextSize = 22
	textLimit.Parent = moneyLabel
	moneyLabel.Parent = panel

	rewardButton = Instance.new("TextButton")
	rewardButton.Name = "DailyReward"
	rewardButton.AnchorPoint = Vector2.new(1, 0)
	UiScale.attach(rewardButton)
	UiScale.onChange(function(value: number)
		-- layar pendek: geser ke kiri supaya tidak menimpa tombol Hewan di bawah panel uang
		local cam = workspace.CurrentCamera
		local short = cam ~= nil and cam.ViewportSize.Y < 420
		rewardButton.Position =
			UDim2.new(1, -(8 + (if short then 60 * value else 0)), 0, 4 + 40 * value)
	end)
	rewardButton.Size = UDim2.fromOffset(150, 28)
	rewardButton.BackgroundColor3 = COLORS.button
	rewardButton.Font = Enum.Font.FredokaOne
	rewardButton.TextSize = 14
	rewardButton.TextColor3 = COLORS.text
	rewardButton.Text = "🎁 Hadiah Harian"
	rewardButton.AutoButtonColor = true
	corner(rewardButton, 12)
	rewardButton.Parent = gui

	toastLabel = Instance.new("TextLabel")
	toastLabel.Name = "Toast"
	toastLabel.AnchorPoint = Vector2.new(0.5, 1)
	toastLabel.Position = UDim2.new(0.5, 0, 1, -120)
	UiScale.attach(toastLabel)
	toastLabel.Size = UDim2.fromOffset(380, 44)
	toastLabel.BackgroundColor3 = COLORS.toastBg
	toastLabel.BackgroundTransparency = 0.15
	toastLabel.TextColor3 = Color3.new(1, 1, 1)
	toastLabel.Font = Enum.Font.FredokaOne
	toastLabel.TextSize = 20
	toastLabel.TextWrapped = true
	toastLabel.Visible = false
	corner(toastLabel, 12)
	local toastSize = Instance.new("UISizeConstraint")
	toastSize.MaxSize = Vector2.new(380, 60)
	toastSize.Parent = toastLabel
	toastLabel.Parent = gui

	gui.Parent = player:WaitForChild("PlayerGui")
end

-- ---------------------------------------------------------------- perilaku

local toastToken = 0
local TOAST_COLORS = {
	info = Color3.fromRGB(40, 48, 60),
	sukses = Color3.fromRGB(28, 120, 76),
	gagal = Color3.fromRGB(168, 48, 56),
	hadiah = Color3.fromRGB(176, 112, 0),
}
local FAIL_WORDS = { "gagal", "tidak cukup", "kurang", "belum", "tidak bisa", "penuh", "error" }
local WIN_WORDS = { "berhasil", "selamat", "diterima", "dibeli", "terima kasih" }
local GIFT_WORDS = { "hadiah", "bonus", "+$" }

local function guessToastKind(message: string): string
	local lower = string.lower(message)
	for _, word in FAIL_WORDS do
		if string.find(lower, word, 1, true) then
			return "gagal"
		end
	end
	for _, word in GIFT_WORDS do
		if string.find(lower, word, 1, true) then
			return "hadiah"
		end
	end
	for _, word in WIN_WORDS do
		if string.find(lower, word, 1, true) then
			return "sukses"
		end
	end
	return "info"
end

local function playToastSound(kind: string)
	local module = script.Parent:FindFirstChild("UiFeedbackController")
	if module and module:IsA("ModuleScript") and kind ~= "info" then
		local ok, feedback = pcall(require, module)
		if ok and typeof((feedback :: any).sound) == "function" then
			(feedback :: any).sound(if kind == "gagal" then "gagal" else "sukses")
		end
	end
end

local function showToast(message: string, kind: string?)
	toastToken += 1
	local token = toastToken
	local resolved = kind or guessToastKind(message)
	toastLabel.BackgroundColor3 = TOAST_COLORS[resolved] or TOAST_COLORS.info
	playToastSound(resolved)
	toastLabel.Text = message
	toastLabel.Visible = true
	task.delay(3, function()
		if token == toastToken then
			toastLabel.Visible = false
		end
	end)
end

-- Dipakai controller lain untuk menampilkan pesan singkat.
function HudController.toast(message: string, kind: string?)
	showToast(message, kind)
end

local function setMoney(target: number, animate: boolean)
	if not animate then
		displayedMoney = target
		tweenValue.Value = target
		moneyLabel.Text = Format.money(target)
		return
	end
	local tween = TweenService:Create(
		tweenValue,
		TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Value = target }
	)
	tween:Play()
	displayedMoney = target

	-- Efek "pop" kecil saat uang berubah.
	local panel = moneyLabel.Parent :: Frame
	local scale = panel:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	scale.Parent = panel
	scale.Scale = 1.12
	TweenService:Create(scale, TweenInfo.new(0.25), { Scale = 1 }):Play()
end

local function onMoneyAttributeChanged()
	local value = player:GetAttribute("Money")
	if type(value) == "number" then
		local firstTime = moneyLabel.Text == "..."
		if value ~= displayedMoney or firstTime then
			setMoney(value, not firstTime)
		end
	end
end

-- Tombol Hadiah Harian membuka panel Hadiah (RetentionController mendaftar lewat onRewardButton).
local rewardHandler: (() -> ())? = nil

function HudController.onRewardButton(handler: () -> ())
	rewardHandler = handler
end

local function onRewardClicked()
	if rewardHandler then
		rewardHandler()
		return
	end
	if busy then
		return
	end
	busy = true
	local remote = Net.func(Net.Names.ClaimDailyReward)
	local ok, result = pcall(function(): Types.DailyRewardResult
		return remote:InvokeServer()
	end)
	if ok and type(result) == "table" and type(result.message) == "string" then
		showToast(result.message)
	else
		showToast("Gagal terhubung, coba lagi.")
	end
	task.wait(1)
	busy = false
end

-- ---------------------------------------------------------------- bootstrap

function HudController.init()
	tweenValue = Instance.new("NumberValue")
	buildGui()
	tweenValue.Changed:Connect(function(value: number)
		moneyLabel.Text = Format.money(value)
	end)
end

function HudController.start()
	player:GetAttributeChangedSignal("Money"):Connect(onMoneyAttributeChanged)
	onMoneyAttributeChanged()
	rewardButton.Activated:Connect(onRewardClicked)

	local notify = Net.event(Net.Names.Notify)
	notify.OnClientEvent:Connect(function(message: any)
		if type(message) == "string" then
			showToast(message)
		end
	end)
end

return HudController
