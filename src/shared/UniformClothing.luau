--!strict
-- UniformClothing: Classic Shirt + Pants (templat 585x559) untuk seragam pekerjaan.
-- Gambar dibuat di Blender (tools/seragam/buat_seragam.py), diunggah sebagai Decal; id di bawah adalah id GAMBAR (Decal.Texture), bukan id Decal.
-- UniformService memasangnya di avatar saat pemain bekerja dan mengembalikan pakaian asli saat selesai.

export type Clothing = { shirt: string, pants: string }

local UniformClothing: { [string]: Clothing } = {
	kurir = { shirt = "rbxassetid://80239709663006", pants = "rbxassetid://126614008432266" },
	mekanik = { shirt = "rbxassetid://128386831188269", pants = "rbxassetid://77363307980669" },
	polisi = { shirt = "rbxassetid://76513199698230", pants = "rbxassetid://129216092498957" },
	pemadam = { shirt = "rbxassetid://138886828401526", pants = "rbxassetid://92500830250003" },
	dokter = { shirt = "rbxassetid://93041171139310", pants = "rbxassetid://76188470812684" },
}

return UniformClothing
