--!strict
-- HouseDecorService: menata isi rumah. Pemilik membeli perabot (HouseDecor.ITEMS), lalu menaruh,
-- menggeser, memutar, dan menyimpannya kembali di dalam rumahnya sendiri.
--   * semua keputusan di server: kepemilikan, harga, posisi (HouseDecor.resolve/fits), jarak pemain
--   * data di PlayerData.decor = { owned = {id = jumlah}, placed = { {id, x, z, r, u} }, nextU }
--     (x, z dalam setengah stud, r putaran 90 derajat, u nomor unik); perabot gratis diberikan sekali
--   * tampilan dibangun ke dalam model ruang dalam HouseService (hilang bersama ruangnya)
--   * keadaan dikirim ke client lewat atribut Player "HouseDecor" (JSON)

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))
local Types = require(Shared:WaitForChild("Types"))
local Format = require(Shared:WaitForChild("Format"))
local HouseDecor = require(Shared:WaitForChild("HouseDecor"))
local HouseFurnish = require(Shared:WaitForChild("HouseFurnish"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local EconomyService = require(script.Parent:WaitForChild("EconomyService"))
local HouseService = require(script.Parent:WaitForChild("HouseService"))

type Piece = HouseDecor.Piece
type DecorData = { owned: { [string]: number }, placed: { Piece }, nextU: number }

local HouseDecorService = {}

local ATTR = "HouseDecor"
local CALL_COOLDOWN = 0.12

local lastCall: { [Player]: number } = {}
local built: { [Player]: { interior: Model, origin: CFrame, models: { [number]: Model } } } = {}

local function result(ok: boolean, message: string): Types.HouseResult
	return { ok = ok, message = message }
end

local function isNumber(value: any, limit: number): boolean
	return type(value) == "number" and value == value and math.abs(value) <= limit
end

-- ---------------------------------------------------------------- data

local function count(list: { Piece }, id: string): number
	local n = 0
	for _, piece in list do
		if piece.id == id then
			n += 1
		end
	end
	return n
end

-- Data pemain dirapikan sekali (bentuk, id yang sudah tidak ada) dan diisi perabot awal bila baru.
local function ensure(player: Player): DecorData?
	local data: any = DataService.getData(player)
	if data == nil then
		return nil
	end
	local d: any = data.decor
	if type(d) ~= "table" then
		d = { owned = {}, placed = {}, nextU = 1 }
		for _, def in HouseDecor.ITEMS do
			if def.starter then
				d.owned[def.id] = def.starter
			end
		end
		for _, layout in HouseDecor.STARTER_LAYOUT do
			local def = HouseDecor.item(layout.id)
			if def then
				local x, z, r = HouseDecor.resolve(def, layout.x, layout.z, layout.r)
				table.insert(
					d.placed,
					{
						id = def.id,
						x = math.round(x * 2),
						z = math.round(z * 2),
						r = r,
						u = d.nextU,
					}
				)
				d.nextU += 1
			end
		end
		data.decor = d
		return d
	end
	if type(d.owned) ~= "table" then
		d.owned = {}
	end
	if type(d.placed) ~= "table" then
		d.placed = {}
	end
	if type(d.nextU) ~= "number" then
		d.nextU = 1
	end
	local clean = {}
	for _, piece in d.placed do
		if
			type(piece) == "table"
			and type(piece.id) == "string"
			and HouseDecor.item(piece.id)
			and isNumber(piece.x, 100)
			and isNumber(piece.z, 100)
			and isNumber(piece.r, 3)
			and isNumber(piece.u, 1e9)
			and #clean < HouseDecor.MAX_PLACED
		then
			table.insert(clean, piece)
			d.nextU = math.max(d.nextU, piece.u + 1)
		end
	end
	d.placed = clean
	return d :: DecorData
end

local function totalOwned(d: DecorData): number
	local n = 0
	for _, amount in d.owned do
		n += amount
	end
	return n
end

local function available(d: DecorData, id: string): number
	return (d.owned[id] or 0) - count(d.placed, id)
end

local function publish(player: Player)
	local d = ensure(player)
	if d == nil then
		return
	end
	local placed = {}
	for _, piece in d.placed do
		table.insert(placed, { piece.id, piece.x, piece.z, piece.r, piece.u })
	end
	player:SetAttribute(ATTR, HttpService:JSONEncode({ owned = d.owned, placed = placed }))
end

-- ---------------------------------------------------------------- tampilan

local function hiddenPart(parent: Instance, name: string, size: Vector3, cf: CFrame): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = size
	part.CFrame = cf
	part.Parent = parent
	return part
end

local function buildPiece(
	state: { interior: Model, origin: CFrame, models: { [number]: Model } },
	piece: Piece
)
	local def = HouseDecor.item(piece.id)
	if def == nil then
		return
	end
	local old = state.models[piece.u]
	if old then
		old:Destroy()
	end
	local folder = state.interior:FindFirstChild("Dekor")
	if folder == nil then
		folder = Instance.new("Folder")
		folder.Name = "Dekor"
		folder.Parent = state.interior
	end
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local templates = if assets then assets:FindFirstChild(HouseDecor.TEMPLATE_FOLDER) else nil
	local template = if templates then templates:FindFirstChild(def.id) else nil
	local model: Model
	if template and template:IsA("Model") then
		model = template:Clone()
	else
		-- templat belum terpasang: kotak polos supaya tetap bisa dipakai
		model = Instance.new("Model")
		local box = Instance.new("Part")
		box.Name = "Kotak"
		box.Anchored = true
		box.CanCollide = false
		box.Size = Vector3.new(def.w, def.h, def.d)
		box.CFrame = CFrame.new(0, def.h / 2, 0)
		box.Color = Color3.fromRGB(190, 150, 110)
		box.Parent = model
		model.WorldPivot = CFrame.new()
	end
	model.Name = `Dekor_{piece.u}`
	model:SetAttribute(HouseDecor.ATTR_UID, piece.u)
	model:SetAttribute(HouseDecor.ATTR_ID, piece.id)
	local cf = state.origin
		* CFrame.new(piece.x / 2, def.mountY or 0, piece.z / 2)
		* CFrame.Angles(0, piece.r * math.pi / 2, 0)
	model:PivotTo(cf)
	for index, box in HouseDecor.boxes(def) do
		local solid = hiddenPart(
			model,
			`Tabrak{index}`,
			Vector3.new(box[4], box[6], box[5]),
			cf * CFrame.new(box[1], box[3] + box[6] / 2, box[2])
		)
		solid.CanCollide = true
	end
	local pick = hiddenPart(
		model,
		"Pilih",
		Vector3.new(def.w, def.h, def.d),
		cf * CFrame.new(0, def.h / 2, 0)
	)
	pick.CanQuery = true
	if def.seats then
		for index, at in def.seats do
			local seat = Instance.new("Seat")
			seat.Name = `Duduk{index}`
			seat.Anchored = true
			seat.CanCollide = false
			seat.CanQuery = false
			seat.CastShadow = false
			seat.Transparency = 1
			seat.Size = Vector3.new(1.8, 0.4, 1.6)
			seat.CFrame = cf * CFrame.new(at[1], at[2], at[3])
			seat.Parent = model
		end
	end
	model.Parent = folder
	state.models[piece.u] = model
end

local function rebuildAll(player: Player)
	local state = built[player]
	local d = ensure(player)
	if state == nil or d == nil then
		return
	end
	for _, model in state.models do
		model:Destroy()
	end
	table.clear(state.models)
	for _, piece in d.placed do
		buildPiece(state, piece)
	end
end

-- ---------------------------------------------------------------- aksi

-- Pemain harus berdiri di dalam ruang rumahnya sendiri.
local function inside(player: Player): boolean
	local state = built[player]
	local interior, origin = HouseService.interiorOf(player)
	if state == nil or interior == nil or origin == nil or state.interior ~= interior then
		return false
	end
	local character = player.Character
	local root = if character then character.PrimaryPart else nil
	if root == nil then
		return false
	end
	local offset = root.Position - origin.Position
	return Vector3.new(offset.X, 0, offset.Z).Magnitude <= HouseDecor.NEED_INSIDE
		and math.abs(offset.Y) < 30
end

-- Perabot bawaan rumah pemain ini (tidak bisa dipindah): dipakai HouseDecor.fits.
local function fixedFor(player: Player): { HouseDecor.Fixed }
	return HouseFurnish.blocks(HouseFurnish.templateOfHouse(HouseService.houseIdOf(player)))
end

local function findPiece(d: DecorData, uid: any): (Piece?, number)
	for index, piece in d.placed do
		if piece.u == uid then
			return piece, index
		end
	end
	return nil, 0
end

local actions: { [string]: (Player, DecorData, ...any) -> Types.HouseResult } = {}

function actions.buy(player: Player, d: DecorData, id: any)
	local def = if type(id) == "string" then HouseDecor.item(id) else nil
	if def == nil then
		return result(false, "Perabot tidak dikenal.")
	end
	if
		(d.owned[def.id] or 0) >= HouseDecor.MAX_OWNED_EACH
		or totalOwned(d) >= HouseDecor.MAX_OWNED
	then
		return result(false, "Gudang perabotmu sudah penuh.")
	end
	if not EconomyService.trySpend(player, def.price, "decor:buy:" .. def.id) then
		return result(false, "Uangmu belum cukup. Harganya " .. Format.money(def.price) .. ".")
	end
	d.owned[def.id] = (d.owned[def.id] or 0) + 1
	return result(true, def.name .. " dibeli!")
end

function actions.sell(player: Player, d: DecorData, id: any)
	local def = if type(id) == "string" then HouseDecor.item(id) else nil
	if def == nil or available(d, def.id) <= 0 then
		return result(false, "Simpan dulu perabotnya ke gudang, baru bisa dijual.")
	end
	if (d.owned[def.id] or 0) <= (def.starter or 0) then
		return result(false, "Perabot hadiah tidak bisa dijual.")
	end
	local refund = math.floor(def.price * HouseDecor.SELL_REFUND)
	d.owned[def.id] = (d.owned[def.id] or 0) - 1
	if d.owned[def.id] <= 0 then
		d.owned[def.id] = nil
	end
	EconomyService.addMoney(player, refund, "decor:sell:" .. def.id)
	return result(true, def.name .. " terjual " .. Format.money(refund) .. ".")
end

local function parsePose(def: HouseDecor.Def, x: any, z: any, r: any): (number?, number?, number?)
	if not (isNumber(x, 60) and isNumber(z, 60) and isNumber(r, 1000)) then
		return nil, nil, nil
	end
	return HouseDecor.resolve(def, x, z, math.floor(r))
end

function actions.place(player: Player, d: DecorData, id: any, x: any, z: any, r: any)
	local def = if type(id) == "string" then HouseDecor.item(id) else nil
	if def == nil or available(d, def.id) <= 0 then
		return result(false, "Kamu tidak punya perabot itu di gudang.")
	end
	if #d.placed >= HouseDecor.MAX_PLACED then
		return result(false, "Ruangan sudah penuh perabot.")
	end
	local px, pz, pr = parsePose(def, x, z, r)
	if px == nil or pz == nil or pr == nil then
		return result(false, "Posisi tidak valid.")
	end
	local ok, why = HouseDecor.fits(def, px, pz, pr, d.placed, nil, fixedFor(player))
	if not ok then
		return result(false, why or "Tidak muat di sana.")
	end
	local piece: Piece =
		{ id = def.id, x = math.round(px * 2), z = math.round(pz * 2), r = pr, u = d.nextU }
	d.nextU += 1
	table.insert(d.placed, piece)
	local state = built[player]
	if state then
		buildPiece(state, piece)
	end
	return result(true, def.name .. " terpasang.")
end

function actions.move(player: Player, d: DecorData, uid: any, x: any, z: any, r: any)
	local piece = findPiece(d, uid)
	local def = if piece then HouseDecor.item(piece.id) else nil
	if piece == nil or def == nil then
		return result(false, "Perabot tidak ditemukan.")
	end
	local px, pz, pr = parsePose(def, x, z, r)
	if px == nil or pz == nil or pr == nil then
		return result(false, "Posisi tidak valid.")
	end
	local ok, why = HouseDecor.fits(def, px, pz, pr, d.placed, piece.u, fixedFor(player))
	if not ok then
		return result(false, why or "Tidak muat di sana.")
	end
	piece.x, piece.z, piece.r = math.round(px * 2), math.round(pz * 2), pr
	local state = built[player]
	if state then
		buildPiece(state, piece)
	end
	return result(true, "Dipindahkan.")
end

function actions.remove(player: Player, d: DecorData, uid: any)
	local piece, index = findPiece(d, uid)
	if piece == nil then
		return result(false, "Perabot tidak ditemukan.")
	end
	table.remove(d.placed, index)
	local state = built[player]
	local model = if state then state.models[piece.u] else nil
	if model then
		model:Destroy()
		state.models[piece.u] = nil
	end
	return result(true, "Disimpan ke gudang.")
end

local function handle(player: Player, action: any, ...: any): Types.HouseResult
	local now = os.clock()
	local last = lastCall[player]
	if last and now - last < CALL_COOLDOWN then
		return result(false, "Pelan-pelan ya.")
	end
	local handler = if type(action) == "string" then actions[action] else nil
	local d = ensure(player)
	if handler == nil or d == nil then
		return result(false, "Aksi tidak dikenal.")
	end
	if not inside(player) then
		return result(false, "Masuk ke dalam rumahmu dulu untuk menata.")
	end
	lastCall[player] = now
	local ok, value = pcall(handler, player, d, ...)
	if not ok then
		warn(`[HouseDecor] {tostring(action)} error: {tostring(value)}`)
		return result(false, "Terjadi kesalahan, coba lagi nanti.")
	end
	publish(player)
	return value
end

-- ---------------------------------------------------------------- bootstrap

function HouseDecorService.init()
	Net.func(Net.Names.HouseDecor).OnServerInvoke = handle :: any
end

function HouseDecorService.start()
	HouseService.InteriorBuilt:Connect(function(player: Player, interior: Model, origin: CFrame)
		if player.Parent == nil then
			return
		end
		built[player] = { interior = interior, origin = origin, models = {} }
		-- Rumah sudah berperabot: perabot lama yang bertabrakan dengan perabot bawaan dikembalikan ke gudang.
		local d = ensure(player)
		if d then
			local fixed = fixedFor(player)
			local kept: { Piece } = {}
			for _, piece in d.placed do
				local def = HouseDecor.item(piece.id)
				if
					def and HouseDecor.fits(def, piece.x / 2, piece.z / 2, piece.r, {}, nil, fixed)
				then
					table.insert(kept, piece)
				end
			end
			if #kept < #d.placed then
				d.placed = kept
				Net.event(Net.Names.Notify):FireClient(
					player,
					"Rumah ini sudah berperabot lengkap. Perabot yang bertabrakan dikembalikan ke gudang."
				)
			end
		end
		rebuildAll(player)
		publish(player)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		built[player] = nil
		lastCall[player] = nil
	end)
end

return HouseDecorService
