--!strict
-- Daftar kendaraan. Menambah kendaraan baru = menambah satu entri di LIST.
-- Modul ini dipakai server (harga, validasi, fisika) dan client (UI, kemudi).
-- Server TIDAK pernah menerima harga/kecepatan dari client; hanya `id`.
--
-- Satuan: panjang dalam stud, kecepatan stud/detik (1 stud/dtk ~ 1 km/j di speedometer).
-- Arah depan model = sumbu -Z, titik asal model = tengah mobil di permukaan tanah.

export type BodyStyle = "hatch" | "sedan" | "suv" | "sport" | "van" | "truck" | "bike"

export type VehicleBody = {
	style: BodyStyle,
	length: number,
	width: number,
	clearance: number, -- jarak bodi ke tanah
	lowerHeight: number, -- tinggi bodi bawah (pintu, kap)
	cabinHeight: number, -- tinggi kaca + atap
	cabinFront: number, -- awal kabin, 0 = moncong depan, 1 = ujung belakang
	cabinBack: number, -- akhir kabin
	rakeFront: number, -- panjang kemiringan kaca depan
	rakeBack: number, -- panjang kemiringan kaca belakang
	wheelRadius: number,
	wheelWidth: number,
	wheelbase: number, -- jarak poros depan ke poros belakang
	spoiler: boolean?,
	roofRack: boolean?,
	-- Perlengkapan kendaraan dinas (semua opsional):
	lightBar: { Color3 }?, -- dua warna lampu atap; berkedip saat ada pengemudi
	band: Color3?, -- pita lebar di sisi bodi
	sideText: string?, -- tulisan di sisi bodi / boks
	box: { height: number, color: Color3 }?, -- boks di belakang kabin (ambulans, truk)
	ladder: boolean?, -- tangga di atas boks
	bigLadder: boolean?, -- tangga panjang bertingkat (truk tangga)
	grip: Vector3?, -- motor: titik genggam stang kanan (x positif; kiri dicerminkan), y tinggi dari tanah, z depan = negatif
	peg: Vector3?, -- motor: titik pijakan kaki kanan (kiri dicerminkan)
	shellDrop: number?, -- turunkan bodi mesh dari tanah-bodi bawaan (stud) agar roda mesh sejajar dengan roda fisika
	wheelShift: number?, -- geser roda sepanjang -Z/+Z (stud) agar sejajar dengan lubang roda mesh
	wheelTrack: number?, -- jarak tengah roda ke sumbu mobil (bawaan: dihitung dari lebar); dipakai bodi mesh
	seatY: number?, -- tinggi tengah kursi dari tanah (bawaan: clearance + 0,1); turunkan agar kepala tidak menembus atap
	seatX: number?, -- jarak kursi depan dari sumbu (bawaan: lebar/4 - 0,1); dirapatkan agar lengan tidak menembus pintu
	seatSpacing: number?, -- jarak antar baris kursi (bawaan 3,3)
	seatSpread: number?, -- jarak kursi baris belakang dari sumbu (bawaan: sama dengan kursi depan)
	seatEndZ: number?, -- batas z terjauh kursi (bawaan: 2,2 stud sebelum ujung belakang bodi)
	bench: boolean?, -- kursi ke-3 dst. jadi bangku sisi yang saling berhadapan (angkot)
	bike: boolean?, -- motor: jok berurutan di tengah, dua roda tampak (roda fisika tetap empat, tersembunyi)
}

export type VehicleDef = {
	id: string,
	name: string,
	class: string, -- teks jenis yang tampil di UI
	description: string,
	price: number,
	job: string?, -- kendaraan dinas: hanya untuk pemain dengan pekerjaan ini (tidak dijual)
	extra: boolean?, -- kendaraan dinas tambahan: pekerjaan yang sama, tombol kedua di menu pekerjaan
	seats: number, -- termasuk pengemudi (1, 2 atau 4)
	maxSpeed: number,
	reverseSpeed: number,
	acceleration: number, -- stud/detik^2
	brake: number, -- stud/detik^2
	steerAngle: number, -- derajat, saat pelan
	color: Color3,
	accent: Color3, -- warna strip/aksen
	body: VehicleBody,
}

local VehicleConfig = {}

-- Aturan server
VehicleConfig.MAX_SPAWNED_PER_PLAYER = 1
VehicleConfig.SPAWN_COOLDOWN = 4 -- detik antar spawn
VehicleConfig.SPAWN_DISTANCE = 13 -- stud di depan pemain
VehicleConfig.DEALER_RANGE = 75 -- harus sedekat ini dari dealer untuk membeli
VehicleConfig.REMOTE_COOLDOWN = 0.4 -- jeda minimal antar panggilan remote kendaraan
VehicleConfig.SPEED_TOLERANCE = 1.6 -- server menegur jika kecepatan > maxSpeed * ini

-- Nama tag / atribut bersama
VehicleConfig.TAG_VEHICLE = "Vehicle" -- Model kendaraan yang bisa dikendarai
VehicleConfig.TAG_DEALER = "VehicleDealer" -- Part penanda lokasi dealer
VehicleConfig.TAG_DISPLAY_SLOT = "VehicleDisplaySlot" -- Part tempat mobil pajangan
VehicleConfig.TAG_BEACON = "VehicleBeacon" -- Part lampu atap kendaraan dinas
VehicleConfig.ATTR_BEACON_PHASE = "BeaconPhase" -- 0 atau 1: giliran kedip
VehicleConfig.ATTR_VEHICLE_ID = "VehicleId"
VehicleConfig.ATTR_OWNER = "OwnerUserId"
VehicleConfig.ATTR_OWNED = "OwnedVehicles" -- atribut Player: id dipisah koma
VehicleConfig.ATTR_DEALER_PROMPT = "DealerVehicleId" -- atribut ProximityPrompt pajangan
VehicleConfig.ATTR_MODS = "VehicleMods" -- atribut Player: JSON { [id] = { paint, rim } }
VehicleConfig.ATTR_MOD_PROMPT = "VehicleModShop" -- atribut ProximityPrompt di bengkel modifikasi

-- Modifikasi di Bengkel (Halaman Bengkel, kota kecil). Indeks 0 = warna asli pabrik.
-- Menambah pilihan = menambah warna di daftar ini.
VehicleConfig.MOD_POSITION = Vector3.new(195, 1, 303)
VehicleConfig.MOD_RANGE = 60 -- mobil harus sedekat ini dari bengkel
VehicleConfig.PAINT_PRICE = 150
VehicleConfig.RIM_PRICE = 100
VehicleConfig.PAINTS = {
	Color3.fromRGB(226, 54, 54),
	Color3.fromRGB(245, 140, 40),
	Color3.fromRGB(250, 208, 60),
	Color3.fromRGB(70, 180, 100),
	Color3.fromRGB(40, 170, 170),
	Color3.fromRGB(52, 120, 220),
	Color3.fromRGB(130, 90, 200),
	Color3.fromRGB(240, 120, 170),
	Color3.fromRGB(245, 245, 245),
	Color3.fromRGB(40, 42, 50),
}
VehicleConfig.RIMS = {
	Color3.fromRGB(200, 204, 212),
	Color3.fromRGB(40, 42, 50),
	Color3.fromRGB(240, 196, 80),
	Color3.fromRGB(226, 54, 54),
	Color3.fromRGB(52, 120, 220),
}

VehicleConfig.LIST = {
	{
		-- Tampilan dari templat mesh ReplicatedStorage.Assets.CarShells.lincah (buatan Blender,
		-- assets/blender/motor_shell.fbx). Ukuran di bawah mengikuti mesh itu.
		id = "lincah",
		name = "Mio Karbu",
		class = "Motor Skuter",
		description = "Motor skuter mungil untuk berdua. Murah dan gesit di jalan kota!",
		price = 250,
		seats = 2,
		maxSpeed = 58,
		reverseSpeed = 12,
		acceleration = 28,
		brake = 70,
		steerAngle = 30,
		color = Color3.fromRGB(64, 190, 170),
		accent = Color3.fromRGB(250, 250, 250),
		body = {
			style = "bike",
			bike = true,
			length = 10,
			width = 4.16,
			clearance = 0.9,
			lowerHeight = 1.5,
			cabinHeight = 0.6,
			cabinFront = 0.41,
			cabinBack = 0.92,
			rakeFront = 0.5,
			rakeBack = 0.5,
			wheelRadius = 1.37,
			wheelWidth = 1.4,
			wheelbase = 7.04,
			wheelShift = -0.41,
			shellDrop = 0.86,
			seatY = 2.6,
			wheelTrack = 1.8,
			grip = Vector3.new(1.5, 5.2, -1.7),
			peg = Vector3.new(1, 1.7, 0),
		},
	},
	{
		-- Hatchback ala Jazz RS (nama plesetan). Bodi dari model unduhan pemilik, diolah tools/blender/mobil_unduhan.py; templat CarShells.kancil.
		id = "kancil",
		name = "Jaz RS Drag",
		class = "Hatchback Drag",
		description = "Hatchback RS lincah untuk arena drag. Pasang velg, sayap, dan mesin di Bengkel!",
		price = 400,
		seats = 4,
		maxSpeed = 78,
		reverseSpeed = 22,
		acceleration = 40,
		brake = 75,
		steerAngle = 33,
		color = Color3.fromRGB(242, 170, 20),
		accent = Color3.fromRGB(30, 32, 38),
		body = {
			style = "hatch",
			length = 14.8,
			width = 6.68,
			clearance = 0.9,
			lowerHeight = 2.4,
			cabinHeight = 2.9,
			cabinFront = 0.24,
			cabinBack = 0.95,
			rakeFront = 2,
			rakeBack = 1,
			wheelRadius = 1.14,
			wheelWidth = 1.05,
			wheelbase = 9.28,
			seatX = 1.2,
			seatSpread = 1.15,
			wheelTrack = 2.75,
			wheelShift = 0.05,
			seatY = 1.2,
			shellDrop = 0.2,
		},
	},
	{
		-- Hatchback ala Civic Estilo (nama plesetan). Bodi dari model unduhan pemilik; templat CarShells.serasi.
		id = "serasi",
		name = "Sivik Estilo Drag",
		class = "Hatchback Drag",
		description = "Hatchback tiga pintu legendaris arena drag. Ceper, ringan, dan galak.",
		price = 2500,
		seats = 4,
		maxSpeed = 92,
		reverseSpeed = 24,
		acceleration = 34,
		brake = 85,
		steerAngle = 36,
		color = Color3.fromRGB(150, 156, 165),
		accent = Color3.fromRGB(30, 32, 38),
		body = {
			style = "hatch",
			length = 15.2,
			width = 6.37,
			clearance = 0.9,
			lowerHeight = 2.2,
			cabinHeight = 2.3,
			cabinFront = 0.33,
			cabinBack = 0.9,
			rakeFront = 2,
			rakeBack = 1,
			wheelRadius = 1.14,
			wheelWidth = 1.05,
			wheelbase = 9.52,
			seatX = 1.15,
			seatSpread = 1.05,
			wheelTrack = 2.85,
			wheelShift = 0.24,
			seatY = 0.5,
			shellDrop = 0.65,
		},
	},
	{
		-- SUV ala Pajero Sport (nama plesetan). Bodi dari model unduhan pemilik; templat CarShells.jelajah.
		id = "jelajah",
		name = "Pajera Drag",
		class = "SUV Drag",
		description = "SUV besar dan gagah. Tangguh di jalan desa, garang di lintasan drag.",
		price = 6000,
		seats = 6,
		maxSpeed = 88,
		reverseSpeed = 24,
		acceleration = 38,
		brake = 85,
		steerAngle = 33,
		color = Color3.fromRGB(240, 240, 242),
		accent = Color3.fromRGB(30, 32, 38),
		body = {
			style = "suv",
			length = 17.8,
			width = 6.83,
			clearance = 0.9,
			lowerHeight = 2.8,
			cabinHeight = 2.8,
			cabinFront = 0.27,
			cabinBack = 0.98,
			rakeFront = 2,
			rakeBack = 1,
			wheelRadius = 1.43,
			wheelWidth = 1.05,
			wheelbase = 10.39,
			seatX = 1.3,
			seatSpread = 1.15,
			wheelTrack = 2.91,
			wheelShift = -0.49,
			seatY = 1.9,
			shellDrop = -0.02,
		},
	},
	{
		-- Sedan turbo ala Lancer Evo X (nama plesetan). Bodi dari model unduhan pemilik; templat CarShells.kilat.
		id = "kilat",
		name = "Lanser Epo X",
		class = "Sedan Turbo",
		description = "Sedan turbo bersayap, paling kencang di Kota ROBLOCK. Jagoan drag dan reli.",
		price = 15000,
		seats = 4,
		maxSpeed = 130,
		reverseSpeed = 26,
		acceleration = 48,
		brake = 115,
		steerAngle = 30,
		color = Color3.fromRGB(26, 27, 31),
		accent = Color3.fromRGB(30, 32, 38),
		body = {
			style = "sedan",
			length = 16.6,
			width = 7.5,
			clearance = 0.9,
			lowerHeight = 2.2,
			cabinHeight = 2.4,
			cabinFront = 0.3,
			cabinBack = 0.83,
			rakeFront = 2,
			rakeBack = 1,
			wheelRadius = 1.25,
			wheelWidth = 1.05,
			wheelbase = 9.63,
			seatX = 1.25,
			seatSpread = 1.1,
			wheelTrack = 3.2,
			wheelShift = 0.07,
			seatY = 0.95,
			shellDrop = 0.35,
		},
	},
	{
		-- Tampilan dari templat mesh ReplicatedStorage.Assets.CarShells.elegan (mobil resmi Roblox
		-- "Car", gratis di Creator Store). Ukuran di bawah mengikuti mesh itu (skala 0,75).
		id = "elegan",
		name = "Sedan Mewah",
		class = "Sedan Mewah",
		description = "Sedan mewah yang mengilap dengan lampu dan velg asli. Nyaman dan cepat.",
		price = 9000,
		seats = 4,
		maxSpeed = 104,
		reverseSpeed = 25,
		acceleration = 36,
		brake = 95,
		steerAngle = 31,
		color = Color3.fromRGB(235, 70, 70),
		accent = Color3.fromRGB(30, 32, 38),
		body = {
			style = "sedan",
			length = 15.4,
			width = 6.44,
			clearance = 0.73,
			lowerHeight = 1.1, -- rendah supaya kursi turun dan kepala tidak menembus atap mesh
			cabinHeight = 2.8,
			cabinFront = 0.33,
			cabinBack = 0.8,
			rakeFront = 2,
			rakeBack = 2,
			wheelRadius = 1.13,
			wheelWidth = 0.93,
			wheelbase = 9.28,
			seatX = 1.26,
			seatY = 0.2,
		},
	},
	{
		-- MPV keluarga ala Innova Reborn "cumi darat" (nama plesetan). Bodi dari model unduhan pemilik; templat CarShells.innofa.
		id = "innofa",
		name = "Innofa Reborn",
		class = "MPV Keluarga",
		description = "MPV lega dengan gril besar. Muat enam orang untuk jalan-jalan bareng keluarga.",
		price = 4500,
		seats = 6,
		maxSpeed = 80,
		reverseSpeed = 24,
		acceleration = 28,
		brake = 80,
		steerAngle = 31,
		color = Color3.fromRGB(60, 62, 68),
		accent = Color3.fromRGB(30, 32, 38),
		body = {
			style = "suv",
			length = 17.46,
			width = 6.69,
			clearance = 0.9,
			lowerHeight = 2.8,
			cabinHeight = 2.8,
			cabinFront = 0.27,
			cabinBack = 0.985,
			rakeFront = 2,
			rakeBack = 1,
			wheelRadius = 1.24,
			wheelWidth = 1.1,
			wheelbase = 10.1,
			seatX = 1.3,
			seatSpread = 1.2,
			seatSpacing = 3.1,
			wheelTrack = 2.8,
			wheelShift = -0.16,
			seatY = 1.25,
			shellDrop = 0.21,
		},
	},
	{
		-- Sedan turbo ala Lancer Evo IX (nama plesetan). Bodi dari model unduhan pemilik; templat CarShells.lanser9.
		id = "lanser9",
		name = "Lanser Epo IX",
		class = "Sedan Turbo",
		description = "Sedan reli legendaris dengan sayap besar. Lincah di tikungan, kencang di jalan lurus.",
		price = 9500,
		seats = 4,
		maxSpeed = 116,
		reverseSpeed = 25,
		acceleration = 42,
		brake = 100,
		steerAngle = 32,
		color = Color3.fromRGB(205, 30, 30),
		accent = Color3.fromRGB(30, 32, 38),
		body = {
			style = "sedan",
			length = 16.35,
			width = 6.31,
			clearance = 0.9,
			lowerHeight = 2.2,
			cabinHeight = 2.4,
			cabinFront = 0.31,
			cabinBack = 0.82,
			rakeFront = 2,
			rakeBack = 1,
			wheelRadius = 1.27,
			wheelWidth = 1.05,
			wheelbase = 9.29,
			seatX = 1.15,
			seatSpread = 1.05,
			wheelTrack = 2.66,
			wheelShift = 0,
			seatY = 0.75,
			shellDrop = 0.38,
		},
	},
	{
		-- City car mungil ala Brio (nama plesetan). Bodi dari model unduhan pemilik; templat CarShells.briyo.
		id = "briyo",
		name = "Briyo Satya",
		class = "City Car",
		description = "City car mungil yang lincah dan irit. Gampang parkir, cocok untuk keliling kota.",
		price = 1200,
		seats = 4,
		maxSpeed = 70,
		reverseSpeed = 24,
		acceleration = 30,
		brake = 85,
		steerAngle = 34,
		color = Color3.fromRGB(214, 40, 36),
		accent = Color3.fromRGB(30, 32, 38),
		body = {
			style = "hatch",
			length = 14.0,
			width = 7.43,
			clearance = 0.9,
			lowerHeight = 2.4,
			cabinHeight = 2.9,
			cabinFront = 0.24,
			cabinBack = 0.95,
			rakeFront = 2,
			rakeBack = 1,
			wheelRadius = 1.18,
			wheelWidth = 1.2,
			wheelbase = 9.15,
			seatX = 1.25,
			seatSpread = 1.2,
			wheelTrack = 3.0,
			wheelShift = 0.49,
			seatY = 0.75,
			shellDrop = 0.62,
		},
	},
	{
		-- MPV sejuta umat ala Avanza (nama plesetan). Bodi dari model unduhan pemilik; templat CarShells.afansa.
		id = "afansa",
		name = "Afansa",
		class = "MPV Keluarga",
		description = "MPV sejuta umat. Muat enam orang, irit, dan tangguh untuk mudik bareng keluarga.",
		price = 3000,
		seats = 6,
		maxSpeed = 74,
		reverseSpeed = 24,
		acceleration = 28,
		brake = 80,
		steerAngle = 32,
		color = Color3.fromRGB(128, 134, 142),
		accent = Color3.fromRGB(30, 32, 38),
		body = {
			style = "suv",
			length = 15.5,
			width = 7.3,
			clearance = 0.9,
			lowerHeight = 2.8,
			cabinHeight = 2.8,
			cabinFront = 0.27,
			cabinBack = 0.98,
			rakeFront = 2,
			rakeBack = 1,
			wheelRadius = 1.33,
			wheelWidth = 1.05,
			wheelbase = 9.85,
			seatX = 1.3,
			seatSpread = 1.2,
			seatSpacing = 2.7,
			wheelTrack = 2.75,
			wheelShift = -0.37,
			seatY = 1.35,
			shellDrop = 0.9,
		},
	},
	{
		-- MPV pintu geser ala Sienta (nama plesetan). Bodi dari model unduhan pemilik; templat CarShells.sienti.
		id = "sienti",
		name = "Sienti",
		class = "MPV Pintu Geser",
		description = "MPV mungil berpintu geser dengan gaya unik. Kabin tinggi, lega untuk enam orang.",
		price = 3800,
		seats = 6,
		maxSpeed = 76,
		reverseSpeed = 24,
		acceleration = 28,
		brake = 80,
		steerAngle = 32,
		color = Color3.fromRGB(240, 150, 40),
		accent = Color3.fromRGB(30, 32, 38),
		body = {
			style = "suv",
			length = 15.74,
			width = 7.53,
			clearance = 0.9,
			lowerHeight = 2.8,
			cabinHeight = 2.8,
			cabinFront = 0.27,
			cabinBack = 0.98,
			rakeFront = 2,
			rakeBack = 1,
			wheelRadius = 1.09,
			wheelWidth = 0.9,
			wheelbase = 10.13,
			seatX = 1.3,
			seatSpread = 1.2,
			seatSpacing = 2.7,
			wheelTrack = 2.9,
			wheelShift = 0.1,
			seatY = 0.9,
			shellDrop = 0.46,
		},
	},
	{
		-- SUV kota ala CR-V (nama plesetan). Bodi dari model unduhan pemilik; templat CarShells.serfi.
		id = "serfi",
		name = "Serfi Turbo",
		class = "SUV Kota",
		description = "SUV kota yang gagah dan nyaman. Tenaga turbo, kabin senyap, muat lima orang.",
		price = 7500,
		seats = 5,
		maxSpeed = 98,
		reverseSpeed = 24,
		acceleration = 36,
		brake = 90,
		steerAngle = 32,
		color = Color3.fromRGB(238, 238, 242),
		accent = Color3.fromRGB(30, 32, 38),
		body = {
			style = "suv",
			length = 16.91,
			width = 7.5,
			clearance = 0.9,
			lowerHeight = 2.8,
			cabinHeight = 2.8,
			cabinFront = 0.27,
			cabinBack = 0.98,
			rakeFront = 2,
			rakeBack = 1,
			wheelRadius = 1.34,
			wheelWidth = 1.05,
			wheelbase = 9.82,
			seatX = 1.3,
			seatSpread = 1.2,
			wheelTrack = 2.88,
			wheelShift = -0.09,
			seatY = 0.75,
			shellDrop = -0.45,
		},
	},
} :: { VehicleDef }

-- Kendaraan dinas: gratis, tidak dijual di dealer, dan hanya bisa dikeluarkan
-- pemain yang sedang menjalani pekerjaan `job` (lihat JobConfig). Menambah
-- kendaraan dinas untuk pekerjaan lain = menambah satu entri di sini.
VehicleConfig.SERVICE = {
	{
		id = "ambulans",
		name = "Ambulans",
		class = "Kendaraan Dinas",
		description = "Mengantar dokter ke pasien dengan cepat dan aman.",
		price = 0,
		job = "dokter",
		seats = 4,
		maxSpeed = 70,
		reverseSpeed = 22,
		acceleration = 28,
		brake = 80,
		steerAngle = 31,
		color = Color3.fromRGB(245, 247, 250),
		accent = Color3.fromRGB(40, 180, 160),
		body = {
			style = "van",
			length = 17,
			width = 8.24,
			clearance = 0.9,
			lowerHeight = 3,
			cabinHeight = 4.15,
			cabinFront = 0.1,
			cabinBack = 0.6,
			rakeFront = 0.4,
			rakeBack = 0.3,
			wheelRadius = 1.33,
			wheelWidth = 0.9,
			wheelbase = 10.02,
			seatX = 1.71,
			lightBar = { Color3.fromRGB(255, 60, 60), Color3.fromRGB(60, 120, 255) },
			band = Color3.fromRGB(40, 180, 160),
			sideText = "AMBULANS",
			box = { height = 4.2, color = Color3.fromRGB(245, 247, 250) },
			wheelTrack = 3.07,
			wheelShift = -0.07,
			seatY = 2.2,
			shellDrop = -0.22,
		},
	},
	{
		id = "bus",
		name = "Bus Kota",
		class = "Kendaraan Dinas",
		description = "Bus kuning untuk mengantar penumpang keliling kota.",
		price = 0,
		job = "sopir",
		seats = 14,
		maxSpeed = 66,
		reverseSpeed = 20,
		acceleration = 22,
		brake = 80,
		steerAngle = 30,
		color = Color3.fromRGB(250, 196, 50),
		accent = Color3.fromRGB(40, 60, 110),
		body = {
			style = "truck",
			length = 24,
			width = 7.38,
			clearance = 0.9,
			lowerHeight = 5.5,
			cabinHeight = 3.6,
			cabinFront = 0.02,
			cabinBack = 0.96,
			rakeFront = 1.3,
			rakeBack = 0.4,
			wheelRadius = 1.25,
			wheelWidth = 0.78,
			wheelbase = 11.31,
			seatSpacing = 3,
			seatSpread = 1.9,
			band = Color3.fromRGB(40, 60, 110),
			sideText = "BUS KOTA",
			wheelTrack = 2.81,
			wheelShift = -0.415,
			shellDrop = 0.9,
			seatY = 2.2,
		},
	},
	{
		id = "damkar",
		name = "Mobil Pemadam",
		class = "Kendaraan Dinas",
		description = "Truk merah besar dengan tangga, siap memadamkan api.",
		price = 0,
		job = "pemadam",
		seats = 2,
		maxSpeed = 62,
		reverseSpeed = 20,
		acceleration = 24,
		brake = 80,
		steerAngle = 30,
		color = Color3.fromRGB(215, 50, 45),
		accent = Color3.fromRGB(250, 250, 250),
		body = {
			style = "truck",
			length = 20,
			width = 8.09,
			clearance = 0.9,
			lowerHeight = 3.4,
			cabinHeight = 3.1,
			cabinFront = 0.05,
			cabinBack = 0.28,
			rakeFront = 1.1,
			rakeBack = 0.3,
			wheelRadius = 1.46,
			wheelWidth = 0.97,
			wheelbase = 11.24,
			lightBar = { Color3.fromRGB(255, 70, 50), Color3.fromRGB(255, 190, 40) },
			band = Color3.fromRGB(250, 250, 250),
			sideText = "PEMADAM",
			box = { height = 3.4, color = Color3.fromRGB(215, 50, 45) },
			ladder = true,
			wheelTrack = 3.1,
			shellDrop = -0.13,
			seatY = 2.3,
			wheelShift = -0.03,
		},
	},
	{
		id = "damkarTangga",
		name = "Truk Tangga",
		class = "Kendaraan Dinas",
		description = "Truk pemadam besar dengan tangga panjang untuk gedung tinggi.",
		price = 0,
		job = "pemadam",
		extra = true,
		seats = 2,
		maxSpeed = 56,
		reverseSpeed = 18,
		acceleration = 20,
		brake = 80,
		steerAngle = 28,
		color = Color3.fromRGB(205, 40, 36),
		accent = Color3.fromRGB(250, 250, 250),
		body = {
			style = "truck",
			length = 24,
			width = 7.9,
			clearance = 0.9,
			lowerHeight = 3.4,
			cabinHeight = 3,
			cabinFront = 0.05,
			cabinBack = 0.25,
			rakeFront = 2.1,
			rakeBack = 0.3,
			wheelRadius = 1.4,
			wheelWidth = 0.94,
			wheelbase = 11.7,
			lightBar = { Color3.fromRGB(255, 70, 50), Color3.fromRGB(255, 190, 40) },
			band = Color3.fromRGB(250, 250, 250),
			sideText = "TRUK TANGGA",
			box = { height = 3.6, color = Color3.fromRGB(205, 40, 36) },
			ladder = true,
			bigLadder = true,
			wheelTrack = 3.04,
			shellDrop = 0.9,
			seatY = 2.3,
			wheelShift = -1.64,
		},
	},
	{
		id = "patroli",
		name = "Mobil Patroli",
		class = "Kendaraan Dinas",
		description = "Mobil polisi untuk berpatroli menjaga kota.",
		price = 0,
		job = "polisi",
		seats = 4,
		maxSpeed = 76,
		reverseSpeed = 24,
		acceleration = 30,
		brake = 85,
		steerAngle = 32,
		color = Color3.fromRGB(245, 247, 250),
		accent = Color3.fromRGB(40, 80, 190),
		body = {
			style = "sedan",
			length = 17.5,
			width = 7.43,
			clearance = 0.9,
			lowerHeight = 2.4,
			cabinHeight = 2.6,
			cabinFront = 0.2,
			cabinBack = 0.8,
			rakeFront = 3.05,
			rakeBack = 1.7,
			wheelRadius = 1.54,
			wheelWidth = 1.46,
			wheelbase = 9.92,
			lightBar = { Color3.fromRGB(60, 110, 255), Color3.fromRGB(255, 70, 60) },
			band = Color3.fromRGB(40, 80, 190),
			sideText = "POLISI",
			wheelTrack = 2.58,
			wheelShift = -0.68,
			shellDrop = 0.82,
			seatY = 1.1,
		},
	},
	{
		-- Mesh bodi: ReplicatedStorage.Assets.CarShells.ojek (salinan templat motor "lincah" buatan Blender).
		id = "ojek",
		name = "Motor Ojek",
		class = "Kendaraan Dinas",
		description = "Motor skuter oranye untuk mengantar penumpang dan pesanan.",
		price = 0,
		job = "ojol",
		seats = 2,
		maxSpeed = 62,
		reverseSpeed = 12,
		acceleration = 30,
		brake = 70,
		steerAngle = 30,
		color = Color3.fromRGB(255, 150, 40),
		accent = Color3.fromRGB(40, 50, 70),
		body = {
			style = "bike",
			bike = true,
			length = 10.5,
			width = 3.74,
			clearance = 0.9,
			lowerHeight = 1.5,
			cabinHeight = 0.6,
			cabinFront = 0.414,
			cabinBack = 0.92,
			rakeFront = 0.5,
			rakeBack = 0.5,
			wheelRadius = 1.59,
			wheelWidth = 1.67,
			wheelbase = 7.33,
			wheelShift = -0.375,
			shellDrop = 0.865,
			seatY = 2.7,
			wheelTrack = 1.8,
			grip = Vector3.new(1.55, 5.6, -1.7),
			peg = Vector3.new(1, 2, 0),
		},
	},
	{
		-- Mesh bodi: CarShells.angkot (salinan templat van "ambulans" buatan Blender, dicat hijau).
		id = "angkot",
		name = "Angkot",
		class = "Kendaraan Dinas",
		description = "Angkot hijau untuk mengangkut banyak penumpang keliling kota.",
		price = 0,
		job = "angkot",
		seats = 10,
		maxSpeed = 64,
		reverseSpeed = 20,
		acceleration = 24,
		brake = 80,
		steerAngle = 31,
		color = Color3.fromRGB(70, 170, 120),
		accent = Color3.fromRGB(250, 220, 90),
		body = {
			style = "van",
			length = 17,
			width = 8.16,
			clearance = 0.9,
			lowerHeight = 5,
			cabinHeight = 3,
			cabinFront = 0.05,
			cabinBack = 0.42,
			rakeFront = 1.55,
			rakeBack = 0.3,
			wheelRadius = 1.24,
			wheelWidth = 0.86,
			wheelbase = 9.84,
			bench = true,
			seatSpacing = 2.6,
			seatEndZ = 7.4,
			band = Color3.fromRGB(250, 220, 90),
			sideText = "ANGKOT 07",
			box = { height = 4.2, color = Color3.fromRGB(70, 170, 120) },
			wheelTrack = 3.03,
			wheelShift = 0.04,
			shellDrop = -0.23,
			seatY = 2.3,
		},
	},
} :: { VehicleDef }

local byId: { [string]: VehicleDef } = {}
local byJob: { [string]: VehicleDef } = {}
for _, def in VehicleConfig.LIST do
	assert(byId[def.id] == nil, "id kendaraan ganda: " .. def.id)
	byId[def.id] = def
end
for _, def in VehicleConfig.SERVICE do
	assert(byId[def.id] == nil, "id kendaraan ganda: " .. def.id)
	assert(def.job ~= nil, "kendaraan dinas tanpa pekerjaan: " .. def.id)
	byId[def.id] = def
	if not def.extra then
		byJob[def.job :: string] = def
	end
end

-- Mengembalikan definisi kendaraan, atau nil jika id tidak dikenal.
-- Aman dipanggil dengan nilai apa pun dari client.
function VehicleConfig.get(id: any): VehicleDef?
	if type(id) ~= "string" or #id > 32 then
		return nil
	end
	return byId[id]
end

-- Kendaraan dinas untuk pekerjaan `jobId`, atau nil jika pekerjaan itu tidak punya.
function VehicleConfig.forJob(jobId: any): VehicleDef?
	if type(jobId) ~= "string" then
		return nil
	end
	return byJob[jobId]
end

-- Kendaraan dinas tambahan (tombol kedua di menu pekerjaan) untuk `jobId`, atau nil.
function VehicleConfig.extraForJob(jobId: any): VehicleDef?
	if type(jobId) ~= "string" then
		return nil
	end
	for _, def in VehicleConfig.SERVICE do
		if def.job == jobId and def.extra then
			return def
		end
	end
	return nil
end

-- "kancil,serasi" -> { kancil = true, serasi = true }
function VehicleConfig.parseOwned(value: any): { [string]: boolean }
	local owned: { [string]: boolean } = {}
	if type(value) == "string" then
		for id in value:gmatch("[^,]+") do
			owned[id] = true
		end
	end
	return owned
end

return VehicleConfig
