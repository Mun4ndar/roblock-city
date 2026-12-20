--!strict
-- HouseExtrasController: layar pemain digelapkan saat berada di rumahnya sendiri yang lampunya dimatikan
-- (server memberi atribut Player "RumahGelap"; lihat HouseExtrasService). Hanya tampilan.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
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

local channels = {
	{ title = "🐰 Kartun Pagi", color = Color3.fromRGB(167, 75, 117) },
	{ title = "🏙️ Kabar Kota", color = Color3.fromRGB(34, 90, 156) },
	{ title = "🐘 Dunia Hewan", color = Color3.fromRGB(27, 119, 92) },
	{ title = "🎵 Musik Anak", color = Color3.fromRGB(117, 73, 178) },
}

local function updateScreens()
	local now = workspace:GetServerTimeNow()
	for _, screen in CollectionService:GetTagged(HouseExtras.TV_TAG) do
		local gui = screen:FindFirstChildOfClass("SurfaceGui")
		local label = if gui then gui:FindFirstChildOfClass("TextLabel") else nil
		if label then
			local start = screen:GetAttribute(HouseExtras.TV_START)
			local index = if type(start) == "number"
				then math.floor(math.max(0, now - start) / HouseExtras.TV_SECONDS) % #channels + 1
				else 0
			if label:GetAttribute("Saluran") ~= index then
				label:SetAttribute("Saluran", index)
				local channel = channels[index]
				label.Text = if channel then channel.title else ""
				label.BackgroundTransparency = if channel then 0 else 1
				if channel then
					label.BackgroundColor3 = channel.color
				end
			end
		end
	end
end

function HouseExtrasController.start()
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed >= 0.2 then
			elapsed = 0
			updateScreens()
		end
	end)
	local player = Players.LocalPlayer
	player:GetAttributeChangedSignal(HouseExtras.ATTR_DARK):Connect(apply)
	apply()
end

return HouseExtrasController
