--!strict
-- BusRideConfig: pengaturan penumpang NPC untuk pekerjaan Sopir Bus dan Sopir Angkot.
-- Dipakai BusRideService (server). Semua angka di sini aman diubah tanpa menyentuh logika.

local BusRideConfig = {}

-- Pekerjaan dan kendaraan yang memakai sistem penumpang NPC.
BusRideConfig.JOBS = table.freeze({ sopir = true, angkot = true })
BusRideConfig.VEHICLES = table.freeze({ bus = true, angkot = true })

BusRideConfig.FOLDER = "BusPenumpang" -- folder Workspace tempat NPC penumpang
BusRideConfig.POLL = 0.4 -- detik antar pengecekan
BusRideConfig.SPAWN_RANGE = 220 -- NPC menunggu muncul saat pemain sedekat ini dari halte
BusRideConfig.WAIT_MIN = 2 -- jumlah penumpang menunggu di halte
BusRideConfig.WAIT_MAX = 4
BusRideConfig.GREET_RANGE = 32 -- bus sedekat ini: penumpang menyapa
BusRideConfig.BOARD_TIMEOUT = 4.5 -- detik berjalan ke kursi sebelum langsung didudukkan
BusRideConfig.STOP_SPEED = 14 -- bus harus sepelan ini sebelum penumpang turun (stud/detik)
BusRideConfig.STOP_WAIT = 6 -- maksimal menunggu bus pelan sebelum penumpang turun juga

-- Upah per penumpang (dikali level dan bonus grup seperti gaji biasa).
BusRideConfig.FARE = 6 -- ongkos tiap penumpang yang diantar turun
BusRideConfig.TIP = 4 -- tip tiap penumpang jika perjalanan mulus (tidak ada yang bilang pelan-pelan)

-- Ngebut = kecepatan > pecahan dari maxSpeed kendaraan.
BusRideConfig.FAST_FRACTION = 0.62
BusRideConfig.PANIC_FRACTION = 0.85
BusRideConfig.FAST_HOLD = 1.2 -- detik ngebut berturut-turut sebelum penumpang bicara
BusRideConfig.COMPLAIN_COOLDOWN = 9 -- jeda minimal antar keluhan
BusRideConfig.HAPPY_COOLDOWN = 26 -- jeda minimal antar ucapan senang
BusRideConfig.CHAT_SECONDS = 3.5 -- lama gelembung ucapan tampil
BusRideConfig.LEAVE_GRACE = 4 -- detik pengemudi boleh turun sebelum penumpang bubar (tanpa ongkos)

BusRideConfig.LINES_FAST = table.freeze({
	"Pelan-pelan Pak Sopir!",
	"Pak Sopir, pelan-pelan dong!",
	"Aduh, pelan-pelan ya Pak Sopir~",
	"Pak Sopir, saya takut kalau ngebut!",
	"Pelan-pelan saja Pak, kita tidak buru-buru!",
})
BusRideConfig.LINES_PANIC = table.freeze({
	"Waaah! Pelan-pelan Pak Sopir!!",
	"Pelan-pelan Pak Sopiiir!",
	"Pak Sopir, tolong pelan-pelan!!",
})
BusRideConfig.LINES_HAPPY = table.freeze({
	"Nyaman sekali naik bus ini!",
	"Wah, pemandangan kotanya bagus ya!",
	"Jalannya mulus, Pak Sopir hebat!",
	"Aku suka naik bus!",
})
BusRideConfig.LINES_BOARD = table.freeze({
	"Halo Pak Sopir!",
	"Permisi, numpang ya Pak!",
	"Selamat datang, Pak Sopir!",
})
BusRideConfig.LINES_WAIT = table.freeze({
	"Busnya datang! Halo Pak Sopir!",
	"Pak Sopir, di sini!",
	"Yeay, busnya sudah datang!",
})
BusRideConfig.LINES_THANKS = table.freeze({
	"Terima kasih Pak Sopir!",
	"Sampai jumpa, Pak Sopir!",
	"Hati-hati di jalan ya Pak!",
	"Terima kasih, perjalanannya menyenangkan!",
})

-- Penampilan penumpang (acak). Hanya warna sederhana, tanpa aset pihak ketiga.
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

BusRideConfig.SKINS = table.freeze({
	rgb(255, 224, 189),
	rgb(241, 194, 125),
	rgb(224, 172, 105),
	rgb(198, 134, 66),
	rgb(141, 85, 36),
})
BusRideConfig.SHIRTS = table.freeze({
	rgb(226, 80, 80),
	rgb(70, 140, 220),
	rgb(90, 190, 120),
	rgb(245, 190, 60),
	rgb(170, 110, 210),
	rgb(240, 130, 170),
	rgb(240, 240, 240),
	rgb(60, 70, 90),
})
BusRideConfig.PANTS = table.freeze({
	rgb(50, 60, 90),
	rgb(70, 70, 76),
	rgb(120, 90, 60),
	rgb(40, 100, 90),
})
BusRideConfig.HAIRS = table.freeze({
	rgb(30, 24, 22),
	rgb(70, 46, 30),
	rgb(130, 90, 50),
	rgb(200, 160, 80),
})

return BusRideConfig
