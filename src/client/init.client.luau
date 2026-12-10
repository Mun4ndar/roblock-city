--!strict
-- ROBLOCK CITY: titik masuk client. Bootstrap dua fase: init() lalu start().

local Controllers = script:WaitForChild("Controllers")

local ORDER = {
	"LocalizeController", -- harus pertama: pengamat teks sudah terpasang saat controller lain membuat UI
	"HudController",
	"DayNightController",
	"VehicleController",
	"VehicleUiController",
	"VehicleSoundController",
	"VehicleModController",
	"DragController",
	"BeaconController",
	"VehicleEffectsController",
	"JobController",
	"JobUiController",
	"JobOfficeController",
	"KlinikController",
	"HouseUiController",
	"HouseDecorController",
	"HouseExtrasController",
	"NavController",
	"PhoneController",
	"RetentionController",
	"OnboardingController",
	"FarmController",
	"SocialController",
	"CityEventController",
	"FoodController",
	"RadioController",
	"LombaController",
	"ProgressController",
	"FashionController",
	"BusinessController",
	"ShopController",
	"StoreController",
	"BagController", -- tombol Tas pengganti hotbar Roblox
	"ConsumeAnimController",
	"PlaneController",
	"AirlineController",
	"JetSkiController",
	"MinimapController",
	"MapUiController",
	"InfoBoardController",
	"WindmillController",
	"AdScreenController",
	"ExhibitController",
	"SportsController",
	"ConcertController",
	"BeachLifeController",
	"CafeController",
	"HotelController",
	"SchoolController",
	"CampController",
	"UiStyleController",
	"PromptTidyController",
	"UiManagerController",
	"UiFeedbackController",
}

local loaded: { any } = {}
for _, name in ORDER do
	local moduleScript = Controllers:WaitForChild(name)
	if moduleScript:IsA("ModuleScript") then
		table.insert(loaded, require(moduleScript) :: any)
	end
end

for _, controller in loaded do
	if typeof(controller.init) == "function" then
		controller.init()
	end
end

for _, controller in loaded do
	if typeof(controller.start) == "function" then
		task.spawn(controller.start)
	end
end

print("[ROBLOCK CITY] client siap")
