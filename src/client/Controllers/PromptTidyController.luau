--!strict
--[[
	PromptTidyController: setelah pemain menekan E (atau tombol prompt) pada ProximityPrompt MANAPUN,
	prompt itu langsung disembunyikan di client supaya tidak terus menempel di layar (di belakang menu,
	saat memancing, dll). Prompt muncul lagi bila pemain bergerak REAPPEAR_DISTANCE stud dari tempat
	menekannya, atau saat fitur memanggil releaseAll() (mis. memancing selesai/ikan lepas).
	Satu prompt dapat memilih keluar dengan atribut "KeepPrompt" = true.
]]

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ProximityPromptService = game:GetService("ProximityPromptService")
local UserInputService = game:GetService("UserInputService")

local PromptTidyController = {}

local TOUCH_LIFT = 40 -- piksel prompt digeser naik di HP
local HOTBAR_CLEAR = 330 -- piksel dari bawah layar yang dipakai hotbar + tinggi setengah tombol prompt

local REAPPEAR_DISTANCE = 6
local NEIGHBOUR_RADIUS = 10 -- stud: prompt sejenis sedekat ini ikut disembunyikan
local MIN_HIDDEN_SECONDS = 0.6
local CHECK_INTERVAL = 0.2

local player = Players.LocalPlayer

type Hidden = { origin: Vector3?, since: number }
local hidden: { [ProximityPrompt]: Hidden } = {}

local function rootPosition(): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root.Position
	end
	return nil
end

local function restore(prompt: ProximityPrompt)
	hidden[prompt] = nil
	local parent = prompt.Parent
	if parent == nil then
		return
	end
	-- kursi kendaraan yang sedang diduduki: biarkan tetap tersembunyi (server yang menyalakannya lagi)
	if (parent:IsA("Seat") or parent:IsA("VehicleSeat")) and parent.Occupant ~= nil then
		return
	end
	prompt.Enabled = true
end

-- Selama pemain duduk (mobil, motor, kursi), prompt yang tadi ditekan tidak dimunculkan lagi:
-- tanpa ini tombol "Kemudikan" muncul kembali begitu mobil melaju 6 stud.
local function isSeated(): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.SeatPart ~= nil
end

-- Sembunyikan satu prompt sampai pemain bergerak menjauh.
local function hideOne(prompt: ProximityPrompt, origin: Vector3?, since: number)
	if hidden[prompt] ~= nil then
		return
	end
	hidden[prompt] = { origin = origin, since = since }
	prompt.Enabled = false
	prompt.Destroying:Once(function()
		hidden[prompt] = nil
	end)
end

-- Prompt sejenis (teks aksi sama) yang berdekatan, mis. deretan "Lihat & beli" di rak toko, ikut
-- disembunyikan supaya setelah memilih satu, tombol item di sebelahnya tidak langsung muncul.
local function hideWithNeighbours(prompt: ProximityPrompt)
	local origin, since = rootPosition(), os.clock()
	hideOne(prompt, origin, since)
	local part = prompt.Parent
	if part == nil or not part:IsA("BasePart") then
		return
	end
	for _, near in Workspace:GetPartBoundsInRadius(part.Position, NEIGHBOUR_RADIUS) do
		for _, child in near:GetChildren() do
			if
				child:IsA("ProximityPrompt")
				and child ~= prompt
				and child.Enabled
				and child.ActionText == prompt.ActionText
				and child:GetAttribute("KeepPrompt") ~= true
			then
				hideOne(child, origin, since)
			end
		end
	end
end

function PromptTidyController.releaseAll()
	local list = {}
	for prompt in hidden do
		table.insert(list, prompt)
	end
	for _, prompt in list do
		restore(prompt)
	end
end

function PromptTidyController.start()
	-- Tombol prompt digambar di atas peta kecil (DisplayOrder 1) supaya tidak tertutup dan tetap bisa
	-- ditekan saat posisinya jatuh di pojok kanan bawah; menu lain (4 ke atas) tetap di atasnya.
	task.spawn(function()
		local playerGui = player:WaitForChild("PlayerGui")
		local function raise(child: Instance)
			if child.Name == "ProximityPrompts" and child:IsA("ScreenGui") then
				child.DisplayOrder = 2
			end
		end
		for _, child in playerGui:GetChildren() do
			raise(child)
		end
		playerGui.ChildAdded:Connect(raise)
	end)

	-- Di HP hotbar Roblox ada di bawah tengah layar dan menutupi tombol prompt yang muncul rendah
	-- (mis. "Masuk" di pintu rumah): prompt digeser naik supaya tetap terlihat dan bisa ditekan.
	if UserInputService.TouchEnabled then
		ProximityPromptService.PromptShown:Connect(function(prompt: ProximityPrompt)
			-- UIOffset.Y POSITIF = naik (nilai negatif justru menurunkan tombol ke arah hotbar)
			if prompt.UIOffset.Y <= 0 then
				prompt.UIOffset = Vector2.new(0, TOUCH_LIFT)
			end
			-- Benda yang rendah di layar (kursi mobil, barang di lantai) membuat tombolnya tetap jatuh di
			-- atas hotbar, sehingga ketukan malah memakai barang. Selama tombol tampil, naikkan sampai
			-- seluruh tombol berada di atas hotbar.
			local parent = prompt.Parent
			local camera = Workspace.CurrentCamera
			if camera == nil or parent == nil then
				return
			end
			task.spawn(function()
				local shown = true
				local hiddenConn = prompt.PromptHidden:Once(function()
					shown = false
				end)
				while shown and prompt.Parent == parent do
					local position: Vector3? = nil
					if parent:IsA("BasePart") then
						position = parent.Position
					elseif parent:IsA("Attachment") then
						position = parent.WorldPosition
					end
					if position then
						local screen = camera:WorldToViewportPoint(position)
						local limit = camera.ViewportSize.Y - HOTBAR_CLEAR
						-- UIOffset dihitung dalam titik layar (di HP 1 titik = 2-3 piksel), jadi selisih piksel dibagi 2
						local lift = math.clamp((screen.Y - limit) / 2, TOUCH_LIFT, 220)
						if math.abs(prompt.UIOffset.Y - lift) > 4 then
							prompt.UIOffset = Vector2.new(0, lift)
						end
					end
					task.wait(0.1)
				end
				hiddenConn:Disconnect()
			end)
		end)
	end

	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
		if prompt:GetAttribute("KeepPrompt") == true or hidden[prompt] ~= nil then
			return
		end
		hideWithNeighbours(prompt)
	end)

	task.spawn(function()
		while true do
			task.wait(CHECK_INTERVAL)
			local here = rootPosition()
			local now = os.clock()
			local seated = isSeated()
			for prompt, info in hidden do
				if prompt.Parent == nil then
					hidden[prompt] = nil
				elseif now - info.since >= MIN_HIDDEN_SECONDS then
					local moved = here == nil
						or info.origin == nil
						or (here - info.origin).Magnitude >= REAPPEAR_DISTANCE
					if moved and not seated then
						restore(prompt)
					end
				end
			end
		end
	end)
end

return PromptTidyController
