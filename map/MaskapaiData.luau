--!strict
-- MaskapaiData: dibuat otomatis oleh tools/blender/pesawat_maskapai.py (jangan diedit tangan).
-- Koordinat LOKAL model Roblox (x, z_blender, -y_blender); asal = tanah di bawah sumbu badan, hidung ke -Z.
local D = {}

D.PARTS = {
	Bagasi = {
		center = Vector3.new(0.000, 17.450, 1.000),
		size = Vector3.new(14.000, 2.300, 47.600),
	},
	Galley = {
		center = Vector3.new(2.600, 12.800, -1.200),
		size = Vector3.new(8.800, 7.200, 62.800),
	},
	GalleyGelap = {
		center = Vector3.new(3.405, 13.600, -28.600),
		size = Vector3.new(0.030, 1.800, 7.200),
	},
	Hitam = {
		center = Vector3.new(0.000, 3.075, -16.200),
		size = Vector3.new(33.500, 6.150, 48.200),
	},
	Jok = { center = Vector3.new(0.000, 12.375, 1.325), size = Vector3.new(14.660, 3.650, 46.550) },
	Kaca = {
		center = Vector3.new(0.000, 14.575, -11.238),
		size = Vector3.new(17.129, 3.450, 69.525),
	},
	Karpet = {
		center = Vector3.new(0.000, 9.075, -5.250),
		size = Vector3.new(14.500, 0.250, 71.500),
	},
	Kepala = {
		center = Vector3.new(0.000, 13.700, 2.525),
		size = Vector3.new(14.200, 0.800, 44.290),
	},
	Kokpit = {
		center = Vector3.new(0.000, 13.750, -39.150),
		size = Vector3.new(11.600, 9.100, 6.300),
	},
	KursiPilot = {
		center = Vector3.new(0.000, 12.400, -36.950),
		size = Vector3.new(7.000, 4.000, 2.500),
	},
	Lampu = { center = Vector3.new(0.000, 13.900, 1.750), size = Vector3.new(6.620, 9.400, 49.500) },
	LampuHijau = {
		center = Vector3.new(41.200, 10.600, 8.100),
		size = Vector3.new(0.600, 0.600, 0.600),
	},
	LampuMerah = {
		center = Vector3.new(-41.200, 10.600, 8.100),
		size = Vector3.new(0.600, 0.600, 0.600),
	},
	Livery = {
		center = Vector3.new(0.000, 18.450, 25.500),
		size = Vector3.new(84.168, 36.900, 73.000),
	},
	Logam = {
		center = Vector3.new(0.000, 6.575, -16.350),
		size = Vector3.new(29.800, 11.850, 46.600),
	},
	Mesin = {
		center = Vector3.new(0.000, 3.400, -7.750),
		size = Vector3.new(34.700, 6.700, 12.300),
	},
	Pintu = {
		center = Vector3.new(-7.718, 12.900, -28.500),
		size = Vector3.new(1.764, 7.400, 3.800),
	},
	Plafon = {
		center = Vector3.new(0.000, 18.700, 0.650),
		size = Vector3.new(6.700, 0.200, 48.300),
	},
	Rangka = {
		center = Vector3.new(0.000, 10.475, -6.600),
		size = Vector3.new(14.840, 2.550, 62.000),
	},
	Sayap = {
		center = Vector3.new(0.000, 11.247, 26.050),
		size = Vector3.new(82.000, 9.894, 70.100),
	},
	Sekat = {
		center = Vector3.new(0.000, 14.800, -1.750),
		size = Vector3.new(15.999, 11.200, 64.900),
	},
	ShellBadan = {
		center = Vector3.new(0.000, 14.173, 7.323),
		size = Vector3.new(17.200, 13.655, 107.354),
	},
	ShellDinding = {
		center = Vector3.new(-0.018, 12.400, 7.200),
		size = Vector3.new(17.165, 16.097, 108.400),
	},
	ShellGaris = {
		center = Vector3.new(0.000, 13.434, 10.477),
		size = Vector3.new(16.988, 7.556, 101.046),
	},
	ShellLivery = {
		center = Vector3.new(0.000, 16.192, 50.852),
		size = Vector3.new(14.608, 8.447, 20.297),
	},
	ShellPerut = {
		center = Vector3.new(0.000, 10.246, 7.323),
		size = Vector3.new(13.915, 12.892, 107.354),
	},
	Toilet = {
		center = Vector3.new(0.000, 13.000, 27.750),
		size = Vector3.new(13.800, 7.600, 4.300),
	},
}

-- titik duduk (atas jok) kursi penumpang, baris 1 = depan; urutan: baris, lalu kiri (x-) ke kanan (x+)
D.SEATS = {
	Vector3.new(-2.75, 11.10, -21.00),
	Vector3.new(-4.60, 11.10, -21.00),
	Vector3.new(-6.45, 11.10, -21.00),
	Vector3.new(2.75, 11.10, -21.00),
	Vector3.new(4.60, 11.10, -21.00),
	Vector3.new(6.45, 11.10, -21.00),
	Vector3.new(-2.75, 11.10, -17.60),
	Vector3.new(-4.60, 11.10, -17.60),
	Vector3.new(-6.45, 11.10, -17.60),
	Vector3.new(2.75, 11.10, -17.60),
	Vector3.new(4.60, 11.10, -17.60),
	Vector3.new(6.45, 11.10, -17.60),
	Vector3.new(-2.75, 11.10, -14.20),
	Vector3.new(-4.60, 11.10, -14.20),
	Vector3.new(-6.45, 11.10, -14.20),
	Vector3.new(2.75, 11.10, -14.20),
	Vector3.new(4.60, 11.10, -14.20),
	Vector3.new(6.45, 11.10, -14.20),
	Vector3.new(-2.75, 11.10, -10.80),
	Vector3.new(-4.60, 11.10, -10.80),
	Vector3.new(-6.45, 11.10, -10.80),
	Vector3.new(2.75, 11.10, -10.80),
	Vector3.new(4.60, 11.10, -10.80),
	Vector3.new(6.45, 11.10, -10.80),
	Vector3.new(-2.75, 11.10, -7.40),
	Vector3.new(-4.60, 11.10, -7.40),
	Vector3.new(-6.45, 11.10, -7.40),
	Vector3.new(2.75, 11.10, -7.40),
	Vector3.new(4.60, 11.10, -7.40),
	Vector3.new(6.45, 11.10, -7.40),
	Vector3.new(-2.75, 11.10, -4.00),
	Vector3.new(-4.60, 11.10, -4.00),
	Vector3.new(-6.45, 11.10, -4.00),
	Vector3.new(2.75, 11.10, -4.00),
	Vector3.new(4.60, 11.10, -4.00),
	Vector3.new(6.45, 11.10, -4.00),
	Vector3.new(-2.75, 11.10, -0.60),
	Vector3.new(-4.60, 11.10, -0.60),
	Vector3.new(-6.45, 11.10, -0.60),
	Vector3.new(2.75, 11.10, -0.60),
	Vector3.new(4.60, 11.10, -0.60),
	Vector3.new(6.45, 11.10, -0.60),
	Vector3.new(-2.75, 11.10, 2.80),
	Vector3.new(-4.60, 11.10, 2.80),
	Vector3.new(-6.45, 11.10, 2.80),
	Vector3.new(2.75, 11.10, 2.80),
	Vector3.new(4.60, 11.10, 2.80),
	Vector3.new(6.45, 11.10, 2.80),
	Vector3.new(-2.75, 11.10, 6.20),
	Vector3.new(-4.60, 11.10, 6.20),
	Vector3.new(-6.45, 11.10, 6.20),
	Vector3.new(2.75, 11.10, 6.20),
	Vector3.new(4.60, 11.10, 6.20),
	Vector3.new(6.45, 11.10, 6.20),
	Vector3.new(-2.75, 11.10, 9.60),
	Vector3.new(-4.60, 11.10, 9.60),
	Vector3.new(-6.45, 11.10, 9.60),
	Vector3.new(2.75, 11.10, 9.60),
	Vector3.new(4.60, 11.10, 9.60),
	Vector3.new(6.45, 11.10, 9.60),
	Vector3.new(-2.75, 11.10, 13.00),
	Vector3.new(-4.60, 11.10, 13.00),
	Vector3.new(-6.45, 11.10, 13.00),
	Vector3.new(2.75, 11.10, 13.00),
	Vector3.new(4.60, 11.10, 13.00),
	Vector3.new(6.45, 11.10, 13.00),
	Vector3.new(-2.75, 11.10, 16.40),
	Vector3.new(-4.60, 11.10, 16.40),
	Vector3.new(-6.45, 11.10, 16.40),
	Vector3.new(2.75, 11.10, 16.40),
	Vector3.new(4.60, 11.10, 16.40),
	Vector3.new(6.45, 11.10, 16.40),
	Vector3.new(-2.75, 11.10, 19.80),
	Vector3.new(-4.60, 11.10, 19.80),
	Vector3.new(-6.45, 11.10, 19.80),
	Vector3.new(2.75, 11.10, 19.80),
	Vector3.new(4.60, 11.10, 19.80),
	Vector3.new(6.45, 11.10, 19.80),
	Vector3.new(-2.75, 11.10, 23.20),
	Vector3.new(-4.60, 11.10, 23.20),
	Vector3.new(-6.45, 11.10, 23.20),
	Vector3.new(2.75, 11.10, 23.20),
	Vector3.new(4.60, 11.10, 23.20),
	Vector3.new(6.45, 11.10, 23.20),
}
D.PILOT_SEATS = {
	Vector3.new(-2.50, 11.00, -37.25),
	Vector3.new(2.50, 11.00, -37.25),
}
D.FLOOR = 9.2
D.ZC = 12.4
D.RADIUS = 8.6
D.ROWS = 14
D.ROW1_Z = -21.0
D.PITCH = 3.4
D.DOOR = { zFront = -30.4, zBack = -26.6, top = 16.6, x = -8.6 }
D.CABIN_Z = { -34.0, 30.5 } -- sekat kokpit .. sekat belakang
D.COCKPIT_Z = { -41.9, -34.0 }
D.WIN_Y = 13.799999999999999
D.NOSE_Z = -47.0
D.TAIL_Z = 61.0

return D
