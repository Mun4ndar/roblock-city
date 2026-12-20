--!strict
-- Registri remote. Server membuat instance remote; client menunggu.
-- Semua nama remote dideklarasikan di sini supaya tidak ada string tersebar.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FOLDER_NAME = "Remotes"

local Net = {}

Net.Names = table.freeze({
	ClaimDailyReward = "ClaimDailyReward", -- RemoteFunction: client -> server, tanpa argumen
	KlinikMulai = "KlinikMulai", -- RemoteEvent: server -> client, (token, ikon, judul, jumlahKetuk, detik) mulai mini-game periksa
	KlinikSelesai = "KlinikSelesai",
	MaskapaiAksi = "MaskapaiAksi", -- RemoteEvent: client -> server, (aksi: string) tombol kokpit pesawat AWAN AIR -- RemoteEvent: client -> server, (token, jumlahKetuk)
	Notify = "Notify", -- RemoteEvent: server -> client, (message: string)
	VehicleBuy = "VehicleBuy", -- RemoteFunction: (vehicleId: string) -> VehicleResult
	VehicleSpawn = "VehicleSpawn", -- RemoteFunction: (vehicleId: string) -> VehicleResult
	VehicleDespawn = "VehicleDespawn", -- RemoteFunction: () -> VehicleResult
	VehicleFlip = "VehicleFlip", -- RemoteEvent: client -> server, tanpa argumen (balikkan mobil sendiri)
	VehicleMod = "VehicleMod", -- RemoteFunction: (pilihan: "paint:3" / "rim:2") -> VehicleResult (mobil yang sedang dikeluarkan)
	VehicleModPreview = "VehicleModPreview", -- RemoteFunction: ("kategori:pilihan" atau "reset") -> { ok } pratinjau tampilan tanpa biaya
	ShopPrompt = "ShopPrompt", -- RemoteFunction: (kunci produk atau "vip") -> { ok, message }; Roblox yang menampilkan jendela beli
	FashionAction = "FashionAction", -- RemoteFunction: ("buy"|"wear", outfitId) -> { ok, message }
	SkinAction = "SkinAction", -- RemoteFunction: ("wear", skinId; "" = warna asli) -> { ok, message }
	BusinessAction = "BusinessAction", -- RemoteFunction: ("buy"|"collect"|"serve") -> { ok, message }
	JobSelect = "JobSelect", -- RemoteFunction: (jobId: string, "" = berhenti) -> JobResult
	JobStep = "JobStep", -- RemoteFunction: (taskId: number, stepIndex: number) -> JobResult
	JobSkip = "JobSkip", -- RemoteFunction: () -> JobResult (minta tugas lain)
	JobTask = "JobTask", -- RemoteEvent: server -> client, (task: JobConfig.TaskView?)
	JobSync = "JobSync", -- RemoteEvent: client -> server, minta kirim ulang tugas aktif
	HouseBuy = "HouseBuy", -- RemoteFunction: (houseId: number) -> HouseResult
	HouseSell = "HouseSell", -- RemoteFunction: () -> HouseResult
	HousePaint = "HousePaint", -- RemoteFunction: (slot: string, colorIndex: number) -> HouseResult
	HouseItem = "HouseItem", -- RemoteFunction: (yardSlot: number, itemId: string, "" = kosongkan) -> HouseResult
	HouseDecor = "HouseDecor", -- RemoteFunction: (action: "buy"|"sell"|"place"|"move"|"remove", ...) -> HouseResult (tata isi rumah)
	HouseGoHome = "HouseGoHome", -- RemoteFunction: () -> HouseResult (pulang ke depan rumah)
	HouseDesign = "HouseDesign", -- RemoteFunction: (designId: string) -> HouseResult
	HouseUpgrade = "HouseUpgrade", -- RemoteFunction: () -> HouseResult (beli tingkat upgrade berikutnya)
	HouseBellCheck = "HouseBellCheck", -- RemoteFunction: (pintu) -> perlu bel?
	HouseBell = "HouseBell", -- RemoteEvent: kartu (nomor, nama), jawaban (nomor, izinkan)
	HouseLock = "HouseLock", -- RemoteFunction: (locked: boolean) -> HouseResult (kunci/buka rumah)
	MissionClaim = "MissionClaim", -- RemoteFunction: (missionId: string) -> { ok, message }
	FarmBuySeed = "FarmBuySeed", -- RemoteFunction: (cropId: string) -> { ok, message } (beli 1 bibit)
	FarmPlant = "FarmPlant", -- RemoteFunction: (plotIndex: number, cropId: string) -> { ok, message }
	FarmHarvest = "FarmHarvest", -- RemoteFunction: (plotIndex: number) -> { ok, message }
	RetentionAction = "RetentionAction", -- RemoteFunction: ("streak"|"mission"|"buy", id) -> { ok, message }
	OnboardingAction = "OnboardingAction", -- RemoteFunction: ("teleport", idTempat) -> { ok, message }
	HotelLiftMenu = "HotelLiftMenu", -- RemoteEvent: server -> client, (lampuSekarang: number) buka pemilih lantai lift
	HotelLiftGo = "HotelLiftGo", -- RemoteEvent: client -> server, (lantai: number 1..8; 1 = lobi)
	HotelWake = "HotelWake", -- RemoteEvent: client -> server, tanpa argumen (bangun dari kasur hotel)
	MasjidAction = "MasjidAction", -- RemoteEvent: client -> server, ("leave") berhenti ikut sholat berjamaah
	SetLanguage = "SetLanguage", -- RemoteEvent: client -> server, ("id"|"en")
	FarmSell = "FarmSell", -- RemoteFunction: () -> { ok, message } (jual semua hasil panen)
})

local function getFolder(): Folder
	if RunService:IsServer() then
		local existing = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
		if existing and existing:IsA("Folder") then
			return existing
		end
		local folder = Instance.new("Folder")
		folder.Name = FOLDER_NAME
		folder.Parent = ReplicatedStorage
		return folder
	end
	return ReplicatedStorage:WaitForChild(FOLDER_NAME) :: Folder
end

local function getOrCreate(name: string, className: string): Instance
	local folder = getFolder()
	if RunService:IsServer() then
		local existing = folder:FindFirstChild(name)
		if existing then
			return existing
		end
		local remote = Instance.new(className)
		remote.Name = name
		remote.Parent = folder
		return remote
	end
	return folder:WaitForChild(name)
end

function Net.event(name: string): RemoteEvent
	return getOrCreate(name, "RemoteEvent") :: RemoteEvent
end

function Net.func(name: string): RemoteFunction
	return getOrCreate(name, "RemoteFunction") :: RemoteFunction
end

return Net
