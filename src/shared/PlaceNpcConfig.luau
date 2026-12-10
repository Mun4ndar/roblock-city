--!strict
--[[
	PlaceNpcConfig: data NPC penjaga/pengunjung untuk interior kota (Workspace.Map.InteriorKota / InteriorGedung)
	dan bangunan Kompleks (titik bertanda "Npc_*" di Pos Polisi, Kantor Pekerjaan, Toko Kota + kasir Butik).
	Dipakai server PlaceNpcService (muncul hanya saat ada pemain dekat) dan LocStrings.PenjagaTempat (kamus Inggris).

	Semua teks = { Indonesia, Inggris }.
	Koordinat spot interior = offset (x, z) dari PUSAT lantai ("Lantai") ruangan; tinggi dicari otomatis.
	Arah: "N" = -Z, "S" = +Z, "E" = +X, "W" = -X.
]]

local rgb = Color3.fromRGB

export type Text = { string }

export type Role = {
	title: Text,
	outfit: string, -- kunci Shared.UniformClothing
	outfitWoman: string?,
	hat: string?, -- "kasket" | "helm"
	hatColor: Color3?,
	lines: { Text },
}

export type Spot = {
	name: string,
	role: string,
	woman: boolean?,
	child: boolean?,
	at: Vector2?, -- offset dari pusat lantai
	seat: { part: string, near: Vector2 }?, -- duduk di bagian bernama itu terdekat dari offset
	face: string?, -- "N" | "S" | "E" | "W"
	faceTo: Vector2?, -- menghadap ke offset ini
	typing: boolean?, -- duduk sambil mengetik (petugas meja)
	glasses: boolean?,
}

export type Group = {
	folder: string, -- jalur dari Workspace.Map, mis. "InteriorGedung.menaraBiru" (boleh kosong bila origin diisi)
	origin: Vector3?, -- titik acuan di dunia (permukaan lantai) bila ruangan tidak punya part "Lantai"
	radius: number,
	hideNear: Vector3?,
	hideRadius: number?,
	spots: { Spot },
}

local PlaceNpcConfig = {}

PlaceNpcConfig.SKINS = {
	rgb(224, 172, 120),
	rgb(198, 142, 98),
	rgb(168, 112, 76),
	rgb(240, 196, 150),
}
PlaceNpcConfig.HAIRS = {
	rgb(30, 24, 22),
	rgb(52, 36, 28),
	rgb(78, 52, 34),
	rgb(20, 20, 26),
}

local function t(id: string, en: string): Text
	return { id, en }
end

PlaceNpcConfig.ROLES = {
	pustakawan = {
		title = t("Pustakawan", "Librarian"),
		outfit = "batik_kawung",
		outfitWoman = "kebaya_tosca",
		lines = {
			t("Selamat datang di Perpustakaan, Kak! 📚", "Welcome to the Library! 📚"),
			t(
				"Bukunya boleh dipinjam dan dibawa pulang, ya.",
				"You can borrow books and take them home."
			),
			t("Ssst... di sini kita membaca dengan tenang.", "Shh... we read quietly here."),
			t(
				"Buku cerita anak ada di rak yang rendah.",
				"Children's story books are on the low shelves."
			),
		},
	},
	pembaca = {
		title = t("Pengunjung", "Visitor"),
		outfit = "kaos_garis",
		lines = {
			t("Bukunya seru sekali! 📖", "This book is so good! 📖"),
			t("Aku lagi baca cerita petualangan.", "I'm reading an adventure story."),
			t("Halo! Jangan berisik ya 🤫", "Hello! Please keep it quiet 🤫"),
		},
	},
	anak = {
		title = t("Anak", "Child"),
		outfit = "seragam_sd",
		lines = {
			t("Halo, Kak! Aku suka buku bergambar.", "Hi! I love picture books."),
			t("Kakak mau baca bareng aku?", "Want to read together?"),
			t("Dongengnya lucu sekali! 😄", "The story is so funny! 😄"),
		},
	},
	loketBioskop = {
		title = t("Petugas Loket Bioskop", "Cinema Ticket Clerk"),
		outfit = "jas_pesta",
		outfitWoman = "kebaya_merah",
		lines = {
			t("Selamat datang di Bioskop! 🎬", "Welcome to the Cinema! 🎬"),
			t("Mau nonton film apa hari ini?", "Which movie would you like to watch today?"),
			t(
				"Silakan masuk, filmnya segera dimulai.",
				"Please go in, the movie is about to start."
			),
		},
	},
	popcorn = {
		title = t("Penjual Popcorn", "Popcorn Seller"),
		outfit = "kaos_garis",
		lines = {
			t("Popcorn hangat, renyah, dan gurih! 🍿", "Warm, crunchy popcorn! 🍿"),
			t("Nonton paling enak sambil ngemil.", "Movies are best with a snack."),
			t("Terima kasih sudah mampir! 😊", "Thanks for stopping by! 😊"),
		},
	},
	penonton = {
		title = t("Penonton", "Moviegoer"),
		outfit = "kaos_garis",
		lines = {
			t("Ssst, filmnya sudah mau mulai! 🤫", "Shh, the movie is about to start! 🤫"),
			t("Aku suka duduk di barisan tengah.", "I like the middle rows."),
			t("Filmnya seru banget! 🍿", "This movie is awesome! 🍿"),
		},
	},
	petugasPos = {
		title = t("Petugas Pos", "Post Officer"),
		outfit = "kurir",
		hat = "kasket",
		hatColor = rgb(240, 130, 40),
		lines = {
			t("Mau kirim surat atau paket, Kak? 📮", "Want to send a letter or a parcel? 📮"),
			t(
				"Tulis alamat dengan jelas ya, supaya cepat sampai.",
				"Write the address clearly so it arrives fast."
			),
			t("Prangko bergambar lucu ada di sini.", "We have stamps with cute pictures here."),
		},
	},
	pengantre = {
		title = t("Pengunjung", "Visitor"),
		outfit = "kaos_garis",
		lines = {
			t(
				"Aku lagi antre kirim surat buat nenek. ✉️",
				"I'm queuing to mail a letter to Grandma. ✉️"
			),
			t("Antre yang rapi ya, Kak!", "Please queue nicely!"),
		},
	},
	pembawaAcara = {
		title = t("Pembawa Acara", "Host"),
		outfit = "jas_pesta",
		outfitWoman = "kebaya_merah",
		lines = {
			t("Selamat datang di acara kita! 🎤", "Welcome to our event! 🎤"),
			t("Silakan duduk yang rapi ya, Kak!", "Please take a seat, everyone!"),
			t(
				"Beri tepuk tangan untuk kita semua! 👏",
				"A round of applause for all of us! 👏"
			),
		},
	},
	hadirin = {
		title = t("Hadirin", "Guest"),
		outfit = "batik_mega",
		outfitWoman = "kebaya_tosca",
		lines = {
			t("Acaranya meriah sekali! 👏", "What a lively event! 👏"),
			t("Aku datang bersama keluarga.", "I came with my family."),
			t("Halo, Kak! Duduk di sini juga boleh.", "Hi! You can sit here too."),
		},
	},
	montir = {
		title = t("Montir", "Mechanic"),
		outfit = "mekanik",
		hat = "kasket",
		hatColor = rgb(40, 70, 130),
		lines = {
			t("Mobilnya lagi diperiksa dulu ya 🔧", "The car is being checked first 🔧"),
			t("Kalau ada bunyi aneh, bawa ke sini.", "If you hear a strange noise, bring it here."),
			t("Ban dan oli sudah dicek semua!", "Tires and oil are all checked!"),
		},
	},
	resepsionis = {
		title = t("Resepsionis", "Receptionist"),
		outfit = "batik_parang",
		outfitWoman = "kebaya_merah",
		lines = {
			t(
				"Selamat datang! Ada yang bisa saya bantu? 😊",
				"Welcome! How can I help you? 😊"
			),
			t("Lift ada di sebelah sana, Kak.", "The lifts are over there."),
			t("Silakan, Kak. Semoga harimu menyenangkan!", "Please go ahead. Have a lovely day!"),
			t("Kami buka setiap hari.", "We are open every day."),
		},
	},
	resepsionisHotel = {
		title = t("Resepsionis Hotel", "Hotel Receptionist"),
		outfit = "jas_pesta",
		outfitWoman = "kebaya_merah",
		lines = {
			t("Selamat datang di hotel kami! 😊", "Welcome to our hotel! 😊"),
			t(
				"Mau menginap, Kak? Silakan duduk dulu.",
				"Would you like to stay? Please have a seat."
			),
			t("Lift ada di sebelah sana.", "The lifts are over there."),
		},
	},
	satpam = {
		title = t("Satpam", "Security Guard"),
		outfit = "polisi",
		hat = "kasket",
		hatColor = rgb(30, 40, 70),
		lines = {
			t("Selamat datang! 😊", "Welcome! 😊"),
			t("Aman terkendali, Kak!", "Everything is under control!"),
			t("Kalau tersesat, tanya saya saja.", "If you get lost, just ask me."),
		},
	},
	penghuni = {
		title = t("Penghuni", "Resident"),
		outfit = "kaos_garis",
		lines = {
			t("Halo, tetangga! 👋", "Hello, neighbour! 👋"),
			t("Aku lagi menunggu lift.", "I'm waiting for the lift."),
			t(
				"Dari lantai atas pemandangannya bagus lho!",
				"The view from the upper floors is great!"
			),
		},
	},
	penjualMakan = {
		title = t("Penjual Makanan", "Food Seller"),
		outfit = "kaos_garis",
		lines = {
			t("Silakan pilih, Kak! Masih hangat 🍜", "Please choose, still warm! 🍜"),
			t("Porsinya banyak, harganya bersahabat!", "Big portions, friendly prices!"),
			t("Terima kasih sudah mampir! 😊", "Thanks for stopping by! 😊"),
		},
	},
	pengunjungMakan = {
		title = t("Pengunjung", "Visitor"),
		outfit = "kaos_garis",
		lines = {
			t("Enak sekali makanannya! 😋", "The food is delicious! 😋"),
			t("Pujasera ini ramai ya.", "This food court is lively."),
			t("Mau coba lapak sebelah?", "Want to try the next stall?"),
		},
	},
	informasi = {
		title = t("Petugas Informasi", "Information Officer"),
		outfit = "batik_mega",
		outfitWoman = "kebaya_tosca",
		lines = {
			t("Butuh petunjuk arah? Tanya saya saja!", "Need directions? Just ask me!"),
			t("Selamat datang di Pusat Bisnis!", "Welcome to the Business Center!"),
			t("Lapak makanan ada di sisi sana.", "The food stalls are over there."),
		},
	},
	checkin = {
		title = t("Petugas Check-in", "Check-in Officer"),
		outfit = "pilot",
		outfitWoman = "kebaya_merah",
		lines = {
			t("Selamat datang di bandara! ✈️", "Welcome to the airport! ✈️"),
			t("Tiket dan kopernya sudah siap, Kak?", "Are your ticket and luggage ready?"),
			t("Semoga perjalananmu menyenangkan!", "Have a pleasant trip!"),
		},
	},
	penumpang = {
		title = t("Penumpang", "Passenger"),
		outfit = "kaos_garis",
		lines = {
			t("Penerbanganku sebentar lagi ✈️", "My flight is soon ✈️"),
			t("Aku mau liburan ke pantai!", "I'm going on holiday to the beach!"),
			t("Semoga pesawatnya tidak terlambat.", "I hope the plane isn't late."),
		},
	},
	barista = {
		title = t("Barista Bandara", "Airport Barista"),
		outfit = "kaos_garis",
		lines = {
			t("Kopi atau cokelat hangat, Kak? ☕", "Coffee or hot chocolate? ☕"),
			t("Silakan menunggu sambil duduk santai.", "Please wait and relax in a seat."),
		},
	},
	piketDamkar = {
		title = t("Petugas Piket Damkar", "Fire Station Duty Officer"),
		outfit = "pemadam",
		hat = "kasket",
		hatColor = rgb(200, 50, 40),
		lines = {
			t(
				"Damkar siap membantu kapan saja! 🚒",
				"The fire team is ready to help any time! 🚒"
			),
			t("Kalau ada kebakaran, telepon 113 ya.", "If there is a fire, call 113."),
			t(
				"Alat pemadam boleh dilihat, tapi jangan dipegang ya.",
				"You can look at the equipment, but please don't touch it."
			),
		},
	},
	petugasDamkar = {
		title = t("Petugas Damkar", "Firefighter"),
		outfit = "pemadam",
		hat = "helm",
		hatColor = rgb(250, 200, 40),
		lines = {
			t(
				"Halo! Aku latihan turun lewat tiang. 🧑‍🚒",
				"Hi! I'm practising the fire pole. 🧑‍🚒"
			),
			t("Pemadam itu pahlawan kota!", "Firefighters are city heroes!"),
		},
	},
	-- bangunan Kompleks (dikunci atribut Peran pada titik Npc_*)
	["Polwan Pendamping Anak"] = {
		title = t("Polwan Pendamping Anak", "Child Support Police Officer"),
		outfit = "polisi",
		outfitWoman = "polisi",
		hat = "kasket",
		hatColor = rgb(30, 40, 70),
		lines = {
			t(
				"Adik tersesat? Jangan takut, Kakak bantu ya 😊",
				"Lost? Don't be scared, I'll help you 😊"
			),
			t("Polisi itu sahabat anak-anak!", "Police are friends of children!"),
			t(
				"Selalu lihat kiri-kanan sebelum menyeberang.",
				"Always look left and right before crossing."
			),
		},
	},
	["Petugas Piket"] = {
		title = t("Petugas Piket", "Duty Officer"),
		outfit = "polisi",
		hat = "kasket",
		hatColor = rgb(30, 40, 70),
		lines = {
			t("Selamat datang di Pos Polisi!", "Welcome to the Police Post!"),
			t("Ada yang bisa dibantu, Kak?", "How can I help you?"),
			t("Hati-hati di jalan ya 🚦", "Take care on the road 🚦"),
		},
	},
	["Staf Administrasi"] = {
		title = t("Staf Administrasi", "Administrative Staff"),
		outfit = "kebaya_tosca",
		lines = {
			t(
				"Barang hilang? Isi buku laporan ini ya.",
				"Lost something? Please fill in this report book."
			),
			t("Selamat datang, Kak! 😊", "Welcome! 😊"),
		},
	},
	["Petugas Loket"] = {
		title = t("Petugas Loket Bus", "Bus Ticket Clerk"),
		outfit = "sopir",
		hat = "kasket",
		hatColor = rgb(40, 110, 90),
		lines = {
			t("Selamat datang di Terminal Bus! 🚌", "Welcome to the Bus Terminal! 🚌"),
			t("Mau naik bus ke mana, Kak?", "Where would you like to go by bus?"),
			t("Jadi sopir bus itu seru, lho!", "Being a bus driver is fun!"),
		},
	},
	["Petugas Ojol"] = {
		title = t("Petugas Ojol", "Ride-hailing Officer"),
		outfit = "ojol",
		hat = "helm",
		hatColor = rgb(40, 160, 70),
		lines = {
			t("Ojek online siap antar, Kak! 🛵", "Our bike taxis are ready! 🛵"),
			t("Pakai helm ya, biar aman.", "Wear a helmet to stay safe."),
		},
	},
	["Petugas Angkot"] = {
		title = t("Petugas Angkot", "Minibus Officer"),
		outfit = "angkot",
		hat = "kasket",
		hatColor = rgb(230, 120, 30),
		lines = {
			t("Angkot, angkot! Ayo naik, Kak! 🚐", "Minibus! Hop on, everyone! 🚐"),
			t("Ongkosnya murah, duduknya nyaman.", "Cheap fare, comfy seats."),
		},
	},
	["Petugas Kurir"] = {
		title = t("Petugas Kurir", "Courier Officer"),
		outfit = "kurir",
		hat = "kasket",
		hatColor = rgb(240, 130, 40),
		lines = {
			t("Ada paket yang harus diantar? 📦", "Any parcels to deliver? 📦"),
			t("Kurir itu keliling kota tiap hari!", "Couriers ride around the city every day!"),
		},
	},
	["Penjaga Toko"] = {
		title = t("Penjaga Toko Elektronik", "Electronics Shop Keeper"),
		outfit = "kaos_garis",
		lines = {
			t("Selamat datang di Toko Elektronik! 📱", "Welcome to the Electronics Shop! 📱"),
			t(
				"Lampu, kipas, dan radio ada di rak ini.",
				"Lamps, fans and radios are on this shelf."
			),
			t("Hati-hati kalau pegang kabel ya.", "Be careful with the cables."),
		},
	},
	["Teller"] = {
		title = t("Teller Bank", "Bank Teller"),
		outfit = "batik_mega",
		lines = {
			t("Selamat datang di Bank Kota! 🏦", "Welcome to City Bank! 🏦"),
			t("Menabung itu kebiasaan baik, lho!", "Saving money is a good habit!"),
			t("Uang jajan ditabung sedikit-sedikit ya.", "Save a little of your pocket money."),
		},
	},
	["Koki Pizza"] = {
		title = t("Koki Pizza", "Pizza Chef"),
		outfit = "kaos_garis",
		hat = "kasket",
		hatColor = rgb(250, 250, 248),
		lines = {
			t("Pizza panas baru keluar dari oven! 🍕", "Hot pizza fresh from the oven! 🍕"),
			t("Mau keju yang banyak?", "Extra cheese?"),
		},
	},
	["Kasir"] = {
		title = t("Kasir Swalayan", "Supermarket Cashier"),
		outfit = "kaos_garis",
		lines = {
			t("Selamat berbelanja di Swalayan! 🛒", "Happy shopping at the Supermarket! 🛒"),
			t("Terima kasih sudah berbelanja, Kak!", "Thank you for shopping!"),
		},
	},
	["Kasir Butik"] = {
		title = t("Kasir Butik", "Boutique Cashier"),
		outfit = "kebaya_merah",
		lines = {
			t("Selamat datang di Butik Baju! 👗", "Welcome to the Clothing Boutique! 👗"),
			t("Mau coba baju yang mana, Kak?", "Which outfit would you like to try?"),
			t("Cerminnya ada di sebelah sana.", "The mirrors are over there."),
		},
	},
}

local V = Vector2.new

local function spot(name: string, role: string, extra: any): Spot
	local s: any = { name = name, role = role }
	for k, v in extra do
		s[k] = v
	end
	return s :: Spot
end

-- ---------------------------------------------------------------- interior kota
local GROUPS: { Group } = {
	{
		folder = "InteriorKota.Perpustakaan",
		radius = 80,
		spots = {
			spot("Bu Rini", "pustakawan", {
				woman = true,
				seat = { part = "Kursi", near = V(20, 10.6) },
				typing = true,
				face = "S",
				glasses = true,
			}),
			spot(
				"Dito",
				"anak",
				{ child = true, seat = { part = "PufAnak", near = V(-18, 8) }, faceTo = V(-20, 12) }
			),
			spot(
				"Kak Fajar",
				"pembaca",
				{ seat = { part = "Kursi", near = V(-11.4, -7.9) }, face = "N" }
			),
		},
	},
	{
		folder = "InteriorKota.Bioskop",
		radius = 80,
		spots = {
			spot("Mbak Tari", "loketBioskop", { woman = true, at = V(-18, 15.7), face = "S" }),
			spot("Mas Bayu", "popcorn", { at = V(18, 15.7), face = "S" }),
			spot(
				"Kak Rafi",
				"penonton",
				{ seat = { part = "KursiBioskop", near = V(-8, -5) }, face = "N" }
			),
			spot(
				"Kak Nia",
				"penonton",
				{ woman = true, seat = { part = "KursiBioskop", near = V(-5.2, -5) }, face = "N" }
			),
			spot(
				"Bu Wati",
				"penonton",
				{ woman = true, seat = { part = "KursiBioskop", near = V(10, 1) }, face = "N" }
			),
		},
	},
	{
		folder = "InteriorKota.KantorPos",
		radius = 70,
		spots = {
			spot(
				"Pak Joko",
				"petugasPos",
				{ seat = { part = "Kursi", near = V(-12.5, -11) }, typing = true, face = "S" }
			),
			spot("Bu Yuni", "petugasPos", {
				woman = true,
				seat = { part = "Kursi", near = V(12.5, -11) },
				typing = true,
				face = "S",
			}),
			spot("Pak Hasan", "pengantre", { at = V(-3, 1.5), face = "N" }),
		},
	},
	{
		folder = "InteriorKota.Aula",
		radius = 75,
		spots = {
			spot("Pak Surya", "pembawaAcara", { at = V(5, -16.5), face = "S" }),
			spot(
				"Bu Lestari",
				"hadirin",
				{ woman = true, seat = { part = "Kursi", near = V(-8, 8) }, face = "N" }
			),
			spot("Pak Darmo", "hadirin", { seat = { part = "Kursi", near = V(4, 8) }, face = "N" }),
			spot(
				"Nenek Ijah",
				"hadirin",
				{ woman = true, seat = { part = "Kursi", near = V(10, 13) }, face = "N" }
			),
		},
	},
	{
		folder = "InteriorKota.Bengkel",
		radius = 70,
		spots = {
			spot("Bang Ucup", "montir", { at = V(5.5, -1), face = "W" }),
			spot("Mas Agus", "montir", { at = V(3, -14.4), face = "S" }),
		},
	},
}

-- ---------------------------------------------------------------- lobi gedung
local TOWER_NAMES = {
	{ "Bu Citra", true },
	{ "Pak Hendri", false },
	{ "Mbak Ayu", true },
	{ "Mas Ilham", false },
	{ "Bu Dewi", true },
	{ "Pak Anton", false },
}
local TOWERS = {
	"menaraBiru",
	"menaraKembarA",
	"menaraKembarB",
	"kantorToska",
	"kantorTerang",
	"menaraToska",
	"kantorPusat",
	"kantorKecil",
	"menaraRoblock",
	"kantorGelap",
	"kantorPutih",
}
for index, folder in TOWERS do
	local who = TOWER_NAMES[(index - 1) % #TOWER_NAMES + 1]
	table.insert(GROUPS, {
		folder = "InteriorGedung." .. folder,
		radius = 70,
		spots = {
			spot(who[1] :: string, "resepsionis", {
				woman = who[2],
				seat = { part = "Kursi", near = V(0, -8.6) },
				typing = true,
				face = "S",
			}),
		},
	})
end
table.insert(GROUPS, {
	folder = "InteriorGedung.hotelDowntown",
	radius = 70,
	spots = {
		spot("Mbak Salsa", "resepsionisHotel", {
			woman = true,
			seat = { part = "Kursi", near = V(0, -8.6) },
			typing = true,
			face = "S",
		}),
	},
})

-- ---------------------------------------------------------------- apartemen
local APTS = {
	"aptSelatan",
	"aptKrem",
	"aptHijau",
	"aptLaut",
	"aptUjung",
	"aptBata",
	"aptKuning",
	"aptTaman",
	"aptPink",
	"aptMint",
}
local GUARDS = { "Pak Slamet", "Pak Yanto", "Pak Bambang", "Pak Eko", "Pak Wawan" }
local RESIDENTS = {
	{ "Bu Ratna", true },
	{ "Kak Deni", false },
	{ "Bu Mira", true },
	{ "Pak Heru", false },
	{ "Mbak Putri", true },
}
for index, folder in APTS do
	local resident = RESIDENTS[(index - 1) % #RESIDENTS + 1]
	table.insert(GROUPS, {
		folder = "InteriorGedung." .. folder,
		radius = 65,
		spots = {
			spot(GUARDS[(index - 1) % #GUARDS + 1], "satpam", {
				seat = { part = "Kursi", near = V(5, -9.6) },
				typing = true,
				face = "S",
			}),
			spot(
				resident[1] :: string,
				"penghuni",
				{ woman = resident[2], at = V(-9.5, -9.5), face = "N" }
			),
		},
	})
end

-- ---------------------------------------------------------------- gedung khusus
table.insert(GROUPS, {
	folder = "InteriorGedung.PusatBisnis",
	radius = 85,
	spots = {
		spot("Pak Rahman", "penjualMakan", { at = V(-27, -17.9), face = "S" }),
		spot("Bu Endang", "penjualMakan", { woman = true, at = V(-9, -17.9), face = "S" }),
		spot("Mas Dani", "penjualMakan", { at = V(9, -17.9), face = "S" }),
		spot("Bu Siti", "penjualMakan", { woman = true, at = V(27, -17.9), face = "S" }),
		spot("Mbak Rina", "informasi", {
			woman = true,
			seat = { part = "Kursi", near = V(28, 12.4) },
			typing = true,
			face = "S",
		}),
		spot(
			"Kak Gilang",
			"pengunjungMakan",
			{ seat = { part = "Cushion", near = V(-18, 14) }, face = "N" }
		),
		spot(
			"Bu Tina",
			"pengunjungMakan",
			{ woman = true, seat = { part = "Cushion", near = V(21.6, 8) }, face = "S" }
		),
		spot("Lala", "anak", {
			child = true,
			woman = true,
			seat = { part = "Cushion", near = V(1.6, -4) },
			face = "S",
		}),
	},
})
-- terminal bandara yang dimasuki langsung (map/BuildTerminalDalam.luau); offset dari pusat terminal
table.insert(GROUPS, {
	folder = "Airport.BandaraBaru.TerminalDalam",
	origin = Vector3.new(-975, 1.8, 464),
	radius = 140,
	spots = {
		spot("Mbak Intan", "checkin", { woman = true, at = V(-132, -1.4), face = "N" }),
		spot("Pak Rizal", "checkin", { at = V(-80, -1.4), face = "N" }),
		spot("Bu Maharani", "checkin", { woman = true, at = V(-28, -1.4), face = "N" }),
		spot("Mas Yoga", "checkin", { at = V(28, -1.4), face = "N" }),
		spot("Mbak Sekar", "checkin", { woman = true, at = V(80, -1.4), face = "N" }),
		spot("Pak Darto", "checkin", { at = V(132, -1.4), face = "N" }),
		spot("Mas Teguh", "barista", { at = V(-113, -34.4), face = "S" }),
		spot("Bu Lastri", "Kasir", { woman = true, at = V(-48, -34.4), face = "S" }),
		spot("Kak Nina", "Kasir", { woman = true, at = V(42, -34.4), face = "S" }),
		spot("Mas Adi", "Kasir", { at = V(107, -34.4), face = "S" }),
		spot("Pak Joko", "satpam", { at = V(-8.5, 5.2), face = "N" }),
		spot("Bu Yati", "penjualMakan", { woman = true, at = V(162, 37), face = "N" }),
		spot("Mbak Dina", "checkin", { woman = true, at = V(-56.87, 35.2), face = "N" }),
		spot("Kak Prima", "penumpang", { seat = { part = "Kursi", near = V(-102, 25.2) } }),
		spot(
			"Bu Nurul",
			"penumpang",
			{ woman = true, seat = { part = "Kursi", near = V(-47, 26.8) } }
		),
		spot("Pak Hasan", "penumpang", { seat = { part = "Kursi", near = V(52, 25.2) } }),
		spot(
			"Mbak Wulan",
			"penumpang",
			{ woman = true, seat = { part = "Kursi", near = V(97, 26.8) } }
		),
		spot("Kak Rendi", "pengunjungMakan", { seat = { part = "Kursi", near = V(130, 16.4) } }),
		spot("Bu Ani", "penumpang", { woman = true, at = V(-80, -8.5), face = "N" }),
		spot("Mas Bima", "penumpang", { at = V(28, -9), face = "N" }),
		spot("Caca", "anak", { child = true, woman = true, at = V(-160, -22), face = "E" }),
	},
})
table.insert(GROUPS, {
	folder = "InteriorGedung.KantorDamkar",
	radius = 60,
	spots = {
		spot("Pak Burhan", "piketDamkar", {
			seat = { part = "Kursi", near = V(0, -7.6) },
			typing = true,
			face = "S",
		}),
		spot("Mas Arif", "petugasDamkar", { at = V(5.5, -2.6), face = "E" }),
	},
})

-- Montir hanya di DALAM bengkel (grup InteriorKota.Bengkel). NPC montir halaman dihapus atas permintaan pemilik.

PlaceNpcConfig.GROUPS = GROUPS

-- Peran khusus bangunan Kompleks: tidak ada spot offset; memakai titik "Npc_*" dan "Slot_kasir".
PlaceNpcConfig.KOMPLEKS_PATH = "Kompleks"
PlaceNpcConfig.KOMPLEKS_RADIUS = 70
PlaceNpcConfig.KASIR_BUTIK = { name = "Kak Lisa", role = "Kasir Butik" }

return PlaceNpcConfig
