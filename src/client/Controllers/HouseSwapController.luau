--!strict
--[[
	HouseSwapController: pergantian kulit rumah saat upgrade Lantai Dua tanpa rumah kosong.
	Server (HouseService.applyStory) menaruh kulit baru (tag KulitBaru) di samping kulit lama (tag
	KulitLama) beberapa detik. Di sini kulit baru disembunyikan sampai mesh-nya selesai dimuat, lalu
	keduanya ditukar sekaligus. Kulit lama dilepas server setelahnya.
]]

local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local HouseConfig = require(Shared:WaitForChild("HouseConfig"))

local HouseSwapController = {}

local GATHER = 0.3 -- detik menunggu semua bagian kulit baru sampai di client
local MAX_WAIT = HouseConfig.STORY_HOLD - 5 -- jaringan macet: tetap ditukar sebelum kulit lama dilepas

local NEW_TAG = HouseConfig.STORY_NEW_TAG
local OLD_TAG = HouseConfig.STORY_OLD_TAG

local running: { [Instance]: boolean } = {}

local function tagged(model: Instance, tag: string): { BasePart }
	local parts: { BasePart } = {}
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") and child:HasTag(tag) then
			table.insert(parts, child)
		end
	end
	return parts
end

local function setHidden(parts: { BasePart }, hidden: boolean)
	for _, part in parts do
		part.LocalTransparencyModifier = if hidden then 1 else 0
	end
end

local function swap(model: Instance)
	task.wait(GATHER)
	local new = tagged(model, NEW_TAG)
	local loaded = false
	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync(new :: { any })
		end)
		loaded = true
	end)
	local started = os.clock()
	while not loaded and os.clock() - started < MAX_WAIT do
		task.wait(0.1)
	end
	running[model] = nil
	setHidden(tagged(model, NEW_TAG), false)
	setHidden(new, false)
	setHidden(tagged(model, OLD_TAG), true)
end

local function onNew(part: Instance)
	local model = part.Parent
	if model == nil or not part:IsA("BasePart") then
		return
	end
	local old = tagged(model, OLD_TAG)
	if #old == 0 then
		return -- kulit lama sudah dilepas: langsung tampil
	end
	part.LocalTransparencyModifier = 1
	if running[model] then
		return
	end
	running[model] = true
	setHidden(old, false)
	task.spawn(swap, model)
end

function HouseSwapController.start()
	CollectionService:GetInstanceAddedSignal(NEW_TAG):Connect(onNew)
	-- tag dilepas server = pergantian selesai atau dibatalkan: tidak ada bagian yang boleh tetap tersembunyi
	for _, tag in { NEW_TAG, OLD_TAG } do
		CollectionService:GetInstanceRemovedSignal(tag):Connect(function(part: Instance)
			if part:IsA("BasePart") then
				part.LocalTransparencyModifier = 0
			end
		end)
	end
	for _, part in CollectionService:GetTagged(NEW_TAG) do
		onNew(part)
	end
end

return HouseSwapController
