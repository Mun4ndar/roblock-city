--!strict
-- LocStrings.MisiSosial: misi sosial harian dan panel Hadiah yang digabung (RetentionConfig.SOCIAL).

local exact: { [string]: string } = {
	["Main bareng pemain lain 5 menit"] = "Play near another player for 5 minutes",
	["Main bareng pemain lain 30 menit"] = "Play near another player for 30 minutes",
	["Pasang label peranmu (HP > Peran)"] = "Set your role label (Phone > Role)",
	["Kunjungi rumah pemain lain"] = "Visit another player's house",
	["Naik satu kendaraan dengan pemain lain 2 menit"] = "Ride in the same vehicle as another player for 2 minutes",
	["Misi kota: jelajah dan kerja"] = "City missions: explore and work",
	["Hadiah harian sekarang digabung ke hadiah login. Tekan tombol Hadiah Harian ya!"] = "The daily reward is now part of the login reward. Tap the Daily Reward button!",
}

local patterns: { { string } } = {}

return { exact = exact, patterns = patterns }
