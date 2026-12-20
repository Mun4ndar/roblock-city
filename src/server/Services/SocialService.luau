--!strict
-- SocialService: kunjungan rumah teman, kru/keluarga, dan pengaturan akses rumah.
--   * akses rumah (terbuka / teman & kru / kru saja / terkunci) dicek server di pintu rumah
--   * kru disimpan di DataStore "RoblockCrews_v1" (nama, ketua, anggota); pemain hanya
--     menyimpan id kru di PlayerData.social
--   * semua aksi lewat remote SocialAction; client hanya meminta, server memvalidasi

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local TextService = game:GetService("TextService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))
local SocialConfig = require(Shared:WaitForChild("SocialConfig"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local HouseService = require(script.Parent:WaitForChild("HouseService"))
local PortalService = require(script.Parent:WaitForChild("PortalService"))
local EconomyService = require(script.Parent:WaitForChild("EconomyService"))

type Result = { ok: boolean, message: string, members: { any }?, crewName: string? }
type Crew = { name: string, leader: number, members: { [string]: string }, paddock: string? }

local SocialService = {}

local CALL_COOLDOWN = 0.4
local FRIEND_CACHE_SECONDS = 120

local store = DataStoreService:GetDataStore("RoblockCrews_v1")
local crews: { [string]: Crew } = {}
local invites: { [Player]: { crewId: string, from: Player, expires: number } } = {}
local lastCall: { [Player]: number } = {}
local friendCache: { [string]: { value: boolean, at: number } } = {}
local inviteRemote: RemoteEvent
local notifyRemote: RemoteEvent

-- Terpicu (player) saat pemain memasang peran / mengunjungi rumah pemain lain (misi sosial).
local roleEvent = Instance.new("BindableEvent")
SocialService.RoleChosen = roleEvent.Event
local bellEvent = Instance.new("BindableEvent")
SocialService.BellUsed = bellEvent.Event
local visitEvent = Instance.new("BindableEvent")
SocialService.Visited = visitEvent.Event

local function result(ok: boolean, message: string): Result
	return { ok = ok, message = message }
end

local function notify(player: Player, message: string)
	notifyRemote:FireClient(player, message)
end

local function social(player: Player): any?
	local data: any = DataService.getData(player)
	if data == nil then
		return nil
	end
	if type(data.social) ~= "table" then
		data.social = {}
	end
	if type(data.social.crew) ~= "string" then
		data.social.crew = ""
	end
	if not SocialConfig.validAccess(data.social.access) then
		data.social.access = SocialConfig.DEFAULT_ACCESS
	end
	if SocialConfig.role(data.social.role) == nil then
		data.social.role = ""
	end
	if type(data.social.rpName) ~= "string" then
		data.social.rpName = ""
	end
	return data.social
end

-- ---------------------------------------------------------------- DataStore kru

local function retry(fn: () -> any): (boolean, any)
	local lastError: any = nil
	for attempt = 1, 3 do
		local ok, value = pcall(fn)
		if ok then
			return true, value
		end
		lastError = value
		task.wait(attempt)
	end
	warn("[Social] DataStore gagal: " .. tostring(lastError))
	return false, nil
end

-- Kembalikan (kru, berhasil). berhasil=false = DataStore gagal (jangan anggap kru bubar).
local function loadCrew(id: string): (Crew?, boolean)
	local cached = crews[id]
	if cached then
		return cached, true
	end
	local ok, value = retry(function(): any
		return store:GetAsync("c_" .. id)
	end)
	if ok and type(value) == "table" and type(value.members) == "table" then
		crews[id] = value :: Crew
		return value :: Crew, true
	end
	return nil, ok
end

-- fn mengubah salinan data kru; kembalikan nil untuk menghapus kru.
local function updateCrew(id: string, fn: (Crew) -> Crew?): (boolean, Crew?)
	local latest: Crew? = nil
	local ok = retry(function(): any
		return store:UpdateAsync("c_" .. id, function(old: any): any
			if type(old) ~= "table" or type(old.members) ~= "table" then
				latest = nil
				return nil
			end
			latest = fn(old :: Crew)
			return latest
		end)
	end)
	if ok then
		crews[id] = latest :: any
	end
	return ok, latest
end

local function memberCount(crew: Crew): number
	local n = 0
	for _ in crew.members do
		n += 1
	end
	return n
end

local function filterName(raw: string, player: Player): string?
	local text = string.gsub(raw, "^%s+", "")
	text = string.gsub(text, "%s+$", "")
	if #text < SocialConfig.CREW_NAME_MIN or #text > SocialConfig.CREW_NAME_MAX then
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

-- Nama roleplay: 2-16 huruf/angka/spasi dan harus lolos saringan teks Roblox tanpa berubah.
local function filterRpName(raw: string, player: Player): string?
	local text = string.gsub(raw, "^%s+", "")
	text = string.gsub(text, "%s+$", "")
	text = string.gsub(text, "%s+", " ")
	if #text < SocialConfig.RP_NAME_MIN or #text > SocialConfig.RP_NAME_MAX then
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

-- ---------------------------------------------------------------- label peran

local ROLE_TAG = "RoleTag"
local ROLE_LINE = 22 -- tinggi satu baris label (piksel)
local VIP_TAG_HALF = 14 -- setengah tinggi papan VIP (ShopService.applyVipTag)

local function roleLine(
	parent: Instance,
	order: number,
	text: string,
	color: Color3,
	noLoc: boolean
)
	local label = Instance.new("TextLabel")
	label.Name = if noLoc then "Nama" else "Peran"
	label.LayoutOrder = order
	label.Size = UDim2.new(1, 0, 0, ROLE_LINE)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.35
	label.Text = text
	if noLoc then
		label:SetAttribute("NoLoc", true) -- nama buatan pemain jangan diterjemahkan
	end
	label.Parent = parent
end

-- Papan kecil di atas kepala: baris nama roleplay (kalau ada) + baris peran (kalau ada).
local function applyRoleTag(player: Player)
	local char = player.Character
	local head = if char then char:FindFirstChild("Head") else nil
	if head == nil or not head:IsA("BasePart") then
		return
	end
	local old = head:FindFirstChild(ROLE_TAG)
	if old then
		old:Destroy()
	end
	local s = social(player)
	if s == nil then
		return
	end
	local role = SocialConfig.role(s.role)
	local name: string = s.rpName
	local crew = if s.crew ~= "" then crews[s.crew] else nil
	local lines = (if name ~= "" then 1 else 0) + (if role then 1 else 0) + (if crew then 1 else 0)
	if lines == 0 then
		return
	end
	local height = ROLE_LINE * lines
	local gui = Instance.new("BillboardGui")
	gui.Name = ROLE_TAG
	gui.Size = UDim2.fromOffset(180, height)
	gui.StudsOffset = Vector3.new(0, 2.6, 0)
	gui.MaxDistance = 60
	gui.LightInfluence = 0
	-- Pemilik VIP sudah punya papan di titik yang sama: geser label ke atasnya.
	local lift = if player:GetAttribute("VIP") == true then VIP_TAG_HALF + height / 2 + 2 else 0
	gui.SizeOffset = Vector2.new(0, lift / height)
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = gui
	if name ~= "" then
		roleLine(gui, 1, name, Color3.new(1, 1, 1), true)
	end
	if role then
		roleLine(gui, 2, `{role.icon} {role.name}`, Color3.fromRGB(255, 226, 120), false)
	end
	if crew then
		-- Nama kru/keluarga (sudah disaring saat kru dibuat) supaya satu keluarga mudah dikenali.
		roleLine(gui, 3, "👥 " .. crew.name, Color3.fromRGB(170, 225, 255), true)
	end
	gui.Parent = head
end

-- ---------------------------------------------------------------- atribut

local function publish(player: Player)
	local s = social(player)
	if s == nil then
		return
	end
	local crew = if s.crew ~= "" then crews[s.crew] else nil
	player:SetAttribute(SocialConfig.ATTR_CREW_ID, if crew then s.crew else "")
	player:SetAttribute(SocialConfig.ATTR_CREW_NAME, if crew then crew.name else "")
	player:SetAttribute(SocialConfig.ATTR_ROLE, s.role)
	player:SetAttribute(SocialConfig.ATTR_RP_NAME, s.rpName)
	applyRoleTag(player)
	player:SetAttribute(SocialConfig.ATTR_CREW_LEADER, crew ~= nil and crew.leader == player.UserId)
end

local function onProfileLoaded(player: Player)
	local s = social(player)
	if s == nil then
		return
	end
	if s.crew ~= "" then
		local crew, ok = loadCrew(s.crew)
		if ok and (crew == nil or crew.members[tostring(player.UserId)] == nil) then
			s.crew = "" -- kru bubar atau dikeluarkan saat offline
		end
	end
	-- Nama tersimpan disaring ulang tiap masuk (aturan saringan Roblox bisa berubah).
	if s.rpName ~= "" and filterRpName(s.rpName, player) ~= s.rpName then
		s.rpName = ""
	end
	publish(player)
end

-- ---------------------------------------------------------------- akses rumah

local function areFriends(a: Player, b: Player): boolean
	local lo, hi = math.min(a.UserId, b.UserId), math.max(a.UserId, b.UserId)
	local key = `{lo}_{hi}`
	local hit = friendCache[key]
	if hit and os.clock() - hit.at < FRIEND_CACHE_SECONDS then
		return hit.value
	end
	local ok, value = pcall(function(): boolean
		return a:IsFriendsWith(b.UserId)
	end)
	local friends = ok and value == true
	friendCache[key] = { value = friends, at = os.clock() }
	return friends
end

local function sameCrew(a: Player, b: Player): boolean
	local id = a:GetAttribute(SocialConfig.ATTR_CREW_ID)
	return type(id) == "string" and id ~= "" and id == b:GetAttribute(SocialConfig.ATTR_CREW_ID)
end

-- Keadaan pesta rumah. HouseService menerbitkan akses terbuka selama pesta.
type Party = {
	timer: thread?,
	endsAt: number, -- os.time() pesta selesai
	door: CFrame,
	decor: Instance?,
	stay: { [Player]: number }, -- detik hadir tiap tamu
	paid: { [number]: boolean }, -- UserId tamu yang sudah menerima hadiah
	guests: number,
}

local PARTY_TICK = 5
local parties: { [Player]: Party } = {}
local lastParty: { [number]: number } = {} -- UserId -> os.time() pesta terakhir dimulai

local function partyActive(owner: Player): boolean
	local party = parties[owner]
	return party ~= nil and os.time() < party.endsAt
end

function SocialService.canEnter(visitor: Player, houseId: number): (boolean, string?)
	local owner = HouseService.ownerOf(houseId)
	if not owner or owner.Parent ~= Players then
		return false, nil
	end
	local guests = HouseService.guestsOf(owner)
	if visitor == owner or (guests and guests[visitor.UserId]) then
		return true, nil
	end
	local mode = owner:GetAttribute(SocialConfig.ATTR_ACCESS)
	if mode == "open" then
		return true, nil
	elseif mode == "locked" then
		return false, `Rumah {owner.DisplayName} sedang dikunci.`
	elseif mode == "crew" then
		if sameCrew(visitor, owner) then
			return true, nil
		end
		return false, `Rumah {owner.DisplayName} hanya untuk anggota kru.`
	end
	local friend = areFriends(visitor, owner)
	-- IsFriendsWith bisa memberi jeda. Periksa lagi jika akses berubah selama menunggu.
	if
		HouseService.ownerOf(houseId) ~= owner
		or guests ~= HouseService.guestsOf(owner)
		or mode ~= owner:GetAttribute(SocialConfig.ATTR_ACCESS)
	then
		return SocialService.canEnter(visitor, houseId)
	end
	if (guests and guests[visitor.UserId]) or sameCrew(visitor, owner) or friend then
		return true, nil
	end
	return false, `Rumah {owner.DisplayName} hanya untuk teman dan kru.`
end

type Bell = {
	timer: thread?,
	id: number,
	visitor: Player,
	guests: { [number]: boolean },
	expires: number,
}
local pending: { [Player]: Bell } = {}
local lastRing: { [Player]: { [number]: number } } = {}
local lastCheck: { [Player]: number } = {}
local lastAnswer: { [Player]: number } = {}
local lastDoor: { [Player]: number } = {}
local serial = 0
local bellRemote: RemoteEvent

local function limited(times: { [Player]: number }, player: Player): boolean
	local now = os.clock()
	if times[player] and now - times[player] < SocialConfig.BELL_RATE then
		return true
	end
	times[player] = now
	return false
end

local function nearDoor(player: Player, part: BasePart): boolean
	local root = player.Character and player.Character.PrimaryPart
	return root ~= nil
		and (root.Position - part.Position).Magnitude <= SocialConfig.BELL_SERVER_DISTANCE
end

local function outsideId(part: BasePart): number?
	local id = part:GetAttribute("PortalId")
	local number = if type(id) == "string" then id:match("^rumah(%d+)Luar$") else nil
	return if number then tonumber(number) else nil
end

local function needsBell(player: Player, part: any): boolean?
	if limited(lastCheck, player) then
		return nil
	end
	if typeof(part) ~= "Instance" or not part:IsA("BasePart") or not nearDoor(player, part) then
		return false
	end
	local id = outsideId(part)
	if not id or SocialService.canEnter(player, id) then
		return false
	end
	local owner = HouseService.ownerOf(id)
	return owner ~= nil and owner.Parent == Players
end

local function finishBell(owner: Player, bell: Bell, allow: boolean?)
	if pending[owner] ~= bell then
		return
	end
	pending[owner] = nil
	if bell.timer and bell.timer ~= coroutine.running() then
		task.cancel(bell.timer)
	end
	if owner.Parent == Players then
		bellRemote:FireClient(owner, bell.id)
	end
	local visitor = bell.visitor
	if visitor.Parent ~= Players then
		return
	end
	if
		allow == nil
		or owner.Parent ~= Players
		or bell.guests ~= HouseService.guestsOf(owner)
		or os.clock() >= bell.expires
	then
		notify(visitor, "Belum ada jawaban. Coba lagi nanti ya.")
	elseif allow then
		bell.guests[visitor.UserId] = true
		bellEvent:Fire(owner)
		notify(visitor, "Kamu boleh masuk")
	else
		notify(visitor, "Maaf, pemilik rumah belum bisa menerima tamu.")
	end
end

local function answerBell(owner: Player, id: any, allow: any)
	if limited(lastAnswer, owner) then
		return
	end
	local bell = pending[owner]
	if bell and bell.id == id and type(allow) == "boolean" then
		finishBell(owner, bell, allow)
	end
end

local function houseGuard(player: Player, part: BasePart): (boolean, string?)
	local id = outsideId(part)
	if not id then
		return true, nil
	end
	local owner = HouseService.ownerOf(id)
	if not owner then
		return true, nil
	end
	if limited(lastDoor, player) then
		return false, "Pelan-pelan ya."
	end
	if not nearDoor(player, part) then
		return false, "Kamu terlalu jauh. Dekati pintunya dulu ya."
	end
	local allowed = SocialService.canEnter(player, id)
	if not nearDoor(player, part) then
		return false, "Kamu terlalu jauh. Dekati pintunya dulu ya."
	end
	local guests = HouseService.guestsOf(owner)
	if
		not guests
		or HouseService.ownerOf(id) ~= owner
		or owner.Parent ~= Players
		or player.Parent ~= Players
	then
		return false, nil
	end
	if allowed then
		return true, nil
	end
	local now = os.clock()
	local times = lastRing[player] or {}
	lastRing[player] = times
	if times[id] and now - times[id] < SocialConfig.BELL_COOLDOWN then
		return false, "Tunggu sebentar sebelum menekan bel lagi ya."
	end
	times[id] = now
	if pending[owner] then
		return false, "Pemilik rumah sedang sibuk. Coba lagi nanti ya."
	end
	serial += 1
	local bell: Bell = {
		id = serial,
		visitor = player,
		guests = guests,
		expires = now + SocialConfig.BELL_SECONDS,
	}
	pending[owner] = bell
	bellEvent:Fire(player)
	bellRemote:FireClient(owner, bell.id, player.DisplayName)
	bell.timer = task.delay(SocialConfig.BELL_SECONDS, finishBell, owner, bell, nil)
	local sound = Instance.new("Sound")
	sound.SoundId = "rbxasset://sounds/electronicpingshort.wav"
	sound.Parent = part
	sound:Play()
	game:GetService("Debris"):AddItem(sound, SocialConfig.BELL_SOUND_SECONDS)
	return false, "Bel sudah ditekan. Tunggu jawaban pemilik rumah ya."
end

-- ---------------------------------------------------------------- aksi

local function setRole(player: Player, id: any): Result
	local s = social(player)
	if s == nil then
		return result(false, "Data kamu masih dimuat...")
	end
	if id == "" then
		s.role = ""
		publish(player)
		return result(true, "Label peran dilepas.")
	end
	local role = SocialConfig.role(id)
	if role == nil then
		return result(false, "Peran tidak dikenal.")
	end
	s.role = role.id
	publish(player)
	roleEvent:Fire(player)
	return result(true, `Peranmu sekarang: {role.name}`)
end

local function setRpName(player: Player, raw: any): Result
	local s = social(player)
	if s == nil then
		return result(false, "Data kamu masih dimuat...")
	end
	if type(raw) ~= "string" or #raw > 60 then
		return result(false, "Nama itu tidak bisa dipakai.")
	end
	if string.gsub(raw, "%s", "") == "" then
		s.rpName = ""
		publish(player)
		return result(true, "Nama roleplay dihapus.")
	end
	local name = filterRpName(raw, player)
	if name == nil then
		return result(false, "Nama itu tidak bisa dipakai. Pakai 2-16 huruf atau angka ya.")
	end
	s.rpName = name
	publish(player)
	return result(true, `Nama roleplay-mu sekarang: {name}`)
end

local function setAccess(player: Player, mode: any): Result
	if not SocialConfig.validAccess(mode) then
		return result(false, "Pilihan tidak dikenal.")
	end
	local s = social(player)
	if s == nil then
		return result(false, "Data belum siap.")
	end
	if HouseService.houseIdOf(player) then
		if mode ~= "locked" then
			s.access = mode
		end
		local res = HouseService.setLocked(player, mode == "locked")
		if not res.ok then
			return result(false, res.message)
		end
	else
		s.access = mode
		player:SetAttribute(SocialConfig.ATTR_ACCESS, mode)
	end
	return result(true, "Akses rumah diperbarui.")
end

-- ---------------------------------------------------------------- pesta rumah

local function endParty(owner: Player)
	local party = parties[owner]
	if party == nil then
		return
	end
	parties[owner] = nil
	if party.timer and party.timer ~= coroutine.running() then
		task.cancel(party.timer)
	end
	if party.decor then
		party.decor:Destroy()
	end
	if owner.Parent then
		owner:SetAttribute(SocialConfig.ATTR_PARTY, 0)
		HouseService.refreshAccess(owner)
		notify(
			owner,
			`Pestamu selesai. Tamu yang hadir: {party.guests}. Terima kasih sudah menjamu warga!`
		)
	end
end

-- Tamu dihitung hadir sekali per pesta: tamu dan tuan rumah sama-sama mendapat hadiah kecil.
local function creditGuest(owner: Player, party: Party, guest: Player)
	if guest == owner or party.paid[guest.UserId] then
		return
	end
	party.paid[guest.UserId] = true
	party.stay[guest] = nil
	party.guests += 1
	if EconomyService.addMoney(guest, SocialConfig.PARTY_GUEST_REWARD, "pesta:tamu") then
		notify(guest, `Selamat berpesta di rumah {owner.DisplayName}! Hadiah tamu sudah masuk.`)
	end
	if party.guests <= SocialConfig.PARTY_HOST_GUESTS then
		EconomyService.addMoney(owner, SocialConfig.PARTY_HOST_REWARD, "pesta:tuan")
		notify(owner, `{guest.DisplayName} datang ke pestamu! Hadiah tuan rumah sudah masuk.`)
	end
end

-- Hiasan pesta di depan pintu: papan nama, taburan konfeti, dan lampu (tanpa tabrakan).
local function buildPartyDecor(owner: Player, door: CFrame): Instance
	local anchor = Instance.new("Part")
	anchor.Name = "HiasanPesta"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(10, 1, 6)
	anchor.CFrame = door * CFrame.new(0, 7, -3)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(16, 2.4)
	gui.StudsOffset = Vector3.new(0, 4, 0)
	gui.MaxDistance = 160
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 226, 120)
	label.TextStrokeTransparency = 0.25
	label.Text = "🎉 PESTA di rumah " .. owner.DisplayName
	label:SetAttribute("NoLoc", true)
	label.Parent = gui
	gui.Parent = anchor
	local confetti = Instance.new("ParticleEmitter")
	confetti.Rate = 14
	confetti.Lifetime = NumberRange.new(3, 4.5)
	confetti.Speed = NumberRange.new(2, 5)
	confetti.EmissionDirection = Enum.NormalId.Bottom
	confetti.SpreadAngle = Vector2.new(35, 35)
	confetti.Acceleration = Vector3.new(0, -3, 0)
	confetti.Rotation = NumberRange.new(0, 360)
	confetti.RotSpeed = NumberRange.new(-180, 180)
	confetti.Size = NumberSequence.new(0.35)
	confetti.LightEmission = 0.4
	confetti.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 110)),
		ColorSequenceKeypoint.new(0.35, Color3.fromRGB(255, 214, 80)),
		ColorSequenceKeypoint.new(0.7, Color3.fromRGB(90, 200, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(120, 230, 140)),
	})
	confetti.Parent = anchor
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 200, 120)
	light.Brightness = 1.2
	light.Range = 28
	light.Parent = anchor
	anchor.Parent = workspace
	return anchor
end

local function startParty(player: Player): Result
	local houseId = HouseService.houseIdOf(player)
	local door = if houseId then HouseService.doorFront(houseId) else nil
	if door == nil then
		return result(false, "Kamu perlu punya rumah dulu untuk mengadakan pesta.")
	end
	if partyActive(player) then
		return result(false, "Pestamu masih berlangsung.")
	end
	local now = os.time()
	local last = lastParty[player.UserId]
	if last and now - last < SocialConfig.PARTY_COOLDOWN then
		local left = math.ceil((SocialConfig.PARTY_COOLDOWN - (now - last)) / 60)
		return result(false, `Pesta berikutnya bisa diadakan {left} menit lagi.`)
	end
	endParty(player)
	lastParty[player.UserId] = now
	parties[player] = {
		endsAt = now + SocialConfig.PARTY_SECONDS,
		door = door,
		decor = buildPartyDecor(player, door),
		stay = {},
		paid = {},
		guests = 0,
	}
	player:SetAttribute(SocialConfig.ATTR_PARTY, now + SocialConfig.PARTY_SECONDS)
	HouseService.refreshAccess(player)
	parties[player].timer = task.delay(SocialConfig.PARTY_SECONDS, endParty, player)
	local minutes = SocialConfig.PARTY_SECONDS // 60
	for _, other in Players:GetPlayers() do
		if other ~= player then
			notify(
				other,
				`🎉 {player.DisplayName} mengadakan pesta di rumahnya selama {minutes} menit! Buka HP > Sosial > Teman lalu tekan Kunjungi.`
			)
		end
	end
	return result(true, `Pesta dimulai! Rumahmu terbuka untuk semua pemain selama {minutes} menit.`)
end

-- Tiap PARTY_TICK detik: tamu yang bertahan di dekat pintu rumah yang berpesta dihitung hadir.
local function partyStep()
	local now = os.time()
	for owner, party in parties do
		if owner.Parent == nil or now >= party.endsAt or HouseService.houseIdOf(owner) == nil then
			endParty(owner)
			continue
		end
		for _, guest in Players:GetPlayers() do
			local character = guest.Character
			local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
			if
				guest ~= owner
				and root
				and root:IsA("BasePart")
				and not party.paid[guest.UserId]
				and (root.Position - party.door.Position).Magnitude <= SocialConfig.PARTY_RADIUS
			then
				local stayed = (party.stay[guest] or 0) + PARTY_TICK
				party.stay[guest] = stayed
				if stayed >= SocialConfig.PARTY_STAY then
					creditGuest(owner, party, guest)
					visitEvent:Fire(guest)
				end
			end
		end
	end
end

local function visit(player: Player, userId: any): Result
	local target = if type(userId) == "number" then Players:GetPlayerByUserId(userId) else nil
	if target == nil or target == player then
		return result(false, "Pemain tidak ditemukan.")
	end
	local houseId = HouseService.houseIdOf(target)
	local door = if houseId then HouseService.doorFront(houseId) else nil
	if houseId == nil or door == nil then
		return result(false, `{target.DisplayName} belum punya rumah di server ini.`)
	end
	local ok, why = SocialService.canEnter(player, houseId)
	if not ok or HouseService.ownerOf(houseId) ~= target then
		return result(false, why or "Tidak boleh masuk.")
	end
	if not PortalService.teleport(player, door * CFrame.new(0, 0, -4)) then
		return result(false, "Belum bisa pindah sekarang.")
	end
	visitEvent:Fire(player)
	local party = parties[target]
	if party and partyActive(target) then
		creditGuest(target, party, player) -- datang lewat tombol Kunjungi langsung dihitung hadir
	end
	return result(true, `Berkunjung ke rumah {target.DisplayName}!`)
end

local function createCrew(player: Player, rawName: any): Result
	local s = social(player)
	if s == nil then
		return result(false, "Data belum siap.")
	end
	if s.crew ~= "" then
		return result(false, "Kamu sudah punya kru.")
	end
	if type(rawName) ~= "string" then
		return result(false, "Nama kru tidak valid.")
	end
	local name = filterName(rawName, player)
	if name == nil then
		return result(
			false,
			`Nama kru {SocialConfig.CREW_NAME_MIN}-{SocialConfig.CREW_NAME_MAX} huruf/angka, tanpa kata terlarang.`
		)
	end
	local id = HttpService:GenerateGUID(false)
	local crew: Crew = {
		name = name,
		leader = player.UserId,
		members = { [tostring(player.UserId)] = player.DisplayName },
	}
	local ok = retry(function(): any
		return store:SetAsync("c_" .. id, crew)
	end)
	if not ok then
		return result(false, "Gagal membuat kru, coba lagi nanti.")
	end
	crews[id] = crew
	s.crew = id
	publish(player)
	return result(true, `Kru "{name}" berdiri!`)
end

local function invite(player: Player, userId: any): Result
	local s = social(player)
	local crew = if s and s.crew ~= "" then crews[s.crew] else nil
	if s == nil or crew == nil then
		return result(false, "Buat kru dulu.")
	end
	if crew.leader ~= player.UserId then
		return result(false, "Hanya ketua kru yang boleh mengundang.")
	end
	local target = if type(userId) == "number" then Players:GetPlayerByUserId(userId) else nil
	if target == nil or target == player then
		return result(false, "Pemain tidak ditemukan.")
	end
	if target:GetAttribute(SocialConfig.ATTR_CREW_ID) ~= "" then
		return result(false, `{target.DisplayName} sudah punya kru.`)
	end
	if memberCount(crew) >= SocialConfig.CREW_MAX then
		return result(false, "Kru sudah penuh.")
	end
	local a = player.Character and player.Character.PrimaryPart
	local b = target.Character and target.Character.PrimaryPart
	if a == nil or b == nil or (a.Position - b.Position).Magnitude > SocialConfig.INVITE_RANGE then
		return result(false, "Pemain itu terlalu jauh, dekati dulu.")
	end
	invites[target] = {
		crewId = player:GetAttribute(SocialConfig.ATTR_CREW_ID) :: string,
		from = player,
		expires = os.clock() + SocialConfig.INVITE_SECONDS,
	}
	inviteRemote:FireClient(target, crew.name, player.DisplayName)
	return result(true, `Undangan dikirim ke {target.DisplayName}.`)
end

local function answerInvite(player: Player, accept: boolean): Result
	local inv = invites[player]
	invites[player] = nil
	if inv == nil or os.clock() > inv.expires then
		return result(false, "Undangan sudah kedaluwarsa.")
	end
	if not accept then
		return result(true, "Undangan ditolak.")
	end
	local s = social(player)
	if s == nil or s.crew ~= "" then
		return result(false, "Kamu sudah punya kru.")
	end
	local ok, crew = updateCrew(inv.crewId, function(c: Crew): Crew?
		if memberCount(c) >= SocialConfig.CREW_MAX then
			return c
		end
		c.members[tostring(player.UserId)] = player.DisplayName
		return c
	end)
	if not ok or crew == nil or crew.members[tostring(player.UserId)] == nil then
		return result(false, "Kru penuh atau sudah bubar.")
	end
	s.crew = inv.crewId
	publish(player)
	notify(inv.from, `{player.DisplayName} bergabung ke kru!`)
	return result(true, `Selamat datang di kru "{crew.name}"!`)
end

local function removeMember(crewId: string, userId: number)
	updateCrew(crewId, function(c: Crew): Crew?
		c.members[tostring(userId)] = nil
		if next(c.members) == nil then
			return nil
		end
		if c.leader == userId then
			local newLeader = next(c.members)
			c.leader = tonumber(newLeader) or 0
		end
		return c
	end)
end

local function leave(player: Player): Result
	local s = social(player)
	if s == nil or s.crew == "" then
		return result(false, "Kamu belum punya kru.")
	end
	local crewId = s.crew
	s.crew = ""
	publish(player)
	removeMember(crewId, player.UserId)
	for _, other in Players:GetPlayers() do
		if other:GetAttribute(SocialConfig.ATTR_CREW_ID) == crewId then
			publish(other)
		end
	end
	return result(true, "Kamu keluar dari kru.")
end

local function kick(player: Player, userId: any): Result
	local s = social(player)
	local crew = if s and s.crew ~= "" then crews[s.crew] else nil
	if s == nil or crew == nil or crew.leader ~= player.UserId then
		return result(false, "Hanya ketua kru yang boleh mengeluarkan anggota.")
	end
	if
		type(userId) ~= "number"
		or userId == player.UserId
		or crew.members[tostring(userId)] == nil
	then
		return result(false, "Anggota tidak ditemukan.")
	end
	removeMember(s.crew, userId)
	local target = Players:GetPlayerByUserId(userId)
	if target then
		local ts = social(target)
		if ts then
			ts.crew = ""
		end
		publish(target)
		notify(target, "Kamu dikeluarkan dari kru.")
	end
	return result(true, "Anggota dikeluarkan.")
end

local function roster(player: Player): Result
	local s = social(player)
	local crew = if s and s.crew ~= "" then loadCrew(s.crew) else nil
	if crew == nil then
		return { ok = true, message = "", members = {}, crewName = "" }
	end
	local list = {}
	for key, name in crew.members do
		local uid = tonumber(key) or 0
		table.insert(list, {
			userId = uid,
			name = name,
			online = Players:GetPlayerByUserId(uid) ~= nil,
			leader = uid == crew.leader,
		})
	end
	table.sort(list, function(a: any, b: any)
		if a.leader ~= b.leader then
			return a.leader
		end
		return a.name < b.name
	end)
	return { ok = true, message = "", members = list, crewName = crew.name }
end

-- Dipakai DragService (paddock klub): (id kru, nama kru, ketua?, nama paddock tersimpan) atau nil bila tanpa kru.
function SocialService.crewInfo(player: Player): (string?, string?, boolean, string?)
	local s = social(player)
	local crew = if s and s.crew ~= "" then crews[s.crew] else nil
	if s == nil or crew == nil then
		return nil, nil, false, nil
	end
	return s.crew, crew.name, crew.leader == player.UserId, crew.paddock
end

-- Simpan nama paddock klub (sudah disaring pemanggil). Hanya ketua.
function SocialService.setPaddock(player: Player, name: string): boolean
	local s = social(player)
	local crew = if s and s.crew ~= "" then crews[s.crew] else nil
	if s == nil or crew == nil or crew.leader ~= player.UserId then
		return false
	end
	local ok, latest = updateCrew(s.crew, function(c: Crew): Crew?
		c.paddock = name
		return c
	end)
	return ok and latest ~= nil
end

local ACTIONS: { [string]: (Player, any) -> Result } = {
	access = setAccess,
	role = setRole,
	party = startParty,
	rpName = setRpName,
	visit = visit,
	crewCreate = createCrew,
	crewInvite = invite,
	crewAccept = function(player: Player): Result
		return answerInvite(player, true)
	end,
	crewDecline = function(player: Player): Result
		return answerInvite(player, false)
	end,
	crewLeave = leave,
	crewKick = kick,
	roster = roster,
}

function SocialService.init()
	notifyRemote = Net.event(Net.Names.Notify)
	inviteRemote = Net.event("SocialInvite")
	bellRemote = Net.event(Net.Names.HouseBell)
	bellRemote.OnServerEvent:Connect(answerBell)
	Net.func(Net.Names.HouseBellCheck).OnServerInvoke = needsBell
	Net.func("SocialAction").OnServerInvoke = function(player: Player, action: any, arg: any): any
		local handler = if type(action) == "string" then ACTIONS[action] else nil
		if handler == nil then
			return result(false, "Aksi tidak dikenal.")
		end
		local now = os.clock()
		local last = lastCall[player]
		if last and now - last < CALL_COOLDOWN then
			return result(false, "Pelan-pelan ya, coba lagi sebentar.")
		end
		lastCall[player] = now
		local ok, value = pcall(handler, player, arg)
		if ok then
			return value
		end
		warn(`[Social] {action} error: {tostring(value)}`)
		return result(false, "Terjadi kesalahan, coba lagi nanti.")
	end
	PortalService.addGuard(houseGuard)
end

function SocialService.start()
	HouseService.GuestsCleared:Connect(function(owner: Player)
		local bell = pending[owner]
		if bell and bell.guests ~= HouseService.guestsOf(owner) then
			finishBell(owner, bell, nil)
		end
	end)
	DataService.ProfileLoaded:Connect(function(player: Player)
		onProfileLoaded(player)
	end)
	for _, player in Players:GetPlayers() do
		if DataService.getData(player) then
			task.spawn(onProfileLoaded, player)
		end
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		lastCall[player] = nil
		lastRing[player] = nil
		lastDoor[player] = nil
		lastCheck[player] = nil
		lastAnswer[player] = nil
		for owner, bell in pending do
			if owner == player or bell.visitor == player then
				finishBell(owner, bell, nil)
			end
		end
		invites[player] = nil
		endParty(player)
	end)
	task.spawn(function()
		while true do
			task.wait(PARTY_TICK)
			local ok, err = pcall(partyStep)
			if not ok then
				warn("[Social] pesta error: " .. tostring(err))
			end
		end
	end)

	-- Label peran dipasang ulang tiap karakter muncul dan saat status VIP berubah.
	local function watchRoleTag(player: Player)
		player.CharacterAdded:Connect(function(character: Model)
			character:WaitForChild("Head", 10)
			applyRoleTag(player)
		end)
		player:GetAttributeChangedSignal("VIP"):Connect(function()
			applyRoleTag(player)
		end)
	end
	Players.PlayerAdded:Connect(watchRoleTag)
	for _, player in Players:GetPlayers() do
		watchRoleTag(player)
	end
end

return SocialService
