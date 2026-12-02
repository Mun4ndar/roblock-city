--!strict
-- LocStrings.Hospital: Rumah Sakit (alur Dokter, pasien, apotek, antrean) dan status kerja.

local exact: { [string]: string } = {
	["Demam"] = "Fever",
	["Ukur suhu"] = "Take temperature",
	["Periksa dengan stetoskop"] = "Examine with stethoscope",
	["Suhunya agak tinggi. Sekarang dengarkan napasnya dengan stetoskop."] = "The temperature is a bit high. Now listen to the breathing with the stethoscope.",
	["Selesai diperiksa. Tunggu apoteker membawa obat penurun panas ke Meja Dokter."] = "Exam done. Wait for the pharmacist to bring the fever medicine to the Doctor's Desk.",
	["Beri obat demam"] = "Give fever medicine",
	["Selesai diperiksa. Tunggu apoteker membawa sirup ke Meja Dokter."] = "Exam done. Wait for the pharmacist to bring the syrup to the Doctor's Desk.",
	["Beri sirup batuk"] = "Give cough syrup",
	["Luka kecil"] = "Small wound",
	["Bersihkan luka"] = "Clean the wound",
	["Lukanya sudah bersih. Tunggu apoteker membawa plester ke Meja Dokter."] = "The wound is clean. Wait for the pharmacist to bring a bandage to the Doctor's Desk.",
	["Pasang plester"] = "Apply bandage",
	["Menunggu obat"] = "Waiting for medicine",
	["Panggil ke ranjang"] = "Call to the bed",
	["Ranjang tindakan penuh. Tunggu sebentar ya!"] = "The treatment beds are full. Wait a moment!",
	["Obat pasien ini ada di dokter lain. Ambil obatmu di Meja Dokter ya!"] = "This patient's medicine belongs to another doctor. Get your own at the Doctor's Desk!",
	["Meja ini khusus Dokter yang sedang bertugas."] = "This desk is only for Doctors on duty.",
	["Kamu masih membawa obat. Berikan dulu ke pasiennya!"] = "You are still carrying medicine. Give it to the patient first!",
	["Obat sudah di Meja Dokter ya!"] = "The medicine is at the Doctor's Desk!",
	[" → Ranjang"] = " → Bed",
	["Tidak ada antrean"] = "No queue",
	["Petugas Registrasi"] = "Registration Clerk",
	["Meja Dokter"] = "Doctor's Desk",
	["ANTREAN PASIEN"] = "PATIENT QUEUE",
	["Apoteker"] = "Pharmacist",
	["Sembuh!"] = "Healed!",
	-- Ruang Dokter dan panduan dokter (map/TataUlangRumahSakit, KlinikController, ClinicService.guideFor)
	["RUANG DOKTER"] = "DOCTOR'S ROOM",
	["🩺 PANDUAN DOKTER"] = "🩺 DOCTOR GUIDE",
	["🩺 Panduan Dokter"] = "🩺 Doctor Guide",
	["Siap, Dok!"] = "Ready, Doc!",
	["Duduk di Meja Dokter, tekan Panggil pasien (R)"] = "Sit at the Doctor's Desk, press Call patient (R)",
	["Pasien demam? Bawa dulu ke ranjang (E)"] = "Patient has a fever? Take them to a bed first (E)",
	["Periksa pasien (E), lalu ketuk mini-game"] = "Examine the patient (E), then tap the mini-game",
	["Apoteker mengantar obat ke Meja Dokter: ambil obatnya"] = "The pharmacist brings medicine to the Doctor's Desk: pick it up",
	["Berikan obat ke pasien. Makin cepat, makin banyak bintang!"] = "Give the medicine to the patient. The faster, the more stars!",
	["Di Meja Dokter, tekan Panggil pasien (R)"] = "At the Doctor's Desk, press Call patient (R)",
	["Tunggu pasien mendaftar di meja Pendaftaran"] = "Wait for patients to register at the Registration desk",
	["Praktik di rumah sakit: layani pasien dari Meja Dokter"] = "Working at the hospital: serve patients from the Doctor's Desk",
	-- Status kerja (JobUiController)
	["Berhenti kerja"] = "Quit job",
	["Kamu berhenti kerja. Silakan berkeliling bebas!"] = "You quit your job. Feel free to roam around!",
	["Status"] = "Status",
}

local patterns: { { string } } = {
	{ "Pasien {} ({})", "Patient {} ({})" },
	{ "Obat untuk {}", "Medicine for {}" },
	{ "Antrean {}: {} ({}). Silakan duduk ya!", "Queue {}: {} ({}). Please have a seat!" },
	{
		"Antrean {}: {}. Duduk dan tunggu dokter ya!",
		"Queue {}: {}. Sit down and wait for the doctor!",
	},
	{
		"Kamu sudah terdaftar dengan antrean {}. Tunggu dokter ya!",
		"You are already registered with queue number {}. Wait for the doctor!",
	},
	{ "{} Sembuh!", "{} Healed!" },
	{ "{} ({} dtk)", "{} ({} s)" },
	{ "Kamu sudah sembuh! {} Terima kasih, dokter {}.", "You are healed! {} Thank you, Dr. {}." },
	{ "{} → Ranjang", "{} → Bed" },
	{ "🟢 Sedang bekerja: {} · Lv {}", "🟢 Working as: {} · Lv {}" },
	{ "Langkah {}/5: {}", "Step {}/5: {}" },
	{ "1. {}", "1. {}" },
	{ "2. {}", "2. {}" },
	{ "3. {}", "3. {}" },
	{ "4. {}", "4. {}" },
	{ "5. {}", "5. {}" },
	{
		"Berikan obat ke {} ({}): dekati pasien, tekan E",
		"Give the medicine to {} ({}): go near the patient, press E",
	},
	{
		"Obat untuk {} sudah di Meja Dokter: ambil (E)",
		"Medicine for {} is at the Doctor's Desk: pick it up (E)",
	},
	{
		"{} demam: bawa ke ranjang dulu (E di pasien)",
		"{} has a fever: take them to a bed first (E on the patient)",
	},
	{ "Periksa {}: {} (E), lalu ketuk mini-game", "Examine {}: {} (E), then tap the mini-game" },
	{
		"Apoteker sedang mengantar obat {} ke Meja Dokter",
		"The pharmacist is bringing {}'s medicine to the Doctor's Desk",
	},
	{
		"{} sedang menuju kursi periksa di depan Meja Dokter",
		"{} is walking to the exam chair at the Doctor's Desk",
	},
}

return { exact = exact, patterns = patterns }
