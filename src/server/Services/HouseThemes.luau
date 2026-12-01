--!strict
-- HouseThemes: isi ruang dalam yang menyesuaikan TIPE rumah di luar (templat kit rumah_i..o).
-- Semuanya hiasan menempel di dinding/langit-langit (tidak menghalangi perabot Tata Rumah): rak buku,
-- rak roti, pelangi, balok kayu, bata ekspos, papan selancar, dst. Juga memberi warna dinding dan lantai awal
-- per tipe (dipakai selama pemain belum memilih sendiri lewat pelat dinding).
-- Bukan modul layanan: dipanggil HouseExtrasService saat ruang dalam dibangun.

local HouseThemes = {}

local rgb = Color3.fromRGB

type Frame = CFrame

-- Kerangka lokal tiap dinding: +Z lokal menunjuk ke dalam ruang, +X lokal menyusuri dinding, y = tinggi dari lantai.
-- Ruang 26 x 22: muka dalam dinding barat x=-13, timur x=13, utara z=-11 (jendela), selatan z=11 (pintu).
local WALLS: { [string]: { pos: Vector3, turn: number } } = {
	W = { pos = Vector3.new(-13, 0, 0), turn = math.pi / 2 },
	E = { pos = Vector3.new(13, 0, 0), turn = -math.pi / 2 },
	N = { pos = Vector3.new(0, 0, -11), turn = 0 },
}

local WOOD = rgb(150, 105, 66)
local DARK_WOOD = rgb(96, 66, 44)
local CREAM = rgb(246, 240, 226)

type Ctx = { model: Model, origin: CFrame, rng: Random }

local function frameOf(ctx: Ctx, wall: string): Frame
	local w = WALLS[wall]
	return ctx.origin * CFrame.new(w.pos) * CFrame.Angles(0, w.turn, 0)
end

-- Satu part hiasan. offset dalam kerangka dinding (x sepanjang dinding, y tinggi, z keluar dari dinding).
local function add(
	ctx: Ctx,
	frame: Frame,
	name: string,
	size: Vector3,
	offset: CFrame,
	color: Color3,
	material: Enum.Material?,
	shape: Enum.PartType?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Size = size
	p.CFrame = frame * offset
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Shape = shape or Enum.PartType.Block
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = ctx.model
	return p
end

local function at(x: number, y: number, z: number): CFrame
	return CFrame.new(x, y, z)
end

-- Papan bertulisan yang menghadap ke dalam ruang.
local function sign(
	ctx: Ctx,
	frame: Frame,
	x: number,
	y: number,
	w: number,
	h: number,
	text: string,
	bg: Color3,
	fg: Color3
)
	local board =
		add(ctx, frame, "Papan", Vector3.new(w, h, 0.3), at(x, y, 0.25), bg, Enum.Material.Wood)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 36
	gui.LightInfluence = 0.2
	gui.Parent = board
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = fg
	label.Text = text
	label.Parent = gui
end

local function shelf(
	ctx: Ctx,
	frame: Frame,
	x: number,
	y: number,
	length: number,
	depth: number,
	color: Color3
)
	add(
		ctx,
		frame,
		"Rak",
		Vector3.new(length, 0.35, depth),
		at(x, y, depth / 2),
		color,
		Enum.Material.Wood
	)
	-- penyangga kecil di bawah papan
	for _, s in { -1, 1 } do
		add(
			ctx,
			frame,
			"Siku",
			Vector3.new(0.3, 0.8, depth * 0.8),
			at(x + s * (length / 2 - 0.5), y - 0.5, depth * 0.45),
			color,
			Enum.Material.Wood
		)
	end
end

-- Deretan buku berdiri di atas rak (permukaan atas rak = y + 0.175).
local function books(
	ctx: Ctx,
	frame: Frame,
	x0: number,
	y: number,
	length: number,
	palette: { Color3 }
)
	local x = x0 - length / 2 + 0.3
	local top = y + 0.175
	while x < x0 + length / 2 - 0.6 do
		local w = 0.3 + ctx.rng:NextNumber() * 0.35
		local h = 1.0 + ctx.rng:NextNumber() * 0.9
		local c = palette[ctx.rng:NextInteger(1, #palette)]
		add(ctx, frame, "Buku", Vector3.new(w, h, 0.85), at(x + w / 2, top + h / 2, 0.55), c)
		x += w + 0.04
		if ctx.rng:NextNumber() < 0.08 then
			x += 0.8 -- celah
		end
	end
end

local BOOK_COLORS = {
	rgb(176, 64, 58),
	rgb(52, 98, 150),
	rgb(66, 130, 90),
	rgb(214, 170, 64),
	rgb(120, 76, 140),
	rgb(228, 228, 220),
	rgb(200, 108, 52),
}

local function bread(ctx: Ctx, frame: Frame, x: number, y: number, z: number, kind: number)
	local top = y + 0.175
	local colors = { rgb(196, 134, 72), rgb(214, 160, 92), rgb(170, 108, 56) }
	local c = colors[kind % 3 + 1]
	if kind % 2 == 0 then
		add(
			ctx,
			frame,
			"Roti",
			Vector3.new(1.5, 0.9, 0.9),
			at(x, top + 0.4, z),
			c,
			Enum.Material.Fabric,
			Enum.PartType.Ball
		)
	else
		add(
			ctx,
			frame,
			"Roti",
			Vector3.new(1.1, 0.8, 1.1),
			at(x, top + 0.35, z),
			c,
			Enum.Material.Fabric,
			Enum.PartType.Ball
		)
		add(
			ctx,
			frame,
			"Roti",
			Vector3.new(0.5, 0.2, 0.5),
			at(x, top + 0.75, z),
			rgb(236, 210, 150),
			Enum.Material.Fabric,
			Enum.PartType.Ball
		)
	end
end

local function jar(ctx: Ctx, frame: Frame, x: number, y: number, z: number, color: Color3)
	local top = y + 0.175
	local body = add(
		ctx,
		frame,
		"Toples",
		Vector3.new(1.3, 0.9, 0.9),
		at(x, top + 0.65, z),
		color,
		Enum.Material.Glass,
		Enum.PartType.Cylinder
	)
	body.CFrame = body.CFrame * CFrame.Angles(0, 0, math.pi / 2)
	body.Transparency = 0.25
	local lid = add(
		ctx,
		frame,
		"Tutup",
		Vector3.new(0.3, 1.0, 1.0),
		at(x, top + 1.4, z),
		rgb(150, 110, 70),
		Enum.Material.Wood,
		Enum.PartType.Cylinder
	)
	lid.CFrame = lid.CFrame * CFrame.Angles(0, 0, math.pi / 2)
end

-- Balok kayu melintang di langit-langit (tinggi ruang 11).
local function beams(ctx: Ctx, color: Color3)
	local frame = ctx.origin
	for _, z in { -7, 0, 7 } do
		add(
			ctx,
			frame,
			"Balok",
			Vector3.new(26, 0.7, 0.8),
			at(0, 10.6, z),
			color,
			Enum.Material.Wood
		)
	end
	add(
		ctx,
		frame,
		"BalokTengah",
		Vector3.new(0.8, 0.6, 22),
		at(0, 10.2, 0),
		color,
		Enum.Material.Wood
	)
end

local function bunting(
	ctx: Ctx,
	frame: Frame,
	y: number,
	x0: number,
	x1: number,
	colors: { Color3 }
)
	local n = math.floor((x1 - x0) / 1.4)
	for i = 0, n do
		local x = x0 + i * 1.4
		local flag = add(
			ctx,
			frame,
			"Bendera",
			Vector3.new(1.0, 1.1, 0.12),
			at(x, y - 0.55, 0.3),
			colors[i % #colors + 1],
			Enum.Material.Fabric
		)
		flag.CFrame = flag.CFrame * CFrame.Angles(0, 0, math.pi) -- ujung ke bawah (bentuk persegi sederhana)
	end
	add(
		ctx,
		frame,
		"Tali",
		Vector3.new(x1 - x0 + 1, 0.1, 0.1),
		at((x0 + x1) / 2, y, 0.3),
		rgb(200, 190, 170)
	)
end

-- ---------------------------------------------------------------- tema per tipe

local themes: { [string]: { wall: number, floor: number, build: (Ctx) -> () } } = {}

-- rumah_i: rumah desa. Balok kayu, rak toples, rempah gantung.
themes.rumah_i = {
	wall = 1,
	floor = 1,
	build = function(ctx)
		beams(ctx, DARK_WOOD)
		local e = frameOf(ctx, "E")
		for i, y in { 6.4, 8.8 } do
			shelf(ctx, e, 0, y, 16, 1.2, WOOD)
			for k = 1, 9 do
				jar(
					ctx,
					e,
					-7 + (k - 1) * 1.7,
					y,
					0.7,
					({ rgb(210, 90, 60), rgb(220, 190, 80), rgb(120, 170, 90), rgb(150, 100, 60) })[(k + i) % 4 + 1]
				)
			end
		end
		-- rempah dan bawang gantung di balok
		local n = frameOf(ctx, "N")
		for k = -3, 3 do
			add(
				ctx,
				n,
				"Tali",
				Vector3.new(0.08, 1.6, 0.08),
				at(k * 1.6, 9.6, 0.6),
				rgb(200, 180, 140)
			)
			add(
				ctx,
				n,
				"Rempah",
				Vector3.new(0.8, 1.3, 0.8),
				at(k * 1.6, 8.3, 0.6),
				({ rgb(222, 150, 70), rgb(120, 160, 70), rgb(190, 60, 50) })[(k + 3) % 3 + 1],
				Enum.Material.Fabric,
				Enum.PartType.Ball
			)
		end
		sign(ctx, frameOf(ctx, "W"), 0, 8.4, 9, 2.2, "Selamat Datang", DARK_WOOD, CREAM)
	end,
}

-- rumah_j: vila pantai. Papan selancar, rak kerang, pelampung.
themes.rumah_j = {
	wall = 2,
	floor = 2,
	build = function(ctx)
		local e = frameOf(ctx, "E")
		local board = add(
			ctx,
			e,
			"PapanSelancar",
			Vector3.new(2.2, 9.6, 0.4),
			at(-3, 6.2, 0.45),
			rgb(255, 150, 60),
			Enum.Material.SmoothPlastic
		)
		board.CFrame = board.CFrame * CFrame.Angles(0, 0, math.rad(8))
		local stripe = add(
			ctx,
			e,
			"GarisPapan",
			Vector3.new(0.4, 9.6, 0.45),
			at(-3, 6.2, 0.47),
			rgb(250, 250, 245),
			Enum.Material.SmoothPlastic
		)
		stripe.CFrame = stripe.CFrame * CFrame.Angles(0, 0, math.rad(8))
		local board2 = add(
			ctx,
			e,
			"PapanSelancar2",
			Vector3.new(2.0, 8.6, 0.4),
			at(2.2, 6.4, 0.45),
			rgb(60, 170, 200),
			Enum.Material.SmoothPlastic
		)
		board2.CFrame = board2.CFrame * CFrame.Angles(0, 0, math.rad(-6))
		local w = frameOf(ctx, "W")
		shelf(ctx, w, 0, 7.2, 12, 1.1, rgb(196, 160, 112))
		for k = 1, 8 do
			add(
				ctx,
				w,
				"Kerang",
				Vector3.new(0.8, 0.5, 0.8),
				at(-5 + (k - 1) * 1.4, 7.2 + 0.45, 0.6),
				({ rgb(250, 230, 220), rgb(240, 180, 190), rgb(240, 220, 160) })[k % 3 + 1],
				Enum.Material.SmoothPlastic,
				Enum.PartType.Ball
			)
		end
		-- pelampung di dinding utara
		local n = frameOf(ctx, "N")
		for k, x in { -9, 9 } do
			local ring = add(
				ctx,
				n,
				"Pelampung",
				Vector3.new(0.5, 3.2, 3.2),
				at(x, 8.2, 0.4),
				rgb(240, 240, 235),
				Enum.Material.SmoothPlastic,
				Enum.PartType.Cylinder
			)
			ring.CFrame = ring.CFrame * CFrame.Angles(0, math.pi / 2, 0)
			for s = 0, 3 do
				local a = s * math.pi / 2 + k
				add(
					ctx,
					n,
					"GarisPelampung",
					Vector3.new(0.6, 0.9, 0.9),
					at(x + math.cos(a) * 1.45, 8.2 + math.sin(a) * 1.45, 0.4),
					rgb(224, 64, 56),
					Enum.Material.SmoothPlastic,
					Enum.PartType.Ball
				)
			end
		end
		-- tali kapal sepanjang dinding utara
		add(
			ctx,
			n,
			"TaliLaut",
			Vector3.new(24, 0.22, 0.22),
			at(0, 10.1, 0.35),
			rgb(214, 190, 140),
			Enum.Material.Fabric
		)
	end,
}

-- rumah_k: toko roti. Rak roti di dua dinding, papan nama, bendera hias, karpet lorong.
themes.rumah_k = {
	wall = 3,
	floor = 4,
	build = function(ctx)
		local e = frameOf(ctx, "E")
		for i, y in { 4.6, 6.9 } do
			shelf(ctx, e, 0, y, 16, 1.5, WOOD)
			for k = 1, 8 do
				bread(ctx, e, -7 + (k - 1) * 2, y, 0.8, k + i)
			end
		end
		local w = frameOf(ctx, "W")
		shelf(ctx, w, 0, 5.2, 14, 1.4, WOOD)
		for k = 1, 7 do
			-- loyang kue: piring bulat dengan kue
			add(
				ctx,
				w,
				"Piring",
				Vector3.new(0.12, 1.8, 1.8),
				at(-6 + (k - 1) * 2, 5.2 + 0.24, 0.8),
				rgb(250, 250, 246),
				Enum.Material.SmoothPlastic,
				Enum.PartType.Cylinder
			).CFrame *= CFrame.Angles(
				0,
				0,
				math.pi / 2
			)
			add(
				ctx,
				w,
				"Kue",
				Vector3.new(1.2, 0.8, 1.2),
				at(-6 + (k - 1) * 2, 5.2 + 0.6, 0.8),
				({ rgb(236, 120, 150), rgb(250, 230, 190), rgb(120, 70, 50) })[k % 3 + 1],
				Enum.Material.SmoothPlastic,
				Enum.PartType.Ball
			)
		end
		sign(ctx, w, 0, 8.8, 9, 2.4, "ROTI & KUE", rgb(120, 76, 52), CREAM)
		bunting(ctx, frameOf(ctx, "N"), 10.2, -10, 10, { rgb(236, 120, 150), CREAM })
		-- karpet lorong bergaris dari pintu
		for i = 0, 7 do
			add(
				ctx,
				ctx.origin,
				"Karpet",
				Vector3.new(3.2, 0.1, 2),
				at(-0.0, 0.06, 9 - i * 2),
				if i % 2 == 0 then rgb(236, 120, 150) else CREAM,
				Enum.Material.Fabric
			)
		end
	end,
}

-- rumah_l: rumah main. Pelangi, rak mainan, huruf warna-warni.
themes.rumah_l = {
	wall = 5,
	floor = 6,
	build = function(ctx)
		local bands = {
			rgb(232, 70, 70),
			rgb(246, 150, 54),
			rgb(250, 214, 60),
			rgb(90, 190, 90),
			rgb(70, 140, 230),
			rgb(150, 100, 210),
		}
		for _, wallId in { "W", "E" } do
			local f = frameOf(ctx, wallId)
			for i, c in bands do
				add(ctx, f, "Pelangi", Vector3.new(20, 0.45, 0.15), at(0, 6.4 + i * 0.45, 0.1), c)
			end
		end
		local e = frameOf(ctx, "E")
		shelf(ctx, e, 0, 4.0, 14, 1.4, rgb(250, 214, 60))
		local toy = { rgb(232, 70, 70), rgb(70, 140, 230), rgb(90, 190, 90), rgb(246, 150, 54) }
		for k = 1, 9 do
			local c = toy[k % 4 + 1]
			if k % 3 == 0 then
				add(
					ctx,
					e,
					"Bola",
					Vector3.new(1.1, 1.1, 1.1),
					at(-6 + (k - 1) * 1.5, 4.0 + 0.8, 0.7),
					c,
					Enum.Material.SmoothPlastic,
					Enum.PartType.Ball
				)
			else
				add(
					ctx,
					e,
					"Balok",
					Vector3.new(1.0, 1.0, 1.0),
					at(-6 + (k - 1) * 1.5, 4.0 + 0.7, 0.7),
					c
				)
			end
		end
		-- boneka beruang di ujung rak
		add(
			ctx,
			e,
			"Beruang",
			Vector3.new(1.6, 1.8, 1.4),
			at(7.3, 4.0 + 1.1, 0.8),
			rgb(176, 122, 80),
			Enum.Material.Fabric,
			Enum.PartType.Ball
		)
		add(
			ctx,
			e,
			"KepalaBeruang",
			Vector3.new(1.1, 1.1, 1.1),
			at(7.3, 4.0 + 2.3, 0.8),
			rgb(176, 122, 80),
			Enum.Material.Fabric,
			Enum.PartType.Ball
		)
		-- huruf besar di dinding utara
		local n = frameOf(ctx, "N")
		for i, ch in { "M", "A", "I", "N" } do
			local b = add(
				ctx,
				n,
				"Huruf",
				Vector3.new(1.9, 1.9, 0.3),
				at(-9 + (i - 1) * 2.4, 10.1 - 0.0, 0.25),
				bands[i],
				Enum.Material.SmoothPlastic
			)
			local gui = Instance.new("SurfaceGui")
			gui.Face = Enum.NormalId.Back
			gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			gui.PixelsPerStud = 40
			gui.Parent = b
			local label = Instance.new("TextLabel")
			label.Size = UDim2.fromScale(1, 1)
			label.BackgroundTransparency = 1
			label.Font = Enum.Font.FredokaOne
			label.TextScaled = true
			label.TextColor3 = Color3.new(1, 1, 1)
			label.Text = ch
			label.Parent = gui
		end
		-- bintang gantung
		for k, x in { -8, -3, 3, 8 } do
			add(
				ctx,
				ctx.origin,
				"Bintang",
				Vector3.new(1.4, 1.4, 1.4),
				at(x, 9.4 - (k % 2) * 0.8, -4 + k * 2),
				rgb(250, 214, 60),
				Enum.Material.SmoothPlastic,
				Enum.PartType.Ball
			)
		end
	end,
}

-- rumah_m: townhouse bata. Dinding bata ekspos, rak buku ramping, bingkai foto.
themes.rumah_m = {
	wall = 7,
	floor = 3,
	build = function(ctx)
		local w = frameOf(ctx, "W")
		add(
			ctx,
			w,
			"BataEkspos",
			Vector3.new(21.6, 10.6, 0.3),
			at(0, 5.3, 0.2),
			rgb(150, 74, 58),
			Enum.Material.Brick
		)
		local e = frameOf(ctx, "E")
		shelf(ctx, e, -3, 7.6, 10, 1.1, DARK_WOOD)
		books(ctx, e, -3, 7.6, 10, BOOK_COLORS)
		shelf(ctx, e, 6.5, 6.2, 5, 1.1, DARK_WOOD)
		books(ctx, e, 6.5, 6.2, 5, BOOK_COLORS)
		-- bingkai foto di dinding utara
		local n = frameOf(ctx, "N")
		local frames = {
			{ -9, 7.6, 2.6, 3.2 },
			{ -6, 8.6, 2.2, 2.2 },
			{ 6, 8.4, 2.4, 3 },
			{ 9.2, 7.2, 2.2, 2.2 },
		}
		for _, f in frames do
			add(
				ctx,
				n,
				"Bingkai",
				Vector3.new(f[3], f[4], 0.25),
				at(f[1], f[2], 0.2),
				rgb(40, 40, 46)
			)
			add(
				ctx,
				n,
				"Foto",
				Vector3.new(f[3] - 0.5, f[4] - 0.5, 0.28),
				at(f[1], f[2], 0.22),
				({ rgb(120, 170, 200), rgb(220, 180, 120), rgb(150, 190, 140), rgb(200, 150, 160) })[#frames % 4 + 1]
			)
		end
	end,
}

-- rumah_n: rumah pohon. Balok dan tiang kayu, daun rambat, lampion.
themes.rumah_n = {
	wall = 1,
	floor = 1,
	build = function(ctx)
		beams(ctx, WOOD)
		for _, sx in { -12.6, 12.6 } do
			for _, sz in { -10.6, 10.6 } do
				add(
					ctx,
					ctx.origin,
					"Tiang",
					Vector3.new(0.8, 11, 0.8),
					at(sx, 5.5, sz),
					WOOD,
					Enum.Material.Wood
				)
			end
		end
		-- daun rambat sepanjang dinding utara dan barat
		for _, wallId in { "N", "W" } do
			local f = frameOf(ctx, wallId)
			for k = -4, 4 do
				add(
					ctx,
					f,
					"Daun",
					Vector3.new(1.6, 1.4, 0.8),
					at(k * 2.3, 9.9 + ctx.rng:NextNumber() * 0.5, 0.4),
					rgb(70 + ctx.rng:NextInteger(0, 30), 140 + ctx.rng:NextInteger(0, 30), 70),
					Enum.Material.Grass,
					Enum.PartType.Ball
				)
				if k % 2 == 0 then
					add(
						ctx,
						f,
						"Sulur",
						Vector3.new(0.15, 2.4 + ctx.rng:NextNumber() * 1.6, 0.15),
						at(k * 2.3, 8.2, 0.4),
						rgb(70, 120, 60),
						Enum.Material.Grass
					)
				end
			end
		end
		-- lampion gantung
		for _, p in { { -6, -4 }, { 6, 4 }, { -6, 5 }, { 6, -5 } } do
			add(
				ctx,
				ctx.origin,
				"TaliLampion",
				Vector3.new(0.08, 2, 0.08),
				at(p[1], 9.8, p[2]),
				rgb(200, 180, 140)
			)
			add(
				ctx,
				ctx.origin,
				"Lampion",
				Vector3.new(1.3, 1.6, 1.3),
				at(p[1], 8.4, p[2]),
				rgb(250, 190, 90),
				Enum.Material.SmoothPlastic,
				Enum.PartType.Ball
			)
		end
		sign(ctx, frameOf(ctx, "E"), 0, 8.6, 9, 2.2, "Rumah Pohon", WOOD, CREAM)
	end,
}

-- rumah_o: perpustakaan mini. Rak buku penuh di kedua dinding samping, papan nama.
themes.rumah_o = {
	wall = 8,
	floor = 3,
	build = function(ctx)
		for _, wallId in { "W", "E" } do
			local f = frameOf(ctx, wallId)
			add(
				ctx,
				f,
				"PunggungRak",
				Vector3.new(20.4, 5.0, 0.2),
				at(0, 8.4, 0.12),
				DARK_WOOD,
				Enum.Material.Wood
			)
			for _, y in { 6.1, 8.0, 9.9 } do
				shelf(ctx, f, 0, y, 20.4, 1.2, DARK_WOOD)
				books(ctx, f, 0, y, 20.4, BOOK_COLORS)
			end
		end
		sign(ctx, frameOf(ctx, "N"), 0, 10.1, 12, 1.6, "PERPUSTAKAAN", DARK_WOOD, CREAM)
	end,
}

-- ---------------------------------------------------------------- api

function HouseThemes.has(template: string?): boolean
	return template ~= nil and themes[template] ~= nil
end

-- Indeks warna dinding dan lantai awal (HouseExtras.WALLS / FLOORS) untuk tipe rumah ini.
function HouseThemes.defaults(template: string?): (number?, number?)
	local theme = if template then themes[template] else nil
	if theme then
		return theme.wall, theme.floor
	end
	return nil, nil
end

-- Pasang hiasan tema ke model ruang dalam; hasil dikumpulkan di satu folder agar mudah dibersihkan.
function HouseThemes.build(template: string?, model: Model, origin: CFrame)
	local theme = if template then themes[template] else nil
	if theme == nil then
		return
	end
	local folder = Instance.new("Model")
	folder.Name = "HiasanTema"
	folder.Parent = model
	local ctx: Ctx = { model = folder, origin = origin, rng = Random.new(7) }
	local ok, err = pcall(theme.build, ctx)
	if not ok then
		warn(`[HouseThemes] {template}: {err}`)
	end
end

return HouseThemes
