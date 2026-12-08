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
	["Kolam renang berpinggir batu, dua kursi santai, dan payung."] = "A stone-rimmed swimming pool, two sun loungers, and an umbrella.",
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
