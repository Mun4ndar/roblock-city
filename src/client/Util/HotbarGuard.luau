--!strict
-- HotbarGuard: di HP, hotbar bawaan Roblox (Air, Teh, Roti, ...) selalu menempel di atas semua UI dan
-- menutupi tombol di bagian bawah panel. Selama ada panel besar yang dipantau sedang terbuka, hotbar
-- disembunyikan; muncul lagi begitu semua panel ditutup. Tampilan di PC tidak berubah.

local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local HotbarGuard = {}

local watched: { GuiObject } = {}
local known: { [GuiObject]: boolean } = {}
local hidden = false

local function refresh()
	local anyOpen = false
	for _, panel in watched do
		if panel.Visible and panel:IsDescendantOf(game) then
			anyOpen = true
			break
		end
	end
	if anyOpen == hidden then
		return
	end
	hidden = anyOpen
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, not anyOpen)
	end)
end

function HotbarGuard.watch(panel: GuiObject)
	if not UserInputService.TouchEnabled or known[panel] then
		return
	end
	known[panel] = true
	table.insert(watched, panel)
	panel:GetPropertyChangedSignal("Visible"):Connect(refresh)
	panel.AncestryChanged:Connect(refresh)
	refresh()
end

return HotbarGuard
