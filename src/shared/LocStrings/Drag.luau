--!strict
-- LocStrings.Drag: kamus Inggris untuk Arena Drag Race, paddock klub, dan tongkrongan.

local exact: { [string]: string } = {
	["Arena Drag Race"] = "Drag Race Arena",
	["Balap drag 2 jalur, paddock klub, warung kopi, dan Panggung Konser. Tempat nongkrong!"] = "Two-lane drag racing, club paddocks, coffee stalls and the Concert Stage. The place to hang out!",
	["Balap 2 jalur, paddock klub, dan tongkrongan"] = "Two-lane racing, club paddocks and a hangout",
	["ARENA DRAG ROBLOCK"] = "ROBLOCK DRAG ARENA",
	["Balap 2 jalur  •  Paddock klub  •  Tongkrongan"] = "Two-lane racing  •  Club paddocks  •  Hangout",
	["Belum ada catatan waktu"] = "No times recorded yet",
	["FINIS"] = "FINISH",
	["Tahan mobil di kotak kuning"] = "Hold your car in the yellow box",
	["MENUNGGU LAWAN"] = "WAITING FOR OPPONENT",
	["SIAP"] = "READY",
	["Lihat lampu start"] = "Watch the start lights",
	["Tunggu lampu hijau"] = "Wait for the green light",
	["START DULUAN"] = "JUMP START",
	["Tunggu lampu hijau ya. Coba lagi!"] = "Wait for green next time. Try again!",
	["TIDAK FINIS"] = "DID NOT FINISH",
	["Coba lagi dari kotak staging"] = "Try again from the staging box",
	["Pakai paddock"] = "Use paddock",
	["Kosong: untuk klub (kru)"] = "Empty: for clubs (crews)",
	["Paddock klub"] = "Club paddock",
	["Nama Paddock Klub"] = "Club Paddock Name",
	["3-18 huruf atau angka"] = "3-18 letters or numbers",
	["SIMPAN NAMA"] = "SAVE NAME",
	["BATAL"] = "CANCEL",
	["WARKOP PITSTOP"] = "PITSTOP COFFEE",
	["ANGKRINGAN START"] = "START LINE SNACKS",
	["Paddock untuk klub. Buat atau gabung klub (kru) dulu di HP > Sosial > Kru."] = "Paddocks are for clubs. Create or join a club (crew) first in Phone > Social > Crew.",
	["Hanya ketua klub yang bisa mengganti nama paddock."] = "Only the club leader can rename the paddock.",
	["Klubmu belum memakai paddock. Datangi tenda paddock yang kosong."] = "Your club has no paddock yet. Visit an empty paddock tent.",
	["Gagal menyimpan nama paddock, coba lagi nanti."] = "Could not save the paddock name, try again later.",
}

local patterns: { { string } } = {
	{ "{} DETIK", "{} SECONDS" },
	{ "MENANG!  {}", "WIN!  {}" },
	{ "FINIS  {}", "FINISH  {}" },
	{
		"{} km/j  •  reaksi {}  •  REKOR PRIBADI  •  {}",
		"{} km/h  •  reaction {}  •  PERSONAL BEST  •  {}",
	},
	{
		"{} km/j  •  reaksi {}  •  REKOR PRIBADI",
		"{} km/h  •  reaction {}  •  PERSONAL BEST",
	},
	{ "{} km/j  •  reaksi {}  •  {}", "{} km/h  •  reaction {}  •  {}" },
	{ "{} km/j  •  reaksi {}", "{} km/h  •  reaction {}" },
	{ "JALUR {}", "LANE {}" },
	{ "Mulai sendiri dalam {} detik", "Solo run starts in {} seconds" },
	{ "Finis di {} stud", "Finish at {} studs" },
	{ "Klubmu sudah memakai Paddock {}.", "Your club already uses Paddock {}." },
	{ 'Paddock {} sekarang milik klub "{}"!', 'Paddock {} now belongs to club "{}"!' },
	{ 'Paddock ini dipakai klub "{}".', 'This paddock is used by club "{}".' },
	{ "Nama paddock diganti: {}", "Paddock renamed: {}" },
	{
		"Nama paddock {} huruf/angka, tanpa kata terlarang.",
		"Paddock name: {} letters/numbers, no banned words.",
	},
}

return {
	exact = exact,
	patterns = patterns,
}
