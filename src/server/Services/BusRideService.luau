--!strict
-- BusRideService: penumpang NPC untuk Sopir Bus dan Sopir Angkot.
--   * di halte tujuan jemput, 2-4 NPC menunggu; setelah langkah "Naikkan penumpang" selesai mereka
--     berjalan ke bus dan duduk di kursi kosong (Seat) di bus
--   * di halte tujuan antar, sebagian/semua penumpang turun (saat bus sudah pelan), berterima kasih,
--     lalu berjalan pergi; tiap penumpang yang diantar memberi ongkos kecil, ditambah tip kalau mulus
--   * kalau pengemudi ngebut, penumpang bicara lewat gelembung ucapan: "Pelan-pelan Pak Sopir!"
--   * kid-friendly: tidak ada tabrakan, kekerasan, atau hukuman; hanya ucapan dan tip yang hilang
--   * server-authoritative: tugas dan gaji tetap dihitung JobService; layanan ini hanya membaca tugas
--     aktif (JobService.getTask) dan menambah bonus kecil (JobService.payBonus)

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local JobConfig = require(Shared:WaitForChild("JobConfig"))
local VehicleConfig = require(Shared:WaitForChild("VehicleConfig"))
local Format = require(Shared:WaitForChild("Format"))
local BusRideConfig = require(Shared:WaitForChild("BusRideConfig"))

local EconomyService = require(script.Parent:WaitForChild("EconomyService"))
local JobService = require(script.Parent:WaitForChild("JobService"))

local GROUP_NPC = "Npc"
local WALK_ANIMATION = "rbxassetid://913402848"
local IDLE_ANIMATION = "rbxassetid://507766388"
local SIT_ANIMATION = "rbxassetid://2506281703" -- animasi duduk R15 bawaan Roblox
local HORIZONTAL = Vector3.new(1, 0, 1)

type Passenger = {
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	head: BasePart,
	seat: Seat?,
	walk: AnimationTrack?,
	idle: AnimationTrack?,
	sit: AnimationTrack?,
	greeted: boolean,
}

type Ride = {
	taskId: number,
	steps: { JobConfig.TaskStepView },
	lastIndex: number,
	waiting: { Passenger },
	waitingIndex: number, -- langkah jemput tempat `waiting` dibuat (0 = belum)
	spawning: boolean,
	riders: { Passenger },
	bus: Model?,
	vehicleId: string,
	complaints: number,
	lastComplaint: number,
	lastHappy: number,
	fastSince: number?,
	noBusSince: number?,
}

local BusRideService = {}

local random = Random.new()
local folder: Folder
local rides: { [Player]: Ride } = {}

-- ---------------------------------------------------------------- util

local function pick<T>(list: { T }): T
	return list[random:NextInteger(1, #list)]
end

local function flat(a: Vector3, b: Vector3): number
	return ((a - b) * HORIZONTAL).Magnitude
end

local function getRoot(player: Player): (BasePart?, Humanoid?)
	local character = player.Character
	if character == nil then
		return nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if humanoid == nil or humanoid.Health <= 0 or root == nil or not root:IsA("BasePart") then
		return nil, nil
	end
	return root, humanoid
end

-- Bus/angkot yang sedang dikemudikan pemain (nil jika bukan).
local function getBus(player: Player): (Model?, VehicleSeat?)
	local _, humanoid = getRoot(player)
	local seat = if humanoid then humanoid.SeatPart else nil
	if seat == nil or not seat:IsA("VehicleSeat") or seat.Name ~= "DriveSeat" then
		return nil, nil
	end
	local model = seat.Parent
	if model == nil or not model:IsA("Model") then
		return nil, nil
	end
	local id = model:GetAttribute(VehicleConfig.ATTR_VEHICLE_ID)
	if type(id) ~= "string" or BusRideConfig.VEHICLES[id] ~= true then
		return nil, nil
	end
	return model, seat
end

local function freeSeats(bus: Model): { Seat }
	local list: { Seat } = {}
	for _, child in bus:GetChildren() do
		if
			child:IsA("Seat")
			and child.Occupant == nil
			and child:GetAttribute("BusReserved") ~= true
		then
			table.insert(list, child)
		end
	end
	table.sort(list, function(a: Seat, b: Seat)
		return a.Name < b.Name
	end)
	return list
end

local function groundAt(position: Vector3, ignore: { Instance }): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local hit = Workspace:Raycast(position + Vector3.new(0, 25, 0), Vector3.new(0, -70, 0), params)
	return if hit then hit.Position else position
end

local function ignoreList(): { Instance }
	local list: { Instance } = { folder }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(list, player.Character)
		end
	end
	for _, vehicle in CollectionService:GetTagged(VehicleConfig.TAG_VEHICLE) do
		table.insert(list, vehicle)
	end
	return list
end

-- ---------------------------------------------------------------- gelembung ucapan

local function say(p: Passenger, text: string)
	if p.model.Parent == nil then
		return
	end
	local old = p.head:FindFirstChild("BusChat")
	if old then
		old:Destroy()
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "BusChat"
	gui.Adornee = p.head
	gui.Size = UDim2.fromOffset(240, 52)
	gui.StudsOffset = Vector3.new(0, 2.8, 0)
	gui.MaxDistance = 70
	gui.AlwaysOnTop = true
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	frame.BackgroundTransparency = 0.04
	frame.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = frame
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -16, 1, -8)
	label.Position = UDim2.fromOffset(8, 4)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(40, 60, 80)
	label.Text = text
	label.Parent = frame
	frame.Parent = gui
	gui.Parent = p.head
	Debris:AddItem(gui, BusRideConfig.CHAT_SECONDS)
end

-- ---------------------------------------------------------------- membuat penumpang

local function loadTrack(animator: Animator, id: string, looped: boolean): AnimationTrack?
	local ok, track = pcall(function(): AnimationTrack
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		return animator:LoadAnimation(animation)
	end)
	if ok then
		track.Looped = looped
		return track
	end
	return nil
end

local function decorateHair(model: Model, head: BasePart, color: Color3, long: boolean)
	local function add(size: Vector3, offset: CFrame, shape: Enum.PartType)
		local part = Instance.new("Part")
		part.Name = "Hiasan"
		part.Shape = shape
		part.Size = size
		part.Color = color
		part.Material = Enum.Material.SmoothPlastic
		part.Massless = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.CollisionGroup = GROUP_NPC
		part.CFrame = head.CFrame * offset
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = head
		weld.Part1 = part
		weld.Parent = part
		part.Parent = model
	end
	add(Vector3.new(1.42, 1.3, 1.42), CFrame.new(0, 0.36, 0.08), Enum.PartType.Ball)
	if long then
		add(Vector3.new(1.35, 1.6, 0.5), CFrame.new(0, -0.3, 0.58), Enum.PartType.Block)
	end
end

local function createPassenger(position: Vector3, facing: Vector3?): Passenger?
	local skin = pick(BusRideConfig.SKINS)
	local shirt = pick(BusRideConfig.SHIRTS)
	local pants = pick(BusRideConfig.PANTS)
	local scale = if random:NextNumber() < 0.3
		then random:NextNumber(0.82, 0.92)
		else random:NextNumber(0.95, 1.02)

	local description = Instance.new("HumanoidDescription")
	description.HeadColor = skin
	description.LeftArmColor = skin
	description.RightArmColor = skin
	description.TorsoColor = shirt
	description.LeftLegColor = pants
	description.RightLegColor = pants
	description.HeightScale = scale
	description.WidthScale = scale
	description.DepthScale = scale
	local ok, model = pcall(function(): Model
		return Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R15)
	end)
	if not ok or typeof(model) ~= "Instance" then
		warn("[BusRide] gagal membuat penumpang: " .. tostring(model))
		return nil
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local head = model:FindFirstChild("Head")
	local root = model:FindFirstChild("HumanoidRootPart")
	if
		humanoid == nil
		or head == nil
		or not head:IsA("BasePart")
		or root == nil
		or not root:IsA("BasePart")
	then
		model:Destroy()
		return nil
	end
	model.Name = "Penumpang"
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.WalkSpeed = random:NextNumber(9, 12)
	humanoid.BreakJointsOnDeath = false
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Swimming, false)
	for _, child in model:GetChildren() do
		if child:IsA("LuaSourceContainer") or child:IsA("BodyColors") then
			child:Destroy()
		end
	end
	for _, d in model:GetChildren() do
		if d:IsA("BasePart") then
			local n = d.Name
			if n:match("Foot$") then
				d.Color = Color3.fromRGB(40, 40, 46)
			elseif n:match("UpperArm$") or n == "UpperTorso" then
				d.Color = shirt
			elseif n == "LowerTorso" or n:match("Leg$") then
				d.Color = pants
			elseif n ~= "HumanoidRootPart" then
				d.Color = skin
			end
		end
	end
	decorateHair(model, head, pick(BusRideConfig.HAIRS), random:NextNumber() < 0.4)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CollisionGroup = GROUP_NPC
		end
	end

	local ground = groundAt(position, ignoreList())
	local at = ground + Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2 + 0.2, 0)
	local look = if facing and facing.Magnitude > 0.1 then facing.Unit else Vector3.new(0, 0, -1)
	model:PivotTo(CFrame.lookAt(at, at + look * Vector3.new(1, 0, 1)))
	model.Parent = folder
	pcall(function()
		root:SetNetworkOwner(nil)
	end)

	local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = humanoid
	local passenger: Passenger = {
		model = model,
		humanoid = humanoid,
		root = root,
		head = head,
		seat = nil,
		walk = loadTrack(animator, WALK_ANIMATION, true),
		idle = loadTrack(animator, IDLE_ANIMATION, true),
		sit = loadTrack(animator, SIT_ANIMATION, true),
		greeted = false,
	}
	if passenger.idle then
		passenger.idle:Play()
	end
	humanoid.Running:Connect(function(speed: number)
		local walk, sit = passenger.walk, passenger.sit
		if sit and sit.IsPlaying then
			return
		end
		if walk == nil then
			return
		end
		if speed > 0.5 then
			if not walk.IsPlaying then
				walk:Play(0.2)
			end
			walk:AdjustSpeed(speed / 10)
		elseif walk.IsPlaying then
			walk:Stop(0.2)
		end
	end)
	return passenger
end

local function destroyPassenger(p: Passenger)
	if p.seat then
		p.seat:SetAttribute("BusReserved", nil)
	end
	p.model:Destroy()
end

-- ---------------------------------------------------------------- naik dan turun

local function sitOn(p: Passenger, seat: Seat): boolean
	if seat.Occupant ~= nil then
		return false
	end
	pcall(function()
		seat:Sit(p.humanoid)
	end)
	task.wait(0.15)
	if p.humanoid.SeatPart ~= seat then
		-- Cadangan: pindahkan ke kursi lalu coba lagi.
		p.model:PivotTo(seat.CFrame * CFrame.new(0, 2.4, 0))
		task.wait(0.05)
		pcall(function()
			seat:Sit(p.humanoid)
		end)
		task.wait(0.2)
	end
	if p.humanoid.SeatPart ~= seat then
		return false
	end
	p.seat = seat
	if p.walk then
		p.walk:Stop(0.1)
	end
	if p.idle then
		p.idle:Stop(0.1)
	end
	if p.sit then
		p.sit:Play(0.2)
	end
	return true
end

local function stand(p: Passenger)
	if p.sit then
		p.sit:Stop(0.2)
	end
	if p.seat then
		p.seat:SetAttribute("BusReserved", nil)
		p.seat = nil
	end
	if p.humanoid.Sit or p.humanoid.SeatPart ~= nil then
		p.humanoid.Sit = false
		p.humanoid.Jump = true
	end
	if p.idle then
		p.idle:Play(0.2)
	end
end

local function walkAway(p: Passenger, goal: Vector3, seconds: number)
	local deadline = os.clock() + seconds
	while os.clock() < deadline and p.model.Parent ~= nil do
		p.humanoid:MoveTo(goal)
		if flat(p.root.Position, goal) < 3 then
			break
		end
		task.wait(0.25)
	end
end

-- Penumpang pergi lalu menghilang (tanpa efek keras).
local function leave(p: Passenger, goal: Vector3?, thanks: boolean)
	task.spawn(function()
		stand(p)
		task.wait(0.4)
		if thanks then
			say(p, pick(BusRideConfig.LINES_THANKS))
		end
		local target = goal
			or (
				p.root.Position
				+ Vector3.new(random:NextNumber(-12, 12), 0, random:NextNumber(-12, 12))
			)
		walkAway(p, target, 5)
		task.wait(1.5)
		destroyPassenger(p)
	end)
end

local function dismissAll(list: { Passenger })
	for _, p in list do
		leave(p, nil, false)
	end
end

-- Penumpang berjalan ke kursi lalu duduk. Mengembalikan true bila berhasil duduk.
local function board(p: Passenger, bus: Model, seat: Seat): boolean
	seat:SetAttribute("BusReserved", true)
	p.seat = seat
	local deadline = os.clock() + BusRideConfig.BOARD_TIMEOUT
	while os.clock() < deadline and p.model.Parent ~= nil and bus.Parent ~= nil do
		p.humanoid:MoveTo(seat.Position)
		if flat(p.root.Position, seat.Position) < 5 then
			break
		end
		task.wait(0.2)
	end
	if p.model.Parent == nil or bus.Parent == nil then
		return false
	end
	local ok = sitOn(p, seat)
	seat:SetAttribute("BusReserved", nil)
	if ok then
		say(p, pick(BusRideConfig.LINES_BOARD))
	else
		p.seat = nil
	end
	return ok
end

local function boardAll(ride: Ride, bus: Model)
	local list = ride.waiting
	ride.waiting = {}
	ride.waitingIndex = 0
	local seats = freeSeats(bus)
	for index, p in list do
		local seat = seats[index]
		if seat == nil then
			-- bus penuh: sisanya menunggu bus berikutnya
			say(p, "Bus penuh, aku tunggu yang berikutnya ya!")
			leave(p, nil, false)
			continue
		end
		seat:SetAttribute("BusReserved", true)
		task.spawn(function()
			if board(p, bus, seat) then
				table.insert(ride.riders, p)
			else
				leave(p, nil, false)
			end
		end)
		task.wait(0.35)
	end
	ride.bus = bus
end

local function busSpeed(seat: VehicleSeat?): number
	if seat == nil then
		return 0
	end
	return (seat.AssemblyLinearVelocity * HORIZONTAL).Magnitude
end

-- Menurunkan `count` penumpang (paling akhir naik lebih dulu) di dekat halte `stopAt`.
local function alight(player: Player, ride: Ride, count: number, stopAt: Vector3, final: boolean)
	local riders = ride.riders
	local n = math.min(count, #riders)
	if n <= 0 then
		return
	end
	local leaving: { Passenger } = {}
	for _ = 1, n do
		local p = table.remove(riders, #riders)
		if p then
			table.insert(leaving, p)
		end
	end
	local bus = ride.bus
	local smooth = ride.complaints == 0
	local _, driveSeat = getBus(player)
	task.spawn(function()
		-- tunggu bus cukup pelan supaya penumpang tidak "terlempar"
		local deadline = os.clock() + BusRideConfig.STOP_WAIT
		while busSpeed(driveSeat) > BusRideConfig.STOP_SPEED and os.clock() < deadline do
			task.wait(0.25)
		end
		local busPos = if bus and bus.PrimaryPart then bus.PrimaryPart.Position else stopAt
		local right = if bus and bus.PrimaryPart
			then bus.PrimaryPart.CFrame.RightVector
			else Vector3.new(1, 0, 0)
		local side = if (stopAt - busPos):Dot(right) >= 0 then 1 else -1
		for index, p in leaving do
			local base = busPos + right * side * (11 + index * 1.8)
			local goal = groundAt(base, ignoreList())
			leave(p, goal, true)
			task.wait(0.3)
		end
		local fare = BusRideConfig.FARE * #leaving
		local tip = if smooth and final then BusRideConfig.TIP * #leaving else 0
		local paid = JobService.payBonus(player, JobService.getJob(player), fare + tip, "penumpang")
		if paid > 0 then
			local suffix = if tip > 0 then " (termasuk tip, perjalanan mulus!)" else ""
			EconomyService.notify(
				player,
				`{#leaving} penumpang turun. Ongkos {Format.money(paid)}{suffix}`
			)
		end
	end)
end

-- ---------------------------------------------------------------- penumpang menunggu

local function spawnWaiting(player: Player, ride: Ride, view: JobConfig.TaskView, index: number)
	ride.spawning = true
	ride.waitingIndex = index
	task.spawn(function()
		local step = view.steps[index]
		local count = random:NextInteger(BusRideConfig.WAIT_MIN, BusRideConfig.WAIT_MAX)
		local made: { Passenger } = {}
		for i = 1, count do
			local angle = random:NextNumber(0, math.pi * 2)
			local radius = random:NextNumber(3.5, 8)
			local pos = step.position
				+ Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
			local p = createPassenger(pos, step.position - pos)
			if p then
				table.insert(made, p)
			end
			if i < count then
				task.wait(0.1)
			end
		end
		-- tugas berganti selagi NPC dibuat: bubarkan saja
		if rides[player] ~= ride or ride.waitingIndex ~= index or player.Parent == nil then
			for _, p in made do
				destroyPassenger(p)
			end
			ride.spawning = false
			return
		end
		ride.waiting = made
		ride.spawning = false
	end)
end

local function clearWaiting(ride: Ride)
	for _, p in ride.waiting do
		destroyPassenger(p)
	end
	ride.waiting = {}
	ride.waitingIndex = 0
end

-- ---------------------------------------------------------------- keluhan "Pelan-pelan Pak Sopir"

local function chatter(ride: Ride, vehicleSeat: VehicleSeat)
	local riders = ride.riders
	if #riders == 0 then
		ride.fastSince = nil
		return
	end
	local def = VehicleConfig.get(ride.vehicleId)
	local top = if def then def.maxSpeed else 60
	local speed = busSpeed(vehicleSeat)
	local now = os.clock()
	local fastLimit = top * BusRideConfig.FAST_FRACTION
	local panicLimit = top * BusRideConfig.PANIC_FRACTION
	if speed > fastLimit then
		local since = ride.fastSince or now
		ride.fastSince = since
		if
			now - since >= BusRideConfig.FAST_HOLD
			and now - ride.lastComplaint >= BusRideConfig.COMPLAIN_COOLDOWN
		then
			ride.lastComplaint = now
			ride.complaints += 1
			local speaker = pick(riders)
			local lines = if speed > panicLimit
				then BusRideConfig.LINES_PANIC
				else BusRideConfig.LINES_FAST
			say(speaker, pick(lines))
		end
	else
		ride.fastSince = nil
		if
			speed > 8
			and now - ride.lastHappy >= BusRideConfig.HAPPY_COOLDOWN
			and now - ride.lastComplaint >= 8
		then
			ride.lastHappy = now
			say(pick(riders), pick(BusRideConfig.LINES_HAPPY))
		end
	end
end

-- ---------------------------------------------------------------- siklus per pemain

local function newRide(taskId: number, steps: { JobConfig.TaskStepView }): Ride
	return {
		taskId = taskId,
		steps = steps,
		lastIndex = 1,
		waiting = {},
		waitingIndex = 0,
		spawning = false,
		riders = {},
		bus = nil,
		vehicleId = "bus",
		complaints = 0,
		lastComplaint = 0,
		lastHappy = os.clock(),
		fastSince = nil,
		noBusSince = nil,
	}
end

local function endRide(player: Player, ride: Ride)
	rides[player] = nil
	clearWaiting(ride)
	dismissAll(ride.riders)
	ride.riders = {}
end

-- Satu putaran pengecekan untuk pemain yang sedang bekerja sebagai sopir.
local function tick(player: Player)
	local ride = rides[player]
	local jobId = JobService.getJob(player)
	if BusRideConfig.JOBS[jobId] ~= true then
		if ride then
			endRide(player, ride)
		end
		return
	end
	local view = JobService.getTask(player)
	local root = getRoot(player)
	local bus, vehicleSeat = getBus(player)

	-- Tugas selesai / diganti / dilewati.
	if ride and (view == nil or view.id ~= ride.taskId) then
		-- Selesai = langkah terakhir sudah dilewati dengan bus masih di dekat halte terakhir (bukan dilewati/diganti).
		local lastStep = ride.steps[#ride.steps]
		local finished = ride.lastIndex == #ride.steps
			and bus ~= nil
			and root ~= nil
			and flat(root.Position, lastStep.position) <= JobConfig.STEP_RADIUS + 25
		clearWaiting(ride)
		if finished and #ride.riders > 0 then
			alight(player, ride, #ride.riders, lastStep.position, true)
		else
			dismissAll(ride.riders)
			ride.riders = {}
		end
		rides[player] = nil
		ride = nil
	end
	if view == nil then
		return
	end
	if ride == nil then
		ride = newRide(view.id, view.steps)
		rides[player] = ride
	end
	if ride == nil then
		return
	end

	-- Perpindahan langkah: langkah sebelumnya baru saja selesai.
	if view.index ~= ride.lastIndex then
		local done = view.steps[ride.lastIndex]
		ride.lastIndex = view.index
		if done then
			if done.prop == "person" then
				if bus then
					task.spawn(boardAll, ride, bus)
				else
					clearWaiting(ride)
				end
			elseif #ride.riders > 0 then
				local laterDrops = 0
				for i = view.index, #view.steps do
					if view.steps[i].prop ~= "person" then
						laterDrops += 1
					end
				end
				local count = if laterDrops > 0 then math.ceil(#ride.riders / 2) else #ride.riders
				alight(player, ride, count, done.position, false)
			end
		end
	end

	-- Bus tercatat selama pemain mengemudi; kalau pemain turun terlalu lama, penumpang bubar.
	local now = os.clock()
	if bus and vehicleSeat then
		ride.bus = bus
		local id = bus:GetAttribute(VehicleConfig.ATTR_VEHICLE_ID)
		ride.vehicleId = if type(id) == "string" then id else "bus"
		ride.noBusSince = nil
		chatter(ride, vehicleSeat)
	elseif #ride.riders > 0 then
		local since = ride.noBusSince or now
		ride.noBusSince = since
		if now - since >= BusRideConfig.LEAVE_GRACE then
			dismissAll(ride.riders)
			ride.riders = {}
			ride.noBusSince = nil
		end
	end

	-- Penumpang menunggu di halte jemput saat pemain mendekat.
	local step = view.steps[view.index]
	if step and step.prop == "person" and root ~= nil then
		if
			ride.waitingIndex ~= view.index
			and not ride.spawning
			and flat(root.Position, step.position) <= BusRideConfig.SPAWN_RANGE
		then
			clearWaiting(ride)
			spawnWaiting(player, ride, view, view.index)
		end
		-- Sapa bus yang mendekat.
		if bus and bus.PrimaryPart and #ride.waiting > 0 then
			if flat(bus.PrimaryPart.Position, step.position) <= BusRideConfig.GREET_RANGE then
				local first = ride.waiting[1]
				if not first.greeted then
					first.greeted = true
					say(first, pick(BusRideConfig.LINES_WAIT))
				end
			end
		end
	elseif ride.waitingIndex ~= 0 and #ride.waiting > 0 then
		clearWaiting(ride)
	end
end

-- ---------------------------------------------------------------- bootstrap

function BusRideService.init()
	local existing = Workspace:FindFirstChild(BusRideConfig.FOLDER)
	if existing then
		existing:Destroy()
	end
	folder = Instance.new("Folder")
	folder.Name = BusRideConfig.FOLDER
	folder.Parent = Workspace
end

function BusRideService.start()
	Players.PlayerRemoving:Connect(function(player: Player)
		local ride = rides[player]
		if ride then
			clearWaiting(ride)
			for _, p in ride.riders do
				destroyPassenger(p)
			end
			rides[player] = nil
		end
	end)
	while true do
		task.wait(BusRideConfig.POLL)
		for _, player in Players:GetPlayers() do
			local ok, err = pcall(tick, player)
			if not ok then
				warn("[BusRide] " .. tostring(err))
			end
		end
	end
end

return BusRideService
