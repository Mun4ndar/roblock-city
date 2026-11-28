--!strict
-- CityEventConfig: acara kota terjadwal. Tiap INTERVAL detik (mengikuti jam, sama di semua server)
-- satu acara dibuka selama DURATION detik di satu tempat. Pemain yang datang dan bertahan
-- STAY_SECONDS detik di dalam RADIUS mendapat hadiah; hadiah lebih besar kalau datang ramai-ramai.
-- Tujuannya mengumpulkan pemain di satu titik supaya server kecil terasa hidup.
-- Menambah acara = menambah satu baris di EVENTS (place = id di DestinationConfig).

local HttpService = game:GetService("HttpService")
local Workspace = game:GetService("Workspace")

local DestinationConfig = require(script.Parent:WaitForChild("DestinationConfig"))

local CityEventConfig = {}

export type EventDef = {
	id: string,
	icon: string,
	name: string,
	place: string, -- id tujuan di DestinationConfig
	reward: number,
}

-- Keadaan yang disiarkan server (atribut Workspace "CityEvent", JSON).
export type View = {
	id: string, -- acara yang berlangsung, "" = tidak ada
	endsAt: number, -- os.time() acara selesai (0 kalau tidak ada)
	nextId: string, -- acara berikutnya
	nextAt: number, -- os.time() acara berikutnya dimulai
}

CityEventConfig.ATTR = "CityEvent"
CityEventConfig.INTERVAL = 20 * 60
CityEventConfig.DURATION = 7 * 60
CityEventConfig.WARN_SECONDS = 2 * 60 -- pengumuman "sebentar lagi"
CityEventConfig.RADIUS = 70
CityEventConfig.STAY_SECONDS = 45
CityEventConfig.CROWD_BONUS = 0.5 -- tambahan hadiah kalau ada pemain lain yang ikut hadir

CityEventConfig.EVENTS = {
	{
		id = "senam",
		icon = "🤸",
		name = "Senam Bareng di Taman Kota",
		place = "tamanKota",
		reward = 200,
	},
	{
		id = "balai",
		icon = "🏛️",
		name = "Kumpul Warga di Balai Kota",
		place = "balaiKota",
		reward = 200,
	},
	{
		id = "panggung",
		icon = "🎤",
		name = "Nonton Bareng di Panggung Konser",
		place = "panggungKonser",
		reward = 200,
	},
	{
		id = "piknik",
		icon = "🧺",
		name = "Piknik di Taman Bermain",
		place = "tamanBermain",
		reward = 200,
	},
	{
		id = "pantai",
		icon = "🏖️",
		name = "Pesta Pantai di Dermaga",
		place = "dermaga",
		reward = 250,
	},
	{
		id = "mall",
		icon = "🛍️",
		name = "Jalan-jalan Bareng di ROBLOCK Mall",
		place = "mall",
		reward = 200,
	},
	{
		id = "sekolah",
		icon = "🏫",
		name = "Upacara di Lapangan Sekolah",
		place = "lapanganSekolah",
		reward = 200,
	},
	{
		id = "kemah",
		icon = "🔥",
		name = "Api Unggun di Perkemahan",
		place = "perkemahan",
		reward = 250,
	},
} :: { EventDef }

function CityEventConfig.get(id: any): EventDef?
	for _, def in CityEventConfig.EVENTS do
		if def.id == id then
			return def
		end
	end
	return nil
end

-- Nomor giliran acara pada waktu tertentu dan acara yang jatuh di giliran itu.
function CityEventConfig.slot(unixTime: number): number
	return math.floor(unixTime / CityEventConfig.INTERVAL)
end

function CityEventConfig.forSlot(slot: number): EventDef
	return CityEventConfig.EVENTS[slot % #CityEventConfig.EVENTS + 1]
end

function CityEventConfig.position(def: EventDef): Vector3?
	local destination: any = DestinationConfig.get(def.place)
	return if destination then destination.position else nil
end

-- Membaca siaran server. nil = belum ada.
function CityEventConfig.read(): View?
	local raw = Workspace:GetAttribute(CityEventConfig.ATTR)
	if type(raw) ~= "string" then
		return nil
	end
	local ok, decoded = pcall(HttpService.JSONDecode, HttpService, raw)
	if ok and type(decoded) == "table" and type(decoded.nextAt) == "number" then
		return decoded :: any
	end
	return nil
end

return CityEventConfig
