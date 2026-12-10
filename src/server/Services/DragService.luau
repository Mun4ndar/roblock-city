--!strict
-- DragService: Arena Drag Race (peta: map/BuildArenaDrag, angka: Shared.DragConfig).
--   * balapan dua jalur: mobil diam di kotak staging -> lampu pohon menghitung mundur -> hijau;
--     server mencatat waktu reaksi, waktu tempuh (ET), dan kecepatan di garis finis
--   * satu pemain boleh balapan sendiri melawan waktu bila tidak ada lawan
--   * semua dihitung server dari posisi sasis (client hanya menerima tampilan); start sebelum hijau = diskualifikasi
--   * ramah anak: tanpa taruhan; hadiah koin kecil dan dibatasi per jendela waktu
--   * paddock klub: kru (lihat SocialService) memakai satu tenda; ketua bisa mengganti nama paddock
--     (wajib lolos saringan teks Roblox), nama tersimpan di data kru

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))
local DragConfig = require(Shared:WaitForChild("DragConfig"))
local VehicleConfig = require(Shared:WaitForChild("VehicleConfig"))
local ModConfig = require(Shared:WaitForChild("VehicleModConfig"))
local SocialConfig = require(Shared:WaitForChild("SocialConfig"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local EconomyService = require(script.Parent:WaitForChild("EconomyService"))
local SocialService = require(script.Parent:WaitForChild("SocialService"))

local DragService = {}

-- Dipicu tiap pemain menyelesaikan balapan sampai finis (dipakai RetentionService untuk misi harian).
local racedEvent = Instance.new("BindableEvent")
DragService.Raced = racedEvent.Event

type Racer = {
	player: Player,
	model: Model,
	chassis: BasePart,
	half: number, -- setengah panjang mobil
	def: VehicleConfig.VehicleDef,
	lane: number,
	foul: boolean,
	reaction: number?,
	et: number?,
	speed: number?,
}

local eventRemote: RemoteEvent
local phase = "idle" -- idle | staging | countdown | racing | cooldown
local phaseAt = 0
local greenAt = 0
local stagedSince: { [number]: number } = {}
local racers: { [number]: Racer } = {}
local board: { { name: string, et: number, speed: number, car: string } } = {}
local rewardLog: { [Player]: { number } } = {}

-- Lawan bot (DragConfig.BOT_*): mobil pajangan dealer yang dijalankan server di jalur kosong.
type Bot = {
	lane: number,
	name: string,
	model: Model,
	root: BasePart,
	start: CFrame, -- CFrame akar saat bagian depan mobil tepat di belakang garis start
	et: number,
	goAt: number?,
}
local bot: Bot? = nil
local botConnection: RBXScriptConnection? = nil
local cheerTracks: { AnimationTrack } = {}
local lastPortal: { [Player]: number } = {}

local LAMP_COLORS: { [string]: Color3 } = {
	Pre = Color3.fromRGB(255, 232, 160),
	Stage = Color3.fromRGB(255, 232, 160),
	K1 = Color3.fromRGB(255, 186, 40),
	K2 = Color3.fromRGB(255, 186, 40),
	K3 = Color3.fromRGB(255, 186, 40),
	Hijau = Color3.fromRGB(70, 240, 110),
	Merah = Color3.fromRGB(255, 60, 50),
}
local LAMP_OFF = Color3.fromRGB(46, 46, 52)

-- ---------------------------------------------------------------- tampilan

local function setLamp(lane: number?, lamp: string, on: boolean)
	for _, inst in CollectionService:GetTagged(DragConfig.TAG_LAMP) do
		if inst:IsA("BasePart") and inst:GetAttribute("Lamp") == lamp then
			if lane == nil or inst:GetAttribute("Lane") == lane then
				inst.Color = if on then LAMP_COLORS[lamp] else LAMP_OFF
				inst.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
			end
		end
	end
end

local function clearLamps()
	for lamp in LAMP_COLORS do
		setLamp(nil, lamp, false)
	end
end

local function screenLabel(kind: string, name: string): TextLabel?
	for _, inst in CollectionService:GetTagged(DragConfig.TAG_SCREEN) do
		if inst:GetAttribute("Screen") == kind then
			local gui = inst:FindFirstChild("Layar")
			local label = if gui then gui:FindFirstChild(name) else nil
			if label and label:IsA("TextLabel") then
				return label
			end
		end
	end
	return nil
end

local function setText(kind: string, name: string, value: string)
	local label = screenLabel(kind, name)
	if label then
		label.Text = value
	end
end

local function refreshBoard()
	if #board == 0 then
		setText("menara", "Papan", "Belum ada catatan waktu")
		return
	end
	local lines = {}
	for i, row in board do
		table.insert(
			lines,
			string.format("%d. %s  %.2f dtk  %d km/j  %s", i, row.name, row.et, row.speed, row.car)
		)
	end
	setText("menara", "Papan", table.concat(lines, "\n"))
end

local function send(player: Player, kind: string, data: any?)
	if player.Parent ~= nil then
		eventRemote:FireClient(player, kind, data)
	end
end

local function sendAll(kind: string, data: any?)
	for _, r in racers do
		send(r.player, kind, data)
	end
end

-- ---------------------------------------------------------------- pendeteksi mobil

local function frontX(chassis: BasePart, half: number): number
	return chassis.Position.X + half
end

-- Mobil berpengemudi yang diam di kotak staging jalur `lane`.
local function findStaged(lane: number): Racer?
	local folder = Workspace:FindFirstChild("Vehicles")
	if folder == nil then
		return nil
	end
	local laneZ = DragConfig.laneZ(lane)
	for _, model in folder:GetChildren() do
		if not model:IsA("Model") then
			continue
		end
		local chassis = model.PrimaryPart
		local seat = model:FindFirstChild("DriveSeat")
		local def = VehicleConfig.get(model:GetAttribute(VehicleConfig.ATTR_VEHICLE_ID))
		if chassis == nil or def == nil or seat == nil or not seat:IsA("VehicleSeat") then
			continue
		end
		local occupant = seat.Occupant
		local player = if occupant then Players:GetPlayerFromCharacter(occupant.Parent) else nil
		if player == nil then
			continue
		end
		local half = def.body.length / 2
		local fx = frontX(chassis, half)
		if
			math.abs(chassis.Position.Z - laneZ) < DragConfig.LANE_WIDTH / 2
			and fx > -DragConfig.STAGE_DEPTH
			and fx < 1.5
			and chassis.CFrame.LookVector.X > 0.8
			and chassis.AssemblyLinearVelocity.Magnitude < 4
		then
			return {
				player = player,
				model = model,
				chassis = chassis,
				half = half,
				def = def,
				lane = lane,
				foul = false,
			}
		end
	end
	return nil
end

local function valid(r: Racer): boolean
	return r.player.Parent ~= nil and r.model.Parent ~= nil and r.chassis.Parent ~= nil
end

-- ---------------------------------------------------------------- hadiah dan catatan

local function canReward(player: Player): boolean
	local now = os.time()
	local log = rewardLog[player] or {}
	local window = DragConfig.REWARD_PER_MINUTES * 60
	local kept = {}
	for _, t in log do
		if now - t < window then
			table.insert(kept, t)
		end
	end
	rewardLog[player] = kept
	if #kept >= DragConfig.REWARD_MAX then
		return false
	end
	table.insert(kept, now)
	return true
end

local function record(r: Racer, won: boolean): (boolean, number)
	local data: any = DataService.getData(r.player)
	local et = r.et :: number
	local isBest = false
	if data then
		data.drag = if type(data.drag) == "table" then data.drag else {}
		local d = data.drag
		d.runs = (tonumber(d.runs) or 0) + 1
		if won then
			d.wins = (tonumber(d.wins) or 0) + 1
		end
		if type(d.best) ~= "number" or et < d.best then
			d.best = math.floor(et * 1000 + 0.5) / 1000
			isBest = true
		end
	end
	-- papan skor sesi: satu baris terbaik per pemain
	local name = r.player.DisplayName
	local found = false
	for _, row in board do
		if row.name == name then
			found = true
			if et < row.et then
				row.et, row.speed, row.car = et, math.floor((r.speed or 0) + 0.5), r.def.name
			end
		end
	end
	if not found then
		table.insert(
			board,
			{ name = name, et = et, speed = math.floor((r.speed or 0) + 0.5), car = r.def.name }
		)
	end
	table.sort(board, function(a, b)
		return a.et < b.et
	end)
	while #board > DragConfig.BOARD_SIZE do
		table.remove(board)
	end
	local reward = 0
	if canReward(r.player) then
		reward = DragConfig.REWARD_FINISH + (if won then DragConfig.REWARD_WIN else 0)
		EconomyService.addMoney(r.player, reward, "drag")
	end
	return isBest, reward
end

-- ---------------------------------------------------------------- penonton dan lawan bot

local function cheer()
	for _, track in cheerTracks do
		if not track.IsPlaying then
			track:Play(0.2, 1, 1 + math.random() * 0.3)
		end
	end
end

local function removeBot()
	if botConnection then
		botConnection:Disconnect()
		botConnection = nil
	end
	if bot then
		bot.model:Destroy()
		bot = nil
	end
end

-- Jarak bagian depan mobil bot dari garis start, `t` detik setelah lampu hijau.
local function botFront(b: Bot, t: number): number
	if t <= 0 then
		return 0
	end
	if t <= b.et then
		return DragConfig.LENGTH * (t / b.et) ^ 1.6
	end
	-- lewat finis: melambat sampai berhenti di area pengereman
	local vEnd = DragConfig.LENGTH * 1.6 / b.et
	local room = DragConfig.SHUTDOWN - 30
	local decel = vEnd * vEnd / (2 * room)
	local dt = math.min(t - b.et, vEnd / decel)
	return DragConfig.LENGTH + vEnd * dt - 0.5 * decel * dt * dt
end

local function botLabel(parent: BasePart, name: string)
	local gui = Instance.new("BillboardGui")
	gui.Name = "NamaRival"
	gui.Size = UDim2.fromScale(6, 1.2) -- ukuran dalam stud: mengecil saat jauh
	gui.StudsOffsetWorldSpace = Vector3.new(0, 7, 0)
	gui.MaxDistance = 260
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(14, 16, 22)
	label.BackgroundTransparency = 0.25
	label.TextColor3 = Color3.fromRGB(255, 196, 60)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Text = name
	label.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = label
	gui.Parent = parent
end

-- Menyiapkan mobil rival di jalur `lane` dengan waktu tempuh yang setara mobil pemain `opponent`.
local function spawnBot(opponent: Racer, lane: number)
	removeBot()
	local displays = Workspace:FindFirstChild("DealerDisplays")
	if displays == nil then
		return
	end
	local carId = DragConfig.BOT_CARS[math.random(#DragConfig.BOT_CARS)]
	local source = displays:FindFirstChild("Display_" .. carId)
	local def = VehicleConfig.get(carId)
	if source == nil or not source:IsA("Model") or def == nil then
		return
	end
	local model = source:Clone()
	local root = model:FindFirstChild("Chassis")
	if root == nil or not root:IsA("BasePart") then
		model:Destroy()
		return
	end
	for _, d in model:GetDescendants() do
		if d:IsA("ProximityPrompt") or d:IsA("BaseScript") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
			d.Massless = true
			if d ~= root then
				d.Anchored = false
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = root
				weld.Part1 = d
				weld.Parent = d
			end
		end
	end
	root.Anchored = true
	-- mobil menghadap +X (sama seperti VehicleBuilder: LookVector sasis = arah maju)
	local half = def.body.length / 2
	local y = root.Position.Y - 0.3 -- pajangan berdiri di alas setinggi 0,3 stud
	local position = Vector3.new(-half - 1, y, DragConfig.laneZ(lane))
	local start = CFrame.lookAt(position, position + Vector3.xAxis)
	root.CFrame = start
	model.Name = "RivalDrag"
	local name = DragConfig.BOT_NAMES[math.random(#DragConfig.BOT_NAMES)]
	botLabel(root, name)
	model.Parent = Workspace

	local tier = ModConfig.engineTier(opponent.model:GetAttribute(ModConfig.ATTR_ENGINE))
	local typical = DragConfig.BOT_ET_FACTOR
		* DragConfig.LENGTH
		/ (opponent.def.maxSpeed * tier.speed)
	local spread = DragConfig.BOT_SPREAD_MIN
		+ math.random() * (DragConfig.BOT_SPREAD_MAX - DragConfig.BOT_SPREAD_MIN)
	local current: Bot = {
		lane = lane,
		name = name,
		model = model,
		root = root,
		start = start,
		et = typical * spread,
		goAt = nil,
	}
	bot = current
	botConnection = RunService.Heartbeat:Connect(function()
		local goAt = current.goAt
		if goAt == nil or current.root.Parent == nil then
			return
		end
		current.root.CFrame = current.start
			+ Vector3.new(botFront(current, os.clock() - goAt), 0, 0)
	end)
end

local function buildSpectators()
	local map = Workspace:FindFirstChild("Map")
	local arena = if map then map:FindFirstChild("ArenaDrag") else nil
	local tribun = if arena then arena:FindFirstChild("Tribun") else nil
	if arena == nil or tribun == nil then
		return
	end
	local seats: { Seat } = {}
	for _, d in tribun:GetDescendants() do
		if d:IsA("Seat") and d.Occupant == nil then
			table.insert(seats, d)
		end
	end
	local random = Random.new()
	random:Shuffle(seats)
	local folder = Instance.new("Folder")
	folder.Name = "PenontonDrag"
	folder.Parent = arena
	local skins = {
		Color3.fromRGB(255, 214, 170),
		Color3.fromRGB(234, 184, 146),
		Color3.fromRGB(196, 140, 100),
		Color3.fromRGB(150, 100, 70),
	}
	local roles =
		{ "murid", "guru", "barista", "pelayan", "sekretaris", "resepsionis", "housekeeping" }
	for i = 1, math.min(DragConfig.SPECTATORS, #seats) do
		local seat = seats[i]
		local description = Instance.new("HumanoidDescription")
		local skin = skins[random:NextInteger(1, #skins)]
		description.HeadColor = skin
		description.LeftArmColor = skin
		description.RightArmColor = skin
		description.TorsoColor = skin
		description.LeftLegColor = skin
		description.RightLegColor = skin
		description.HeightScale = random:NextNumber(0.85, 1.05)
		local ok, model = pcall(function(): Model
			return Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R15)
		end)
		if not ok or typeof(model) ~= "Instance" then
			continue
		end
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		if humanoid == nil then
			model:Destroy()
			continue
		end
		model.Name = "Penonton"
		model:SetAttribute("Jabatan", roles[random:NextInteger(1, #roles)])
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
		model:PivotTo(seat.CFrame + Vector3.new(0, 2.5, 0))
		model.Parent = folder
		seat:Sit(humanoid)
		local animator = humanoid:FindFirstChildOfClass("Animator")
		if animator then
			local animation = Instance.new("Animation")
			animation.AnimationId = DragConfig.CHEER_ANIMATION
			local okTrack, track = pcall(function(): AnimationTrack
				return animator:LoadAnimation(animation)
			end)
			if okTrack then
				track.Priority = Enum.AnimationPriority.Action
				track.Looped = false
				table.insert(cheerTracks, track)
			end
		end
		task.wait(0.1)
	end
end

-- ---------------------------------------------------------------- papan petunjuk + teleport

local function teleportTo(player: Player, target: string)
	local position = DragConfig.PORTAL_TARGETS[target]
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if position == nil or character == nil or humanoid == nil or humanoid.Health <= 0 then
		return
	end
	if humanoid.SeatPart ~= nil then
		EconomyService.notify(player, "Turun dari kendaraan dulu, lalu pakai papan ini.")
		return
	end
	local now = os.clock()
	if lastPortal[player] and now - lastPortal[player] < DragConfig.PORTAL_COOLDOWN then
		return
	end
	lastPortal[player] = now
	local stand = position + Vector3.new(0, 3, 0)
	character:PivotTo(CFrame.lookAt(stand, stand + Vector3.xAxis))
	if target == "arena" then
		EconomyService.notify(
			player,
			"Selamat datang di Arena Drag! Keluarkan mobil dari menu Kendaraan, lalu berhenti di kotak kuning jalur 1 atau 2."
		)
	else
		EconomyService.notify(
			player,
			"Keluarkan mobilmu dari menu Kendaraan, lalu kemudikan ke kanopi kuning untuk modifikasi."
		)
	end
end

local function buildPortals()
	local folder = Instance.new("Folder")
	folder.Name = "PapanArenaDrag"
	for _, def in DragConfig.PORTALS do
		local pole = Instance.new("Part")
		pole.Name = "Tiang_" .. def.id
		pole.Anchored = true
		pole.Size = Vector3.new(0.7, 9, 0.7)
		pole.Position = def.position + Vector3.new(0, 4.5, 0)
		pole.Color = Color3.fromRGB(30, 32, 40)
		pole.Material = Enum.Material.Metal
		pole.Parent = folder

		local cap = Instance.new("Part")
		cap.Name = "Lampu"
		cap.Anchored = true
		cap.CanCollide = false
		cap.Shape = Enum.PartType.Ball
		cap.Size = Vector3.new(1.4, 1.4, 1.4)
		cap.Position = def.position + Vector3.new(0, 9.4, 0)
		cap.Color = Color3.fromRGB(255, 190, 40)
		cap.Material = Enum.Material.Neon
		cap.Parent = folder

		local gui = Instance.new("BillboardGui")
		gui.Name = "Papan"
		gui.Size = UDim2.fromScale(8, 2.2) -- ukuran dalam stud supaya tidak memenuhi layar HP
		gui.StudsOffsetWorldSpace = Vector3.new(0, 7.5, 0)
		gui.MaxDistance = 140
		gui.LightInfluence = 0
		local frame = Instance.new("Frame")
		frame.Size = UDim2.fromScale(1, 1)
		frame.BackgroundColor3 = Color3.fromRGB(14, 16, 22)
		frame.BackgroundTransparency = 0.15
		frame.Parent = gui
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 10)
		corner.Parent = frame
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(255, 190, 40)
		stroke.Thickness = 2
		stroke.Parent = frame
		local title = Instance.new("TextLabel")
		title.Name = "Judul"
		title.BackgroundTransparency = 1
		title.Position = UDim2.fromScale(0.04, 0.06)
		title.Size = UDim2.fromScale(0.92, 0.52)
		title.Font = Enum.Font.GothamBlack
		title.TextScaled = true
		title.TextColor3 = Color3.fromRGB(255, 196, 60)
		title.Text = def.title
		title.Parent = frame
		local sub = Instance.new("TextLabel")
		sub.Name = "Info"
		sub.BackgroundTransparency = 1
		sub.Position = UDim2.fromScale(0.04, 0.6)
		sub.Size = UDim2.fromScale(0.92, 0.32)
		sub.Font = Enum.Font.GothamMedium
		sub.TextScaled = true
		sub.TextColor3 = Color3.fromRGB(235, 235, 240)
		sub.Text = def.sub
		sub.Parent = frame
		gui.Parent = pole

		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "TeleportPrompt"
		prompt.ActionText = def.action
		prompt.ObjectText = "Teleport"
		prompt.HoldDuration = 0.3
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt.Parent = pole
		local target = def.target
		prompt.Triggered:Connect(function(player: Player)
			local ok, err = pcall(teleportTo, player, target)
			if not ok then
				warn("[Drag] teleport error: " .. tostring(err))
			end
		end)
	end
	folder.Parent = Workspace
end

-- ---------------------------------------------------------------- alur balapan

local function reset(toPhase: string)
	phase = toPhase
	phaseAt = os.clock()
	stagedSince = {}
	if toPhase == "idle" then
		racers = {}
		removeBot()
		clearLamps()
		setText("gerbang", "Judul", "FINIS")
	end
end

local function finishRace()
	local winner: Racer? = nil
	for _, r in racers do
		if r.et and not r.foul and (winner == nil or r.et < (winner.et :: number)) then
			winner = r
		end
	end
	local count = if bot then 1 else 0
	for _ in racers do
		count += 1
	end
	local rival = bot
	local rivalWins = rival ~= nil and (winner == nil or rival.et < (winner.et :: number))
	if rivalWins then
		winner = nil
	end
	if rival then
		setText(
			"menara",
			"Jalur" .. rival.lane,
			string.format("JALUR %d\n%s\n%.2f dtk", rival.lane, rival.name, rival.et)
		)
	end
	for lane, r in racers do
		local labelName = "Jalur" .. lane
		if r.foul then
			setText("menara", labelName, `JALUR {lane}\n{r.player.DisplayName}\nSTART DULUAN`)
			send(r.player, "result", { foul = true })
		elseif r.et then
			local won = winner == r and count > 1
			local isBest, reward = record(r, won)
			racedEvent:Fire(r.player)
			setText(
				"menara",
				labelName,
				string.format(
					"JALUR %d\n%s\n%.2f dtk  %d km/j",
					lane,
					r.player.DisplayName,
					r.et,
					r.speed or 0
				)
			)
			send(r.player, "result", {
				et = r.et,
				speed = r.speed,
				reaction = r.reaction,
				won = won,
				solo = count == 1,
				best = isBest,
				reward = reward,
				rival = if rival then rival.name else nil,
				rivalEt = if rival then rival.et else nil,
			})
		else
			setText("menara", labelName, `JALUR {lane}\n{r.player.DisplayName}\nTIDAK FINIS`)
			send(r.player, "result", { dnf = true })
		end
	end
	if winner then
		setText(
			"gerbang",
			"Judul",
			string.format("%s  %.2f", winner.player.DisplayName, winner.et :: number)
		)
	end
	if winner == nil and rival and rivalWins then
		setText("gerbang", "Judul", string.format("%s  %.2f", rival.name, rival.et))
	end
	refreshBoard()
	cheer()
	phase = "cooldown"
	phaseAt = os.clock()
end

local function startCountdown()
	phase = "countdown"
	phaseAt = os.clock()
	for lane = 1, 2 do
		if racers[lane] == nil then
			setText("menara", "Jalur" .. lane, `JALUR {lane}\n-`)
		else
			setText(
				"menara",
				"Jalur" .. lane,
				`JALUR {lane}\n{racers[lane].player.DisplayName}\nSIAP`
			)
		end
	end
	if DragConfig.BOT_ENABLED then
		local only: Racer? = nil
		local count = 0
		for _, r in racers do
			only = r
			count += 1
		end
		if only and count == 1 then
			local lane = if only.lane == 1 then 2 else 1
			spawnBot(only, lane)
			local spawned = bot
			if spawned then
				setText("menara", "Jalur" .. lane, `JALUR {lane}\n{spawned.name}\nSIAP`)
				setLamp(lane, "Pre", true)
				setLamp(lane, "Stage", true)
			end
		end
	end
	sendAll("ready")
	task.spawn(function()
		task.wait(1.2)
		for i = 1, 3 do
			if phase ~= "countdown" then
				return
			end
			for lane, r in racers do
				if not r.foul then
					setLamp(lane, "K" .. i, true)
				end
			end
			if bot then
				setLamp(bot.lane, "K" .. i, true)
			end
			sendAll("amber", i)
			task.wait(DragConfig.AMBER_STEP)
		end
		if phase ~= "countdown" then
			return
		end
		for lane, r in racers do
			for i = 1, 3 do
				setLamp(lane, "K" .. i, false)
			end
			if not r.foul then
				setLamp(lane, "Hijau", true)
			end
		end
		greenAt = os.clock()
		phase = "racing"
		phaseAt = greenAt
		local running = bot
		if running then
			for i = 1, 3 do
				setLamp(running.lane, "K" .. i, false)
			end
			setLamp(running.lane, "Hijau", true)
			running.goAt = greenAt
		end
		cheer()
		for _, r in racers do
			if not r.foul then
				send(r.player, "go")
			end
		end
	end)
end

local function step()
	local now = os.clock()
	if phase == "idle" or phase == "staging" then
		local any = false
		local ready = 0
		for lane = 1, 2 do
			local staged = findStaged(lane)
			if staged then
				any = true
				local previous = racers[lane]
				if previous == nil or previous.player ~= staged.player then
					stagedSince[lane] = now
					racers[lane] = staged
					setLamp(lane, "Pre", true)
					send(staged.player, "staged", lane)
				end
				if now - (stagedSince[lane] or now) >= DragConfig.STAGE_HOLD then
					setLamp(lane, "Stage", true)
					ready += 1
				end
			elseif racers[lane] then
				send(racers[lane].player, "cancel")
				racers[lane] = nil
				stagedSince[lane] = nil
				setLamp(lane, "Pre", false)
				setLamp(lane, "Stage", false)
			end
		end
		if not any then
			if phase ~= "idle" then
				reset("idle")
			end
			return
		end
		if phase == "idle" then
			phase = "staging"
			phaseAt = now
		end
		local waited = now - phaseAt
		if
			ready == 2
			or (
				ready == 1
				and waited >= DragConfig.WAIT_OPPONENT
				and racers[1] == nil ~= (racers[2] == nil)
			)
		then
			startCountdown()
		elseif ready == 1 then
			for _, r in racers do
				send(r.player, "wait", math.ceil(DragConfig.WAIT_OPPONENT - waited))
			end
		end
	elseif phase == "countdown" then
		local alive = 0
		for lane, r in racers do
			if not valid(r) then
				r.foul = true
			elseif not r.foul and frontX(r.chassis, r.half) > 3 then
				r.foul = true
				setLamp(lane, "Merah", true)
				send(r.player, "foul")
			end
			if not r.foul then
				alive += 1
			end
		end
		if alive == 0 then
			finishRace()
		end
	elseif phase == "racing" then
		local pending = 0
		for _, r in racers do
			if r.foul or r.et then
				continue
			end
			if not valid(r) then
				r.foul = true
				continue
			end
			local fx = frontX(r.chassis, r.half)
			if r.reaction == nil and fx > 1.5 then
				r.reaction = now - greenAt
			end
			if fx >= DragConfig.LENGTH then
				local et = now - greenAt
				-- batas wajar: tidak mungkin lebih cepat dari kecepatan puncak mobil + mesin
				local tier = ModConfig.engineTier(r.model:GetAttribute(ModConfig.ATTR_ENGINE))
				local floor = DragConfig.LENGTH
					/ (r.def.maxSpeed * tier.speed * VehicleConfig.SPEED_TOLERANCE)
				if et < floor then
					r.foul = true
				else
					r.et = et
					r.speed = (r.chassis.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
				end
			else
				pending += 1
			end
		end
		if pending == 0 or now - greenAt > DragConfig.RACE_TIMEOUT then
			finishRace()
		end
	elseif phase == "cooldown" then
		if now - phaseAt >= DragConfig.COOLDOWN then
			reset("idle")
		end
	end
end

-- ---------------------------------------------------------------- paddock klub

type Claim = { crewId: string, name: string }
local claims: { [number]: Claim } = {}

local function paddockSign(index: number): BasePart?
	for _, inst in CollectionService:GetTagged(DragConfig.TAG_PADDOCK) do
		if inst:IsA("BasePart") and inst:GetAttribute("Index") == index then
			return inst
		end
	end
	return nil
end

local function showPaddock(index: number)
	local sign = paddockSign(index)
	local gui = if sign then sign:FindFirstChild("Layar") else nil
	if gui == nil then
		return
	end
	local claim = claims[index]
	local nameLabel = gui:FindFirstChild("Nama")
	local infoLabel = gui:FindFirstChild("Info")
	if nameLabel and nameLabel:IsA("TextLabel") then
		nameLabel.Text = if claim then string.upper(claim.name) else "PADDOCK " .. index
	end
	if infoLabel and infoLabel:IsA("TextLabel") then
		infoLabel.Text = if claim then "Paddock klub" else "Kosong: untuk klub (kru)"
	end
end

local function claimOf(crewId: string): number?
	for index, claim in claims do
		if claim.crewId == crewId then
			return index
		end
	end
	return nil
end

local function crewOnline(crewId: string, except: Player?): boolean
	for _, p in Players:GetPlayers() do
		if p ~= except and p:GetAttribute(SocialConfig.ATTR_CREW_ID) == crewId then
			return true
		end
	end
	return false
end

local function onPaddockPrompt(player: Player, index: number)
	local crewId, crewName, isLeader, paddockName = SocialService.crewInfo(player)
	if crewId == nil or crewName == nil then
		EconomyService.notify(
			player,
			"Paddock untuk klub. Buat atau gabung klub (kru) dulu di HP > Sosial > Kru."
		)
		return
	end
	local claim = claims[index]
	if claim == nil then
		local mine = claimOf(crewId)
		if mine then
			EconomyService.notify(player, `Klubmu sudah memakai Paddock {mine}.`)
			return
		end
		claims[index] = { crewId = crewId, name = paddockName or crewName }
		showPaddock(index)
		EconomyService.notify(player, `Paddock {index} sekarang milik klub "{crewName}"!`)
		if isLeader then
			send(player, "rename", claims[index].name)
		end
	elseif claim.crewId == crewId then
		if isLeader then
			send(player, "rename", claim.name)
		else
			EconomyService.notify(player, "Hanya ketua klub yang bisa mengganti nama paddock.")
		end
	else
		EconomyService.notify(player, `Paddock ini dipakai klub "{claim.name}".`)
	end
end

local function filterPaddockName(raw: any, player: Player): string?
	if type(raw) ~= "string" then
		return nil
	end
	local text = string.gsub(raw, "^%s+", "")
	text = string.gsub(text, "%s+$", "")
	text = string.gsub(text, "%s+", " ")
	if #text < DragConfig.PADDOCK_NAME_MIN or #text > DragConfig.PADDOCK_NAME_MAX then
		return nil
	end
	if string.find(text, "[^%w ]") then
		return nil
	end
	local ok, filtered = pcall(function(): string
		return TextService:FilterStringAsync(text, player.UserId, Enum.TextFilterContext.PublicChat)
			:GetNonChatStringForBroadcastAsync()
	end)
	if not ok or filtered ~= text then
		return nil
	end
	return text
end

local lastAction: { [Player]: number } = {}

local function renamePaddock(player: Player, raw: any): { ok: boolean, message: string }
	local now = os.clock()
	if lastAction[player] and now - lastAction[player] < 2 then
		return { ok = false, message = "Pelan-pelan ya, coba lagi sebentar." }
	end
	lastAction[player] = now
	local crewId, _, isLeader = SocialService.crewInfo(player)
	if crewId == nil or not isLeader then
		return { ok = false, message = "Hanya ketua klub yang bisa mengganti nama paddock." }
	end
	local index = claimOf(crewId)
	if index == nil then
		return {
			ok = false,
			message = "Klubmu belum memakai paddock. Datangi tenda paddock yang kosong.",
		}
	end
	local name = filterPaddockName(raw, player)
	if name == nil then
		return {
			ok = false,
			message = `Nama paddock {DragConfig.PADDOCK_NAME_MIN}-{DragConfig.PADDOCK_NAME_MAX} huruf/angka, tanpa kata terlarang.`,
		}
	end
	if not SocialService.setPaddock(player, name) then
		return { ok = false, message = "Gagal menyimpan nama paddock, coba lagi nanti." }
	end
	claims[index].name = name
	showPaddock(index)
	return { ok = true, message = `Nama paddock diganti: {name}` }
end

-- ---------------------------------------------------------------- musik tongkrongan

local function runMusic()
	local map = Workspace:FindFirstChild("Map")
	local arena = if map then map:FindFirstChild("ArenaDrag") else nil
	local sound = if arena then arena:FindFirstChild("MusikSantai", true) else nil
	if sound == nil or not sound:IsA("Sound") then
		return
	end
	local index = 0
	while sound.Parent do
		index = index % #DragConfig.MUSIC + 1
		sound.SoundId = "rbxassetid://" .. DragConfig.MUSIC[index]
		sound.Volume = DragConfig.MUSIC_VOLUME
		sound:Play()
		local started = os.clock()
		sound.Ended:Wait()
		if os.clock() - started < 5 then
			task.wait(20) -- lagu gagal dimuat: jangan berputar cepat
		end
	end
end

-- ---------------------------------------------------------------- bootstrap

function DragService.init()
	eventRemote = Net.event("DragEvent")
	Net.func("DragAction").OnServerInvoke = function(player: Player, action: any, arg: any): any
		if action == "rename" then
			local ok, res = pcall(renamePaddock, player, arg)
			if ok then
				return res
			end
			warn("[Drag] rename error: " .. tostring(res))
		end
		return { ok = false, message = "Terjadi kesalahan, coba lagi nanti." }
	end
end

function DragService.start()
	clearLamps()
	refreshBoard()
	for _, inst in CollectionService:GetTagged(DragConfig.TAG_PADDOCK) do
		local index = inst:GetAttribute("Index")
		local model = inst.Parent
		local prompt = if model then model:FindFirstChild("PaddockPrompt", true) else nil
		if type(index) == "number" and prompt and prompt:IsA("ProximityPrompt") then
			prompt.Triggered:Connect(function(player: Player)
				local ok, err = pcall(onPaddockPrompt, player, index)
				if not ok then
					warn("[Drag] paddock error: " .. tostring(err))
				end
			end)
		end
	end
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		if elapsed < 0.05 then
			return
		end
		elapsed = 0
		local ok, err = pcall(step)
		if not ok then
			warn("[Drag] step error: " .. tostring(err))
			reset("idle")
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		rewardLog[player] = nil
		lastPortal[player] = nil
		lastAction[player] = nil
		local crewId = player:GetAttribute(SocialConfig.ATTR_CREW_ID)
		if type(crewId) == "string" and crewId ~= "" and not crewOnline(crewId, player) then
			local index = claimOf(crewId)
			if index then
				claims[index] = nil
				showPaddock(index)
			end
		end
	end)
	task.spawn(runMusic)
	buildPortals()
	task.spawn(buildSpectators)
end

return DragService
