--!strict
-- CityEventService: acara kota terjadwal (lihat CityEventConfig).
--   * jadwal mengikuti jam (os.time), jadi semua server membuka acara yang sama di waktu yang sama
--   * server menyiarkan keadaan lewat atribut Workspace "CityEvent" dan mengumumkan lewat Notify
--   * pemain yang bertahan STAY_SECONDS di tempat acara mendapat hadiah, sekali per acara
--     (giliran terakhir yang dibayar tersimpan di PlayerData.cityEventSlot, jadi keluar-masuk
--     tidak bisa mengulang hadiah)
-- Client tidak mengirim apa pun: kehadiran dihitung dari posisi karakter di server.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Format = require(Shared:WaitForChild("Format"))
local CityEventConfig = require(Shared:WaitForChild("CityEventConfig"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local EconomyService = require(script.Parent:WaitForChild("EconomyService"))

local CityEventService = {}

local TICK_SECONDS = 5

local attendedEvent = Instance.new("BindableEvent")
-- Terpicu (player, idAcara) saat pemain menerima hadiah hadir.
CityEventService.Attended = attendedEvent.Event

local stay: { [Player]: number } = {} -- detik hadir di acara yang sedang berlangsung
local announcedStart = -1 -- giliran yang pembukaannya sudah diumumkan
local announcedSoon = -1 -- giliran yang "sebentar lagi"-nya sudah diumumkan
local forcedSlot: number? = nil -- alat uji: paksa giliran tertentu berlangsung sekarang

local function announce(message: string)
	for _, player in Players:GetPlayers() do
		EconomyService.notify(player, message)
	end
end

local function minutes(seconds: number): number
	return math.max(1, math.floor(seconds / 60 + 0.5))
end

-- Giliran yang berlangsung sekarang (atau nil) dan waktu selesainya.
local function current(now: number): (number?, number)
	if forcedSlot ~= nil then
		return forcedSlot, now + CityEventConfig.DURATION
	end
	local slot = CityEventConfig.slot(now)
	local endsAt = slot * CityEventConfig.INTERVAL + CityEventConfig.DURATION
	if now < endsAt then
		return slot, endsAt
	end
	return nil, 0
end

local function publish(now: number)
	local slot, endsAt = current(now)
	local nextSlot = CityEventConfig.slot(now) + 1
	local view: CityEventConfig.View = {
		id = if slot then CityEventConfig.forSlot(slot).id else "",
		endsAt = endsAt,
		nextId = CityEventConfig.forSlot(nextSlot).id,
		nextAt = nextSlot * CityEventConfig.INTERVAL,
	}
	local encoded = HttpService:JSONEncode(view)
	if Workspace:GetAttribute(CityEventConfig.ATTR) ~= encoded then
		Workspace:SetAttribute(CityEventConfig.ATTR, encoded)
	end
end

local function rootPosition(player: Player): Vector3?
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root.Position
	end
	return nil
end

local function reward(player: Player, def: CityEventConfig.EventDef, slot: number, crowd: boolean)
	local data: any = DataService.getData(player)
	if data == nil or data.cityEventSlot == slot then
		return
	end
	local amount = def.reward
	if crowd then
		amount = math.floor(amount * (1 + CityEventConfig.CROWD_BONUS))
	end
	if not EconomyService.addMoney(player, amount, "acara:" .. def.id) then
		return
	end
	data.cityEventSlot = slot
	EconomyService.notify(
		player,
		if crowd
			then `Terima kasih sudah hadir ramai-ramai! Hadiah acara {Format.money(amount)}.`
			else `Terima kasih sudah hadir! Hadiah acara {Format.money(amount)}.`
	)
	attendedEvent:Fire(player, def.id)
end

local function step(now: number)
	local slot = current(now)
	local clockSlot = CityEventConfig.slot(now)

	-- Pengumuman "sebentar lagi" untuk giliran berikutnya.
	local untilNext = (clockSlot + 1) * CityEventConfig.INTERVAL - now
	if untilNext <= CityEventConfig.WARN_SECONDS and announcedSoon ~= clockSlot + 1 then
		announcedSoon = clockSlot + 1
		local def = CityEventConfig.forSlot(clockSlot + 1)
		announce(`{def.icon} Acara kota {minutes(untilNext)} menit lagi: {def.name}. Siap-siap ya!`)
	end

	if slot == nil then
		if next(stay) ~= nil then
			table.clear(stay)
		end
		publish(now)
		return
	end

	local def = CityEventConfig.forSlot(slot)
	local position = CityEventConfig.position(def)
	if announcedStart ~= slot then
		announcedStart = slot
		table.clear(stay)
		announce(
			`{def.icon} Acara kota dimulai: {def.name}! Datang sekarang, hadiah {Format.money(
				def.reward
			)}. Buka HP > Acara Kota untuk petunjuk jalan.`
		)
	end
	publish(now)
	if position == nil then
		return
	end

	local present: { Player } = {}
	for _, player in Players:GetPlayers() do
		local at = rootPosition(player)
		local flat = if at then Vector3.new(at.X - position.X, 0, at.Z - position.Z) else nil
		if flat and flat.Magnitude <= CityEventConfig.RADIUS and DataService.getData(player) then
			table.insert(present, player)
			stay[player] = (stay[player] or 0) + TICK_SECONDS
		else
			stay[player] = nil
		end
	end
	for _, player in present do
		if (stay[player] or 0) >= CityEventConfig.STAY_SECONDS then
			reward(player, def, slot, #present >= 2)
		end
	end
end

-- Dipakai DebugService (hanya Studio): mulai acara sekarang juga (id acara) atau kembali ke jadwal (nil).
function CityEventService.debugForce(eventId: string?): boolean
	if eventId == nil then
		forcedSlot = nil
		return true
	end
	for index, def in CityEventConfig.EVENTS do
		if def.id == eventId then
			-- Giliran buatan (negatif) supaya tidak bertabrakan dengan giliran jam yang sudah dibayar.
			forcedSlot = index - 1 - #CityEventConfig.EVENTS * math.random(1, 100000)
			announcedStart = -1
			return true
		end
	end
	return false
end

function CityEventService.init() end

function CityEventService.start()
	Players.PlayerRemoving:Connect(function(player: Player)
		stay[player] = nil
	end)
	-- Pemain yang masuk di tengah acara diberi tahu.
	DataService.ProfileLoaded:Connect(function(player: Player)
		local slot = current(os.time())
		if slot == nil then
			return
		end
		local def = CityEventConfig.forSlot(slot)
		task.delay(12, function()
			if player.Parent and current(os.time()) == slot then
				EconomyService.notify(
					player,
					`{def.icon} Sedang ada acara kota: {def.name}. Buka HP > Acara Kota untuk ikut!`
				)
			end
		end)
	end)

	while true do
		local ok, err = pcall(step, os.time())
		if not ok then
			warn("[CityEvent] step error: " .. tostring(err))
		end
		task.wait(TICK_SECONDS)
	end
end

return CityEventService
