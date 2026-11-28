--!strict
-- LocStrings.Pakaian: nama pakaian Toko Baju yang dibeli dengan uang game (FashionConfig.OUTFITS).

local exact: { [string]: string } = {
	["Kaos Garis Santai"] = "Casual Striped Tee",
	["Seragam SD"] = "Elementary School Uniform",
	["Seragam SMP"] = "Junior High Uniform",
	["Seragam Pramuka"] = "Scout Uniform",
	["Jersey Garuda"] = "Garuda Jersey",
	["Batik Kawung"] = "Kawung Batik",
	["Batik Parang"] = "Parang Batik",
	["Baju Koko dan Sarung"] = "Koko Shirt and Sarong",
	["Batik Mega Mendung"] = "Mega Mendung Batik",
	["Kebaya Merah"] = "Red Kebaya",
	["Kebaya Tosca"] = "Teal Kebaya",
	["Jas Pesta"] = "Party Suit",
}

local patterns: { { string } } = {}

return { exact = exact, patterns = patterns }
