--!strict
-- LocStrings.AcaraKota: acara kota terjadwal (CityEventConfig, CityEventService, CityEventController).

local exact: { [string]: string } = {
	["Acara Kota"] = "City Events",
	["Senam Bareng di Taman Kota"] = "Group Exercise at City Park",
	["Kumpul Warga di Balai Kota"] = "Town Meetup at City Hall",
	["Nonton Bareng di Panggung Konser"] = "Watch Party at the Concert Stage",
	["Piknik di Taman Bermain"] = "Picnic at the Playground",
	["Pesta Pantai di Dermaga"] = "Beach Party at the Pier",
	["Jalan-jalan Bareng di ROBLOCK Mall"] = "Hangout at ROBLOCK Mall",
	["Upacara di Lapangan Sekolah"] = "Assembly at the School Field",
	["Api Unggun di Perkemahan"] = "Campfire at the Campsite",
	["Jadwal acara kota masih dimuat..."] = "The city event schedule is still loading...",
}

local patterns: { { string } } = {
	{ "Acara kota {} menit lagi: {}. Siap-siap ya!", "City event in {} minutes: {}. Get ready!" },
	{
		"Acara kota dimulai: {}! Datang sekarang, hadiah {}. Buka HP > Acara Kota untuk petunjuk jalan.",
		"City event started: {}! Come now, reward {}. Open Phone > City Events for directions.",
	},
	{
		"Sedang ada acara kota: {}. Buka HP > Acara Kota untuk ikut!",
		"A city event is on: {}. Open Phone > City Events to join!",
	},
	{
		"Terima kasih sudah hadir ramai-ramai! Hadiah acara {}.",
		"Thanks for coming together! Event reward {}.",
	},
	{ "Terima kasih sudah hadir! Hadiah acara {}.", "Thanks for coming! Event reward {}." },
	{
		"{} sedang berlangsung, sisa {} menit. Ikuti panah GPS!",
		"{} is on, {} minutes left. Follow the GPS arrows!",
	},
	{ "Acara berikutnya: {}, mulai {} menit lagi.", "Next event: {}, starts in {} minutes." },
}

return { exact = exact, patterns = patterns }
