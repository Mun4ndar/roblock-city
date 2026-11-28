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
	-- pekerjaan lain
	sopir = { shirt = "rbxassetid://112267876783526", pants = "rbxassetid://105264195078793" },
	pilot = { shirt = "rbxassetid://81067117992556", pants = "rbxassetid://135587474374984" },
	petani = { shirt = "rbxassetid://117127197298807", pants = "rbxassetid://91079786641724" },
	ojol = { shirt = "rbxassetid://92633711449848", pants = "rbxassetid://81914298784314" },
	angkot = { shirt = "rbxassetid://74461088830923", pants = "rbxassetid://88660543087538" },
	-- kostum gratis (FashionConfig), dipakai saat tidak bekerja
	jaket_warga_baru = {
		shirt = "rbxassetid://99336164397628",
		pants = "rbxassetid://97273273405475",
	},
	baju_merdeka = { shirt = "rbxassetid://134309827219310", pants = "rbxassetid://73163362396429" },
	baju_lebaran = {
		shirt = "rbxassetid://135945609360631",
		pants = "rbxassetid://114434195524813",
	},
	baju_natal = { shirt = "rbxassetid://117308598422347", pants = "rbxassetid://102179895023134" },
	baju_pesta = { shirt = "rbxassetid://87671950880982", pants = "rbxassetid://135838165736796" },
}

return UniformClothing
