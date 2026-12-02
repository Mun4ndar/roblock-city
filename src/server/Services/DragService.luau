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

-- ---------------------------------------------------------------- alur balapan

local function reset(toPhase: string)
	phase = toPhase
	phaseAt = os.clock()
	stagedSince = {}
	if toPhase == "idle" then
		racers = {}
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
	local count = 0
	for _ in racers do
		count += 1
	end
	for lane, r in racers do
		local labelName = "Jalur" .. lane
		if r.foul then
			setText("menara", labelName, `JALUR {lane}\n{r.player.DisplayName}\nSTART DULUAN`)
			send(r.player, "result", { foul = true })
		elseif r.et then
			local won = winner == r and count > 1
			local isBest, reward = record(r, won)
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
	refreshBoard()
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
end

return DragService
