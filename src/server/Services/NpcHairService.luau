--!strict
--[[
	NpcHairService: rambut NPC memakai aksesori rambut asli katalog Roblox (gratis, buatan Roblox), bukan
	bola/balok Part. Semua layanan NPC tetap membuat rambut Part seperti biasa; layanan ini menggantinya:
	  * Part rambut (Rambut, Poni, Sanggul, RambutPanjang, RambutBelakang, Kuncir, Kepang, Jambul, atau "Hiasan"
	    non-silinder yang dilas ke kepala) dihapus, lalu satu Accessory rambut dipasang lewat Humanoid:AddAccessory.
	  * NPC bertopi/helm/peci/kerudung: rambut Part dihapus saja, tutup kepalanya tetap.
	  * Pilihan rambut tetap per nama NPC (hash), daftar pria/wanita di HAIR_MEN / HAIR_WOMEN.
	Templat aksesori diambil sekali per id lewat Players:CreateHumanoidModelFromDescription (HairAccessory),
	disimpan di ServerStorage.RambutNpc. Model dengan atribut "RambutAsli" sudah diproses; "TanpaRambutAsli" = lewati.
]]

local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local NpcHairService = {}

-- Rambut klasik buatan Roblox (harga 0, dicek lewat MarketplaceService 2026-12-02).
local HAIR_MEN = {
	376548738, -- Brown Charmer Hair
	63690008, -- Pal Hair
	62234425, -- Brown Hair
}
local HAIR_WOMEN = {
	451220849, -- Lavender Updo
	2956239660, -- Belle Of Belfast Long Red Hair
	48474294, -- ROBLOX Girl Hair
	62724852, -- Chestnut Bun
}

local HAIR_NAMES: { [string]: boolean } = {
	Rambut = true,
	Poni = true,
	Sanggul = true,
	RambutPanjang = true,
	RambutBelakang = true,
	Kuncir = true,
	Kepang = true,
	Jambul = true,
}
-- topi balok (kotak) yang ikut dibuang dan diganti rambut asli
local BOX_CAPS: { [string]: boolean } = {
	Topi = true,
	LidahTopi = true,
	TopiLidah = true,
	TopiPutih = true,
	TopiPita = true,
}
local WOMAN_PARTS = { "Sanggul", "RambutPanjang", "RambutBelakang", "Kuncir", "Kepang" }
local COVER_WORDS =
	{ "Topi", "Kasket", "Helm", "Peci", "Caping", "Kerudung", "Hijab", "Jilbab", "Mukena" }

local templates: { [number]: Accessory } = {}
local loading: { [number]: boolean } = {}
local store: Folder? = nil

local function hash(text: string): number
	local h = 7
	for i = 1, #text do
		h = (h * 31 + string.byte(text, i)) % 100003
	end
	return h
end

local function loadHair(id: number): Accessory?
	if templates[id] then
		return templates[id]
	end
	if loading[id] then
		while loading[id] do
			task.wait(0.2)
		end
		return templates[id]
	end
	loading[id] = true
	local description = Instance.new("HumanoidDescription")
	description.HairAccessory = tostring(id)
	local ok, rig = pcall(function(): Model
		return Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R6)
	end)
	if ok and typeof(rig) == "Instance" then
		local accessory = rig:FindFirstChildOfClass("Accessory")
		if accessory and store then
			accessory.Parent = store
			for _, d in accessory:GetDescendants() do
				if d:IsA("BasePart") then
					d.CanCollide = false
					d.CanTouch = false
					d.CanQuery = false
					d.CastShadow = false
					d.Massless = true
				end
			end
			templates[id] = accessory
		end
		rig:Destroy()
	else
		warn("[NpcHair] gagal memuat rambut " .. id .. ": " .. tostring(rig))
	end
	loading[id] = nil
	return templates[id]
end

local function weldedToHead(part: BasePart, head: BasePart): boolean
	for _, d in part:GetChildren() do
		if (d:IsA("WeldConstraint") or d:IsA("Weld")) and (d.Part0 == head or d.Part1 == head) then
			return true
		end
	end
	for _, d in head:GetChildren() do
		if (d:IsA("WeldConstraint") or d:IsA("Weld")) and (d.Part0 == part or d.Part1 == part) then
			return true
		end
	end
	return false
end

local function isBoxCap(part: BasePart): boolean
	return BOX_CAPS[part.Name] == true and part:IsA("Part") and part.Shape == Enum.PartType.Block
end

local function hasCover(model: Model): boolean
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and not isBoxCap(d) then
			for _, word in COVER_WORDS do
				if string.find(d.Name, word, 1, true) then
					return true
				end
			end
		end
	end
	return false
end

local function isWoman(model: Model): boolean
	local kelamin = model:GetAttribute("Kelamin")
	if kelamin == "P" then
		return true
	elseif kelamin == "L" then
		return false
	end
	for _, name in WOMAN_PARTS do
		if model:FindFirstChild(name, true) then
			return true
		end
	end
	local n = model.Name
	return string.sub(n, 1, 2) == "Bu"
		or string.sub(n, 1, 4) == "Mbak"
		or string.sub(n, 1, 5) == "Nenek"
		or string.sub(n, 1, 3) == "Ibu"
end

local function consider(model: Instance)
	if not model:IsA("Model") or model:GetAttribute("RambutAsli") ~= nil then
		return
	end
	if model:GetAttribute("TanpaRambutAsli") == true then
		return
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid == nil or Players:GetPlayerFromCharacter(model) then
		return
	end
	local head = model:FindFirstChild("Head")
	if head == nil or not head:IsA("BasePart") then
		return
	end
	-- sudah punya aksesori rambut (avatar modern/templat) atau bertutup kepala: biarkan
	for _, child in model:GetChildren() do
		if child:IsA("Accessory") then
			model:SetAttribute("RambutAsli", false)
			return
		end
	end
	local hairParts: { BasePart } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d ~= head then
			local named = HAIR_NAMES[d.Name] == true
			local decoration = d.Name == "Hiasan"
				and d:IsA("Part")
				and d.Shape ~= Enum.PartType.Cylinder
				and d.Position.Y > head.Position.Y - 0.2
			if (named or decoration or isBoxCap(d)) and weldedToHead(d, head) then
				table.insert(hairParts, d)
			end
		end
	end
	if #hairParts == 0 then
		return
	end
	if hasCover(model) then
		-- bertopi/helm/kerudung: rambut Part (bola/balok) cukup dihapus, tutup kepala tetap
		model:SetAttribute("RambutAsli", false)
		for _, part in hairParts do
			part:Destroy()
		end
		return
	end
	local woman = isWoman(model)
	model:SetAttribute("RambutAsli", true)
	local list = if woman then HAIR_WOMEN else HAIR_MEN
	local id = list[hash(model.Name) % #list + 1]
	task.spawn(function()
		local template = loadHair(id)
		if template == nil or model.Parent == nil or humanoid.Parent == nil then
			return
		end
		for _, part in hairParts do
			part:Destroy()
		end
		local accessory = template:Clone()
		humanoid:AddAccessory(accessory)
	end)
end

function NpcHairService.init()
	local folder = ServerStorage:FindFirstChild("RambutNpc") or Instance.new("Folder")
	folder.Name = "RambutNpc"
	folder.Parent = ServerStorage
	store = folder :: Folder
end

function NpcHairService.start()
	-- muat semua templat di awal (sekali per id) supaya NPC tidak menunggu
	task.spawn(function()
		for _, id in HAIR_MEN do
			loadHair(id)
		end
		for _, id in HAIR_WOMEN do
			loadHair(id)
		end
	end)
	local function scan()
		for _, d in Workspace:GetDescendants() do
			if d:IsA("Humanoid") and d.Parent then
				consider(d.Parent)
			end
		end
	end
	task.spawn(scan)
	Workspace.DescendantAdded:Connect(function(d)
		if d:IsA("Humanoid") then
			-- builder masih menambah rambut/topi Part: tunggu sebentar
			task.delay(0.8, function()
				if d.Parent then
					consider(d.Parent)
				end
			end)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(30)
			scan()
		end
	end)
end

return NpcHairService
