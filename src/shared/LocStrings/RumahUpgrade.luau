--!strict
-- LocStrings.RumahUpgrade: upgrade rumah bertahap (HouseConfig.UPGRADES, HouseService.buyUpgrade, HouseUiController).

local exact: { [string]: string } = {
	["Taman Belakang"] = "Backyard Garden",
	["🌷 Taman Belakang"] = "🌷 Backyard Garden",
	["Kolam Renang"] = "Swimming Pool",
	["🏊 Kolam Renang"] = "🏊 Swimming Pool",
	["Gazebo & BBQ"] = "Gazebo & BBQ",
	["🍖 Gazebo & BBQ"] = "🍖 Gazebo & BBQ",
	["Pagar tanaman, bunga, lampu taman, pohon, dan bangku."] = "Hedges, flowers, garden lamps, a tree, and a bench.",
	["Kolam renang berair sungguhan (bisa berenang), dua kursi santai, dan payung."] = "A real swimming pool you can swim in, two sun loungers, and an umbrella.",
	["Kasur"] = "Bed",
	["Lantai Dua"] = "Second Floor",
	["🏠 Lantai Dua"] = "🏠 Second Floor",
	["Rumah satu lantai jadi dua lantai, plus kamar santai di atas lewat pintu tangga di dalam rumah."] = "Your single-story house becomes two stories, plus an upstairs lounge reached by the stair door inside.",
	["Lantai Dua sudah jadi! Naik lewat pintu tangga di dalam rumahmu."] = "The second floor is ready! Go up through the stair door inside your house.",
	["Naik tangga"] = "Go upstairs",
	["Turun tangga"] = "Go downstairs",
	["⬆ Lantai 2"] = "⬆ Floor 2",
	["⬇ Lantai 1"] = "⬇ Floor 1",
	["Gazebo kayu berlampu untai, meja bundar, dan panggangan BBQ."] = "A wooden gazebo with string lights, a round table, and a BBQ grill.",
	["✔ Terpasang"] = "✔ Built",
	["Yakin bangun?"] = "Build it?",
	["Rumahmu sudah di tingkat tertinggi."] = "Your house is already at the highest level.",
}

local patterns: { { string } } = {
	{ "Upgrade rumah (tingkat {}/{})", "House upgrades (level {}/{})" },
	{ "Bangun {}", "Build {}" },
	{ "{} sudah jadi! Lihat di belakang rumahmu.", "{} is ready! Check behind your house." },
}

return { exact = exact, patterns = patterns }
