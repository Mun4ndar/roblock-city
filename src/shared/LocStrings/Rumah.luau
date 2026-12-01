--!strict
-- LocStrings.Rumah: teks benda dalam rumah (HouseExtrasService) dan tipe rumah baru.

local exact: { [string]: string } = {
	-- prompt
	["Pintu rumah"] = "House door",
	["Saklar lampu"] = "Light switch",
	["Tirai"] = "Curtain",
	["Lantai"] = "Floor",
	["Kunci"] = "Lock",
	["Buka kunci"] = "Unlock",
	["Matikan"] = "Turn off",
	["Nyalakan"] = "Turn on",
	["Buka"] = "Open",
	["Ganti warna"] = "Change color",
	["Ganti lantai"] = "Change floor",
	-- pesan
	["Hanya pemilik rumah yang bisa memakainya."] = "Only the house owner can use this.",
	["Lampu dinyalakan."] = "Lights on.",
	["Lampu dimatikan."] = "Lights off.",
	["Tirai ditutup."] = "Curtains closed.",
	["Tirai dibuka."] = "Curtains opened.",
	["Pintu dibuka kuncinya. Akses rumah kembali seperti semula."] = "Door unlocked. House access is back to what it was.",
	["Pintu dikunci. Hanya kamu yang bisa masuk."] = "Door locked. Only you can come in.",
	-- pilihan warna dan lantai
	["Krem"] = "Cream",
	["Biru muda"] = "Light blue",
	["Pink lembut"] = "Soft pink",
	["Hijau mint"] = "Mint green",
	["Kuning"] = "Yellow",
	["Lavender"] = "Lavender",
	["Abu hangat"] = "Warm grey",
	["Putih"] = "White",
	["Kayu hangat"] = "Warm wood",
	["Kayu terang"] = "Light wood",
	["Kayu gelap"] = "Dark wood",
	["Keramik putih"] = "White tiles",
	["Keramik abu"] = "Grey tiles",
	["Karpet biru"] = "Blue carpet",
}

local patterns: { { string } } = {
	{ "Dinding: {}", "Wall: {}" },
	{ "Lantai: {}", "Floor: {}" },
}

return { exact = exact, patterns = patterns }
