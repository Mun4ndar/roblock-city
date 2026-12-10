--!strict
-- SkinService: warna kulit karakter (kepala + lengan). Warna alami gratis untuk semua;
-- warna spesial dibeli dengan Robux (pembelian diabulkan ShopService lewat SkinService.grant).
-- Pilihan aktif disimpan di PlayerData.skins; dikirim ke client lewat atribut Player
-- "Skins". Warna diterapkan ulang setiap kali karakter muncul supaya tidak tertimpa
-- pemuatan avatar.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))
local Types = require(Shared:WaitForChild("Types"))
local SkinConfig = require(Shared:WaitForChild("SkinConfig"))

local DataService = require(script.Parent:WaitForChild("DataService"))

type Result = { ok: boolean, message: string }

local SkinService = {}

local lastCall: { [Player]: number } = {}

local function result(ok: boolean, message: string): Result
	return { ok = ok, message = message }
end

local function getSkins(data: Types.PlayerData): Types.SkinData
	local skins: any = data.skins
	if type(skins) ~= "table" or type(skins.owned) ~= "table" then
		skins = { owned = {}, active = "" }
		data.skins = skins
	end
	if type(skins.active) ~= "string" then
		skins.active = ""
	end
	return skins
end

local function publish(player: Player, skins: Types.SkinData)
	local view: SkinConfig.SkinView = { owned = skins.owned, active = skins.active }
	player:SetAttribute(SkinConfig.ATTR_PLAYER, HttpService:JSONEncode(view))
end

-- Nama part lengan untuk R6 dan R15.
local ARM_NAMES = {
	"Left Arm",
	"Right Arm",
	"LeftUpperArm",
	"LeftLowerArm",
	"LeftHand",
	"RightUpperArm",
	"RightLowerArm",
	"RightHand",
}

local function apply(player: Player)
	local data = DataService.getData(player)
	if data == nil then
		return
	end
	local skin = SkinConfig.get(getSkins(data).active)
	if skin == nil then
		return
	end
	local character = player.Character
	if character == nil then
		return
	end
	local bodyColors = character:FindFirstChildOfClass("BodyColors")
	if bodyColors then
		bodyColors.HeadColor = skin.color
		bodyColors.LeftArmColor = skin.color
		bodyColors.RightArmColor = skin.color
	end
	local head = character:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		head.Color = skin.color
	end
	for _, name in ARM_NAMES do
		local part = character:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			part.Color = skin.color
		end
	end
end

-- Dipakai ShopService saat pembelian Robux berhasil: catat kepemilikan + pakai langsung.
function SkinService.grant(player: Player, skinId: string): boolean
	local data = DataService.getData(player)
	if data == nil then
		return false
	end
	local skin = SkinConfig.get(skinId)
	if skin == nil then
		return false
	end
	local skins = getSkins(data)
	skins.owned[skin.id] = true
	skins.active = skin.id
	publish(player, skins)
	apply(player)
	return true
end

-- action: "wear"; id "" = kembali ke warna asli avatar.
local function act(player: Player, action: any, id: any): Result
	local data = DataService.getData(player)
	if data == nil then
		return result(false, "Data kamu masih dimuat...")
	end
	if action ~= "wear" then
		return result(false, "Perintah tidak dikenal.")
	end
	local skins = getSkins(data)
	if id == "" then
		skins.active = ""
		publish(player, skins)
		return result(true, "Kulit kembali ke warna asli avatarmu.")
	end
	local skin = SkinConfig.get(id)
	if skin == nil then
		return result(false, "Warna kulit tidak dikenal.")
	end
	if skin.price > 0 and not skins.owned[skin.id] then
		return result(
			false,
			"Kamu belum punya warna itu. Beli dulu di Konter Kulit ROBLOCK STORE ya."
		)
	end
	skins.active = skin.id
	publish(player, skins)
	apply(player)
	return result(true, skin.name .. " terpasang!")
end

function SkinService.init()
	Net.func(Net.Names.SkinAction).OnServerInvoke = function(player: Player, action: any, id: any)
		local now = os.clock()
		if lastCall[player] and now - lastCall[player] < 0.4 then
			return result(false, "Pelan-pelan ya, coba lagi sebentar.")
		end
		lastCall[player] = now
		local ok, value = pcall(act, player, action, id)
		if ok then
			return value
		end
		warn("[Skin] SkinAction error: " .. tostring(value))
		return result(false, "Terjadi kesalahan, coba lagi nanti.")
	end
end

function SkinService.start()
	local function onProfileLoaded(player: Player, data: Types.PlayerData)
		publish(player, getSkins(data))
	end
	DataService.ProfileLoaded:Connect(onProfileLoaded)

	local function watchPlayer(player: Player)
		player.CharacterAppearanceLoaded:Connect(function()
			apply(player)
		end)
		apply(player)
	end
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
		local data = DataService.getData(player)
		if data and player:GetAttribute(SkinConfig.ATTR_PLAYER) == nil then
			onProfileLoaded(player, data)
		end
	end
	Players.PlayerAdded:Connect(watchPlayer)
	Players.PlayerRemoving:Connect(function(player: Player)
		lastCall[player] = nil
	end)
end

return SkinService
