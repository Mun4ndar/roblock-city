--!strict
-- HouseExtrasController: layar pemain digelapkan saat berada di rumahnya sendiri yang lampunya dimatikan
-- (server memberi atribut Player "RumahGelap"; lihat HouseExtrasService). Hanya tampilan.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local HouseExtras = require(Shared:WaitForChild("HouseExtras"))

local HouseExtrasController = {}

local DARK_BRIGHTNESS = -0.1
local DARK_SATURATION = -0.2
local FADE = TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local effect: ColorCorrectionEffect? = nil

local function apply()
	local dark = Players.LocalPlayer:GetAttribute(HouseExtras.ATTR_DARK) == true
	if effect == nil then
		if not dark then
			return
		end
		local created = Instance.new("ColorCorrectionEffect")
		created.Name = "RumahGelap"
		created.Parent = Lighting
		effect = created
	end
	local current = effect
	if current == nil then
		return
	end
	TweenService:Create(current, FADE, {
		Brightness = if dark then DARK_BRIGHTNESS else 0,
		Saturation = if dark then DARK_SATURATION else 0,
	}):Play()
end

function HouseExtrasController.start()
	local player = Players.LocalPlayer
	player:GetAttributeChangedSignal(HouseExtras.ATTR_DARK):Connect(apply)
	apply()
end

return HouseExtrasController
