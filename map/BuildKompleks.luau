--!strict
-- BuildKompleks: lihat map/BuildKompleks.luau di disk (salinan Studio)
local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

local M = Enum.Material
local rgb = Color3.fromRGB

export type Look = { Color3 | Enum.Material | number }
export type Spec = {
	template: string,
	name: string,
	origin: Vector3,
	yaw: number,
	bboxCenter: Vector3,
	look: { [string]: Look },
	prompts: { [string]: { [string]: any } }?,
	tag: string?,
}

local function tagName(s: string): string
	return (s:gsub("~", " "))
end

local function pad(parent: Instance, cx: number, cz: number, w: number, d: number, color: Color3, mat: Enum.Material, name: string)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = Vector3.new(w, 1, d)
	p.Position = Vector3.new(cx, 0.5, cz)
	p.Color = color
	p.Material = mat
	p.TopSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function marker(parent: Instance, name: string, cf: CFrame, size: Vector3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.CastShadow = false
	p.Size = size
	p.CFrame = cf
	p.Parent = parent
	return p
end

local FACE = {
	f = Enum.NormalId.Front,
	b = Enum.NormalId.Back,
	r = Enum.NormalId.Right,
	l = Enum.NormalId.Left,
}

local function install(spec: Spec, root: Instance): (Model?, { [string]: number }?)
	local raw = ServerStorage:FindFirstChild("AsetKompleks") and ServerStorage.AsetKompleks:FindFirstChild(spec.template)
	if raw == nil then
		warn("[BuildKompleks] ServerStorage.AsetKompleks." .. spec.template .. " tidak ada")
		return nil
	end
	local mn, mx = Vector3.new(math.huge, math.huge, math.huge), Vector3.new(-math.huge, -math.huge, -math.huge)
	for _, p in raw:GetDescendants() do
		if p:IsA("MeshPart") then
			mn = mn:Min(p.Position - p.Size / 2)
			mx = mx:Max(p.Position + p.Size / 2)
		end
	end
	local rawCenter = (mn + mx) / 2
	local bc = spec.bboxCenter
	local wantLocal = Vector3.new(bc.X, bc.Z, -bc.Y)
	local frame = CFrame.new(spec.origin) * CFrame.Angles(0, spec.yaw, 0)
	local flip = CFrame.Angles(0, math.pi, 0)

	local old = root:FindFirstChild(spec.name)
	if old then
		old:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = spec.name
	local vis = Instance.new("Folder")
	vis.Name = "Visual"
	vis.Parent = model
	local col = Instance.new("Folder")
	col.Name = "Tabrakan"
	col.Parent = model
	local aux = Instance.new("Folder")
	aux.Name = "Isi"
	aux.Parent = model
	local counts = { visual = 0, collide = 0, lamp = 0, sign = 0, prompt = 0, slot = 0, npc = 0 }
	local manekin: { Part } = {}

	for _, p in raw:GetDescendants() do
		if not p:IsA("MeshPart") then
			continue
		end
		local rel = flip * CFrame.new(p.Position - rawCenter) * p.CFrame.Rotation
		local cf = frame * CFrame.new(wantLocal) * rel
		local n = p.Name
		local kind = n:match("^(%u)_")
		if kind then
			cf = frame * CFrame.new(wantLocal + flip:VectorToWorldSpace(p.Position - rawCenter))
		end
		if kind == "K" then
			local c = marker(col, "K", cf, p.Size)
			c.CanCollide = true
			c.CanQuery = true
			counts.collide += 1
		elseif kind == "L" then
			local pct, range = n:match("^L_(%d+)_(%d+)_")
			local anchor = marker(aux, "Lampu", cf, Vector3.new(0.4, 0.4, 0.4))
			local light = Instance.new("PointLight")
			light.Brightness = (tonumber(pct) or 30) / 600
			light.Range = math.min(tonumber(range) or 20, 14)
			light.Color = rgb(255, 242, 220)
			light.Shadows = false
			light.Parent = anchor
			counts.lamp += 1
		elseif kind == "G" then
			local face, w, h, r, g, b, text = n:match("^G_(%a)_(%d+)_(%d+)_(%d+)_(%d+)_(%d+)_(.+)_%d+$")
			if face then
				local width, height = tonumber(w) / 10, tonumber(h) / 10
				local size = if face == "f" or face == "b" then Vector3.new(width, height, 0.2) else Vector3.new(0.2, height, width)
				local sp = marker(aux, "Papan", cf, size)
				local gui = Instance.new("SurfaceGui")
				gui.Face = FACE[face]
				gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
				gui.PixelsPerStud = 40
				gui.LightInfluence = 0
				gui.Parent = sp
				local label = Instance.new("TextLabel")
				label.Size = UDim2.fromScale(1, 1)
				label.BackgroundTransparency = 1
				label.Font = Enum.Font.FredokaOne
				label.TextScaled = true
				label.TextColor3 = rgb(tonumber(r) :: number, tonumber(g) :: number, tonumber(b) :: number)
				label.Text = tagName(text)
				label.Parent = gui
				counts.sign += 1
			end
		elseif kind == "P" then
			local pk, text = n:match("^P_(%a+)_(.+)_%d+$")
			if pk then
				local anchor = marker(aux, "Tombol_" .. pk, cf, Vector3.new(1, 1, 1))
				local prompt = Instance.new("ProximityPrompt")
				prompt.ActionText = tagName(text)
				local attrs = spec.prompts and spec.prompts[pk]
				prompt.ObjectText = (attrs and attrs.object) or spec.name
				prompt.HoldDuration = 0.2
				prompt.MaxActivationDistance = 11
				prompt.RequiresLineOfSight = false
				if attrs then
					for k, v in attrs do
						if k ~= "object" then
							prompt:SetAttribute(k, v)
						end
					end
				end
				prompt.Parent = anchor
				counts.prompt += 1
			end
		elseif kind == "S" then
			local sname = n:match("^S_(%a+)_")
			local idx = tonumber(n:match("_(%d+)$")) or 0
			local slotPart = marker(aux, "Slot_" .. tostring(sname), cf, Vector3.new(4, 0.2, 4))
			slotPart:SetAttribute("Slot", idx)
			if sname == "manekin" then
				table.insert(manekin, slotPart)
			else
				CollectionService:AddTag(slotPart, "KompleksSlot")
			end
			counts.slot += 1
		elseif kind == "N" then
			local role, outfit, who = n:match("^N_([^_]+)_([^_]+)_([^_]+)_%d+$")
			if role then
				local np = marker(aux, "Npc_" .. who, cf, Vector3.new(2, 0.2, 2))
				np:SetAttribute("Peran", tagName(role))
				np:SetAttribute("Seragam", (outfit:gsub("~", "_")))
				np:SetAttribute("Nama", tagName(who))
				np:SetAttribute("Menghadap", spec.yaw)
				CollectionService:AddTag(np, "KompleksNpc")
				counts.npc += 1
			end
		else
			local look = spec.look[n]
			local mp: BasePart
			if p.Size.Y < 0.35 and p.Size.X > 3 and p.Size.Z > 3 then
				local slab = Instance.new("Part")
				slab.Name = n
				slab.Size = p.Size
				slab.TopSurface = Enum.SurfaceType.Smooth
				slab.BottomSurface = Enum.SurfaceType.Smooth
				mp = slab
			else
				local copy = p:Clone()
				copy.CollisionFidelity = Enum.CollisionFidelity.Box
				mp = copy
			end
			mp.CFrame = cf
			mp.Anchored = true
			mp.CanCollide = false
			mp.CanQuery = false
			mp.CanTouch = false
			if look then
				mp.Color = look[1] :: Color3
				mp.Material = look[2] :: Enum.Material
				mp.Transparency = look[3] :: number
				if #look >= 4 then
					mp.Reflectance = look[4] :: number
				end
			else
				mp.Color = rgb(190, 190, 195)
				mp.Material = M.SmoothPlastic
			end
			mp.Parent = vis
			counts.visual += 1
		end
	end

	table.sort(manekin, function(a, b)
		return (a:GetAttribute("Slot") :: number) < (b:GetAttribute("Slot") :: number)
	end)
	for i, part in manekin do
		part:SetAttribute("Index", i)
		part:SetAttribute("Menghadap", spec.yaw)
		CollectionService:AddTag(part, "ManekinSlot")
	end
	model.Parent = root
	return model, counts
end

return {
	install = install,
	pad = pad,
	marker = marker,
}
