--!strict
-- UiManagerController: aturan "satu panel besar pada satu waktu".
-- Memantau properti Visible panel menu besar; begitu satu panel terbuka, panel besar lain ditutup.
-- Tidak mengubah logika controller panel (mereka tetap memakai panel.Visible sebagai status).
-- Tambahkan panel baru dengan memasukkan { nama ScreenGui, nama panel } ke PANELS.

local Players = game:GetService("Players")

local HotbarGuard = require(script.Parent.Parent:WaitForChild("Util"):WaitForChild("HotbarGuard"))

local player = Players.LocalPlayer

local UiManagerController = {}

local PANELS: { { string } } = {
	{ "VehicleMenu", "Panel" },
	{ "VehicleModMenu", "Panel" },
	{ "JobMenu", "Panel" },
	{ "HouseMenu", "Panel" },
	{ "FarmMenu", "Panel" },
	{ "PetMenu", "Panel" },
	{ "FashionMenu", "Panel" },
	{ "BusinessMenu", "Panel" },
	{ "ShopMenu", "Panel" },
	{ "SocialGui", "SocialPanel" },
	{ "RetentionGui", "Panel" },
	{ "InfoBoardGui", "PapanInfo" },
	{ "Phone", "Phone" },
	{ "ExhibitGui", "ExhibitPanel" },
}

local opened: { GuiObject } = {}

local function watch(panel: GuiObject)
	table.insert(opened, panel)
	HotbarGuard.watch(panel) -- HP: hotbar Roblox disembunyikan selama panel besar terbuka
	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		if not panel.Visible then
			return
		end
		for _, other in opened do
			if other ~= panel and other.Visible then
				other.Visible = false
			end
		end
	end)
end

function UiManagerController.init() end

function UiManagerController.start()
	local playerGui = player:WaitForChild("PlayerGui")
	for _, entry in PANELS do
		task.spawn(function()
			local gui = playerGui:WaitForChild(entry[1], 20)
			local panel = if gui then gui:WaitForChild(entry[2], 20) else nil
			if panel and panel:IsA("GuiObject") then
				watch(panel)
			end
		end)
	end
end

return UiManagerController
