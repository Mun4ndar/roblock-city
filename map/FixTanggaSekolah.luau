--[[
	ROBLOCK CITY: lubang tangga lantai atas Gedung Sekolah.
	Lantai visual lantai atas ("Lantai", tidak bertabrakan) menutupi lubang tangga, jadi kepala pemain
	tampak menembus lantai saat naik. Skrip ini memecahnya menjadi tiga bagian yang menyisakan lubang
	x -191..-175, z -66..-45 (ruang kepala di atas tangga 9,5 stud sampai plafon).

	Pakai (Studio, mode Edit): require(game.ServerStorage.MapBuilders.FixTanggaSekolah)()
	Aman dijalankan ulang (tidak berbuat apa-apa bila sudah diperbaiki).
]]

return function()
	local bangunan =
		workspace.Map.BangunanBlender.GedungSekolah.Interior.LantaiAtas:FindFirstChild("Bangunan")
	if bangunan == nil then
		return false
	end
	local floor: BasePart? = nil
	for _, c in bangunan:GetChildren() do
		if
			c:IsA("BasePart")
			and c.Name == "Lantai"
			and math.abs(c.Position.X + 183) < 0.1
			and c.Size.X > 20
		then
			floor = c
		end
	end
	if floor == nil then
		return false
	end
	local y, th = floor.Position.Y, floor.Size.Y
	for _, spec in { { "LantaiBarat", -192.625 }, { "LantaiTimur", -173.375 } } do
		local part = floor:Clone()
		part.Name = spec[1]
		part.Size = Vector3.new(3.25, th, 32.5)
		part.Position = Vector3.new(spec[2], y, -61.2)
		part.Parent = bangunan
	end
	floor.Name = "LantaiUtaraTangga"
	floor.Size = Vector3.new(16, th, 11.45)
	floor.Position = Vector3.new(-183, y, -71.725)
	return true
end
