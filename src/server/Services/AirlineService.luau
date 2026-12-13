--!strict
--[[
	AirlineService: pesawat AWAN AIR "Bowing 7R7" di Gerbang 2 Bandara (map/BuildPesawatMaskapai).

	Penerbangan virtual: pesawat tetap parkir, server memutar fase (AirlineConfig.PHASES) dan mengisi atribut
	model (Phase, PhaseT, Alt, Speed, Pitch, Bank, Gear, Seatbelt, Warning, Perlu, Guncang, Ucap, Bintang).
	AirlineController (client) menggambar pemandangan di luar jendela/kaca kokpit, layar kokpit, suara + subtitle.

	Pilot: pemain yang duduk di KursiKapten (pekerjaan "maskapai" untuk dapat gaji). Tombol kokpit lewat remote
	MaskapaiAksi; tiap tugas (ROTATE, RODA, SABUK, PULL UP, REM) punya jendela waktu. Telat = kopilot membantu
	(bintang -1), tidak pernah ada kecelakaan. Tanpa pilot pemain: kopilot NPC terbang sendiri bila ada
	penumpang pemain yang duduk menunggu.

	NPC R6 klasik (wajah senyum, pakaian Classic): penumpang di sebagian kursi, kopilot, dan tiga pramugari
	berseragam (kebaya tosca) yang menyapa, memperagakan sabuk pengaman, dan menawarkan camilan.
]]

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local PhysicsService = game:GetService("PhysicsService")

-- Pramugari tidak menabrak pemain, supaya lorong kabin tidak tertutup saat mereka berjalan.
local GROUP_ATTENDANT = "PramugariKabin"
local GROUP_PLAYER = "PemainKabin"
-- Penumpang NPC saling tembus & tembus pemain, supaya antrean naik/turun tidak macet.
local GROUP_NPC_PASSENGER = "PenumpangNpc"

local function setGroup(root: Instance, group: string, onlyDefault: boolean)
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") and (not onlyDefault or d.CollisionGroup == "Default") then
			d.CollisionGroup = group
		end
	end
end

local function watchCharacter(character: Model)
	setGroup(character, GROUP_PLAYER, true)
	character.DescendantAdded:Connect(function(d)
		if d:IsA("BasePart") and d.CollisionGroup == "Default" then
			d.CollisionGroup = GROUP_PLAYER
		end
	end)
end

local JobService = require(script.Parent:WaitForChild("JobService"))
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local AirlineConfig = require(Shared:WaitForChild("AirlineConfig"))
local Net = require(Shared:WaitForChild("Net"))
local UniformClothing = require(Shared:WaitForChild("UniformClothing"))

local AirlineService = {}

local ANIM_WALK = "rbxassetid://180426354" -- animasi klasik R6
local ANIM_IDLE = "rbxassetid://180435571"
local ANIM_SIT = "rbxassetid://178130996"
local ANIM_WAVE = "rbxassetid://128777973"
local CLASSIC_FACE = "rbxasset://textures/face.png"
local PASSENGER_CLOTHES = {
	"kaos_garis",
	"batik_kawung",
	"batik_mega",
	"batik_parang",
	"jersey_garuda",
	"baju_koko",
	"seragam_sd",
	"kebaya_merah",
	"jaket_warga_baru",
	"baju_pesta",
}
local NPC_PASSENGERS = 38
local NPC_SEATED_AT_START = 14 -- sisanya naik tangga satu per satu

local SKINS = {
	Color3.fromRGB(255, 220, 190),
	Color3.fromRGB(234, 184, 146),
	Color3.fromRGB(198, 134, 100),
	Color3.fromRGB(140, 96, 70),
}
local HAIRS =
	{ Color3.fromRGB(30, 25, 22), Color3.fromRGB(80, 55, 35), Color3.fromRGB(170, 120, 60) }

local rng = Random.new()
local notifyRemote: RemoteEvent
local model: Model? = nil
local base = CFrame.new()
local stairs: Model? = nil
local door: BasePart? = nil
local doorCollider: BasePart? = nil
local captainSeat: Seat? = nil
local copilot: Model? = nil
local lastAction: { [Player]: number } = {}
local nearMode: { [Player]: boolean } = {}

type Flight = {
	pilot: Player?,
	stars: number,
	rotated: number?,
	pulledUp: boolean,
	done: { [string]: boolean },
}
local flight: Flight? = nil
local speechSeq = 0

local function pick<T>(list: { T }): T
	return list[rng:NextInteger(1, #list)]
end

local function L(x: number, y: number, z: number): CFrame
	return base * CFrame.new(x, y, z)
end

-- ---------------------------------------------------------------- NPC R6
type Tracks = { sit: AnimationTrack?, idle: AnimationTrack?, walk: AnimationTrack?, moving: boolean }
local npcTracks: { [Model]: Tracks } = {}

local function setSitting(npc: Model, sitting: boolean)
	local tracks = npcTracks[npc]
	if tracks == nil then
		return
	end
	if sitting then
		if tracks.walk then
			tracks.walk:Stop(0)
		end
		if tracks.idle then
			tracks.idle:Stop(0)
		end
		if tracks.sit then
			tracks.sit:Play(0)
		end
	else
		if tracks.sit then
			tracks.sit:Stop(0)
		end
		if tracks.idle then
			tracks.idle:Play(0)
		end
	end
end

local function animate(npc: Model, sitting: boolean)
	local humanoid = npc:FindFirstChildOfClass("Humanoid")
	if humanoid == nil then
		return
	end
	local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = humanoid
	local function load(id: string): AnimationTrack?
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local ok, track = pcall(function()
			return animator:LoadAnimation(animation)
		end)
		if not ok or track == nil then
			return nil
		end
		track.Looped = true
		return track
	end
	local tracks: Tracks =
		{ sit = load(ANIM_SIT), idle = load(ANIM_IDLE), walk = load(ANIM_WALK), moving = false }
	npcTracks[npc] = tracks
	setSitting(npc, sitting)
	humanoid.Running:Connect(function(speed: number)
		local now = speed > 0.5
		local walk = tracks.walk
		if now == tracks.moving or walk == nil then
			return
		end
		tracks.moving = now
		if now then
			walk:Play(0.15)
		else
			walk:Stop(0.2)
		end
	end)
	npc.Destroying:Connect(function()
		npcTracks[npc] = nil
	end)
end

local function buildNpc(
	name: string,
	clothing: string?,
	hairColor: Color3?,
	sitting: boolean
): Model?
	local description = Instance.new("HumanoidDescription")
	local skin = pick(SKINS)
	description.HeadColor = skin
	description.LeftArmColor = skin
	description.RightArmColor = skin
	description.TorsoColor = Color3.fromRGB(200, 200, 205)
	description.LeftLegColor = Color3.fromRGB(60, 70, 90)
	description.RightLegColor = Color3.fromRGB(60, 70, 90)
	local ok, npc = pcall(function()
		return Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R6)
	end)
	if not ok or npc == nil then
		return nil
	end
	npc.Name = name
	local humanoid = npc:FindFirstChildOfClass("Humanoid")
	local head = npc:FindFirstChild("Head") :: BasePart?
	local root = npc:FindFirstChild("HumanoidRootPart") :: BasePart?
	if humanoid == nil or head == nil or root == nil then
		npc:Destroy()
		return nil
	end
	npc.PrimaryPart = root
	for _, child in npc:GetChildren() do
		if
			child:IsA("LuaSourceContainer")
			or child:IsA("Shirt")
			or child:IsA("Pants")
			or child:IsA("Accessory")
		then
			child:Destroy()
		end
	end
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.WalkSpeed = 7
	local hair = Instance.new("Part")
	hair.Name = "Rambut"
	hair.Size = Vector3.new(1.3, 0.55, 1.3)
	hair.Color = hairColor or pick(HAIRS)
	hair.Material = Enum.Material.SmoothPlastic
	hair.CanCollide = false
	hair.CanQuery = false
	hair.Massless = true
	hair.CFrame = head.CFrame * CFrame.new(0, 0.62, 0)
	hair.Parent = npc
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = head
	weld.Part1 = hair
	weld.Parent = hair
	for _, d in head:GetChildren() do
		if d:IsA("Decal") then
			d:Destroy()
		end
	end
	local face = Instance.new("Decal")
	face.Name = "face"
	face.Texture = CLASSIC_FACE
	face.Face = Enum.NormalId.Front
	face.Parent = head
	if clothing and UniformClothing[clothing] then
		local shirt = Instance.new("Shirt")
		shirt.ShirtTemplate = UniformClothing[clothing].shirt
		shirt.Parent = npc
		local pants = Instance.new("Pants")
		pants.PantsTemplate = UniformClothing[clothing].pants
		pants.Parent = npc
		npc:SetAttribute("Seragam", clothing) -- NpcOutfitService tidak menimpa
	end
	npc:SetAttribute("NpcMaskapai", true)
	animate(npc, sitting)
	return npc
end

local bubbleToken: { [Model]: number } = {}
local function say(npc: Model?, text: string, seconds: number)
	if npc == nil or npc.Parent == nil then
		return
	end
	local head = npc:FindFirstChild("Head") :: BasePart?
	if head == nil then
		return
	end
	local gui = head:FindFirstChild("Gelembung") :: BillboardGui?
	if gui == nil then
		local g = Instance.new("BillboardGui")
		g.Name = "Gelembung"
		-- ukuran dalam stud: mengecil saat jauh, tidak tampak besar dari balik dinding/kaca
		g.Size = UDim2.fromScale(4.4, 0.75)
		g.StudsOffsetWorldSpace = Vector3.new(0, 2.1, 0)
		g.MaxDistance = 22
		g.AlwaysOnTop = false
		g.Adornee = head
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		label.BackgroundTransparency = 0.1
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = Color3.fromRGB(20, 90, 100)
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.3, 0)
		corner.Parent = label
		label.Parent = g
		g.Parent = head
		gui = g
	end
	local label = (gui :: BillboardGui):FindFirstChildOfClass("TextLabel") :: TextLabel
	label.Text = text;
	(gui :: BillboardGui).Enabled = true
	local token = (bubbleToken[npc] or 0) + 1
	bubbleToken[npc] = token
	task.delay(seconds, function()
		if bubbleToken[npc] == token and gui and gui.Parent then
			(gui :: BillboardGui).Enabled = false
		end
	end)
end

local function placeSeated(npc: Model, seatCf: CFrame, parent: Instance)
	local root = npc.PrimaryPart :: BasePart
	for _, d in npc:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		end
	end
	root.Anchored = true
	npc:PivotTo(seatCf * CFrame.new(0, 0.2 + 1.5, 0))
	npc.Parent = parent
end

local function walkTo(npc: Model, target: Vector3, timeout: number)
	local humanoid = npc:FindFirstChildOfClass("Humanoid")
	local root = npc.PrimaryPart
	if humanoid == nil or root == nil then
		return
	end
	humanoid:MoveTo(target)
	local started = os.clock()
	local issued = started
	while os.clock() - started < timeout and npc.Parent ~= nil do
		if os.clock() - issued > 5 then
			issued = os.clock()
			humanoid:MoveTo(target)
		end
		local flat = Vector3.new(root.Position.X - target.X, 0, root.Position.Z - target.Z)
		if flat.Magnitude < 1.5 then
			return
		end
		task.wait(0.2)
	end
end

local function face(npc: Model, dir: Vector3)
	local root = npc.PrimaryPart
	if root == nil then
		return
	end
	local p = root.Position
	root.CFrame = CFrame.lookAt(p, p + Vector3.new(dir.X, 0, dir.Z))
end

-- ---------------------------------------------------------------- bagian pesawat
local function setDoor(open: boolean)
	if door == nil then
		return
	end
	local target = door:GetAttribute(if open then "Buka" else "Tutup")
	if typeof(target) == "CFrame" then
		TweenService
			:Create(door, TweenInfo.new(2.2, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
				CFrame = target,
			})
			:Play()
	end
	if doorCollider then
		doorCollider.CanCollide = not open
	end
	if stairs and model then
		stairs.Parent = if open then model else ServerStorage
	end
end

local function setSeatbelt(on: boolean)
	if model == nil then
		return
	end
	model:SetAttribute("Seatbelt", on)
	local signs = model:FindFirstChild("TandaSabuk")
	if signs then
		for _, p in signs:GetChildren() do
			local text = p:FindFirstChild("Teks", true) :: TextLabel?
			if text then
				text.TextColor3 = if on
					then Color3.fromRGB(255, 214, 90)
					else Color3.fromRGB(90, 90, 90)
			end
			if p:IsA("BasePart") then
				p.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
				p.Color = if on then Color3.fromRGB(40, 34, 20) else Color3.fromRGB(30, 30, 34)
			end
		end
	end
end

local function setWarning(text: string)
	if model == nil then
		return
	end
	model:SetAttribute("Warning", text)
	local cockpit = model:FindFirstChild("Kokpit")
	if cockpit == nil then
		return
	end
	for i = 1, 2 do
		local lamp = cockpit:FindFirstChild("LampuPeringatan" .. i) :: BasePart?
		if lamp then
			local label = lamp:FindFirstChild("Teks", true) :: TextLabel?
			local on = text ~= ""
			lamp.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
			lamp.Color = if on then Color3.fromRGB(200, 20, 20) else Color3.fromRGB(60, 10, 10)
			if label then
				label.Text = if on then text else "PULL UP"
				label.TextColor3 = if on
					then Color3.fromRGB(255, 240, 240)
					else Color3.fromRGB(120, 40, 40)
			end
		end
	end
end

local function speak(kind: string, english: string, indonesian: string)
	if model == nil then
		return
	end
	speechSeq += 1
	model:SetAttribute(
		"Ucap",
		HttpService:JSONEncode({ n = speechSeq, k = kind, en = english, id = indonesian })
	)
end

local function cabinPlayers(): { Player }
	local list = {}
	if model == nil then
		return list
	end
	local minV = model:GetAttribute("CabinMin")
	local maxV = model:GetAttribute("CabinMax")
	if typeof(minV) ~= "Vector3" or typeof(maxV) ~= "Vector3" then
		return list
	end
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local p = base:PointToObjectSpace(root.Position)
			if
				p.X > minV.X
				and p.X < maxV.X
				and p.Y > minV.Y
				and p.Y < maxV.Y + 2
				and p.Z > minV.Z
				and p.Z < maxV.Z
			then
				table.insert(list, player)
			end
		end
	end
	return list
end

local function seatedPassengers(): number
	local count = 0
	if model == nil then
		return 0
	end
	local seats = model:FindFirstChild("KursiPenumpang")
	if seats then
		for _, s in seats:GetChildren() do
			if
				s:IsA("Seat")
				and s.Occupant
				and Players:GetPlayerFromCharacter(s.Occupant.Parent)
			then
				count += 1
			end
		end
	end
	return count
end

local function currentPilot(): Player?
	if captainSeat and captainSeat.Occupant then
		return Players:GetPlayerFromCharacter(captainSeat.Occupant.Parent)
	end
	return nil
end

-- ---------------------------------------------------------------- pramugari
local function attendantRoutine(npc: Model, index: number)
	local aisleFront = L(0, 9.2 + 3, -24).Position
	local aisleBack = L(0, 9.2 + 3, 21).Position
	local doorSpot = L(-5.2, 9.2 + 3, -28.5).Position
	local greetings = {
		"Selamat datang di AWAN AIR! 😊",
		"Silakan duduk, kursinya bebas pilih!",
		"Halo! Selamat terbang bersama kami ✈️",
	}
	while npc.Parent ~= nil and model ~= nil do
		local phase = model:GetAttribute("Phase")
		if phase == "parkir" then
			if index == 1 then
				walkTo(npc, doorSpot, 8)
				face(npc, base:VectorToWorldSpace(Vector3.new(-1, 0, 0)))
				if #cabinPlayers() > 0 or rng:NextNumber() < 0.3 then
					say(npc, pick(greetings), 4)
				end
				task.wait(5)
			else
				local spot = aisleFront:Lerp(aisleBack, rng:NextNumber(0.1, 0.9))
				walkTo(npc, spot, 12)
				say(
					npc,
					pick({
						"Tas boleh di bagasi atas ya 👜",
						"Selamat datang! 😊",
						"Kursi kosong ada di belakang",
					}),
					3
				)
				task.wait(rng:NextNumber(3, 6))
			end
		elseif phase == "persiapan" then
			local spot = aisleFront:Lerp(aisleBack, (index - 0.5) / 3)
			walkTo(npc, spot, 6)
			face(npc, base:VectorToWorldSpace(Vector3.new(0, 0, 1)))
			say(npc, "Pasang sabuk seperti ini: klik! 🔒", 5)
			task.wait(6)
			say(npc, "Pintu darurat ada di depan & belakang ↔", 5)
			task.wait(6)
		elseif phase == "jelajah" and model:GetAttribute("Guncang") ~= true then
			local spot = aisleFront:Lerp(aisleBack, rng:NextNumber(0.05, 0.95))
			walkTo(npc, spot, 10)
			say(
				npc,
				pick({
					"Mau camilan? 🥤🍪",
					"Teh atau jus jeruk? 🧃",
					"Nikmati pemandangannya ya ☁️",
				}),
				4
			)
			task.wait(rng:NextNumber(3, 6))
		else
			-- guncangan, lepas landas, mendarat: duduk/berdiri di dapur depan & belakang
			local spot = if index == 3 then aisleBack else L(1.2, 9.2 + 3, -27.5).Position
			walkTo(npc, spot, 10)
			if phase == "taxiMasuk" then
				say(npc, "Terima kasih, sampai jumpa lagi! 👋", 4)
			end
			task.wait(3)
		end
	end
end

-- ---------------------------------------------------------------- penumpang NPC naik & turun
type Passenger = { seat: Seat, state: string } -- state: "naik" | "duduk" | "turun"
local passengers: { [Model]: Passenger } = {}
local passengerFolder: Folder? = nil

local function seatZ(seat: Seat): number
	return base:PointToObjectSpace(seat.Position).Z
end

local function freeSeats(): { Seat }
	local list = {}
	local seats = model and model:FindFirstChild("KursiPenumpang")
	if seats then
		for _, s in seats:GetChildren() do
			if
				s:IsA("Seat")
				and not s.Disabled
				and s.Occupant == nil
				and (s:GetAttribute("Nomor") :: number) > 6
			then
				table.insert(list, s)
			end
		end
	end
	return list
end

local function seatPassenger(npc: Model, info: Passenger)
	info.state = "duduk"
	setSitting(npc, true)
	placeSeated(npc, info.seat.CFrame, passengerFolder or npc.Parent :: Instance)
end

local function removePassenger(npc: Model)
	local info = passengers[npc]
	if info then
		info.seat.Disabled = false
	end
	passengers[npc] = nil
	bubbleToken[npc] = nil
	npc:Destroy()
end

local function walkRoute(npc: Model, info: Passenger, state: string, route: { Vector3 }): boolean
	for _, point in route do
		if info.state ~= state or npc.Parent == nil then
			return false
		end
		walkTo(npc, point, 14)
	end
	return info.state == state and npc.Parent ~= nil
end

-- dari apron, naik tangga, masuk pintu, lalu jalan di lorong sampai barisnya
local function boardOne(): boolean
	if model == nil or passengerFolder == nil then
		return false
	end
	local seats = freeSeats()
	if #seats == 0 then
		return false
	end
	local seat = seats[rng:NextInteger(1, #seats)]
	local npc = buildNpc("Penumpang", pick(PASSENGER_CLOTHES), nil, false)
	if npc == nil then
		return false
	end
	seat.Disabled = true
	local info: Passenger = { seat = seat, state = "naik" }
	passengers[npc] = info
	setGroup(npc, GROUP_NPC_PASSENGER, false)
	local start = L(-42, 3, -28.5).Position
	npc:PivotTo(CFrame.lookAt(start, start + base.XVector))
	npc.Parent = passengerFolder
	pcall(function()
		(npc.PrimaryPart :: BasePart):SetNetworkOwner(nil)
	end)
	task.spawn(function()
		local z = seatZ(seat)
		local route = {
			L(-30, 3, -28.5).Position,
			L(-7, 12.2, -28.5).Position,
			L(-3.5, 12.2, -28.5).Position,
			L(0, 12.2, -27).Position,
			L(0, 12.2, z).Position,
		}
		if rng:NextNumber() < 0.25 then
			say(npc, pick({ "Permisi 🙏", "Kursiku di belakang!", "Asyik, liburan! ✈️" }), 3)
		end
		if walkRoute(npc, info, "naik", route) then
			seatPassenger(npc, info)
		end
	end)
	return true
end

-- setelah mendarat: berdiri di lorong, keluar lewat pintu, turun tangga, lalu menghilang di apron
local function leaveOne(npc: Model)
	local info = passengers[npc]
	local root = npc.PrimaryPart
	if info == nil or info.state ~= "duduk" or root == nil then
		return
	end
	info.state = "turun"
	local z = seatZ(info.seat)
	info.seat.Disabled = false
	for _, name in { "Torso", "Head" } do
		local part = npc:FindFirstChild(name) :: BasePart?
		if part then
			part.CanCollide = true
		end
	end
	setSitting(npc, false)
	local stand = L(0, 12.3, z).Position
	npc:PivotTo(CFrame.lookAt(stand, stand - base.ZVector))
	root.Anchored = false
	pcall(function()
		root:SetNetworkOwner(nil)
	end)
	if rng:NextNumber() < 0.2 then
		say(npc, pick({ "Terima kasih, Kapten! 👋", "Mendaratnya mulus! 👍" }), 3)
	end
	local route = {
		L(0, 12.2, -27).Position,
		L(-3.5, 12.2, -28.5).Position,
		L(-7, 12.2, -28.5).Position,
		L(-30, 3, -28.5).Position,
		L(-44, 3, -28.5).Position,
	}
	walkRoute(npc, info, "turun", route)
	if passengers[npc] == info and info.state == "turun" then
		removePassenger(npc)
	end
end

local function disembarkAll()
	local list = {}
	for npc, info in passengers do
		if info.state == "duduk" then
			table.insert(list, npc)
		end
	end
	-- baris depan keluar duluan
	table.sort(list, function(a, b)
		return seatZ(passengers[a].seat) < seatZ(passengers[b].seat)
	end)
	for i, npc in list do
		task.delay(i * 0.7, leaveOne, npc)
	end
end

-- pesawat mau berangkat: yang masih di tangga langsung ke kursinya, yang sedang turun pulang
local function settlePassengers()
	for npc, info in passengers do
		if info.state == "naik" then
			seatPassenger(npc, info)
		elseif info.state == "turun" then
			removePassenger(npc)
		end
	end
end

local function boardingLoop()
	while model ~= nil and model.Parent ~= nil do
		local busy = false
		local count = 0
		for _, info in passengers do
			count += 1
			if info.state == "turun" then
				busy = true
			end
		end
		if
			flight == nil
			and not busy
			and model:GetAttribute("Phase") == "parkir"
			and count < NPC_PASSENGERS
			and boardOne()
		then
			task.wait(rng:NextNumber(2.5, 4.5))
		else
			task.wait(1)
		end
	end
end

local function spawnNpcs()
	if model == nil then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "NpcPesawat"
	folder.Parent = model
	-- penumpang: kursi acak, baris 1 dan kursi dekat pintu dibiarkan kosong untuk pemain
	local seats = model:FindFirstChild("KursiPenumpang")
	local candidates = {}
	if seats then
		for _, s in seats:GetChildren() do
			if s:IsA("Seat") and (s:GetAttribute("Nomor") :: number) > 6 then
				table.insert(candidates, s)
			end
		end
	end
	for i = #candidates, 2, -1 do
		local j = rng:NextInteger(1, i)
		candidates[i], candidates[j] = candidates[j], candidates[i]
	end
	passengerFolder = folder
	for i = 1, math.min(NPC_SEATED_AT_START, #candidates) do
		local seat = candidates[i] :: Seat
		local npc = buildNpc("Penumpang", pick(PASSENGER_CLOTHES), nil, true)
		if npc then
			seat.Disabled = true
			setGroup(npc, GROUP_NPC_PASSENGER, false)
			passengers[npc] = { seat = seat, state = "duduk" }
			placeSeated(npc, seat.CFrame, folder)
		end
		if i % 6 == 0 then
			task.wait()
		end
	end
	-- pramugari
	for i = 1, 3 do
		local npc = buildNpc("Pramugari", "kebaya_tosca", Color3.fromRGB(30, 25, 22), false)
		if npc then
			local root = npc.PrimaryPart :: BasePart
			setGroup(npc, GROUP_ATTENDANT, false)
			npc:PivotTo(L(if i == 1 then -5 else 0, 9.2 + 3.2, -28 + (i - 1) * 16))
			npc.Parent = folder
			pcall(function()
				root:SetNetworkOwner(nil)
			end)
			task.spawn(attendantRoutine, npc, i)
		end
	end
end

-- ---------------------------------------------------------------- kopilot
local function coPilotSeat(): Seat?
	local cockpit = model and model:FindFirstChild("Kokpit")
	return cockpit and cockpit:FindFirstChild("KursiKopilot") :: Seat?
end

local function currentCoPilot(): Player?
	local seat = coPilotSeat()
	if seat and seat.Occupant then
		return Players:GetPlayerFromCharacter(seat.Occupant.Parent)
	end
	return nil
end

local function spawnCopilot()
	local seat = coPilotSeat()
	if seat == nil or passengerFolder == nil or copilot ~= nil or seat.Occupant ~= nil then
		return
	end
	seat.Disabled = true
	local npc = buildNpc("Kopilot", "pilot", Color3.fromRGB(30, 25, 22), true)
	if npc then
		placeSeated(npc, seat.CFrame, passengerFolder)
		copilot = npc
	else
		seat.Disabled = false
	end
end

-- Kopilot NPC hanya dipakai kalau pilotnya sendirian: begitu ada dua pemain berpekerjaan Pilot Maskapai,
-- NPC pergi dan kursi kanan dibuka untuk rekan tim. Rekan keluar -> NPC kembali.
local teamNotified: { [Player]: boolean } = {}
local function refreshCopilot()
	local crew = {}
	for _, player in Players:GetPlayers() do
		if JobService.getJob(player) == AirlineConfig.JOB_ID then
			table.insert(crew, player)
		else
			teamNotified[player] = nil
		end
	end
	if #crew < 2 then
		table.clear(teamNotified)
		spawnCopilot()
		return
	end
	if copilot then
		copilot:Destroy()
		copilot = nil
		local seat = coPilotSeat()
		if seat then
			seat.Disabled = false
		end
	end
	for _, player in crew do
		if not teamNotified[player] then
			teamNotified[player] = true
			notifyRemote:FireClient(
				player,
				"Ada rekan pilot! Satu duduk di kursi Kapten (kiri), satu di Kopilot (kanan) ✈️"
			)
		end
	end
end

-- ---------------------------------------------------------------- penerbangan
local function setPerlu(key: string)
	if model then
		model:SetAttribute("Perlu", key)
	end
end

local function runFlight(pilot: Player?)
	if model == nil or flight ~= nil then
		return
	end
	local current: Flight = { pilot = pilot, stars = 5, rotated = nil, pulledUp = false, done = {} }
	flight = current
	local m = model :: Model
	m:SetAttribute("Bintang", 5)
	m:SetAttribute("Gear", true)
	settlePassengers()
	setPerlu("")
	setWarning("")
	setDoor(false)
	setSeatbelt(true)
	if pilot then
		say(copilot, "Siap, Kapten! Pintu ditutup 👍", 4)
	else
		say(copilot, "Penumpang siap, kita berangkat! ✈️", 4)
	end

	for _, phaseDef in AirlineConfig.PHASES do
		local phase = phaseDef.id
		m:SetAttribute("Phase", phase)
		local started = os.clock()
		local lines = {}
		for _, line in AirlineConfig.LINES do
			if line[1] == phase then
				table.insert(lines, line)
			end
		end
		local tasks = {}
		for _, t in AirlineConfig.TASKS do
			if t.phase == phase then
				table.insert(tasks, { def = t, state = "wait" })
			end
		end
		while true do
			local t = os.clock() - started
			if t >= phaseDef.time then
				break
			end
			-- ucapan terjadwal
			for i = #lines, 1, -1 do
				local line = lines[i]
				if t >= line[2] then
					speak(line[3], line[4], line[5])
					if line[3] == "atc" or line[3] == "pilot" then
						say(copilot, if line[3] == "atc" then "📻 ..." else "Roger! 👍", 3)
					end
					table.remove(lines, i)
				end
			end
			-- tugas pilot
			for _, job in tasks do
				local def = job.def
				if job.state == "wait" and t >= def.at then
					job.state = "open"
					setPerlu(def.key)
					if def.warning then
						setWarning(def.warning)
					end
					if def.key == "SABUK" then
						m:SetAttribute("Guncang", true)
					end
				end
				if job.state == "open" then
					local pressed = current.done[def.key] == true
					local late = t >= def.at + def.window
					local autoNpc = current.pilot == nil or current.pilot ~= currentPilot()
					if pressed or late or (autoNpc and t >= def.at + 2.5) then
						job.state = "closed"
						if not pressed and not autoNpc then
							current.stars = math.max(current.stars - 1, 1)
							m:SetAttribute("Bintang", current.stars)
							say(copilot, "Tenang, saya bantu, Kapten! 👍", 4)
						end
						setPerlu("")
						if def.warning then
							setWarning("")
						end
						if def.key == "ROTATE" then
							current.rotated = t
						elseif def.key == "GEAR_UP" then
							m:SetAttribute("Gear", false)
						elseif def.key == "GEAR_DOWN" then
							m:SetAttribute("Gear", true)
						elseif def.key == "SABUK" then
							setSeatbelt(true)
							task.delay(10, function()
								if m.Parent then
									m:SetAttribute("Guncang", false)
								end
							end)
						elseif def.key == "PULL_UP" then
							current.pulledUp = true
						end
					end
				end
			end
			if phase == "naik" and t > 15 then
				setSeatbelt(false)
			end
			local alt, speed, pitch = AirlineConfig.telemetry(
				phase,
				t,
				t / phaseDef.time,
				current.rotated,
				current.pulledUp
			)
			m:SetAttribute("Alt", alt)
			m:SetAttribute("Speed", speed)
			m:SetAttribute("Pitch", pitch)
			m:SetAttribute("Bank", if phase == "jelajah" then math.sin(t / 6) * 6 else 0)
			m:SetAttribute("PhaseT", t)
			task.wait(AirlineConfig.TICK)
		end
		if phase == "lepasLandas" and current.rotated == nil then
			current.rotated = phaseDef.time
		end
		if phase == "turun" then
			current.pulledUp = false
		end
	end

	-- tiba di gerbang
	m:SetAttribute("Phase", "parkir")
	m:SetAttribute("Alt", 0)
	m:SetAttribute("Speed", 0)
	m:SetAttribute("Pitch", 0)
	m:SetAttribute("Guncang", false)
	setPerlu("")
	setWarning("")
	setSeatbelt(false)
	setDoor(true)
	task.delay(2.5, disembarkAll)
	local pilotNow = current.pilot
	-- rekan tim di kursi kopilot ikut digaji
	local mate = currentCoPilot()
	if mate and mate ~= pilotNow and JobService.getJob(mate) == AirlineConfig.JOB_ID then
		local pay = JobService.payExternal(
			mate,
			AirlineConfig.JOB_ID,
			AirlineConfig.BASE_PAY + AirlineConfig.PAY_PER_STAR * current.stars,
			"terbang"
		)
		local stars = string.rep("⭐", current.stars)
		if pay > 0 then
			notifyRemote:FireClient(mate, `Penerbangan selesai {stars} Gaji +{pay}`)
		else
			notifyRemote:FireClient(mate, `Penerbangan selesai {stars}`)
		end
	end
	if pilotNow and pilotNow.Parent and JobService.getJob(pilotNow) == AirlineConfig.JOB_ID then
		local pay = JobService.payExternal(
			pilotNow,
			AirlineConfig.JOB_ID,
			AirlineConfig.BASE_PAY + AirlineConfig.PAY_PER_STAR * current.stars,
			"terbang"
		)
		local stars = string.rep("⭐", current.stars)
		if pay > 0 then
			notifyRemote:FireClient(pilotNow, `Penerbangan selesai {stars} Gaji +{pay}`)
		else
			notifyRemote:FireClient(pilotNow, `Penerbangan selesai {stars}`)
		end
	elseif pilotNow and pilotNow.Parent then
		notifyRemote:FireClient(
			pilotNow,
			"Penerbangan selesai! Pilih pekerjaan Pilot Maskapai di menu Pekerjaan supaya dapat gaji."
		)
	end
	say(copilot, "Mendarat dengan selamat! 🎉", 5)
	task.wait(AirlineConfig.REST_AFTER_FLIGHT)
	flight = nil
end

local function onAction(player: Player, action: any)
	if type(action) ~= "string" or #action > 16 or model == nil then
		return
	end
	local now = os.clock()
	if lastAction[player] and now - lastAction[player] < 0.3 then
		return
	end
	lastAction[player] = now
	local isCaptain = currentPilot() == player
	if not isCaptain then
		-- kopilot pemain boleh membantu menekan tombol tugas, tetapi hanya Kapten yang memulai
		if currentCoPilot() ~= player or JobService.getJob(player) ~= AirlineConfig.JOB_ID then
			return
		end
	end
	if action == "MULAI" then
		if isCaptain and flight == nil and model:GetAttribute("Phase") == "parkir" then
			task.spawn(runFlight, player)
		end
		return
	end
	local current = flight
	if current and model:GetAttribute("Perlu") == action then
		if isCaptain and current.pilot ~= player then
			current.pilot = player -- pemain mengambil alih kemudi di tengah jalan
		end
		current.done[action] = true
	end
end

local function watchCaptain()
	if captainSeat == nil then
		return
	end
	captainSeat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local player = currentPilot()
		if model then
			model:SetAttribute("PilotId", if player then player.UserId else 0)
		end
		if player then
			if JobService.getJob(player) ~= AirlineConfig.JOB_ID then
				notifyRemote:FireClient(
					player,
					"Kamu di kursi Kapten! Pilih pekerjaan Pilot Maskapai di menu Pekerjaan supaya dapat gaji."
				)
			end
			say(copilot, "Selamat datang, Kapten! Tekan MULAI kalau siap ✈️", 5)
		end
	end)
end

-- pemain pekerjaan maskapai di dekat pesawat: tugas keliling disembunyikan (panel tugas tidak bertabrakan)
local function updateNearMode()
	if model == nil then
		return
	end
	local center = base.Position
	for _, player in Players:GetPlayers() do
		local near = false
		if JobService.getJob(player) == AirlineConfig.JOB_ID then
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root and (root.Position - center).Magnitude < AirlineConfig.NEAR_PLANE then
				near = true
			end
		end
		if (nearMode[player] == true) ~= near then
			nearMode[player] = if near then true else nil
			JobService.setClinicMode(player, near)
		end
	end
end

-- Di HP susah membidik anak tangga pertama (kamera ikut berputar), jadi tangga & pintu diberi tombol E.
local function makePrompt(
	name: string,
	cf: CFrame,
	action: string,
	object: string,
	reach: number,
	target: () -> CFrame
)
	if model == nil then
		return
	end
	local anchor = Instance.new("Part")
	anchor.Name = name
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.CFrame = cf
	anchor.Parent = model
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = object
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = reach
	prompt.RequiresLineOfSight = false
	prompt.Parent = anchor
	prompt.Triggered:Connect(function(player: Player)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if character == nil or humanoid == nil or humanoid.Health <= 0 or humanoid.Sit then
			return
		end
		character:PivotTo(target())
	end)
end

local function addStairPrompts()
	-- naik: dari kaki tangga langsung ke dapur depan di balik pintu (pintu tetap terbuka saat parkir)
	makePrompt("TombolNaik", L(-31, 3, -28.5), "Naik ke pesawat", "AWAN AIR", 9, function()
		local p = L(1, 12.6, -27.5).Position
		return CFrame.lookAt(p, p + base.ZVector)
	end)
	makePrompt("TombolTurun", L(-5, 12.4, -28.5), "Turun ke apron", "Tangga", 4, function()
		local p = L(-34, 3.4, -28.5).Position
		return CFrame.lookAt(p, p - base.XVector)
	end)
end

-- Pintu kokpit: terbuka sendiri bila ada pemain di dekatnya, tertutup lagi setelah semua menjauh.
-- semua NPC pesawat (penumpang, kopilot) menyapa pemain yang lewat: menoleh sedikit, melambai, gelembung
local HELLO = {
	"Halo, Kak! 👋",
	"Hai! Mau terbang juga? ✈️",
	"Selamat datang! 😊",
	"Asyik, liburan! 🌴",
	"Semoga perjalanannya lancar ya!",
}
local helloAt: { [Model]: number } = {}
local waveTracks: { [Model]: AnimationTrack } = {}
local function greeterLoop()
	while model ~= nil and model.Parent ~= nil do
		local roots: { BasePart } = {}
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				table.insert(roots, root)
			end
		end
		if #roots > 0 then
			local now = os.clock()
			for _, npc in model:GetDescendants() do
				if
					not npc:IsA("Model")
					or npc:GetAttribute("NpcMaskapai") ~= true
					or npc.Name == "Pramugari"
				then
					continue
				end
				local head = npc:FindFirstChild("Head") :: BasePart?
				if head == nil or now - (helloAt[npc] or 0) < 20 then
					continue
				end
				for _, root in roots do
					if (root.Position - head.Position).Magnitude < 7 then
						helloAt[npc] = now + rng:NextNumber(0, 6)
						say(npc, pick(HELLO), 3)
						local track = waveTracks[npc]
						if track == nil then
							local humanoid = npc:FindFirstChildOfClass("Humanoid")
							local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
							if animator then
								local animation = Instance.new("Animation")
								animation.AnimationId = ANIM_WAVE
								local ok, loaded = pcall(function()
									return animator:LoadAnimation(animation)
								end)
								if ok and loaded then
									loaded.Priority = Enum.AnimationPriority.Action2
									loaded.Looped = false
									waveTracks[npc] = loaded
									track = loaded
									npc.Destroying:Connect(function()
										waveTracks[npc] = nil
										helloAt[npc] = nil
									end)
								end
							end
						end
						if track then
							track:Play(0.2)
						end
						break
					end
				end
			end
		end
		task.wait(1)
	end
end

local function cockpitDoorLoop()
	local cockpit = model and model:FindFirstChild("Kokpit")
	local doorPart = cockpit and cockpit:FindFirstChild("PintuKokpit") :: BasePart?
	if doorPart == nil then
		return
	end
	local closedCf = doorPart:GetAttribute("Tutup")
	local openCf = doorPart:GetAttribute("Buka")
	if typeof(closedCf) ~= "CFrame" or typeof(openCf) ~= "CFrame" then
		return
	end
	local isOpen = false
	local info = TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	while doorPart.Parent ~= nil do
		local near = false
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				-- kotak sempit di depan/belakang pintu, supaya pilot yang duduk di kursi tidak menahan pintu terbuka
				local rel = closedCf:PointToObjectSpace(root.Position)
				if math.abs(rel.X) < 2.6 and math.abs(rel.Z) < 2.2 and math.abs(rel.Y) < 5 then
					near = true
					break
				end
			end
		end
		if near ~= isOpen then
			isOpen = near
			doorPart.CanCollide = not near
			TweenService:Create(doorPart, info, { CFrame = if near then openCf else closedCf })
				:Play()
		end
		task.wait(0.15)
	end
end

local function findModel(): Model?
	local node: Instance? = Workspace
	for _, name in AirlineConfig.MODEL_PATH do
		node = node and node:FindFirstChild(name)
	end
	return if node and node:IsA("Model") then node else nil
end

function AirlineService.init()
	notifyRemote = Net.event(Net.Names.Notify)
	pcall(function()
		PhysicsService:RegisterCollisionGroup(GROUP_ATTENDANT)
		PhysicsService:RegisterCollisionGroup(GROUP_PLAYER)
		PhysicsService:RegisterCollisionGroup(GROUP_NPC_PASSENGER)
	end)
	PhysicsService:CollisionGroupSetCollidable(GROUP_ATTENDANT, GROUP_PLAYER, false)
	PhysicsService:CollisionGroupSetCollidable(GROUP_NPC_PASSENGER, GROUP_PLAYER, false)
	PhysicsService:CollisionGroupSetCollidable(GROUP_NPC_PASSENGER, GROUP_ATTENDANT, false)
	PhysicsService:CollisionGroupSetCollidable(GROUP_NPC_PASSENGER, GROUP_NPC_PASSENGER, false)
	local function hook(player: Player)
		if player.Character then
			watchCharacter(player.Character)
		end
		player.CharacterAdded:Connect(watchCharacter)
	end
	for _, player in Players:GetPlayers() do
		hook(player)
	end
	Players.PlayerAdded:Connect(hook)
	Net.event(Net.Names.MaskapaiAksi).OnServerEvent:Connect(onAction)
	Players.PlayerRemoving:Connect(function(player)
		lastAction[player] = nil
		nearMode[player] = nil
	end)
end

function AirlineService.start()
	task.spawn(function()
		local found = findModel()
		if found == nil then
			warn(
				"[AirlineService] PesawatMaskapai tidak ditemukan; jalankan map/BuildPesawatMaskapai"
			)
			return
		end
		model = found
		local b = found:GetAttribute("Base")
		base = if typeof(b) == "CFrame" then b else found:GetPivot()
		door = found:FindFirstChild("PintuPesawat") :: BasePart?
		doorCollider = found:FindFirstChild("PintuTutup", true) :: BasePart?
		stairs = found:FindFirstChild("TanggaPesawat") :: Model?
		local cockpit = found:FindFirstChild("Kokpit")
		captainSeat = cockpit and cockpit:FindFirstChild("KursiKapten") :: Seat?
		found:SetAttribute("Phase", "parkir")
		found:SetAttribute("Gear", true)
		found:SetAttribute("Alt", 0)
		found:SetAttribute("Speed", 0)
		found:SetAttribute("Pitch", 0)
		found:SetAttribute("Bank", 0)
		found:SetAttribute("Perlu", "")
		found:SetAttribute("PilotId", 0)
		setWarning("")
		setSeatbelt(false)
		if door then
			local open = door:GetAttribute("Buka")
			if typeof(open) == "CFrame" then
				door.CFrame = open
			end
		end
		watchCaptain()
		addStairPrompts()
		task.spawn(cockpitDoorLoop)
		spawnNpcs()
		task.spawn(boardingLoop)
		task.spawn(greeterLoop)

		-- kopilot berangkat sendiri bila ada penumpang pemain menunggu tanpa pilot
		local waitingSince: number? = nil
		while found.Parent ~= nil do
			updateNearMode()
			refreshCopilot()
			if flight == nil and found:GetAttribute("Phase") == "parkir" then
				local pilot = currentPilot()
				if pilot == nil and seatedPassengers() > 0 then
					waitingSince = waitingSince or os.clock()
					local left = AirlineConfig.NPC_START_DELAY
						- (os.clock() - (waitingSince :: number))
					found:SetAttribute("Berangkat", math.max(math.ceil(left), 0))
					if left <= 0 then
						waitingSince = nil
						found:SetAttribute("Berangkat", -1)
						task.spawn(runFlight, nil)
					end
				else
					waitingSince = nil
					found:SetAttribute("Berangkat", -1)
				end
			end
			task.wait(0.5)
		end
	end)
end

return AirlineService
