--[[
	ROBLOCK CITY: interior sekolah tidak lagi putih silau di HP.
	Dinding krem hampir putih, lantai marmer terang, dan lampu Neon di bawah matahari Brightness 3 (HP grafik
	rendah tidak menggambar bayangan, jadi matahari menembus ke dalam) membuat ruangan tampak terbakar.
	Skrip ini meredupkan warna permukaan terang, mematikan Neon lampu, dan membuat papan ikut cahaya ruangan.
	Peredupan cahaya saat pemain di dalam diatur di client (SchoolController + DayNightController).

	Aman dijalankan ulang (atribut RedupSekolah). Pakai: require(ServerStorage.MapBuilders.FixSilauSekolah)()
]]

local Workspace = game:GetService("Workspace")

local MARK = "RedupSekolah"
local FACTOR = 0.82 -- warna permukaan terang dikalikan ini
local FLOOR_FACTOR = 0.7 -- lantai paling banyak memantulkan cahaya
local LIGHT_ABOVE = 200 / 255

return function()
	local map = Workspace:FindFirstChild("Map")
	local blender = map and map:FindFirstChild("BangunanBlender")
	local school = blender and blender:FindFirstChild("GedungSekolah")
	local interior = school and school:FindFirstChild("Interior")
	assert(interior, "Workspace.Map.BangunanBlender.GedungSekolah.Interior tidak ada")

	local count = 0
	for _, d in interior:GetDescendants() do
		if d:IsA("SurfaceGui") then
			d.LightInfluence = 1
		elseif d:IsA("BasePart") and d:GetAttribute(MARK) == nil and d.Transparency < 1 then
			local c = d.Color
			d:SetAttribute("WarnaAsli", c) -- untuk mengembalikan bila perlu
			if d.Material == Enum.Material.Neon and d.Name == "Lampu" then
				d.Material = Enum.Material.SmoothPlastic
				d.Color = Color3.fromRGB(214, 202, 170)
			elseif math.max(c.R, c.G, c.B) > LIGHT_ABOVE then
				local k = if d.Material == Enum.Material.Marble then FLOOR_FACTOR else FACTOR
				d.Color = Color3.new(c.R * k, c.G * k, c.B * k)
			else
				continue
			end
			d:SetAttribute(MARK, true)
			count += 1
		end
	end
	return count
end
