--!strict
-- Toko Kulit: warna kulit karakter (kepala + lengan). Warna alami gratis untuk semua
-- pemain; warna spesial dibeli dengan Robux di Konter Kulit ROBLOCK STORE (produk di
-- ShopConfig.PRODUCTS, field `skin`). Kepemilikan dan pilihan aktif disimpan di
-- PlayerData.skins; dikirim ke client lewat atribut Player "Skins" (JSON).
-- Menambah skin = menambah entri di SKINS (plus entri produk untuk yang berbayar).

local SkinConfig = {}

export type Skin = {
	id: string,
	name: string,
	icon: string,
	color: Color3,
	price: number, -- 0 = gratis
	productKey: string?, -- kunci produk Robux di ShopConfig (skin berbayar)
}

-- Keadaan yang dikirim ke client (atribut Player "Skins", JSON).
export type SkinView = { owned: { [string]: boolean }, active: string }

SkinConfig.ATTR_PLAYER = "Skins"
SkinConfig.ATTR_PROMPT = "SkinShop" -- atribut ProximityPrompt konter kulit

local rgb = Color3.fromRGB

SkinConfig.SKINS = {
	-- warna alami, gratis
	{ id = "sawo", name = "Sawo Matang", icon = "🤎", price = 0, color = rgb(168, 116, 76) },
	{ id = "cokelat", name = "Cokelat", icon = "🟤", price = 0, color = rgb(120, 80, 52) },
	{ id = "langsat", name = "Langsat", icon = "🟠", price = 0, color = rgb(200, 150, 104) },
	{
		id = "kuning_langsat",
		name = "Kuning Langsat",
		icon = "🟡",
		price = 0,
		color = rgb(224, 172, 120),
	},
	{
		id = "sawo_cerah",
		name = "Sawo Cerah",
		icon = "🍂",
		price = 0,
		color = rgb(240, 190, 140),
	},
	{ id = "porselen", name = "Porselen", icon = "⚪", price = 0, color = rgb(255, 214, 170) },
	-- warna spesial, Robux (produk ShopConfig, key = "skin_<id>")
	{
		id = "emas",
		name = "Kulit Emas",
		icon = "✨",
		price = 99,
		productKey = "skin_emas",
		color = rgb(255, 214, 80),
	},
	{
		id = "neon",
		name = "Kulit Neon",
		icon = "🩵",
		price = 79,
		productKey = "skin_neon",
		color = rgb(120, 235, 255),
	},
	{
		id = "zombie",
		name = "Kulit Zombie",
		icon = "🧟",
		price = 79,
		productKey = "skin_zombie",
		color = rgb(110, 200, 90),
	},
	{
		id = "perak",
		name = "Kulit Perak",
		icon = "🪙",
		price = 59,
		productKey = "skin_perak",
		color = rgb(200, 205, 215),
	},
	{
		id = "ungu",
		name = "Kulit Ungu",
		icon = "🟣",
		price = 79,
		productKey = "skin_ungu",
		color = rgb(170, 100, 255),
	},
	{
		id = "lava",
		name = "Kulit Lava",
		icon = "🌋",
		price = 129,
		productKey = "skin_lava",
		color = rgb(255, 90, 40),
	},
} :: { Skin }

local byId: { [string]: Skin } = {}
local byProductKey: { [string]: Skin } = {}
for _, skin in SkinConfig.SKINS do
	byId[skin.id] = skin
	if skin.productKey then
		byProductKey[skin.productKey] = skin
	end
end

function SkinConfig.get(id: any): Skin?
	return if type(id) == "string" then byId[id] else nil
end

function SkinConfig.getByProductKey(key: any): Skin?
	return if type(key) == "string" then byProductKey[key] else nil
end

return table.freeze(SkinConfig)
