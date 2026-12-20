--!strict
-- LocStrings.Rumah: teks benda dalam rumah (HouseExtrasService) dan tipe rumah baru.

local exact: { [string]: string } = {
	["Rumah dikunci. Hanya kamu yang bisa masuk."] = "House locked. Only you can enter.",
	["Tekan Bel"] = "Ring Bell",
	["Izinkan"] = "Allow",
	["Kamu boleh masuk"] = "You can come in",
	["Belum ada jawaban. Coba lagi nanti ya."] = "No answer yet. Please try again later.",
	["Maaf, pemilik rumah belum bisa menerima tamu."] = "Sorry, the owner can't have visitors right now.",
	["Tunggu sebentar sebelum menekan bel lagi ya."] = "Please wait before ringing again.",
	["Pemilik rumah sedang sibuk. Coba lagi nanti ya."] = "The owner is busy. Please try again later.",
	["Bel sudah ditekan. Tunggu jawaban pemilik rumah ya."] = "Bell rung. Please wait for the owner's reply.",
	["Rumah tetap terbuka selama pesta."] = "The house stays open during the party.",
	["Kamu terlalu jauh. Dekati pintunya dulu ya."] = "You're too far away. Move closer to the door.",
	["Tamu harus menekan bel dulu."] = "Guests must ring the bell first.",
	["Tamu masuk sesuai pilihan di menu Sosial."] = "Your Social menu settings decide who can come in.",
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
	{ "{} menekan bel rumahmu", "{} rang your doorbell" },
	{ "Dinding: {}", "Wall: {}" },
	{ "Lantai: {}", "Floor: {}" },
}

return { exact = exact, patterns = patterns }
