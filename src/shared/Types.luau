--!strict
-- Definisi tipe bersama. Tipe yang melewati batas client/server
-- (payload remote, skema profil) ada di sini supaya kedua sisi sepakat.

export type PlayerData = {
	version: number,
	money: number,
	lastDailyReward: number, -- os.time() saat terakhir klaim, 0 = belum pernah
	stats: {
		totalEarned: number,
		joins: number,
	},
	-- Kendaraan yang dimiliki: id (lihat VehicleConfig) -> catatan kepemilikan.
	vehicles: { [string]: OwnedVehicle },
	-- Pekerjaan: yang sedang dijalani + kemajuan tiap pekerjaan (lihat JobConfig).
	jobs: JobData,
	-- Rumah yang dimiliki (lihat HouseConfig). id 0 = belum punya.
	house: HouseData,
	-- Misi harian (lihat MissionConfig).
	missions: MissionData,
	-- Kebun pemain (lihat FarmConfig).
	farm: FarmData,
	-- ID pembelian Robux yang sudah diberikan (lihat ShopService), supaya tidak dobel.
	receipts: { string },
	-- Setelan dari Toko Baju (lihat FashionConfig).
	fashion: FashionData,
	-- Usaha Kafe (lihat BusinessConfig).
	business: BusinessData,
	-- Gadget dari ROBLOCK STORE (lihat ShopConfig, produk dengan field item).
	gadgets: GadgetData,
	-- Warna kulit dari Konter Kulit (lihat SkinConfig).
	skins: SkinData,
	-- Hadiah login, misi harian/mingguan, dan event (lihat RetentionService).
	retention: RetentionData?,
	-- Misi Pemula dan bonus main (lihat OnboardingService).
	onboarding: OnboardingData?,
	-- Hadiah awal sudah diberikan: rumah pertama gratis (HouseService) dan motor pertama (VehicleService).
	starterHouse: boolean?,
	-- Perabot isi rumah (HouseDecorService); nil = belum pernah menata.
	decor: DecorData?,
	starterVehicle: boolean?,
}

export type OnboardingData = {
	step: number, -- jumlah langkah Misi Pemula yang sudah selesai (0..3)
	rewarded: boolean, -- setelan gratis sudah diberikan
	playSeconds: number, -- waktu main yang dihitung untuk bonus main
	bonusDay: number, -- nomor hari (WIB) hitungan playSeconds
	bonusClaimed: boolean,
}

export type RetentionData = {
	streak: number,
	lastClaimDay: number,
	day: number,
	week: number,
	daily: { [string]: number },
	dailyClaimed: { [string]: boolean },
	weekly: { [string]: number },
	weeklyClaimed: { [string]: boolean },
	eventKey: string,
	eventProgress: { [string]: number },
	eventClaimed: { [string]: boolean },
}

export type GadgetData = {
	owned: { [string]: boolean }, -- key produk gadget (lihat ShopConfig) -> sudah dibeli
}

export type SkinData = {
	owned: { [string]: boolean }, -- id skin (lihat SkinConfig) -> sudah dimiliki
	active: string, -- id skin yang dipakai, "" = warna asli avatar
}

export type BusinessData = {
	level: number, -- 0 = belum punya kafe
	stored: number, -- uang di laci kasir yang belum diambil
}

export type FashionData = {
	owned: { [string]: boolean },
	active: string, -- id setelan yang dipakai, "" = tidak ada
}

export type FarmData = {
	plots: { [string]: { crop: string, plantedAt: number } }, -- nomor petak (teks) -> tanaman
	seeds: { [string]: number }, -- id tanaman -> jumlah bibit
	crops: { [string]: number }, -- id tanaman -> jumlah hasil panen
}

export type MissionData = {
	day: number, -- nomor hari saat kemajuan ini dicatat; hari berganti = mulai dari nol
	progress: { [string]: number },
	claimed: { [string]: boolean },
}

export type DecorData = {
	owned: { [string]: number }, -- id perabot -> jumlah yang dimiliki
	placed: { { id: string, x: number, z: number, r: number, u: number } }, -- x, z dalam setengah stud
	nextU: number,
}

export type HouseData = {
	design: string?, -- nil mengikuti desain bawaan alamat
	id: number, -- nomor rumah di peta, 0 = belum punya
	tier: string,
	boughtAt: number,
	locked: boolean, -- kunci dasar, kecuali izin bel dan pesta aktif
	level: number?, -- tingkat upgrade halaman belakang (HouseConfig.UPGRADES), nil/0 = belum
	paint: { [string]: number }, -- bagian (wall/roof/door) -> indeks warna, 0/nil = asli
	items: { [string]: string }, -- nomor slot halaman (teks) -> id hiasan
}

export type JobData = {
	current: string, -- id pekerjaan aktif, "" = tidak bekerja
	stats: { [string]: JobProgress },
}

export type JobProgress = {
	tasks: number, -- jumlah tugas selesai
	earned: number, -- total gaji dari pekerjaan ini
}

export type OwnedVehicle = {
	boughtAt: number, -- os.time() saat dibeli
	paint: number?, -- indeks VehicleConfig.PAINTS; nil/0 = warna asli
	rim: number?, -- indeks VehicleConfig.RIMS; nil/0 = velg asli
	-- Bengkel Modifikasi (lihat VehicleModConfig): model velg, sayap, lampu biled, lampu RGB, tingkat mesin,
	-- kaca film, knalpot, dan set pilihan yang sudah dibeli ("kategori:pilihan" -> true).
	rs: string?,
	sp: string?,
	li: string?,
	rg: string?,
	en: number?,
	ti: number?,
	ex: string?,
	un: { [string]: boolean }?,
}

-- Balasan semua remote kendaraan.
export type VehicleResult = {
	ok: boolean,
	message: string,
}

-- Balasan semua remote rumah.
export type HouseResult = {
	ok: boolean,
	message: string,
}

-- Balasan semua remote pekerjaan.
export type JobResult = {
	ok: boolean,
	message: string,
}

export type DailyRewardResult = {
	ok: boolean,
	message: string,
	secondsLeft: number?,
}

return nil
