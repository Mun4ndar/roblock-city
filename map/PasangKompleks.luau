--!strict
-- PasangKompleks: menempatkan kompleks baru (butik, ruko, kantor) di kota kecil dekat spawn. Lihat map/PasangKompleks.luau.
local Workspace = game:GetService("Workspace")
local Kit = require(script.Parent:WaitForChild("BuildKompleks"))

local rgb = Color3.fromRGB
local M = Enum.Material
local SP, CON, GLS, MET, WOOD, FAB, NEON = M.SmoothPlastic, M.Concrete, M.Glass, M.Metal, M.Wood, M.Fabric, M.Neon

local function folder(): Folder
	local map = Workspace:WaitForChild("Map")
	local f = map:FindFirstChild("Kompleks") or Instance.new("Folder")
	f.Name = "Kompleks"
	f.Parent = map
	return f :: Folder
end

local SPECS: { [string]: any } = {}

--@@SPECS

SPECS.toko = {
	template = "TokoMentah",
	name = "TokoKota",
	origin = Vector3.new(-92, 0.75, 126),
	yaw = math.pi,
	bboxCenter = Vector3.new(0, 1.225, 7.45),
	look = {
		TkStone = { rgb(150, 150, 156), CON, 0 },
		TkFl1 = { rgb(140, 156, 140), M.Concrete, 0 },
		TkFl2 = { rgb(130, 80, 62), M.Concrete, 0 },
		TkFl3 = { rgb(150, 146, 138), M.Concrete, 0 },
		TkFl4 = { rgb(120, 126, 138), CON, 0 },
		TkCeil = { rgb(236, 232, 224), SP, 0 },
		TkP1 = { rgb(176, 226, 190), M.Plaster, 0 },
		TkP2 = { rgb(252, 226, 190), M.Plaster, 0 },
		TkP3 = { rgb(176, 206, 244), M.Plaster, 0 },
		TkP4 = { rgb(226, 214, 244), M.Plaster, 0 },
		TkAcc1 = { rgb(40, 160, 90), SP, 0 },
		TkAcc2 = { rgb(214, 60, 50), SP, 0 },
		TkAcc3 = { rgb(30, 70, 150), SP, 0 },
		TkAcc4 = { rgb(130, 70, 190), SP, 0 },
		TkRoof1 = { rgb(60, 130, 90), M.Slate, 0 },
		TkRoof2 = { rgb(170, 70, 50), M.Slate, 0 },
		TkRoof3 = { rgb(60, 80, 130), M.Slate, 0 },
		TkRoof4 = { rgb(110, 80, 150), M.Slate, 0 },
		TkFrame = { rgb(52, 58, 72), MET, 0 },
		TkGlass = { rgb(160, 210, 235), GLS, 0.45 },
		TkSignB1 = { rgb(24, 100, 60), SP, 0 },
		TkSignB2 = { rgb(150, 40, 30), SP, 0 },
		TkSignB3 = { rgb(20, 44, 110), SP, 0 },
		TkSignB4 = { rgb(80, 40, 120), SP, 0 },
		TkTrim = { rgb(250, 248, 242), SP, 0 },
		TkPot = { rgb(196, 110, 70), CON, 0 },
		TkLeaf = { rgb(70, 150, 70), M.Grass, 0 },
		TkWood = { rgb(186, 138, 90), WOOD, 0 },
		TkC1 = { rgb(236, 84, 110), SP, 0 },
		TkC2 = { rgb(80, 150, 235), SP, 0 },
		TkC3 = { rgb(250, 200, 60), SP, 0 },
		TkC4 = { rgb(90, 190, 130), SP, 0 },
		TkC5 = { rgb(170, 110, 220), SP, 0 },
		TkC6 = { rgb(250, 140, 60), SP, 0 },
		TkChrome = { rgb(206, 212, 220), MET, 0, 0.25 },
		TkIce = { rgb(190, 225, 245), GLS, 0.4 },
		TkCounter = { rgb(236, 232, 224), SP, 0 },
		TkTop = { rgb(110, 84, 62), WOOD, 0 },
		TkDark = { rgb(40, 44, 54), SP, 0 },
		TkCart = { rgb(150, 156, 166), MET, 0 },
		TkBrick = { rgb(176, 90, 60), M.Brick, 0 },
		TkBoard = { rgb(50, 56, 66), SP, 0 },
		TkVault = { rgb(120, 126, 138), MET, 0 },
		TkMetal = { rgb(150, 156, 166), MET, 0 },
		TkSeat = { rgb(30, 70, 150), FAB, 0 },
		TkScreen = { rgb(90, 170, 255), NEON, 0 },
		TkScr1 = { rgb(90, 170, 255), NEON, 0 },
		TkScr2 = { rgb(250, 190, 80), NEON, 0 },
		TkScr3 = { rgb(120, 220, 150), NEON, 0 },
		TkLamp = { rgb(255, 250, 235), NEON, 0 },
	},
}

SPECS.kerja = {
	template = "KerjaMentah",
	name = "KantorPekerjaan",
	origin = Vector3.new(280, 0.75, 254),
	yaw = 0,
	bboxCenter = Vector3.new(0, 4.5, 7.2),
	pads = { { 280, 262, 100, 60, rgb(190, 190, 194) } },
	look = {
		KjStone = { rgb(150, 150, 156), CON, 0 },
		KjFloor = { rgb(150, 146, 138), M.Concrete, 0 },
		KjRoof = { rgb(92, 98, 110), CON, 0 },
		KjFrame = { rgb(50, 56, 70), MET, 0 },
		KjGlass = { rgb(150, 205, 235), GLS, 0.45 },
		KjWallA = { rgb(250, 240, 224), M.Plaster, 0 },
		KjWallB = { rgb(236, 244, 238), M.Plaster, 0 },
		KjWallC = { rgb(232, 244, 246), M.Plaster, 0 },
		KjOrange = { rgb(240, 130, 40), SP, 0 },
		KjGreen = { rgb(40, 150, 90), SP, 0 },
		KjTeal = { rgb(30, 150, 160), SP, 0 },
		KjSignA = { rgb(200, 90, 20), SP, 0 },
		KjSignB = { rgb(24, 100, 60), SP, 0 },
		KjSignC = { rgb(20, 100, 110), SP, 0 },
		KjLamp = { rgb(255, 250, 235), NEON, 0 },
		KjCounter = { rgb(236, 232, 224), SP, 0 },
		KjTop = { rgb(110, 84, 62), WOOD, 0 },
		KjDark = { rgb(40, 44, 54), SP, 0 },
		KjScale = { rgb(170, 178, 190), MET, 0 },
		KjWood = { rgb(186, 138, 90), WOOD, 0 },
		KjBox = { rgb(190, 140, 90), M.Cardboard, 0 },
		KjTable = { rgb(214, 218, 226), SP, 0 },
		KjCage = { rgb(150, 156, 166), MET, 0 },
		KjPot = { rgb(196, 110, 70), CON, 0 },
		KjLeaf = { rgb(70, 150, 70), M.Grass, 0 },
		KjWhite = { rgb(250, 250, 248), SP, 0 },
		KjYellow = { rgb(250, 210, 40), SP, 0 },
		KjBoard = { rgb(60, 70, 86), SP, 0 },
		KjRoute = { rgb(220, 232, 240), SP, 0 },
		KjSeat = { rgb(40, 130, 90), FAB, 0 },
		KjHelmet1 = { rgb(236, 84, 110), SP, 0 },
		KjHelmet2 = { rgb(250, 200, 60), SP, 0 },
		KjHelmet3 = { rgb(80, 150, 235), SP, 0 },
	},
	prompts = {
		kurir = { object = "Kantor Kurir", JobOffice = "kurir" },
		sopir = { object = "Terminal Bus", JobOffice = "sopir" },
		busmobil = { object = "Terminal Bus", JobOffice = "sopir", JobVehicle = true },
		ojol = { object = "Pangkalan Ojol", JobOffice = "ojol" },
		angkot = { object = "Pangkalan Angkot", JobOffice = "angkot" },
		ojolmobil = { object = "Pangkalan Ojol", JobOffice = "ojol", JobVehicle = true },
		angkotmobil = { object = "Pangkalan Angkot", JobOffice = "angkot", JobVehicle = true },
	},
}

SPECS.polisi = {
	template = "PolisiMentah",
	name = "PosPolisi",
	origin = Vector3.new(280, 0.75, 150),
	yaw = math.pi,
	bboxCenter = Vector3.new(0, 1.55, 12.1),
	pads = { { 280, 157, 92, 82, rgb(190, 190, 194) } },
	look = {
		KpStone = { rgb(150, 150, 156), CON, 0 },
		KpFloor = { rgb(150, 150, 156), M.Concrete, 0 },
		KpConcrete = { rgb(150, 152, 158), CON, 0 },
		KpRoof = { rgb(92, 98, 110), CON, 0 },
		KpWhite = { rgb(250, 250, 248), SP, 0 },
		KpNavy = { rgb(30, 54, 112), SP, 0 },
		KpWall = { rgb(238, 240, 244), M.Plaster, 0 },
		KpFrame = { rgb(40, 56, 96), MET, 0 },
		KpGlass = { rgb(150, 205, 235), GLS, 0.45 },
		KpShutter = { rgb(190, 196, 206), MET, 0 },
		KpSignBoard = { rgb(30, 54, 112), SP, 0 },
		KpBeaconBase = { rgb(60, 66, 80), MET, 0 },
		KpBlue = { rgb(60, 140, 255), NEON, 0.1 },
		KpFlagR = { rgb(206, 17, 38), FAB, 0 },
		KpFlagW = { rgb(250, 250, 250), FAB, 0 },
		KpPot = { rgb(196, 110, 70), CON, 0 },
		KpLeaf = { rgb(70, 150, 70), M.Grass, 0 },
		KpDesk = { rgb(236, 238, 244), SP, 0 },
		KpDeskTop = { rgb(60, 84, 140), M.Marble, 0 },
		KpDark = { rgb(40, 44, 54), SP, 0 },
		KpScreen = { rgb(90, 170, 255), NEON, 0 },
		KpSeat = { rgb(60, 84, 140), FAB, 0 },
		KpBench = { rgb(176, 130, 90), WOOD, 0 },
		KpBoard = { rgb(190, 150, 100), WOOD, 0 },
		KpPoster1 = { rgb(250, 200, 60), SP, 0 },
		KpPoster2 = { rgb(90, 190, 130), SP, 0 },
		KpPoster3 = { rgb(236, 120, 150), SP, 0 },
		KpChair = { rgb(40, 70, 130), FAB, 0 },
		KpMetal = { rgb(170, 178, 190), MET, 0 },
		KpRug = { rgb(250, 214, 90), FAB, 0 },
		KpRug2 = { rgb(90, 190, 220), FAB, 0 },
		KpToyShelf = { rgb(250, 250, 250), SP, 0 },
		KpToy1 = { rgb(236, 84, 110), SP, 0 },
		KpToy2 = { rgb(80, 150, 235), SP, 0 },
		KpToy3 = { rgb(250, 200, 60), SP, 0 },
		KpToy4 = { rgb(90, 190, 130), SP, 0 },
		KpToyTable = { rgb(250, 160, 70), SP, 0 },
		KpYellow = { rgb(250, 210, 40), SP, 0 },
		KpTire = { rgb(36, 36, 40), SP, 0 },
		KpLamp = { rgb(255, 250, 235), NEON, 0 },
	},
	prompts = {
		polisi = { object = "Pos Polisi", JobOffice = "polisi" },
		mobil = { object = "Garasi Patroli", JobOffice = "polisi", JobVehicle = true },
	},
}

SPECS.ruko = {
	template = "RukoMentah",
	name = "DeretanRuko",
	origin = Vector3.new(-110.5, 0.75, 125),
	yaw = math.pi,
	bboxCenter = Vector3.new(0, 1.325, 15.3),
	look = {
		RkStone = { rgb(150, 150, 156), CON, 0 },
		RkFl1 = { rgb(214, 206, 190), M.Marble, 0 },
		RkFl2 = { rgb(120, 92, 66), WOOD, 0 },
		RkFl3 = { rgb(176, 150, 120), WOOD, 0 },
		RkFl4 = { rgb(250, 228, 190), M.Marble, 0 },
		RkFl5 = { rgb(196, 214, 184), M.Marble, 0 },
		RkRoof = { rgb(96, 100, 110), CON, 0 },
		RkTrim = { rgb(250, 248, 242), SP, 0 },
		RkSlab = { rgb(220, 216, 208), CON, 0 },
		RkWall = { rgb(236, 230, 220), M.Plaster, 0 },
		RkFrame = { rgb(52, 58, 72), MET, 0 },
		RkGlass = { rgb(160, 210, 235), GLS, 0.45 },
		RkP1 = { rgb(250, 226, 150), M.Plaster, 0 },
		RkP2 = { rgb(170, 208, 240), M.Plaster, 0 },
		RkP3 = { rgb(176, 224, 190), M.Plaster, 0 },
		RkP4 = { rgb(248, 190, 200), M.Plaster, 0 },
		RkP5 = { rgb(214, 196, 240), M.Plaster, 0 },
		RkAcc1 = { rgb(214, 60, 60), FAB, 0 },
		RkAcc2 = { rgb(40, 70, 130), FAB, 0 },
		RkAcc3 = { rgb(30, 150, 140), FAB, 0 },
		RkAcc4 = { rgb(240, 150, 40), FAB, 0 },
		RkAcc5 = { rgb(130, 70, 190), FAB, 0 },
		RkSign1 = { rgb(150, 40, 40), SP, 0 },
		RkSign2 = { rgb(30, 50, 100), SP, 0 },
		RkSign3 = { rgb(20, 100, 96), SP, 0 },
		RkSign4 = { rgb(180, 100, 20), SP, 0 },
		RkSign5 = { rgb(100, 50, 150), SP, 0 },
		RkBalc = { rgb(60, 66, 80), MET, 0 },
		RkPot = { rgb(196, 110, 70), CON, 0 },
		RkLeaf = { rgb(70, 150, 70), M.Grass, 0 },
		RkWood = { rgb(186, 138, 90), WOOD, 0 },
		RkC1 = { rgb(236, 84, 110), SP, 0 },
		RkC2 = { rgb(80, 150, 235), SP, 0 },
		RkC3 = { rgb(250, 200, 60), SP, 0 },
		RkC4 = { rgb(90, 190, 130), SP, 0 },
		RkC5 = { rgb(170, 110, 220), SP, 0 },
		RkC6 = { rgb(250, 140, 60), SP, 0 },
		RkChrome = { rgb(206, 212, 220), MET, 0, 0.25 },
		RkIce = { rgb(190, 225, 245), GLS, 0.4 },
		RkCounter = { rgb(236, 232, 224), SP, 0 },
		RkTop = { rgb(110, 84, 62), WOOD, 0 },
		RkDark = { rgb(40, 44, 54), SP, 0 },
		RkBucket = { rgb(120, 140, 160), MET, 0 },
		RkLamp = { rgb(255, 250, 235), NEON, 0 },
	},
}

SPECS.butik = {
	template = "ButikMentah",
	name = "ButikBaju",
	origin = Vector3.new(-92, 0.75, 172),
	yaw = math.pi,
	bboxCenter = Vector3.new(0, 1.775, 8.2),
	look = {
		BtStone = { rgb(150, 150, 156), CON, 0 },
		BtFloor = { rgb(168, 130, 94), M.WoodPlanks, 0 },
		BtCarpet = { rgb(70, 110, 170), FAB, 0 },
		BtRoof = { rgb(96, 100, 110), CON, 0 },
		BtWall = { rgb(172, 166, 156), M.Plaster, 0 },
		BtWhite = { rgb(252, 252, 250), SP, 0 },
		BtFrame = { rgb(46, 52, 66), MET, 0 },
		BtGlass = { rgb(150, 205, 235), GLS, 0.45 },
		BtSignBoard = { rgb(36, 56, 110), SP, 0 },
		BtAwnA = { rgb(236, 84, 110), FAB, 0 },
		BtAwnB = { rgb(252, 248, 242), FAB, 0 },
		BtChrome = { rgb(208, 214, 222), MET, 0, 0.3 },
		BtPot = { rgb(200, 110, 70), CON, 0 },
		BtLeaf = { rgb(70, 150, 70), M.Grass, 0 },
		BtC1 = { rgb(236, 84, 110), FAB, 0 },
		BtC2 = { rgb(80, 150, 235), FAB, 0 },
		BtC3 = { rgb(250, 200, 60), FAB, 0 },
		BtC4 = { rgb(90, 190, 130), FAB, 0 },
		BtC5 = { rgb(170, 110, 220), FAB, 0 },
		BtC6 = { rgb(250, 250, 250), FAB, 0 },
		BtWood = { rgb(190, 140, 90), WOOD, 0 },
		BtGold = { rgb(226, 178, 70), MET, 0, 0.1 },
		BtMirror = { rgb(220, 232, 240), GLS, 0.1, 0.55 },
		BtBooth = { rgb(228, 220, 244), SP, 0 },
		BtBench = { rgb(150, 100, 70), WOOD, 0 },
		BtCurtain1 = { rgb(236, 84, 110), FAB, 0 },
		BtCurtain2 = { rgb(80, 150, 235), FAB, 0 },
		BtCurtain3 = { rgb(250, 200, 60), FAB, 0 },
		BtCounter = { rgb(200, 204, 214), SP, 0 },
		BtCounterTop = { rgb(60, 70, 90), M.Marble, 0 },
		BtDark = { rgb(40, 44, 54), SP, 0 },
		BtScreen = { rgb(90, 170, 255), NEON, 0 },
		BtBag = { rgb(236, 84, 110), FAB, 0 },
		BtBag2 = { rgb(80, 150, 235), FAB, 0 },
		BtPlinth = { rgb(214, 214, 220), M.Marble, 0 },
		BtLamp = { rgb(255, 250, 235), NEON, 0 },
		BtMetal = { rgb(150, 156, 166), MET, 0 },
	},
	prompts = {
		cermin = { object = "Cermin", FashionShop = true },
		ganti = { object = "Ruang Ganti", FashionShop = true },
	},
}

local function pavingLot(f: Folder)
	local old = f:FindFirstChild("LotPertokoan")
	if old then
		old:Destroy()
	end
	local lot = Instance.new("Folder")
	lot.Name = "LotPertokoan"
	lot.Parent = f
	Kit.pad(lot, -93, 154, 114, 84, rgb(196, 192, 184), M.Pavement, "Alas")
	local mid = Kit.pad(lot, -93, 146, 100, 6, rgb(222, 216, 204), M.Pavement, "Jalur")
	mid.Size = Vector3.new(100, 0.1, 6)
	mid.Position = Vector3.new(-93, 1.05, 146)
	mid.CanCollide = false
end

-- plaza lot pertokoan: pohon, bangku, tanaman (pohon disalin dari Residential.Props.Trees)
local function dekor(f: Folder)
	local old = f:FindFirstChild("DekorPlaza")
	if old then
		old:Destroy()
	end
	local d = Instance.new("Folder")
	d.Name = "DekorPlaza"
	d.Parent = f
	local trees = Workspace.Map.Residential.Props:FindFirstChild("Trees")
	local src = trees and trees:FindFirstChildWhichIsA("Model")
	if src then
		for _, p in { { -142, 142 }, { -124, 150 }, { -60, 142 }, { -44, 150 }, { -142, 190 }, { -42, 184 }, { -76, 128 }, { -144, 168 } } do
			local tree = src:Clone()
			tree.Parent = d
			tree:PivotTo(CFrame.new(p[1], 1, p[2]))
			local cf, size = tree:GetBoundingBox()
			tree:PivotTo(tree:GetPivot() + Vector3.new(0, 1 - (cf.Y - size.Y / 2), 0))
		end
	end
	for _, p in { { -100, 146 }, { -86, 146 }, { -66, 146 } } do
		local seat = Instance.new("Part")
		seat.Name = "Bangku"
		seat.Anchored = true
		seat.Size = Vector3.new(5, 0.6, 1.6)
		seat.Position = Vector3.new(p[1], 2.0, p[2])
		seat.Color = rgb(176, 130, 90)
		seat.Material = WOOD
		seat.Parent = d
		local back = seat:Clone()
		back.Name = "Sandaran"
		back.Size = Vector3.new(5, 1.4, 0.3)
		back.Position = Vector3.new(p[1], 3.0, p[2] - 0.7)
		back.Parent = d
		for _, sx in { -2, 2 } do
			local leg = seat:Clone()
			leg.Name = "KakiBangku"
			leg.Size = Vector3.new(0.4, 1.0, 1.4)
			leg.Position = Vector3.new(p[1] + sx, 1.5, p[2])
			leg.Color = rgb(60, 66, 80)
			leg.Material = MET
			leg.Parent = d
		end
	end
end

return function(which: string?)
	local f = folder()
	local keys = if which == nil or which == "semua" then { "butik", "toko", "polisi", "kerja" } else { which }
	if which == nil or which == "semua" or which == "butik" or which == "toko" then
		pavingLot(f)
		dekor(f)
	end
	for _, key in keys do
		local spec = SPECS[key]
		if spec then
			local model, counts = Kit.install(spec, f)
			if spec.pads then
				local lot = f:FindFirstChild("Lot_" .. spec.name) or Instance.new("Folder")
				lot.Name = "Lot_" .. spec.name
				lot.Parent = f
				lot:ClearAllChildren()
				for _, pd in spec.pads do
					Kit.pad(lot, pd[1], pd[2], pd[3], pd[4], pd[5], M.Pavement, "Alas")
				end
			end
			print("[PasangKompleks]", key, model ~= nil, counts)
		end
	end
	return true
end
