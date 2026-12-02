--[[
	ROBLOCK CITY — Dealer Mobil dua stand (12 kendaraan pajangan, tidak ada yang meluber ke jalan).
	Pakai (Studio, mode Edit): tempel isi berkas ini di command bar / execute_luau. Aman dijalankan ulang.

	Stand 1 = kanopi lama (x -77..-55), Stand 2 = kanopi baru di sisi jalan (x -55..-36.6), keduanya di dalam Lot.
	VehicleService menaruh pajangan menurut atribut Order slot = urutan VehicleConfig.LIST:
	  Stand 1 (dekat showroom): 4 Pajera, 5 Lanser X, 6 Elegan, 7 Innofa, 8 Lanser IX, 12 Serfi (mobil panjang)
	  Stand 2 (dekat jalan)   : 1 motor, 2 Jaz, 3 Sivik, 9 Briyo, 10 Afansa, 11 Sienti (mobil pendek)
	Spanduk dan LED kanopi lama dipindah ke tepi Stand 2 supaya tetap menghadap jalan.
]]

local CollectionService = game:GetService("CollectionService")

local dealer = workspace.Map.Dealer
local slots = dealer.DisplaySlots
local canopy = dealer.Canopy

local ROW1_X, ROW2_X = -66, -45.8
local Z0, STEP = 247.5, 11
local ROW1 = { 4, 5, 6, 7, 8, 12 }
local ROW2 = { 1, 2, 3, 9, 10, 11 }
local SHIFT = ROW2_X - ROW1_X

local template = slots.Slot1
local function slot(order: number): BasePart
	local s = slots:FindFirstChild("Slot" .. order)
	if s == nil then
		s = template:Clone()
		s.Name = "Slot" .. order
		s.Parent = slots
	end
	s:SetAttribute("Order", order)
	if not CollectionService:HasTag(s, "VehicleDisplaySlot") then
		CollectionService:AddTag(s, "VehicleDisplaySlot")
	end
	return s :: BasePart
end

local function place(orders: { number }, x: number, length: number)
	for i, order in orders do
		local s = slot(order)
		local delta = Vector3.new(x, s.Position.Y, Z0 + (i - 1) * STEP) - s.Position
		-- bingkai slot (4 Part "Rim"): dua sisi panjang ikut memanjang/memendek, dua ujung ikut bergeser
		for _, d in s:GetDescendants() do
			if d:IsA("BasePart") then
				local rel = s.CFrame:ToObjectSpace(d.CFrame)
				local z = rel.Position.Z
				if math.abs(z) > 1 then
					z = math.sign(z) * (length / 2 - 0.1)
				else
					d.Size = Vector3.new(length, d.Size.Y, d.Size.Z)
				end
				d.CFrame = (s.CFrame + delta)
					* CFrame.new(rel.Position.X, rel.Position.Y, z)
					* rel.Rotation
			end
		end
		s.Size = Vector3.new(s.Size.X, s.Size.Y, length)
		s.CFrame = s.CFrame + delta
	end
end
place(ROW1, ROW1_X, 18)
place(ROW2, ROW2_X, 16)

-- Stand 2: atap, lis, lampu sorot, dan tiang (salinan kanopi lama, lebih ramping dan lebih pendek supaya
-- tidak menabrak totem iklan di kedua sudut lahan)
local stand2 = dealer:FindFirstChild("Canopy2")
if stand2 then
	stand2:Destroy()
end
stand2 = Instance.new("Folder")
stand2.Name = "Canopy2"
for _, p in canopy:GetChildren() do
	if not p:IsA("BasePart") then
		continue
	end
	if p.Name == "CanopyRoof" or p.Name == "CanopyTrim" then
		local c = p:Clone()
		local grow = if p.Name == "CanopyTrim" then 0.4 else 0
		c.Size = Vector3.new(18.4 + grow, p.Size.Y, 63 + grow)
		c.Position = Vector3.new(ROW2_X, p.Position.Y, 275)
		c.Parent = stand2
	elseif string.sub(p.Name, 1, 4) == "Spot" then
		local c = p:Clone()
		c.Position = p.Position + Vector3.new(SHIFT, 0, 0)
		c.Parent = stand2
	elseif p.Name == "Post" then
		local c = p:Clone()
		local z = math.clamp(p.Position.Z, 245.5, 304.5)
		c.Position = Vector3.new(-37.2, p.Position.Y, z)
		c.Parent = stand2
	end
end
stand2.Parent = dealer

-- spanduk + LED kanopi lama pindah ke tepi jalan Stand 2 (sekali saja)
if canopy:GetAttribute("BannerPindah") ~= true then
	for _, p in canopy:GetChildren() do
		if
			p:IsA("BasePart") and (p.Name == "Banner" or string.sub(p.Name, 1, 9) == "LedKanopi")
		then
			local dx = -36.4 - canopy.Banner.Position.X
			if p.Name ~= "Banner" then
				dx = -36.9 - p.Position.X
			end
			p.Position = p.Position + Vector3.new(dx, 0, 0)
			if p.Name == "Banner" then
				p.Size = Vector3.new(p.Size.X, p.Size.Y, 63)
			end
		end
	end
	canopy:SetAttribute("BannerPindah", true)
end

return "Dealer dua stand: " .. #slots:GetChildren() .. " slot"
