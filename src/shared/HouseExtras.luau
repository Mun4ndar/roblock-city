--!strict
-- HouseExtras: pilihan warna dinding, jenis lantai, dan nama part ruang dalam rumah pemain.
-- Dipakai HouseExtrasService (server) dan HouseExtrasController (client).
-- Nama part mengikuti HouseService.buildInterior: "ruang" .. nomor entri HouseConfig.INTERIOR.

local HouseExtras = {}

local rgb = Color3.fromRGB

export type WallChoice = { name: string, color: Color3 }
export type FloorChoice = { name: string, color: Color3, material: Enum.Material }

HouseExtras.TV_TAG = "LayarRumah"
HouseExtras.TV_START = "MulaiTV"
HouseExtras.TV_SECONDS = 6

HouseExtras.ATTR_DARK = "RumahGelap" -- atribut Player: true saat berada di rumah yang lampunya mati

HouseExtras.FLOOR_PART = "ruang1"
HouseExtras.WALL_PARTS = { "ruang3", "ruang4", "ruang5", "ruang6" }
HouseExtras.LAMP_PARTS = { "ruang7", "ruang8", "ruang9" }

HouseExtras.CURTAIN_COLOR = rgb(236, 226, 205)

-- Urutan pertama = tampilan awal (sama dengan HouseConfig.INTERIOR).
HouseExtras.WALLS = {
	{ name = "Krem", color = rgb(250, 240, 222) },
	{ name = "Biru muda", color = rgb(196, 222, 240) },
	{ name = "Pink lembut", color = rgb(244, 205, 215) },
	{ name = "Hijau mint", color = rgb(200, 228, 200) },
	{ name = "Kuning", color = rgb(250, 232, 160) },
	{ name = "Lavender", color = rgb(218, 206, 240) },
	{ name = "Abu hangat", color = rgb(214, 210, 204) },
	{ name = "Putih", color = rgb(248, 248, 246) },
} :: { WallChoice }

HouseExtras.FLOORS = {
	{ name = "Kayu hangat", color = rgb(196, 154, 108), material = Enum.Material.WoodPlanks },
	{ name = "Kayu terang", color = rgb(226, 200, 160), material = Enum.Material.WoodPlanks },
	{ name = "Kayu gelap", color = rgb(120, 86, 58), material = Enum.Material.WoodPlanks },
	{ name = "Keramik putih", color = rgb(236, 236, 232), material = Enum.Material.Marble },
	{ name = "Keramik abu", color = rgb(176, 178, 182), material = Enum.Material.Concrete },
	{ name = "Karpet biru", color = rgb(110, 150, 200), material = Enum.Material.Fabric },
} :: { FloorChoice }

return table.freeze(HouseExtras)
