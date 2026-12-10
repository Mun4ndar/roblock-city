--!strict
-- LocStrings.PenjagaTempat: NPC interior kota dan Kompleks (PlaceNpcService, Shared.PlaceNpcConfig).
-- Teks peran dan sapaan diambil langsung dari PlaceNpcConfig supaya satu sumber.

local Config = require(script.Parent.Parent:WaitForChild("PlaceNpcConfig"))

local exact: { [string]: string } = {
	["Sapa"] = "Greet",
}

for _, role in Config.ROLES do
	exact[role.title[1]] = role.title[2]
	for _, line in role.lines do
		exact[line[1]] = line[2]
	end
end

local patterns: { { string } } = {
	{ "Pak {}", "Mr. {}" },
	{ "Bu {}", "Ms. {}" },
	{ "Nenek {}", "Grandma {}" },
	{ "Mbak {}", "{}" },
	{ "Mas {}", "{}" },
	{ "Bang {}", "{}" },
	{ "Kak {}", "{}" },
}

return { exact = exact, patterns = patterns }
