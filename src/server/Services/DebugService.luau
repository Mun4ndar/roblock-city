--!strict
-- DebugService: alat uji, HANYA aktif di Roblox Studio (tidak pernah di server asli).
-- Membuat BindableFunction ServerStorage.Debug yang hanya bisa dipanggil dari
-- sisi server (command bar / alat uji), tidak ada remote ke client.
--   Debug:Invoke("money", player, jumlah)   -- tambah (+) atau kurangi (-) uang
--   Debug:Invoke("event", "natal")          -- paksa event ("" = kembali ke tanggal asli)
--   Debug:Invoke("clock", jam)             -- setel jam dunia (0-24)
--   Debug:Invoke("pemula", player, detik)   -- ulangi Misi Pemula dari awal; detik = waktu main (opsional)
--   Debug:Invoke("costume", player, "naga_api") -- pakai costume tanpa membeli (uji tampilan)
--   Debug:Invoke("snapshot", player) / ("restore", player) -- simpan lalu kembalikan uang + kendaraan (uji bengkel)
--   Debug:Invoke("clear", player, "business") -- kosongkan satu bagian data (terisi ulang saat masuk lagi)

local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local DataService = require(script.Parent:WaitForChild("DataService"))
local EconomyService = require(script.Parent:WaitForChild("EconomyService"))
local TimeService = require(script.Parent:WaitForChild("TimeService"))
local ShopService = require(script.Parent:WaitForChild("ShopService"))
local RetentionService = require(script.Parent:WaitForChild("RetentionService"))
local OnboardingService = require(script.Parent:WaitForChild("OnboardingService"))
local UniformService = require(script.Parent:WaitForChild("UniformService"))
local HouseService = require(script.Parent:WaitForChild("HouseService"))

local DebugService = {}

-- Uji aman di profil asli pemain: snapshot menyimpan uang + kendaraan, restore mengembalikannya.
local snapshots: { [Player]: { money: number, vehicles: any } } = {}

local function deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for k, v in value do
		copy[k] = deepCopy(v)
	end
	return copy
end

local function handleSnapshot(command: any, a: any): any
	if typeof(a) ~= "Instance" or not a:IsA("Player") then
		return nil
	end
	local data: any = DataService.getData(a)
	if data == nil then
		return false
	end
	if command == "snapshot" then
		snapshots[a] = { money = data.money, vehicles = deepCopy(data.vehicles) }
		return true
	elseif command == "restore" then
		local s = snapshots[a]
		if s == nil then
			return false
		end
		data.vehicles = deepCopy(s.vehicles)
		local diff = s.money - data.money
		if diff > 0 then
			EconomyService.addMoney(a, diff, "debug")
		elseif diff < 0 then
			EconomyService.trySpend(a, -diff, "debug")
		end
		return true
	end
	return nil
end

local function handle(command: any, a: any, b: any, c: any): any
	if command == "snapshot" or command == "restore" then
		return handleSnapshot(command, a)
	end
	if
		command == "money"
		and typeof(a) == "Instance"
		and a:IsA("Player")
		and type(b) == "number"
	then
		if b > 0 then
			return EconomyService.addMoney(a, math.floor(b), "debug")
		elseif b < 0 then
			return EconomyService.trySpend(a, math.floor(-b), "debug")
		end
		return false
	elseif
		command == "misi"
		and typeof(a) == "Instance"
		and a:IsA("Player")
		and type(b) == "string"
	then
		-- Debug:Invoke("misi", player, "together", 5): tambah kemajuan penghitung misi (uji misi sosial)
		RetentionService.debugProgress(a, b, if type(c) == "number" then c else 1)
		return true
	elseif
		command == "costume"
		and typeof(a) == "Instance"
		and a:IsA("Player")
		and type(b) == "string"
	then
		local data: any = DataService.getData(a)
		if data == nil then
			return false
		end
		local fashion: any = data.fashion
		if type(fashion) ~= "table" or type(fashion.owned) ~= "table" then
			fashion = { owned = {}, active = "" }
			data.fashion = fashion
		end
		fashion.owned[b] = true
		fashion.active = b
		a:SetAttribute(
			"Fashion",
			game:GetService("HttpService"):JSONEncode({ owned = fashion.owned, active = b })
		)
		UniformService.refresh(a)
		return true
	elseif
		command == "receipt"
		and typeof(a) == "Instance"
		and a:IsA("Player")
		and type(b) == "number"
	then
		-- Tiru tanda terima Developer Product (tanpa Robux). c = PurchaseId (opsional, untuk uji idempotensi).
		local info = {
			PlayerId = a.UserId,
			PurchaseId = if type(c) == "string"
				then c
				else game:GetService("HttpService"):GenerateGUID(false),
			ProductId = b,
			CurrencySpent = 0,
			CurrencyType = Enum.CurrencyType.Robux,
			PlaceIdWherePurchased = game.PlaceId,
		}
		return tostring(ShopService.processReceipt(info))
	elseif
		command == "revoke"
		and typeof(a) == "Instance"
		and a:IsA("Player")
		and type(b) == "string"
	then
		-- Cabut barang uji (costume atau gadget) dari data pemain, dan kosongkan costume aktif.
		local data: any = DataService.getData(a)
		if data == nil then
			return false
		end
		if type(data.fashion) == "table" and type(data.fashion.owned) == "table" then
			data.fashion.owned[b] = nil
			if data.fashion.active == b then
				data.fashion.active = ""
			end
			a:SetAttribute(
				"Fashion",
				game:GetService("HttpService")
					:JSONEncode({ owned = data.fashion.owned, active = data.fashion.active })
			)
			UniformService.refresh(a)
		end
		if type(data.gadgets) == "table" and type(data.gadgets.owned) == "table" then
			data.gadgets.owned[b] = nil
		end
		return true
	elseif command == "acara" then
		-- Debug:Invoke("acara", "senam"): mulai acara kota sekarang; tanpa id = kembali ke jadwal
		local CityEventService = require(script.Parent:WaitForChild("CityEventService")) :: any
		return CityEventService.debugForce(if type(a) == "string" then a else nil)
	elseif command == "pemula" and typeof(a) == "Instance" and a:IsA("Player") then
		return OnboardingService.debugReset(a, if type(b) == "number" then b else nil)
	elseif command == "event" and type(a) == "string" then
		RetentionService.forceEvent(a)
		return true
	elseif
		command == "rumahlevel"
		and typeof(a) == "Instance"
		and a:IsA("Player")
		and type(b) == "number"
	then
		return HouseService.debugSetLevel(a, b)
	elseif command == "clock" and type(a) == "number" then
		TimeService.setClock(a)
		return true
	elseif
		command == "clear"
		and typeof(a) == "Instance"
		and a:IsA("Player")
		and type(b) == "string"
		and b ~= "money"
		and b ~= "version"
	then
		local data: any = DataService.getData(a)
		if data == nil or data[b] == nil then
			return false
		end
		data[b] = nil
		return true
	end
	return "perintah tidak dikenal"
end

function DebugService.init()
	if not RunService:IsStudio() then
		return
	end
	local bindable = Instance.new("BindableFunction")
	bindable.Name = "Debug"
	bindable.OnInvoke = handle
	bindable.Parent = ServerStorage
end

return DebugService
