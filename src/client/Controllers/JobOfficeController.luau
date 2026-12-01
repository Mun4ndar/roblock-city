--!strict
-- JobOfficeController: tombol di kantor pekerjaan (Pos Polisi, Kantor Kurir, Terminal Bus, Pangkalan Ojol & Angkot).
-- ProximityPrompt (dipasang map/BuildKompleks) punya atribut JobOffice = id pekerjaan; JobVehicle = true berarti
-- "ambil kendaraan dinas" (kendaraan dinas dari VehicleConfig.forJob). Semua keputusan tetap di server
-- (JobSelect dan VehicleSpawn); controller ini hanya meminta.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))
local JobConfig = require(Shared:WaitForChild("JobConfig"))
local VehicleConfig = require(Shared:WaitForChild("VehicleConfig"))

local HudController = require(script.Parent:WaitForChild("HudController"))
local JobController = require(script.Parent:WaitForChild("JobController"))

local player = Players.LocalPlayer

local JobOfficeController = {}

local busy = false

local function currentJob(): string
	local value = player:GetAttribute(JobConfig.ATTR_JOB)
	return if type(value) == "string" then value else ""
end

local function startJob(jobId: string): boolean
	local def = JobConfig.get(jobId)
	if def == nil then
		return false
	end
	if currentJob() == jobId then
		HudController.toast(`Kamu sudah bekerja sebagai {def.name}.`)
		return true
	end
	local res = JobController.selectJob(jobId)
	HudController.toast(res.message)
	return res.ok
end

local function takeVehicle(jobId: string)
	local service = VehicleConfig.forJob(jobId)
	if service == nil then
		HudController.toast("Pekerjaan ini tidak punya kendaraan dinas.")
		return
	end
	if currentJob() ~= jobId and not startJob(jobId) then
		return
	end
	local ok, res = pcall(function(): any
		return Net.func(Net.Names.VehicleSpawn):InvokeServer(service.id)
	end)
	if ok and type(res) == "table" and type(res.message) == "string" then
		HudController.toast(res.message)
	else
		HudController.toast("Gagal terhubung, coba lagi.")
	end
end

local function onPrompt(prompt: ProximityPrompt)
	local jobId = prompt:GetAttribute("JobOffice")
	if type(jobId) ~= "string" or busy then
		return
	end
	busy = true
	if prompt:GetAttribute("JobVehicle") == true then
		takeVehicle(jobId)
	else
		startJob(jobId)
	end
	busy = false
end

function JobOfficeController.init() end

function JobOfficeController.start()
	ProximityPromptService.PromptTriggered:Connect(onPrompt)
end

return JobOfficeController
