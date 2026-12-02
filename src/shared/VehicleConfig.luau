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
		-- Mobil drag hatchback ala Jazz RS (nama plesetan). Bodi, roda depan/belakang (slick), sayap, lampu dan
		-- wheelie bar adalah bagian terpisah di ReplicatedStorage.Assets.CarShells.kancil (Blender: tools/blender/mobil_balap.py).
		id = "kancil",
		name = "Jaz RS Drag",
		class = "Mobil Drag",
		description = "Hatchback RS versi drag: ban slick lebar, sayap besar, dan wheelie bar. Cepat sekali saat start!",
		price = 400,
		seats = 4,
		maxSpeed = 68,
		reverseSpeed = 22,
		acceleration = 40,
		brake = 75,
		steerAngle = 33,
		color = Color3.fromRGB(226, 54, 54),
		accent = Color3.fromRGB(255, 255, 255),
		body = {
			style = "hatch",
			length = 14.8,
			width = 6.44,
			clearance = 0.9,
			lowerHeight = 2.4,
			cabinHeight = 2.9,
			cabinFront = 0.3,
			cabinBack = 0.95,
			rakeFront = 1.55,
			rakeBack = 0.7,
			wheelRadius = 1.2,
			wheelWidth = 1.2,
			wheelbase = 9.36,
			seatX = 1.2,
			seatSpread = 1.25,
			wheelTrack = 2.5,
			seatY = 1.0,
			shellDrop = 0.1,
			wheelShift = 0,
		},
	},
	{
		-- Hatchback drag ala Civic Estilo (nama plesetan), favorit drag race Indonesia. Bodi: CarShells.serasi.
		id = "serasi",
		name = "Sivik Estilo Drag",
		class = "Hatchback Drag",
		description = "Hatchback tiga pintu legendaris arena drag. Ban slick, sayap GT, dan wheelie bar.",
		price = 2500,
		seats = 4,
		maxSpeed = 84,
		reverseSpeed = 24,
		acceleration = 34,
		brake = 85,
		steerAngle = 38,
		color = Color3.fromRGB(52, 120, 220),
		accent = Color3.fromRGB(225, 230, 240),
		body = {
			style = "sedan",
			length = 15,
			width = 6.42,
			clearance = 0.9,
			lowerHeight = 2.4,
			cabinHeight = 2.5,
			cabinFront = 0.36,
			cabinBack = 0.8,
			rakeFront = 3.05,
			rakeBack = 1.7,
			wheelRadius = 1.2,
			wheelWidth = 1.3,
			wheelbase = 9.5,
			seatX = 1.2,
			seatSpread = 1.0,
			wheelTrack = 2.5,
			wheelShift = 0,
			seatY = 0.75,
			shellDrop = 0.2,
		},
	},
	{
		-- SUV drag ala Pajero Sport (nama plesetan): ban slick belakang, sayap atap, wheelie bar. Bodi: CarShells.jelajah.
		id = "jelajah",
		name = "Pajera Drag",
		class = "SUV Drag",
		description = "SUV besar versi drag: ban slick lebar, sayap di atap, dan wheelie bar. Gagah dan kencang!",
		price = 6000,
		seats = 4,
		maxSpeed = 82,
		reverseSpeed = 24,
		acceleration = 38,
		brake = 85,
		steerAngle = 33,
		color = Color3.fromRGB(240, 240, 242),
		accent = Color3.fromRGB(30, 32, 38),
		body = {
			style = "suv",
			length = 17.6,
			width = 6.89,
			clearance = 0.9,
			lowerHeight = 2.8,
			cabinHeight = 2.8,
			cabinFront = 0.28,
			cabinBack = 0.98,
			rakeFront = 2.75,
			rakeBack = 0.6,
			wheelRadius = 1.5,
			wheelWidth = 1.5,
			wheelbase = 10.3,
			seatX = 1.3,
			seatSpread = 1.1,
			wheelTrack = 2.6,
			wheelShift = 0,
			seatY = 1.8,
			shellDrop = -0.25,
		},
	},
	{
		-- Sedan turbo bersayap ala Lancer Evo (nama plesetan). Bodi: CarShells.kilat (tools/blender/mobil_balap.py).
		id = "kilat",
		name = "Lanser Epo",
		class = "Sedan Turbo",
		description = "Sedan turbo bersayap besar, paling kencang di Kota ROBLOCK. Jagoan drag dan reli.",
		price = 15000,
		seats = 4,
		maxSpeed = 120,
		reverseSpeed = 26,
		acceleration = 48,
		brake = 115,
		steerAngle = 30,
		color = Color3.fromRGB(250, 208, 60),
		accent = Color3.fromRGB(30, 32, 38),
		body = {
			style = "sport",
			length = 16.8,
			width = 6.72,
			clearance = 0.9,
			lowerHeight = 2.2,
			cabinHeight = 2.2,
			cabinFront = 0.33,
			cabinBack = 0.82,
			rakeFront = 2.98,
			rakeBack = 2.4,
			wheelRadius = 1.25,
			wheelWidth = 1.4,
			wheelbase = 9.7,
			spoiler = true,
			seatX = 1.2,
			seatSpread = 1.0,
			wheelTrack = 2.6,
			wheelShift = 0,
			seatY = 0.9,
			shellDrop = 0.15,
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
		maxSpeed = 96,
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
		-- MPV keluarga ala Innova Reborn "cumi darat" (nama plesetan). Bodi: CarShells.innofa (tools/blender/mobil_balap.py).
		id = "innofa",
		name = "Innofa Reborn",
		class = "MPV Keluarga",
		description = "MPV lega dengan gril krom besar. Muat enam orang untuk jalan-jalan bareng keluarga.",
		price = 4500,
		seats = 6,
		maxSpeed = 74,
		reverseSpeed = 24,
		acceleration = 28,
		brake = 80,
		steerAngle = 31,
		color = Color3.fromRGB(245, 245, 248),
		accent = Color3.fromRGB(30, 32, 38),
		body = {
			style = "suv",
			length = 17.5,
			width = 6.9,
			clearance = 0.9,
			lowerHeight = 2.8,
			cabinHeight = 2.8,
			cabinFront = 0.27,
			cabinBack = 0.985,
			rakeFront = 2.75,
			rakeBack = 0.6,
			wheelRadius = 1.35,
			wheelWidth = 1.2,
			wheelbase = 10.1,
			seatX = 1.3,
			seatSpread = 1.2,
			seatSpacing = 3.1,
			wheelTrack = 2.6,
			wheelShift = 0,
			seatY = 1.9,
			shellDrop = -0.1,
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
