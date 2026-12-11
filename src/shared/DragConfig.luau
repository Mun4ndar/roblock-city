--!strict
-- DragConfig: Arena Drag Race (map/BuildArenaDrag, DragService di server, DragController di client).
-- Lintasan lurus ke arah +X. Garis start di ORIGIN; jalur 1 di utara (z lebih kecil), jalur 2 di selatan.

local DragConfig = {}

DragConfig.ORIGIN = Vector3.new(0, 0, 940) -- tengah garis start (tanah)
DragConfig.LANE_OFFSET = 9 -- jarak tengah jalur dari sumbu lintasan
DragConfig.LANE_WIDTH = 16
DragConfig.LENGTH = 600 -- stud dari start sampai finis (kira-kira 1/8 mil pada skala permainan)
DragConfig.SHUTDOWN = 200 -- area pengereman setelah finis
DragConfig.STAGE_DEPTH = 22 -- panjang kotak staging di belakang garis start

DragConfig.CENTER = Vector3.new(120, 0, 940) -- titik tengah arena untuk jarak/peta
DragConfig.HANGOUT = Vector3.new(-215, 0, 947) -- plaza tongkrongan (warung kopi) di antara paddock
DragConfig.ARRIVAL = Vector3.new(-120, 1, 962) -- tempat pemain tiba saat Teleport

function DragConfig.laneZ(lane: number): number
	return DragConfig.ORIGIN.Z
		+ (if lane == 1 then -DragConfig.LANE_OFFSET else DragConfig.LANE_OFFSET)
end

-- Aturan balapan
DragConfig.STAGE_HOLD = 1.5 -- detik mobil harus diam di kotak staging
DragConfig.WAIT_OPPONENT = 10 -- detik menunggu lawan sebelum balapan sendiri melawan waktu
DragConfig.WAIT_PLAYER = 30 -- batas menunggu pemain lain yang sudah ada di dekat start
DragConfig.CONTENDER_BACK = 30 -- stud di belakang kotak staging yang masih dihitung "lawan sedang bersiap"
DragConfig.AMBER_STEP = 0.5 -- detik antar lampu kuning
DragConfig.RACE_TIMEOUT = 45 -- detik batas balapan
DragConfig.COOLDOWN = 4 -- detik jeda setelah balapan selesai
DragConfig.REWARD_FINISH = 40 -- koin untuk menyelesaikan lintasan
DragConfig.REWARD_WIN = 60 -- koin tambahan untuk pemenang (tanpa taruhan)
DragConfig.REWARD_PER_MINUTES = 10 -- hadiah koin paling banyak sekali tiap sekian... lihat REWARD_MAX
DragConfig.REWARD_MAX = 6 -- kali hadiah per jendela waktu di atas
DragConfig.BOARD_SIZE = 8 -- baris papan skor sesi

-- Paddock klub (kru). Nama paddock disaring TextService dan disimpan di data kru.
DragConfig.PADDOCKS = 8
DragConfig.PADDOCK_NAME_MIN = 3
DragConfig.PADDOCK_NAME_MAX = 18

-- Tag / atribut
DragConfig.TAG_LAMP = "DragLamp" -- lampu pohon start; atribut Lamp (Pre/Stage/K1/K2/K3/Hijau/Merah) + Lane
DragConfig.TAG_SCREEN = "DragScreen" -- part layar papan skor; atribut Screen ("menara"|"gerbang")
DragConfig.TAG_PADDOCK = "DragPaddock" -- part papan nama paddock; atribut Index
DragConfig.ATTR_PADDOCK_NAME = "CrewPaddock" -- atribut Player: nama paddock kru-nya

-- Musik santai tongkrongan (perpustakaan audio resmi Roblox / APM), pelan.
DragConfig.MUSIC = { 1840082532, 1835751459, 1841590283 }
DragConfig.MUSIC_VOLUME = 0.22

-- Papan petunjuk + teleport ke/dari arena (dibangun DragService). `position` = tanah tempat tiang berdiri.
DragConfig.PORTAL_COOLDOWN = 5 -- detik antar teleport per pemain
DragConfig.PORTALS = {
	{
		id = "dealer",
		position = Vector3.new(-40, 0, 234),
		title = "🏁 ARENA DRAG",
		sub = "Uji mobilmu di lintasan balap!",
		action = "Ke Arena Drag",
		target = "arena",
	},
	{
		id = "bengkel",
		position = Vector3.new(182, 1, 317),
		title = "🏁 ARENA DRAG",
		sub = "Coba mesin barumu di lintasan!",
		action = "Ke Arena Drag",
		target = "arena",
	},
	{
		id = "arena",
		position = Vector3.new(-120, 0, 987),
		title = "🔧 BENGKEL MODIFIKASI",
		sub = "Velg, sayap, lampu, dan mesin",
		action = "Ke Bengkel Modifikasi",
		target = "bengkel",
	},
}
DragConfig.PORTAL_TARGETS = {
	arena = DragConfig.ARRIVAL,
	bengkel = Vector3.new(186, 1.3, 300),
}

-- Lawan bot: bila tidak ada pemain lain, mobil rival ikut balapan di jalur kosong.
DragConfig.BOT_ENABLED = true
DragConfig.BOT_NAMES = { "Rival Bimo", "Rival Sasa", "Rival Joni", "Rival Mega", "Rival Dodi" }
DragConfig.BOT_CARS = { "kancil", "serasi", "briyo", "lanser9", "jelajah", "kilat" } -- Workspace.DealerDisplays.Display_<id>
DragConfig.BOT_ET_FACTOR = 2.0 -- ET khas mobil = faktor x LENGTH / kecepatan puncak (Jaz standar kira-kira 17,7 dtk)
DragConfig.BOT_SPREAD_MIN = 0.94 -- rival sedikit lebih cepat ...
DragConfig.BOT_SPREAD_MAX = 1.08 -- ... sampai sedikit lebih lambat dari ET khas mobil pemain

-- Anak tongkrongan bergaya gaul di plaza Arena Drag. Mereka juga yang turun balapan sebagai rival
-- (spawnBot memilih salah satu yang sedang nongkrong; nama rival = nama mereka).
--   outfit = kunci Shared.UniformClothing; x/z = posisi dunia; yaw = arah hadap (derajat)
--   anim = "santai" | "joget" | "sapa"; cap/glasses/headphone/hair = aksesori dari part
DragConfig.GAUL = {
	{
		name = "Bimo",
		outfit = "jersey_garuda",
		x = -224,
		z = 940,
		yaw = -127,
		anim = "santai",
		cap = Color3.fromRGB(214, 40, 40),
		glasses = true,
	},
	{
		name = "Sasa",
		outfit = "jaket_warga_baru",
		x = -220,
		z = 943,
		yaw = 53,
		anim = "santai",
		woman = true,
		hair = Color3.fromRGB(70, 40, 110),
		headphone = Color3.fromRGB(255, 120, 190),
	},
	{
		name = "Joni",
		outfit = "kaos_garis",
		x = -212,
		z = 958,
		yaw = -127,
		anim = "santai",
		cap = Color3.fromRGB(30, 34, 44),
		headphone = Color3.fromRGB(60, 200, 220),
	},
	{
		name = "Mega",
		outfit = "baju_pesta",
		x = -208,
		z = 961,
		yaw = 53,
		anim = "santai",
		woman = true,
		hair = Color3.fromRGB(190, 60, 60),
		glasses = true,
	},
	{
		name = "Dodi",
		outfit = "baju_merdeka",
		x = -192,
		z = 938,
		yaw = 180,
		anim = "joget",
		cap = Color3.fromRGB(250, 196, 40),
		glasses = true,
	},
	{
		name = "Rey",
		outfit = "jersey_garuda",
		x = -240,
		z = 938,
		yaw = 90,
		anim = "joget",
		hair = Color3.fromRGB(40, 150, 220),
		headphone = Color3.fromRGB(240, 240, 245),
	},
}
-- Mobil anak tongkrongan: diparkir di depan paddock utara, semuanya sudah dimodifikasi.
-- Hanya Innofa, Pajera, dan Lanser (permintaan pemilik). Mobil inilah yang dipakai rival saat balapan.
--   owner = nama di GAUL; mods = isi PlayerData.vehicles[id] (lihat VehicleModConfig)
DragConfig.GAUL_CARS = {
	{
		id = "innofa",
		owner = "Bimo",
		x = -192,
		z = 924.5,
		yaw = 180,
		mods = {
			paint = 10,
			rim = 3,
			rs = "mesh10",
			sp = "duck",
			li = "sabur",
			rg = "stat_blue",
			ex = "double",
			ti = 3,
			en = 3,
		},
	},
	{
		id = "jelajah",
		owner = "Joni",
		x = -209,
		z = 924.5,
		yaw = 180,
		mods = {
			paint = 9,
			rim = 2,
			rs = "dish6",
			sp = "gt",
			li = "p7",
			rg = "stat_red",
			ex = "side",
			ti = 3,
			en = 3,
		},
	},
	{
		id = "kilat",
		owner = "Dodi",
		x = -237,
		z = 924.5,
		yaw = 180,
		mods = {
			paint = 3,
			rim = 2,
			rs = "turbo5",
			li = "bibop",
			rg = "rainbow",
			ex = "racing",
			ti = 3,
			en = 4,
		},
	},
}
DragConfig.GAUL_LINES = {
	"Gas tipis-tipis, Bro!",
	"Mobilmu keren juga, Kak!",
	"Berani adu drag sama aku?",
	"Santuy dulu, ngopi di warkop.",
	"Jangan lupa upgrade mesin di bengkel!",
	"Start jangan nyolong lampu ya, hehe.",
}
DragConfig.GAUL_ANIMS = {
	santai = "rbxassetid://507766388", -- idle bawaan R15
	sapa = "rbxassetid://507770239", -- wave
	joget = "rbxassetid://507771019", -- dance
	sorak = "rbxassetid://507770677", -- cheer
	duduk = "rbxassetid://2506281703", -- sit
}

-- Penonton NPC di tribun: bersorak saat lampu hijau dan saat finis.
DragConfig.SPECTATORS = 12
DragConfig.CHEER_ANIMATION = "rbxassetid://507770677" -- emote "cheer" bawaan R15

return DragConfig
