--!strict
-- UiFeedbackController: umpan balik untuk SEMUA tombol UI tanpa mengubah tampilannya.
--   * suara klik pendek (suara bawaan Roblox, tanpa aset berlisensi tambahan)
--   * tombol mengecil sedikit saat ditekan (UIScale sementara, hanya saat ditahan)
--   * getar ringan (haptic UIClick) di HP/gamepad yang mendukung
-- Tombol boleh dikecualikan dengan atribut "TanpaUmpanBalik" = true.
-- UiFeedbackController.sound("sukses" | "gagal" | "klik") dipakai toast HUD.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer

local UiFeedbackController = {}

local SOUNDS = {
	klik = { id = "rbxasset://sounds/switch.wav", volume = 0.35, speed = 1 },
	sukses = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.4, speed = 1.1 },
	gagal = { id = "rbxasset://sounds/switch3.wav", volume = 0.45, speed = 0.7 },
}
local SKIP_ROOTS =
	{ TouchGui = true, ControlGui = true, Chat = true, BubbleChat = true, Freecam = true }
local PRESS_SCALE = 0.95

local soundFolder: Folder? = nil
local hapticEffect: Instance? = nil
local lastClick = 0

local function getSound(kind: string): Sound?
	local folder = soundFolder
	if folder == nil then
		return nil
	end
	local sound = folder:FindFirstChild(kind)
	return if sound and sound:IsA("Sound") then sound else nil
end

function UiFeedbackController.sound(kind: string)
	local sound = getSound(kind)
	if sound then
		sound.TimePosition = 0
		sound:Play()
	end
end

local function haptic()
	local effect = hapticEffect
	if effect and UserInputService.TouchEnabled then
		pcall(function()
			(effect :: any):Play()
		end)
	end
end

local function hook(button: GuiButton)
	if button:GetAttribute("TanpaUmpanBalik") or button:GetAttribute("UmpanBalikTerpasang") then
		return
	end
	button:SetAttribute("UmpanBalikTerpasang", true)
	button.Activated:Connect(function()
		local now = os.clock()
		if now - lastClick > 0.06 then
			lastClick = now
			UiFeedbackController.sound("klik")
			haptic()
		end
	end)
	-- animasi tekan hanya bila tombol belum punya UIScale sendiri (skala HUD)
	if button:FindFirstChildOfClass("UIScale") then
		return
	end
	local scale: UIScale? = nil
	local function press(down: boolean)
		if scale == nil then
			if button:FindFirstChildOfClass("UIScale") then
				return
			end
			local created = Instance.new("UIScale")
			created.Name = "Tekan"
			created.Parent = button
			scale = created
		end
		local target = if down then PRESS_SCALE else 1
		TweenService:Create(
			scale :: UIScale,
			TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Scale = target }
		):Play()
	end
	button.InputBegan:Connect(function(input: InputObject)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			press(true)
		end
	end)
	button.InputEnded:Connect(function(input: InputObject)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			press(false)
		end
	end)
end

local function consider(instance: Instance)
	if not instance:IsA("GuiButton") then
		return
	end
	local root = instance:FindFirstAncestorOfClass("ScreenGui")
	if root == nil or SKIP_ROOTS[root.Name] then
		return
	end
	hook(instance)
end

function UiFeedbackController.init() end

function UiFeedbackController.start()
	local playerGui = player:WaitForChild("PlayerGui")

	local folder = Instance.new("Folder")
	folder.Name = "SuaraUi"
	for kind, spec in SOUNDS do
		local sound = Instance.new("Sound")
		sound.Name = kind
		sound.SoundId = spec.id
		sound.Volume = spec.volume
		sound.PlaybackSpeed = spec.speed
		sound.Parent = folder
	end
	folder.Parent = playerGui
	soundFolder = folder

	local ok, effect = pcall(function()
		local e: any = Instance.new("HapticEffect")
		e.Type = Enum.HapticEffectType.UIClick
		e.Parent = playerGui
		return e
	end)
	if ok then
		hapticEffect = effect :: Instance
	end

	for _, descendant in playerGui:GetDescendants() do
		consider(descendant)
	end
	playerGui.DescendantAdded:Connect(function(descendant: Instance)
		task.defer(consider, descendant)
	end)
end

return UiFeedbackController
