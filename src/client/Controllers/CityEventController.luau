--!strict
-- CityEventController: app HP "Acara Kota". Membaca siaran server (atribut Workspace "CityEvent")
-- lalu menyalakan GPS ke tempat acara yang sedang berlangsung, atau memberi tahu acara berikutnya.
-- Kehadiran dan hadiah dihitung server (CityEventService); di sini hanya petunjuk.

local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local CityEventConfig = require(Shared:WaitForChild("CityEventConfig"))

local HudController = require(script.Parent:WaitForChild("HudController"))
local NavController = require(script.Parent:WaitForChild("NavController"))
local PhoneController = require(script.Parent:WaitForChild("PhoneController"))

local CityEventController = {}

local function minutesUntil(unixTime: number): number
	return math.max(1, math.ceil((unixTime - Workspace:GetServerTimeNow()) / 60))
end

local function open()
	local view = CityEventConfig.read()
	if view == nil then
		HudController.toast("Jadwal acara kota masih dimuat...")
		return
	end
	local active = CityEventConfig.get(view.id)
	if active then
		local position = CityEventConfig.position(active)
		if position then
			NavController.setDestination(active.name, active.icon, position)
		end
		HudController.toast(
			`{active.icon} {active.name} sedang berlangsung, sisa {minutesUntil(view.endsAt)} menit. Ikuti panah GPS!`
		)
		return
	end
	local upcoming = CityEventConfig.get(view.nextId)
	if upcoming then
		HudController.toast(
			`{upcoming.icon} Acara berikutnya: {upcoming.name}, mulai {minutesUntil(view.nextAt)} menit lagi.`
		)
	end
end

function CityEventController.init() end

function CityEventController.start()
	PhoneController.addApp("📅", "Acara Kota", open)
end

return CityEventController
