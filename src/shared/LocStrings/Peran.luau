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
	{ "Nama roleplay-mu sekarang: {}", "Your roleplay name is now: {}" },
}

return { exact = exact, patterns = patterns }
