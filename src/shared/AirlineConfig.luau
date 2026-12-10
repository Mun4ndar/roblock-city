--!strict
-- AirlineConfig: penerbangan virtual pesawat AWAN AIR "Bowing 7R7" (pekerjaan Pilot Maskapai).
-- Pesawat tidak pernah pindah dari Gerbang 2: AirlineService memutar urutan fase dan mengisi atribut model
-- (Alt, Speed, Pitch, Bank, Gear, Seatbelt, Warning, Perlu, Ucap), AirlineController menggambar pemandangan
-- di luar jendela + kaca kokpit, layar kokpit, suara, dan tombol pilot. Aman untuk anak: peringatan
-- (PULL UP, GEAR) selalu berakhir aman; bila pilot telat, kopilot membantu dan bintang berkurang satu.

local AirlineConfig = {}

AirlineConfig.JOB_ID = "maskapai"
AirlineConfig.MODEL_PATH = { "Map", "Airport", "BandaraBaru", "Gerbang", "PesawatMaskapai" }

AirlineConfig.CRUISE_ALT = 33000 -- kaki
AirlineConfig.TICK = 0.2 -- detik antar pembaruan atribut di server
AirlineConfig.NPC_START_DELAY = 20 -- penumpang pemain duduk sekian detik tanpa pilot -> kopilot terbang sendiri
AirlineConfig.REST_AFTER_FLIGHT = 25 -- jeda di gerbang setelah mendarat
AirlineConfig.NEAR_PLANE = 75 -- pemain pekerjaan maskapai sedekat ini: tugas keliling disembunyikan
AirlineConfig.BASE_PAY = 60
AirlineConfig.PAY_PER_STAR = 30

-- Urutan fase dan lamanya (detik). "parkir" tidak berbatas waktu.
AirlineConfig.PHASES = {
	{ id = "persiapan", time = 22 },
	{ id = "taxi", time = 18 },
	{ id = "lepasLandas", time = 16 },
	{ id = "naik", time = 30 },
	{ id = "jelajah", time = 40 },
	{ id = "turun", time = 30 },
	{ id = "pendekatan", time = 24 },
	{ id = "mendarat", time = 12 },
	{ id = "taxiMasuk", time = 12 },
}

AirlineConfig.PHASE_LABEL = {
	parkir = "Di gerbang",
	persiapan = "Persiapan",
	taxi = "Taxi ke landasan",
	lepasLandas = "Lepas landas",
	naik = "Naik",
	jelajah = "Terbang jelajah",
	turun = "Turun",
	pendekatan = "Pendekatan",
	mendarat = "Mendarat",
	taxiMasuk = "Taxi ke gerbang",
}

-- Tombol yang harus ditekan pilot pada saat tertentu. window = detik sebelum kopilot membantu.
AirlineConfig.TASKS = {
	{ phase = "lepasLandas", at = 10, key = "ROTATE", window = 6 },
	{ phase = "naik", at = 4, key = "GEAR_UP", window = 8 },
	{ phase = "jelajah", at = 12, key = "SABUK", window = 8 },
	{ phase = "turun", at = 18, key = "PULL_UP", window = 6, warning = "PULL UP" },
	{ phase = "pendekatan", at = 6, key = "GEAR_DOWN", window = 8, warning = "GEAR" },
	{ phase = "mendarat", at = 1, key = "REM", window = 6 },
}

AirlineConfig.BUTTON = {
	MULAI = { text = "MULAI PENERBANGAN", hint = "Tutup pintu dan mulai terbang" },
	ROTATE = { text = "ROTATE ↑", hint = "Tarik kemudi: angkat hidung pesawat!" },
	GEAR_UP = { text = "RODA NAIK", hint = "Naikkan roda pendarat" },
	SABUK = { text = "LAMPU SABUK", hint = "Ada guncangan: nyalakan tanda sabuk pengaman" },
	PULL_UP = { text = "PULL UP ↑", hint = "Peringatan darat! Tarik pesawat naik!" },
	GEAR_DOWN = { text = "RODA TURUN", hint = "Turunkan roda sebelum mendarat" },
	REM = { text = "REM + REVERSE", hint = "Rem dan reverse mesin setelah menyentuh landasan" },
}

-- Suara. Dua jenis:
--   * pustaka berlisensi Roblox (ProSoundEffects) untuk mesin/kabin/radio,
--   * AudioTextToSpeech (bahasa Inggris) untuk ATC, pengumuman pilot & pramugari; teks Indonesia jadi subtitle.
AirlineConfig.SOUNDS = {
	cabin = "rbxassetid://9112773505", -- interior pesawat saat terbang (loop)
	engineUp = "rbxassetid://9112773830", -- mesin jet naik putaran (loop)
	engineDown = "rbxassetid://9112774084", -- mesin jet turun putaran (loop)
	radio = "rbxassetid://9113733793", -- desis radio sebelum ATC bicara
	pullUp = "rbxassetid://82505113347329", -- "Terrain Terrain, Pull Up Pull Up" (dipilih Bang Rahmad)
}

AirlineConfig.VOICE = {
	atc = "3",
	pilot = "1",
	pramugari = "6",
	gpws = "5",
}

-- Ucapan terjadwal: { fase, detik, jenis, Inggris (diucapkan), Indonesia (subtitle) }.
AirlineConfig.LINES = {
	{
		"persiapan",
		1,
		"pramugari",
		"Ladies and gentlemen, welcome aboard Awan Air flight one two three. Please take your seat.",
		"Selamat datang di AWAN AIR penerbangan 123. Silakan duduk di kursi masing-masing.",
	},
	{
		"persiapan",
		8,
		"pramugari",
		"Please fasten your seat belt. Insert the metal tip into the buckle and pull the strap tight. To open it, lift the top of the buckle. Keep your seat belt fastened while the seat belt sign is on.",
		"Pasang sabuk pengaman: masukkan ujung logam ke gesper lalu tarik talinya sampai pas. Untuk membuka, angkat tutup gesper. Tetap pakai sabuk selama tanda sabuk menyala.",
	},
	{
		"taxi",
		2,
		"atc",
		"Awan Air one two three, Kota Roblock ground, taxi to runway two zero via taxiway alpha.",
		"ATC: AWAN AIR 123, taxi ke landasan 20 lewat taxiway Alpha.",
	},
	{
		"taxi",
		8,
		"pilot",
		"Taxi to runway two zero via alpha, Awan Air one two three.",
		"Pilot: Taxi ke landasan 20 lewat Alpha, AWAN AIR 123.",
	},
	{
		"taxi",
		13,
		"atc",
		"Awan Air one two three, wind calm, runway two zero, cleared for takeoff.",
		"ATC: AWAN AIR 123, angin tenang, landasan 20, boleh lepas landas.",
	},
	{
		"lepasLandas",
		1,
		"pilot",
		"Cleared for takeoff, runway two zero, Awan Air one two three.",
		"Pilot: Boleh lepas landas, landasan 20, AWAN AIR 123.",
	},
	{ "lepasLandas", 9, "gpws", "V one. Rotate.", "V1... ROTATE!" },
	{ "naik", 2, "gpws", "Positive rate.", "Pesawat naik. Naikkan roda!" },
	{
		"naik",
		14,
		"atc",
		"Awan Air one two three, radar contact. Climb and maintain flight level three three zero.",
		"ATC: AWAN AIR 123, terlihat di radar. Naik ke ketinggian 33.000 kaki.",
	},
	{
		"jelajah",
		2,
		"pilot",
		"Ladies and gentlemen, this is your captain speaking. We have reached our cruising altitude. Enjoy the view and have a pleasant flight.",
		"Kapten: Kita sudah di ketinggian jelajah. Nikmati pemandangannya ya!",
	},
	{
		"jelajah",
		11,
		"pilot",
		"We are expecting some light turbulence. Please return to your seat and fasten your seat belt.",
		"Kapten: Akan ada sedikit guncangan. Kembali ke kursi dan pasang sabuk pengaman.",
	},
	{
		"turun",
		2,
		"atc",
		"Awan Air one two three, descend and maintain three thousand feet. Expect runway two zero.",
		"ATC: AWAN AIR 123, turun ke 3.000 kaki. Bersiap ke landasan 20.",
	},
	{
		"turun",
		6,
		"pramugari",
		"Ladies and gentlemen, we are starting our descent. Please return to your seat, fasten your seat belt and open the window shade.",
		"Kita mulai turun. Silakan kembali ke kursi dan pasang sabuk pengaman.",
	},
	{
		"turun",
		18,
		"gpws",
		"Terrain! Terrain! Pull up! Pull up!",
		"TERRAIN! PULL UP! Tarik pesawat naik!",
	},
	{ "pendekatan", 6, "gpws", "Too low. Gear!", "TOO LOW, GEAR! Turunkan roda!" },
	{
		"pendekatan",
		10,
		"atc",
		"Awan Air one two three, wind calm, runway two zero, cleared to land.",
		"ATC: AWAN AIR 123, angin tenang, landasan 20, boleh mendarat.",
	},
	{ "pendekatan", 16, "gpws", "Five hundred.", "500 kaki" },
	{
		"pendekatan",
		20,
		"gpws",
		"One hundred. Fifty. Forty. Thirty. Twenty. Ten. Retard.",
		"100... 50... 30... 10... RETARD",
	},
	{
		"taxiMasuk",
		1,
		"pramugari",
		"Ladies and gentlemen, welcome to Kota Roblock. Please stay seated until the aircraft stops completely. Thank you for flying Awan Air.",
		"Selamat datang di Kota ROBLOCK! Tetap duduk sampai pesawat berhenti. Terima kasih sudah terbang bersama AWAN AIR.",
	},
}

-- Ketinggian/kecepatan/pitch per fase. t = detik sejak fase mulai, p = t / lama fase.
-- `rotated` = detik saat hidung diangkat (lepasLandas), nil bila belum.
function AirlineConfig.telemetry(
	phase: string,
	t: number,
	p: number,
	rotated: number?,
	pulledUp: boolean
)
	local cruise = AirlineConfig.CRUISE_ALT
	local function ease(x: number): number
		x = math.clamp(x, 0, 1)
		return x * x * (3 - 2 * x)
	end
	if phase == "taxi" then
		return 0, 18 * math.min(p * 3, 1), 0
	elseif phase == "lepasLandas" then
		local speed = 18 + 152 * math.min(t / 14, 1)
		if rotated then
			local dt = t - rotated
			return 40 * dt * dt, speed, math.min(dt * 5, 12)
		end
		return 0, speed, 0
	elseif phase == "naik" then
		local start = 1500
		return start + (cruise - start) * ease(p), 170 + 280 * ease(p), 12 - 9 * ease(p)
	elseif phase == "jelajah" then
		return cruise, 450, 2
	elseif phase == "turun" then
		if pulledUp then
			return 4200, 260, 8
		end
		return cruise - (cruise - 3500) * ease(p / 0.6), 450 - 190 * ease(p), -3
	elseif phase == "pendekatan" then
		local q = math.clamp(t / 22, 0, 1)
		return 3000 * (1 - q), 250 - 105 * q, if q > 0.85 then 6 else 2
	elseif phase == "mendarat" then
		return 0, 145 - 120 * ease(p), math.max(6 - t * 3, 0)
	elseif phase == "taxiMasuk" then
		return 0, 25 * (1 - p), 0
	end
	return 0, 0, 0
end

function AirlineConfig.phaseIndex(id: string): number
	for i, ph in AirlineConfig.PHASES do
		if ph.id == id then
			return i
		end
	end
	return 0
end

return AirlineConfig
