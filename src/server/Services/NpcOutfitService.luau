--!strict
-- NpcOutfitService: pakaian NPC senada dengan pemain (Classic Shirt/Pants dari Blender, Shared.UniformClothing).
-- Semua NPC dibuat dengan warna polos per bagian tubuh; service ini memasang Shirt/Pants sesuai peran/jabatan
-- (seragam kerja, batik, kebaya, koko, seragam sekolah) dan mengganti topi kotak lama dengan kasket bulat.
-- Peran dibaca dari atribut model "Jabatan" (diisi builder tiap service), atribut "Peran" (masjid), atau nama model.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local UniformClothing =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UniformClothing"))

local NpcOutfitService = {}

local rgb = Color3.fromRGB

-- ---------------------------------------------------------------- aturan peran -> pakaian
-- Kunci = isi atribut Jabatan / Peran (huruf kecil). Nilai = kunci UniformClothing.
local BY_TITLE: { [string]: string } = {
	-- Balai Kota, hotel, resor
	["resepsionis"] = "batik_parang",
	["petugas loket 1"] = "batik_kawung",
	["petugas loket 2"] = "kebaya_merah",
	["walikota"] = "jas_pesta",
	["sekretaris"] = "kebaya_tosca",
	["petugas pelayanan"] = "batik_mega",
	["kurir dokumen"] = "kurir",
	["concierge"] = "jas_pesta",
	["bellboy"] = "jas_pesta",
	["pelayan"] = "seragam_smp",
	["bartender"] = "jas_pesta",
	["housekeeping"] = "kaos_garis",
	["barista"] = "kaos_garis",
	-- sekolah
	["murid"] = "seragam_sd",
	["guru"] = "batik_kawung",
	["kepala sekolah"] = "batik_parang",
	["satpam"] = "polisi",
	-- masjid
	["imam"] = "baju_koko",
	["muazin"] = "baju_koko",
	["marbot"] = "baju_koko",
	["jamaah"] = "baju_koko",
	-- kemah
	["warung kemah"] = "kaos_garis",
	["gitaris kemah"] = "kaos_garis",
	["pembeli"] = "kaos_garis",
}

-- Nama model (tanpa atribut): NPC bernama tetap.
local BY_NAME: { [string]: string } = {
	KasirToko = "kaos_garis",
	PetugasRegistrasi = "seragam_pramuka",
	Apoteker = "dokter",
	PakBudi = "batik_kawung",
	BuSari = "kebaya_merah",
	Dimas = "seragam_smp",
	NenekIjah = "kebaya_tosca",
	MasJoko = "petani",
	KakRina = "kaos_garis",
	PakUmar = "baju_koko",
	Lala = "seragam_sd",
	BangTogar = "kaos_garis",
	KakYusuf = "kaos_garis",
	BuAni = "kebaya_merah",
	OmHendra = "batik_parang",
	Tia = "seragam_smp",
	PakMade = "batik_mega",
	Sinta = "kebaya_tosca",
	MangUjang = "petani",
	Petani = "petani",
	Mekanik = "mekanik",
	PenjagaSPBU = "mekanik",
	PenjagaLapak = "kaos_garis",
	PelayanKafe = "kaos_garis",
	PenjualEsKrim = "kaos_garis",
	PemainVoliRafi = "jersey_garuda",
	PemainVoliNadia = "jersey_garuda",
	Bayu = "kaos_garis",
	Sari = "kaos_garis",
	Dinda = "kaos_garis",
	Raka = "seragam_smp",
	["Kak Dewi"] = "kaos_garis",
	Kiper = "jersey_garuda",
	Penyerang = "jersey_garuda",
	Penembak = "jersey_garuda",
	PengambilBola = "jersey_garuda",
}

-- Bagian tubuh yang hanya diberi kemeja (celana pendek/pakaian renang tetap warna aslinya).
local SHIRT_ONLY: { [string]: boolean } = {
	PemainVoliRafi = true,
	PemainVoliNadia = true,
	PenjualEsKrim = true,
}

local PREFIX_SKIP = { "Penjual" } -- pedagang pasar malam: tampilan tradisional buatan sendiri dipertahankan

local function titleOf(model: Model): string?
	local jabatan = model:GetAttribute("Jabatan")
	if type(jabatan) == "string" and jabatan ~= "" then
		return jabatan:lower()
	end
	local peran = model:GetAttribute("Peran")
	if type(peran) == "string" and peran ~= "" then
		return peran:lower()
	end
	return nil
end

local function resolve(model: Model): string?
	local title = titleOf(model)
	if title then
		for _, prefix in PREFIX_SKIP do
			if title:sub(1, #prefix:lower()) == prefix:lower() then
				return nil
			end
		end
		local key = BY_TITLE[title]
		if key then
			-- jamaah/guru perempuan: kebaya
			if
				(title == "jamaah" or title == "guru")
				and (
					model:GetAttribute("Kelamin") == "P"
					or model.Name:match("^Bu") ~= nil
					or model.Name == "KakNurul"
				)
			then
				return "kebaya_tosca"
			end
			return key
		end
	end
	local named = BY_NAME[model.Name]
	if named then
		return named
	end
	return nil
end

-- ---------------------------------------------------------------- topi bulat
local function roundPart(
	model: Model,
	head: BasePart,
	name: string,
	shape: Enum.PartType,
	size: Vector3,
	offset: CFrame,
	color: Color3
)
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = shape
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.Fabric
	part.Massless = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.CFrame = head.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = head
	weld.Part1 = part
	weld.Parent = part
	part.Parent = model
	return part
end

-- Kasket: kubah bulat + lidah pipih (pengganti topi balok lama).
local function buildCap(model: Model, head: BasePart, color: Color3, band: Color3?)
	local w = math.clamp(math.max(head.Size.X, head.Size.Z), 0.9, 2.2)
	local top = head.Size.Y / 2
	roundPart(
		model,
		head,
		"KasketKubah",
		Enum.PartType.Ball,
		Vector3.new(w * 1.08, w * 0.82, w * 1.08),
		CFrame.new(0, top - 0.14, 0.02),
		color
	)
	local brim = roundPart(
		model,
		head,
		"KasketLidah",
		Enum.PartType.Cylinder,
		Vector3.new(0.07, w * 0.78, w * 0.78),
		CFrame.new(0, top - 0.12, -w * 0.5) * CFrame.Angles(0, 0, math.rad(90)),
		band or color
	)
	brim.Material = Enum.Material.SmoothPlastic
	roundPart(
		model,
		head,
		"KasketKancing",
		Enum.PartType.Ball,
		Vector3.new(0.14, 0.14, 0.14),
		CFrame.new(0, top + 0.26, 0.02),
		band or color
	)
end

local OLD_HAT_PARTS = { "Topi", "TopiLidah", "TopiPutih", "TopiPita" }

local function replaceBoxHat(model: Model, head: BasePart)
	local main = model:FindFirstChild("Topi") or model:FindFirstChild("TopiPutih")
	if main == nil or not main:IsA("BasePart") then
		return
	end
	local color = main.Color
	local pita = model:FindFirstChild("TopiPita")
	local band = if pita and pita:IsA("BasePart") then pita.Color else nil
	for _, name in OLD_HAT_PARTS do
		local old = model:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	buildCap(model, head, color, band)
end

-- ---------------------------------------------------------------- pasang
local function skinOf(model: Model): Color3
	local head = model:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		return head.Color
	end
	return rgb(224, 172, 120)
end

local function apply(model: Model, key: string)
	local clothing = UniformClothing[key]
	if clothing == nil then
		return
	end
	local shirtOnly = SHIRT_ONLY[model.Name] == true
	local skin = skinOf(model)
	for _, d in model:GetChildren() do
		if d:IsA("Shirt") or d:IsA("Pants") or d:IsA("ShirtGraphic") then
			d:Destroy()
		end
	end
	local shirt = Instance.new("Shirt")
	shirt.Name = "SeragamBaju"
	shirt.ShirtTemplate = clothing.shirt
	shirt.Parent = model
	if not shirtOnly then
		local pants = Instance.new("Pants")
		pants.Name = "SeragamCelana"
		pants.PantsTemplate = clothing.pants
		pants.Parent = model
	end
	-- warna dasar anggota badan = kulit supaya tekstur kain terlihat benar (bukan tertimpa warna baju lama)
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			local n = part.Name
			local isArm = n:match("Arm$") ~= nil or n:match("Hand$") ~= nil
			local isLeg = n:match("Leg$") ~= nil
			local isTorso = n:match("Torso$") ~= nil
			if isArm or isTorso or (isLeg and not shirtOnly) then
				part.Color = skin
			end
		end
	end
	model:SetAttribute("Seragam", key)
	local head = model:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		replaceBoxHat(model, head)
	end
end

local function consider(model: Instance)
	if not model:IsA("Model") or model:GetAttribute("Seragam") ~= nil then
		return
	end
	if model:FindFirstChildOfClass("Humanoid") == nil or Players:GetPlayerFromCharacter(model) then
		return
	end
	if model:GetAttribute("TanpaSeragam") == true then
		return
	end
	local key = resolve(model)
	if key == nil then
		-- tetap ganti topi balok walau tidak ada seragam
		local head = model:FindFirstChild("Head")
		if head and head:IsA("BasePart") then
			replaceBoxHat(model, head)
		end
		return
	end
	apply(model, key)
end

function NpcOutfitService.init() end

function NpcOutfitService.start()
	local function scan(root: Instance)
		for _, d in root:GetDescendants() do
			if d:IsA("Humanoid") and d.Parent then
				consider(d.Parent)
			end
		end
	end
	scan(Workspace)
	Workspace.DescendantAdded:Connect(function(d)
		if d:IsA("Humanoid") then
			-- builder masih mengisi atribut dan warna: tunggu sebentar lalu pasang
			task.delay(0.5, function()
				if d.Parent then
					consider(d.Parent)
				end
			end)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(30)
			scan(Workspace)
		end
	end)
	local _ = CollectionService
end

return NpcOutfitService
