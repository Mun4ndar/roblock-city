--!strict
-- LocStrings.Peran: label roleplay di atas kepala (SocialConfig.ROLES, SocialService, tab Peran).

local exact: { [string]: string } = {
	["Peran"] = "Role",
	["Nama roleplay"] = "Roleplay name",
	["Pilih peranmu"] = "Pick your role",
	["Simpan"] = "Save",
	["Tanpa peran"] = "No role",
	["Contoh: Bu Rina (2-16 huruf)"] = "Example: Miss Rina (2-16 letters)",
	["Nama dan peran tampil di atas kepalamu supaya pemain lain tahu kamu jadi siapa. Kosongkan nama lalu Simpan untuk menghapusnya."] = "Your name and role show above your head so other players know who you are. Clear the name and tap Save to remove it.",
	["Label peran dilepas."] = "Role label removed.",
	["Peran tidak dikenal."] = "Unknown role.",
	["Nama itu tidak bisa dipakai."] = "That name can't be used.",
	["Nama roleplay dihapus."] = "Roleplay name removed.",
	["Nama itu tidak bisa dipakai. Pakai 2-16 huruf atau angka ya."] = "That name can't be used. Use 2-16 letters or numbers.",
	["Adakan pesta di rumahku"] = "Throw a party at my house",
	["Pesta sedang berlangsung"] = "Party in progress",
	["Semua pemain diundang dan rumahmu terbuka 10 menit. Tamu dan tuan rumah dapat hadiah."] = "Everyone is invited and your house is open for 10 minutes. Guests and the host get a reward.",
	["Untuk mengundang, pilih Undang di tab Teman. Nama kru tampil di atas kepala anggotanya."] = "To invite, tap Invite in the Friends tab. The crew name shows above each member's head.",
	["Kamu perlu punya rumah dulu untuk mengadakan pesta."] = "You need a house first to throw a party.",
	["Pestamu masih berlangsung."] = "Your party is still going.",
	["Warga"] = "Citizen",
	["Pelajar"] = "Student",
	["Guru"] = "Teacher",
	["Dokter"] = "Doctor",
	["Perawat"] = "Nurse",
	["Ibu"] = "Mom",
	["Ayah"] = "Dad",
	["Kakak"] = "Big Sibling",
	["Adik"] = "Little Sibling",
	["Kakek"] = "Grandpa",
	["Nenek"] = "Grandma",
	["Koki"] = "Chef",
	["Pedagang"] = "Shopkeeper",
	["Sopir"] = "Driver",
	["Polisi"] = "Police",
	["Pemadam"] = "Firefighter",
	["Petani"] = "Farmer",
	["Nelayan"] = "Fisher",
	["Pilot"] = "Pilot",
	["Penyanyi"] = "Singer",
	["Turis"] = "Tourist",
	["Wali Kota"] = "Mayor",
}

-- Label di atas kepala dan tombol peran memakai bentuk "<ikon> <nama>".
local patterns: { { string } } = {
	{ "Peranmu sekarang: {}", "Your role is now: {}" },
	{
		"Pesta berikutnya bisa diadakan {} menit lagi.",
		"You can throw the next party in {} minutes.",
	},
	{
		"Pesta dimulai! Rumahmu terbuka untuk semua pemain selama {} menit.",
		"Party started! Your house is open to everyone for {} minutes.",
	},
	{
		"{} mengadakan pesta di rumahnya selama {} menit! Buka HP > Sosial > Teman lalu tekan Kunjungi.",
		"{} is throwing a house party for {} minutes! Open Phone > Social > Friends and tap Visit.",
	},
	{
		"Pestamu selesai. Tamu yang hadir: {}. Terima kasih sudah menjamu warga!",
		"Your party is over. Guests who came: {}. Thanks for hosting!",
	},
	{
		"Selamat berpesta di rumah {}! Hadiah tamu sudah masuk.",
		"Enjoy the party at {}'s house! Your guest reward is in.",
	},
	{
		"{} datang ke pestamu! Hadiah tuan rumah sudah masuk.",
		"{} came to your party! Your host reward is in.",
	},
	{ "Nama roleplay-mu sekarang: {}", "Your roleplay name is now: {}" },
}

return { exact = exact, patterns = patterns }
