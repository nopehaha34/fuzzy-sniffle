-- =====================================================================
--  "Hope Edge Movie" button (or press C) starts the cutscene
-- =====================================================================
local UIS = game:GetService("UserInputService")
do
	local P = game:GetService("Players").LocalPlayer
	local pgui = P:WaitForChild("PlayerGui")
	if pgui:FindFirstChild("HopeEdgeBtn") then return end

	local play
	local playing = false
	local btnGui = Instance.new("ScreenGui")
	btnGui.Name, btnGui.ResetOnSpawn, btnGui.DisplayOrder = "HopeEdgeBtn", false, 100
	btnGui.Parent = pgui
	local btn = Instance.new("TextButton")
	btn.Size, btn.Position = UDim2.fromOffset(170, 44), UDim2.new(0, 14, .5, 90)
	btn.BackgroundColor3, btn.TextColor3 = Color3.fromRGB(215, 150, 20), Color3.new(1, 1, 1)
	btn.Font, btn.TextSize, btn.Text = Enum.Font.GothamBold, 18, "Hope Edge Movie"
	btn.AutoButtonColor = true
	btn.Parent = btnGui
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 10)

	local function trigger()
		if playing then return end
		playing = true
		btnGui.Enabled = false
		local ok, err = pcall(play)
		if not ok then warn(err) end
		playing = false
		btnGui.Enabled = true
	end
	btn.Activated:Connect(trigger)
	UIS.InputBegan:Connect(function(input, gp)
		if gp then return end
		if input.KeyCode == Enum.KeyCode.C then trigger() end
	end)

	play = function()
-- =====================================================================
--  CUTSCENE: "HOPE EDGE"  (client-side, everything runs locally)
--  Hero holds Hope Edge -> 2 Infected appear -> guard -> they offer a deal
--  -> refused -> they equip KatanaInfec (+ sound) -> blade clash
--  -> hero cuts one, the other kicks him away -> he plants Hope Edge in the
--  ground -> bare hands: knocks both katanas away -> takes both down 🐧
-- =====================================================================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local ContentProvider = game:GetService("ContentProvider")

local me = Players.LocalPlayer
local pg = me:WaitForChild("PlayerGui")
local cam = workspace.CurrentCamera
if pg:FindFirstChild("HopeEdgeMovie") then return end
local myChar = me.Character or me.CharacterAdded:Wait()
local myRoot = myChar:WaitForChild("HumanoidRootPart")

local C = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local GOLD = C(255, 215, 120)
local RED = C(255, 70, 70)
local UP = Vector3.new(0, 1, 0)

-- ---------------------  SETTINGS (edit here)  ---------------------
local MOVIE_CF = CFrame.new(-598.224121, 17.2261944, -1039.3186, 1, 0, 0, 0, 1, 0, 0, 0, 1)
local SND_KATANA = "rbxassetid://101044302734681"  -- played when the 2 Infected equip the katanas
local SND_CLASH = nil                               -- optional: put a "rbxassetid://..." here for sword clashes
local TEAM_KEYWORD = "infect"                       -- team name must contain this (case-insensitive)
local GRIP_ADJUST = CFrame.new()                    -- extra rotation/offset if a sword is held the wrong way
local LINES = {
	foeA1 = "Wait. Put that down. We're not here to fight you.",
	foeA2 = "Join us. Help us take down the one holding the Claymore.",
	hero1 = "No. I'm not siding with you.",
	foeB1 = "Then you leave us no choice.",
}
local CLOSING_TEXTS = {"Script v2 + new skill", "Coming soon"} -- set to {} to skip the end cards
-- -------------------------------------------------------------------

local startCF = myRoot.CFrame
local wasAnchored = myRoot.Anchored
local oldType = cam.CameraType
local stopped = false
local set = Instance.new("Folder")
set.Name = "HopeEdgeMovieSet"
set.Parent = workspace

-- =====================  GUI  =====================
local gui = Instance.new("ScreenGui")
gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = "HopeEdgeMovie", true, false, 999
gui.Parent = pg
local function ui(class, sx, sy, x, y, z)
	local o = Instance.new(class)
	o.Size, o.Position, o.ZIndex = UDim2.fromScale(sx, sy), UDim2.fromScale(x, y), z or 2
	o.BackgroundColor3, o.BorderSizePixel = Color3.new(), 0
	if class ~= "Frame" then
		o.TextColor3, o.Font, o.TextScaled, o.Text = Color3.new(1, 1, 1), Enum.Font.GothamBold, true, ""
		o.BackgroundTransparency = 1
		o.TextStrokeTransparency = 0
	end
	o.Parent = gui
	return o
end
local barTop = ui("Frame", 1, .1, 0, 0, 1)
local barBot = ui("Frame", 1, .15, 0, .85, 1)
local sub = ui("TextLabel", .9, .11, .05, .865, 3)
local flashF = ui("Frame", 1, 1, 0, 0, 4)
flashF.BackgroundColor3, flashF.BackgroundTransparency = WHITE, 1
local fader = ui("Frame", 1, 1, 0, 0, 5) -- starts black
local title = ui("TextLabel", .85, .13, .075, .43, 6)
local skip = ui("TextButton", .14, .05, .84, .03, 7)
skip.Text = "Skip ✖"
skip.Activated:Connect(function() stopped = true end)

-- =====================  TIME / TWEEN  =====================
local function wait_(t)
	local e = os.clock() + t
	while os.clock() < e do
		if stopped then error("SKIP") end
		RunService.Heartbeat:Wait()
	end
end
local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(math.max(t, .01), style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end
local function spawnSafe(f) task.spawn(function() pcall(f) end) end
local function smooth(t) return t * t * (3 - 2 * t) end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end

local function fade(dark, t)
	tween(fader, t or 1, {BackgroundTransparency = dark and 0 or 1})
	wait_((t or 1) + .1)
end
local function flash(a, t)
	flashF.BackgroundTransparency = 1 - a
	tween(flashF, t or .3, {BackgroundTransparency = 1})
end
local function part(size, pos, color, mat)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CastShadow = true, false, false
	p.Size, p.Position, p.Color = size, pos, color
	p.Material = mat or Enum.Material.Neon
	p.Parent = set
	return p
end

-- =====================  SOUNDS  =====================
local sounds = {}
local function mkSound(id, vol)
	local s = Instance.new("Sound")
	s.SoundId, s.Volume = id, vol or 2
	s.Parent = SoundService
	sounds[#sounds + 1] = s
	return s
end
local function playSnd(s, speed)
	s.PlaybackSpeed = speed or 1
	s.TimePosition = 0
	s:Play()
end
local sndKatana = mkSound(SND_KATANA, 3)
local sndClash = SND_CLASH and mkSound(SND_CLASH, 2) or nil
task.spawn(function()
	pcall(function() ContentProvider:PreloadAsync(sounds) end)
end)

-- =====================  CAMERA (own driver, so shake never fights tweens)  =====================
local camA, camB, camT0, camDur, camLook = nil, nil, 0, 1, nil
local shakeMag = 0
local function shot(from, at, to, t, atTo, lookPart)
	camA = CFrame.lookAt(from, at)
	camB = to and CFrame.lookAt(to, atTo or at) or camA
	camT0, camDur, camLook = os.clock(), t or 4, lookPart
end
local function shake(m) shakeMag = math.max(shakeMag, m) end

local conn = RunService.RenderStepped:Connect(function()
	if not camA then return end
	local k = smooth(math.clamp((os.clock() - camT0) / camDur, 0, 1))
	local cf = camA:Lerp(camB, k)
	if camLook and camLook.Parent then
		cf = CFrame.lookAt(cf.Position, camLook.Position)
	end
	if shakeMag > .01 then
		cf = cf * CFrame.new((math.random() - .5) * shakeMag, (math.random() - .5) * shakeMag, 0)
		shakeMag = shakeMag * .88
	end
	cam.CFrame = cf
end)

-- =====================  EFFECTS  =====================
local function boom(pos, color, size)
	for i = 1, 3 do
		local b = part(Vector3.one, pos, i == 1 and WHITE or color)
		b.Shape = Enum.PartType.Ball
		tween(b, .35 + i * .2, {Size = Vector3.one * size * i / 2, Transparency = 1})
		Debris:AddItem(b, 2)
	end
	for _ = 1, 14 do
		local d = part(Vector3.one * math.random(3, 9) / 10, pos, color)
		local dir = Vector3.new(math.random(-10, 10), math.random(-3, 10), math.random(-10, 10))
		tween(d, .8, {Position = pos + dir * size / 10, Orientation = dir * 30, Transparency = 1})
		Debris:AddItem(d, 1.5)
	end
end

local function sparks(pos, color, n, spd)
	for _ = 1, n do
		local d = part(Vector3.new(.25, .25, .25 + math.random() * .8), pos, color)
		local dir = (Vector3.new(math.random(-10, 10), math.random(-2, 10), math.random(-10, 10)) + Vector3.new(0, .1, 0)).Unit * (spd or 6) * (.4 + math.random())
		d.CFrame = CFrame.lookAt(pos, pos + dir)
		tween(d, .45, {Position = pos + dir, Transparency = 1})
		Debris:AddItem(d, .6)
	end
end

local function ring(pos, color, maxSize)
	local r = part(Vector3.new(.4, 2, 2), pos, color)
	r.Shape = Enum.PartType.Cylinder
	r.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
	tween(r, .7, {Size = Vector3.new(.2, maxSize, maxSize), Transparency = 1})
	Debris:AddItem(r, 1.2)
end

local function slashFX(pos, dirFlat, color, roll, len)
	len = len or 22
	local cf = CFrame.lookAt(pos, pos + dirFlat) * CFrame.Angles(0, 0, math.rad(roll or 35))
	local s = part(Vector3.new(1, .5, .5), pos, WHITE)
	s.CFrame = cf
	tween(s, .3, {Size = Vector3.new(len, .1, .1), Transparency = 1})
	local s2 = part(Vector3.new(1, .8, .8), pos, color or GOLD)
	s2.CFrame = cf
	tween(s2, .4, {Size = Vector3.new(len + 4, .3, .3), Transparency = 1})
	Debris:AddItem(s, 1)
	Debris:AddItem(s2, 1)
end

local function clashFX(pos)
	sparks(pos, WHITE, 10, 8)
	sparks(pos, C(255, 200, 90), 8, 6)
	ring(pos, WHITE, 6)
	local f = part(Vector3.one * 1.2, pos, WHITE)
	f.Shape = Enum.PartType.Ball
	tween(f, .15, {Size = Vector3.one * 4, Transparency = 1})
	Debris:AddItem(f, .4)
	shake(.9)
	if sndClash then playSnd(sndClash, .9 + math.random() * .3) end
end

local function bubble(pos, text, color, life)
	local anchor = part(Vector3.one * .2, pos, color)
	anchor.Transparency = 1
	local g = Instance.new("BillboardGui")
	g.Size, g.AlwaysOnTop = UDim2.fromOffset(260, 60), true
	g.Parent = anchor
	local l = Instance.new("TextLabel", g)
	l.Size, l.BackgroundTransparency = UDim2.fromScale(1, 1), 1
	l.TextColor3, l.TextStrokeTransparency = color, 0
	l.Font, l.TextScaled, l.Text = Enum.Font.GothamBold, true, text
	tween(anchor, life or 1.5, {Position = pos + Vector3.new(0, 6, 0)})
	Debris:AddItem(anchor, (life or 1.5) + .2)
end

-- =====================  ITEMS (workspace.Features.PickItem)  =====================
local function stand(name, size, color)
	warn("[Cutscene] " .. name .. " not found - using a stand-in part")
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.CanCollide = name, true, false
	p.Size, p.Color, p.Material = size, color, Enum.Material.Metal
	p.CFrame = MOVIE_CF * CFrame.new(0, -2.5, -14)
	p.Parent = set
	return p
end
local hopeSrc, katanaSrc
do
	local f = workspace:WaitForChild("Features", 5)
	local pick = f and f:WaitForChild("PickItem", 5)
	hopeSrc = pick and (pick:WaitForChild("Hope Edge", 5))
	katanaSrc = pick and pick:WaitForChild("KatanaInfec", 5)
	if pick and not katanaSrc then
		for _, ch in ipairs(pick:GetChildren()) do
			if ch.Name:lower():find("katana", 1, true) then katanaSrc = ch break end
		end
	end
	hopeSrc = hopeSrc or stand("Hope Edge", Vector3.new(.6, 6, .3), GOLD)
	katanaSrc = katanaSrc or stand("KatanaInfec", Vector3.new(.4, 5, .2), C(190, 60, 60))
end
local function partsOf(inst)
	local t = {}
	if inst:IsA("BasePart") then t[1] = inst end
	for _, d in ipairs(inst:GetDescendants()) do
		if d:IsA("BasePart") then t[#t + 1] = d end
	end
	return t
end
local function cloneItem(src)
	local old = src.Archivable
	src.Archivable = true
	local c = src:Clone()
	src.Archivable = old
	for _, d in ipairs(c:GetDescendants()) do
		if d:IsA("BaseScript") or d:IsA("ClickDetector") or d:IsA("ProximityPrompt") then d:Destroy() end
	end
	return c
end

-- rotation taking unit vector a to unit vector b
local function rotTo(a, b)
	local d = math.clamp(a:Dot(b), -1, 1)
	local ax = a:Cross(b)
	if ax.Magnitude < 1e-4 then
		if d > 0 then return CFrame.new() end
		local perp = math.abs(a.X) < .9 and Vector3.xAxis or Vector3.yAxis
		return CFrame.fromAxisAngle(a:Cross(perp).Unit, math.pi)
	end
	return CFrame.fromAxisAngle(ax.Unit, math.acos(d))
end
local function setItemCF(obj, cf)
	obj.main.CFrame = cf
	for _, p in ipairs(obj.ps) do
		if p ~= obj.main then p.CFrame = cf * obj.rel[p] end
	end
end

-- =====================  ACTORS  =====================
local function actor(src, tag, tagColor, tint)
	local old = src.Archivable
	src.Archivable = true
	local m = src:Clone()
	src.Archivable = old
	if not m then error("clone failed") end
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BaseScript") or d:IsA("Tool") or d:IsA("ForceField") or d:IsA("BillboardGui") then
			d:Destroy()
		elseif tint and (d:IsA("Shirt") or d:IsA("Pants") or d:IsA("ShirtGraphic") or d:IsA("BodyColors") or d:IsA("SurfaceAppearance")) then
			d:Destroy()
		end
	end
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.LocalTransparencyModifier = false, false, 0
			if tint and d.Name ~= "HumanoidRootPart" then
				d.Color = tint
				if d:IsA("MeshPart") then d.TextureID = "" end
			end
		end
	end
	local hum = m:FindFirstChildOfClass("Humanoid")
	local root = m:FindFirstChild("HumanoidRootPart")
	if not root then error("no root") end
	root.Anchored, m.PrimaryPart = true, root
	if hum then hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end
	m.Parent = set

	local a = {m = m, root = root, name = tag, joints = {}, orig = {}, held = nil}
	for _, d in ipairs(m:GetDescendants()) do
		local obj, prop
		if d:IsA("Motor6D") then
			obj, prop = d, "C0"
		elseif d:IsA("AnimationConstraint") and d.Attachment0 then
			obj, prop = d.Attachment0, "CFrame"
		end
		if obj then
			a.joints[(d.Name:gsub(" ", ""))] = {obj = obj, prop = prop, base = obj[prop]}
		end
		if d:IsA("BasePart") or d:IsA("Decal") then a.orig[d] = d.Transparency end
	end

	local function rot(j, x, z)
		return CFrame.new(j.base.Position) * CFrame.Angles(math.rad(x), 0, math.rad(z or 0)) * j.base.Rotation
	end
	function a:set(name, x, z)
		local j = self.joints[name]
		if j then j.obj[j.prop] = rot(j, x, z) end
	end
	function a:joint(name, x, z, t)
		local j = self.joints[name]
		if j then tween(j.obj, t or .25, {[j.prop] = rot(j, x, z)}) end
	end
	function a:pose(rs, ls, rh, lh, t)
		self:joint("RightShoulder", rs, 0, t)
		self:joint("LeftShoulder", ls, 0, t)
		self:joint("RightHip", rh, 0, t)
		self:joint("LeftHip", lh, 0, t)
	end
	function a:idle(t)
		self:pose(self.held and 40 or 0, 0, 0, 0, t or .25)
		self:joint("Waist", 0, 0, t or .25)
		self:joint("Neck", 0, 0, t or .25)
		self:joint("RightKnee", 0, 0, t or .25)
		self:joint("LeftKnee", 0, 0, t or .25)
	end
	function a:guard(t) -- combat stance
		self:joint("Waist", -20, 0, t or .1)
		self:pose(125, 70, 35, -35, t or .1)
	end
	function a:setVisible(v)
		for d, o in pairs(self.orig) do
			if d.Parent and d.Name ~= "HumanoidRootPart" then d.Transparency = v and o or 1 end
		end
		if self.tag then self.tag.Enabled = v end
	end
	function a:fadeOut(t)
		for d, _ in pairs(self.orig) do
			if d.Parent and d.Name ~= "HumanoidRootPart" then tween(d, t, {Transparency = 1}) end
		end
	end
	function a:face(pos, t)
		local p = self.root.Position
		tween(self.root, t or .35, {CFrame = CFrame.lookAt(p, Vector3.new(pos.X, p.Y, pos.Z))})
		wait_(t or .35)
	end
	function a:turn(pos) -- instant version of face
		local p = self.root.Position
		self.root.CFrame = CFrame.lookAt(p, Vector3.new(pos.X, p.Y, pos.Z))
	end

	-- walk / run to a world position (per-frame animation)
	function a:go(x, y, z, t, mode)
		local from, to = self.root.Position, Vector3.new(x, y, z)
		local dir = flat(to - from)
		if dir.Magnitude < .05 then return end
		dir = dir.Unit
		local freq = mode == "run" and 18 or 9
		local amp = mode == "run" and 55 or 35
		local start = os.clock()
		while os.clock() - start < t do
			if stopped then error("SKIP") end
			local el = os.clock() - start
			local pos = from:Lerp(to, el / t)
			local sw = math.sin(el * freq) * amp
			pos = pos + Vector3.new(0, math.abs(math.sin(el * freq)) * .12, 0)
			local cf = CFrame.lookAt(pos, pos + dir) * (mode == "run" and CFrame.Angles(math.rad(-10), 0, 0) or CFrame.new())
			if not (self.held and mode == "run") then
				self:set("RightShoulder", -sw)
			else
				self:set("RightShoulder", 150)
			end
			self:set("LeftShoulder", sw)
			self:set("RightHip", sw); self:set("LeftHip", -sw)
			self:set("RightKnee", -math.max(-sw, 0)); self:set("LeftKnee", -math.max(sw, 0))
			self.root.CFrame = cf
			RunService.RenderStepped:Wait()
		end
		self.root.CFrame = CFrame.lookAt(to, to + dir)
		self:idle(.2)
	end

	function a:getUp(standPos, lookAtPos)
		tween(self.root, .8, {CFrame = CFrame.lookAt(standPos, Vector3.new(lookAtPos.X, standPos.Y, lookAtPos.Z))})
		self:idle(.8)
		wait_(1)
	end

	-- hold a sword in the right hand (clone of a PickItem)
	function a:equipItem(src)
		local hand = self.m:FindFirstChild("RightHand") or self.m:FindFirstChild("Right Arm")
		if not hand then return end
		local c = cloneItem(src)
		c.Parent = set
		local ps = partsOf(c)
		local main = c:FindFirstChild("Handle")
		if not (main and main:IsA("BasePart")) then
			main = (c:IsA("Model") and c.PrimaryPart) or ps[1]
		end
		if not main then return end
		local rel = {}
		for _, p in ipairs(ps) do rel[p] = main.CFrame:ToObjectSpace(p.CFrame) end
		local att = hand:FindFirstChild("RightGripAttachment")
		local handGrip = att and att.CFrame or (CFrame.new(0, -1, 0) * CFrame.Angles(math.rad(-90), 0, 0))
		local toolGrip = c:IsA("Tool") and c.Grip:Inverse() or CFrame.new()
		local base = hand.CFrame * handGrip * toolGrip * GRIP_ADJUST
		for _, p in ipairs(ps) do
			p.Anchored, p.CanCollide, p.Massless = false, false, true
			p.CFrame = base * rel[p]
			if p ~= main then
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = main, p
				w.Parent = p
			end
		end
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = hand, main
		w.Parent = main
		self.held, self.heldMain = c, main
	end

	-- let go of the held sword: it becomes a free (anchored) object we can move
	function a:release()
		local c, main = self.held, self.heldMain
		if not (c and main) then return nil end
		self.held, self.heldMain = nil, nil
		local hand = self.m:FindFirstChild("RightHand") or self.m:FindFirstChild("Right Arm")
		for _, w in ipairs(main:GetChildren()) do
			if w:IsA("WeldConstraint") and (w.Part0 == hand or w.Part1 == hand) then w:Destroy() end
		end
		local ps = partsOf(c)
		local rel, center = {}, Vector3.zero
		for _, p in ipairs(ps) do
			rel[p] = main.CFrame:ToObjectSpace(p.CFrame)
			center = center + p.Position
			p.Anchored = true
		end
		center = center / math.max(#ps, 1)
		local G = hand and hand.Position or main.Position
		local dir = center - G
		dir = dir.Magnitude > .2 and dir.Unit or main.CFrame.LookVector
		return {main = main, ps = ps, rel = rel, G = G, dir = dir, c = c}
	end

	-- slash with the held weapon (right arm: overhead -> down)
	function a:slash()
		self:joint("RightShoulder", 175, 0, .18)
		self:joint("Waist", -15, 0, .18)
		wait_(.2)
		self:joint("RightShoulder", 25, 0, .1)
		self:joint("Waist", 20, 0, .1)
		wait_(.12)
	end

	-- name tag
	if tag then
		local head = m:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui")
			g.Size, g.StudsOffset, g.AlwaysOnTop = UDim2.fromOffset(200, 28), Vector3.new(0, 3, 0), true
			g.Parent = head
			local l = Instance.new("TextLabel", g)
			l.Size, l.BackgroundTransparency = UDim2.fromScale(1, 1), 1
			l.TextColor3, l.TextStrokeTransparency = tagColor or WHITE, 0
			l.Font, l.TextSize, l.Text = Enum.Font.GothamBold, 16, tag
			a.tag = g
		end
	end
	return a
end

-- pick 2 players from the Infected team (falls back to other players / stand-ins)
local function makeFoes(count)
	local infected, others = {}, {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= me then
			local ch = p.Character
			local hum = ch and ch:FindFirstChildOfClass("Humanoid")
			if ch and hum and hum.Health > 0 and ch:FindFirstChild("HumanoidRootPart") and ch:FindFirstChild("Head") then
				local tn = p.Team and p.Team.Name:lower() or ""
				if tn:find(TEAM_KEYWORD, 1, true) then
					infected[#infected + 1] = p
				else
					others[#others + 1] = p
				end
			end
		end
	end
	local function shuffle(t)
		for i = #t, 2, -1 do
			local j = math.random(i)
			t[i], t[j] = t[j], t[i]
		end
	end
	shuffle(infected); shuffle(others)
	local chosen = {}
	for _, p in ipairs(infected) do if #chosen < count then chosen[#chosen + 1] = p end end
	for _, p in ipairs(others) do if #chosen < count then chosen[#chosen + 1] = p end end
	local list = {}
	for i = 1, count do
		local a
		local p = chosen[i]
		if p then
			local ok, res = pcall(actor, p.Character, p.DisplayName, RED)
			if ok then a = res end
		end
		if not a then a = actor(myChar, "Infected", RED, C(70, 110, 60)) end
		list[i] = a
	end
	return list
end

-- dialogue: close-up on the speaker + subtitle
local lastSide = 2
local function talk(a, text)
	lastSide = -lastSide
	local head = a.m:FindFirstChild("Head")
	if head then
		local look, right = a.root.CFrame.LookVector, a.root.CFrame.RightVector
		local from = head.Position + look * 8 + right * lastSide + Vector3.new(0, .8, 0)
		shot(from, head.Position, from - look * 1.2, 4)
	end
	local t = math.clamp(utf8.len(text) / 11, 2.5, 6)
	if not a.held then a:joint("RightShoulder", 35, 0, .3) end
	sub.Text = a.name .. ": " .. text
	wait_(t)
	sub.Text = ""
	if not a.held then a:joint("RightShoulder", 0, 0, .3) end
end

-- =====================  THE MOVIE  =====================
local function hideReal(on)
	for _, d in ipairs(myChar:GetDescendants()) do
		if d:IsA("BasePart") then d.LocalTransparencyModifier = on and 1 or 0 end
	end
end
local keepHidden = true
local hideConn = RunService.RenderStepped:Connect(function()
	if keepHidden and myChar.Parent then hideReal(true) end
end)

local function movie()
	myRoot.Anchored = true
	local hero = actor(myChar, me.DisplayName, C(255, 220, 90))
	hero.root.CFrame = MOVIE_CF
	hero:equipItem(hopeSrc) -- hero is already holding Hope Edge
	hero:idle(.1)
	local H0 = MOVIE_CF.Position
	local gy = H0.Y
	local floorY = gy - 2.8

	local D = flat(MOVIE_CF.LookVector)
	if D.Magnitude < .1 then D = Vector3.new(0, 0, -1) end
	D = D.Unit
	local S = Vector3.new(-D.Z, 0, D.X)

	local foes = makeFoes(2)
	local foeA, foeB = foes[1], foes[2]
	local appear = {H0 + D * 20 - S * 5, H0 + D * 20 + S * 5}
	for i, f in ipairs(foes) do
		f.root.CFrame = CFrame.lookAt(appear[i], appear[i] - D)
		f:setVisible(false)
	end

	-- sword lying on the ground flies away (position-driven so it always lands cleanly)
	local function flyItem(obj, vel, spinV, dur)
		if not obj then return end
		spawnSafe(function()
			local cf, v, t = obj.main.CFrame, vel, 0
			local sp = spinV
			while t < dur and not stopped do
				local dt = RunService.Heartbeat:Wait()
				t = t + dt
				v = v + Vector3.new(0, -70 * dt, 0)
				local pos = cf.Position + v * dt
				if pos.Y < floorY + .4 then
					pos = Vector3.new(pos.X, floorY + .4, pos.Z)
					v = Vector3.new(v.X * .6, math.abs(v.Y) * .35, v.Z * .6)
					sp = sp * .25
				end
				cf = CFrame.new(pos) * cf.Rotation * CFrame.Angles(sp.X * dt, sp.Y * dt, sp.Z * dt)
				setItemCF(obj, cf)
			end
		end)
	end

	-- stab the sword tip-down into the ground at P
	local function plantItem(obj, P)
		local G, b = obj.G, obj.dir
		local L = 2
		for _, p in ipairs(obj.ps) do
			local c = p.CFrame
			local ext = .5 * (math.abs(c.RightVector:Dot(b)) * p.Size.X + math.abs(c.UpVector:Dot(b)) * p.Size.Y + math.abs(c.LookVector:Dot(b)) * p.Size.Z)
			L = math.max(L, (p.Position - G):Dot(b) + ext)
		end
		L = math.min(L, 8)
		local M0 = obj.main.CFrame
		local target = CFrame.new(P + UP * L) * rotTo(b, Vector3.new(0, -1, 0)) * CFrame.new(-G) * M0
		local t0 = os.clock()
		while os.clock() - t0 < .12 do
			if stopped then error("SKIP") end
			setItemCF(obj, M0:Lerp(target, (os.clock() - t0) / .12))
			RunService.Heartbeat:Wait()
		end
		setItemCF(obj, target)
	end

	-- flung through the air, tumbling, landing on the back and facing faceDir
	local function knock(a, toPos, faceDir, t)
		local from = a.root.Position
		local land = Vector3.new(toPos.X, gy - 1.8, toPos.Z)
		a:pose(150, 150, 20, -20, .1)
		local start = os.clock()
		while os.clock() - start < t do
			if stopped then error("SKIP") end
			local k = (os.clock() - start) / t
			local pos = from:Lerp(land, k) + UP * (math.sin(k * math.pi) * 5)
			a.root.CFrame = CFrame.lookAt(pos, pos + faceDir) * CFrame.Angles(math.rad(90 + 360 * k), 0, 0)
			RunService.RenderStepped:Wait()
		end
		a.root.CFrame = CFrame.lookAt(land, land + faceDir) * CFrame.Angles(math.rad(90), 0, 0)
		a:pose(60, 30, 25, 5, .2)
	end

	-- ---------- SCENE 1: calm, hero holding Hope Edge ----------
	local cam1 = H0 + S * 8 + UP * 2.5 + D * 4
	shot(cam1, H0 + UP * 1.5, H0 + S * 6 + UP * 3 + D * 2, 4)
	fade(false)
	wait_(2.2)

	-- ---------- SCENE 2: 2 Infected appear, hero takes his stance at once ----------
	local wide = H0 - D * 7 + S * 7 + UP * 4.5
	shot(wide, H0 + D * 14 + UP * 2, wide + D * 3, 3.4, H0 + D * 16 + UP * 2)
	wait_(.4)
	flash(.9, .5)
	for i, f in ipairs(foes) do
		f:setVisible(true)
		boom(appear[i] + UP * 1.5, RED, 12)
		ring(appear[i] - UP * 2.7, RED, 20)
	end
	shake(1)
	hero:guard(.1)
	bubble(H0 + UP * 5, "!", WHITE, 1.2)
	wait_(1.2)

	-- ---------- SCENE 3: they walk closer and make an offer ----------
	local nearA = H0 + D * 12 - S * 4
	local nearB = H0 + D * 12 + S * 4
	local camW = H0 + S * 18 + UP * 4 + D * 6
	shot(camW, H0 + D * 8 + UP * 2, camW - S * 4, 3.2)
	spawnSafe(function() foeB:go(nearB.X, gy, nearB.Z, 2.4, "walk") end)
	foeA:go(nearA.X, gy, nearA.Z, 2.4, "walk")
	wait_(.3)
	talk(foeA, LINES.foeA1)
	talk(foeA, LINES.foeA2)
	hero:guard(.1)
	talk(hero, LINES.hero1)
	hero:guard(.1)

	-- ---------- SCENE 4: they look at each other, equip the katanas ----------
	local mid2 = (foeA.root.Position + foeB.root.Position) / 2
	local camLk = mid2 + D * 9 + UP * 3
	shot(camLk, mid2 + UP * 2, camLk - D * 2, 3)
	spawnSafe(function() foeA:face(foeB.root.Position, .3) end)
	foeB:face(foeA.root.Position, .3)
	wait_(.7)
	flash(.5, .3)
	playSnd(sndKatana)
	for _, f in ipairs(foes) do
		f:equipItem(katanaSrc)
		f:idle(.15)
		ring(f.root.Position - UP * 2.7, RED, 16)
		sparks(f.root.Position + UP, RED, 10)
	end
	shake(.7)
	wait_(.8)
	spawnSafe(function() foeA:face(H0, .25) end)
	foeB:face(H0, .25)
	talk(foeB, LINES.foeB1)

	-- ---------- SCENE 5: blade clash ----------
	local tA = H0 + D * 4.5 - S * 1.5
	local tB = H0 + D * 4.5 + S * 1.5
	local camC = H0 + S * 16 + UP * 3.5 + D * 6
	shot(camC, H0 + D * 3 + UP * 2, camC - S * 5, 3.2, H0 + D * 3 + UP * 2)
	spawnSafe(function() foeA:go(tA.X, gy, tA.Z, .6, "run") end)
	foeB:go(tB.X, gy, tB.Z, .6, "run")
	hero:guard(.1)
	local contact = H0 + D * 2.6 + UP * 2.2
	for i = 1, 5 do
		local odd = i % 2 == 1
		local both = i == 5
		if i == 3 then
			local cc = contact + S * 6 - D * 1
			shot(cc, contact, cc - S * 2, 2.2, contact)
		end
		if both or odd then foeA:joint("RightShoulder", 175, 0, .1) end
		if both or not odd then foeB:joint("RightShoulder", 175, 0, .1) end
		hero:joint("Waist", -15, odd and 14 or -14, .1)
		hero:joint("RightShoulder", odd and 140 or 105, 0, .1)
		wait_(.1)
		if both or odd then foeA:joint("RightShoulder", 100, 0, .08) end
		if both or not odd then foeB:joint("RightShoulder", 100, 0, .08) end
		clashFX(contact + S * (odd and -.8 or .8))
		if both then
			clashFX(contact + S * .8)
			flash(.5, .25)
			shake(1.6)
		end
		wait_(both and .5 or .3)
	end

	-- ---------- SCENE 6: hero cuts one, the other kicks him away ----------
	local camH = H0 + S * 13 + UP * 3 + D * 4
	shot(camH, H0 + D * 4 + UP * 1.5, camH - S * 3, 2.4, H0 + D * 4 + UP * 1.5)
	hero:turn(foeA.root.Position)
	local ap = foeA.root.Position
	spawnSafe(function()
		wait_(.2)
		local dirA = flat(ap - hero.root.Position)
		dirA = dirA.Magnitude > .1 and dirA.Unit or D
		slashFX(ap + UP * 1.5, dirA, GOLD, 35, 22)
		sparks(ap + UP * 1.5, WHITE, 14, 8)
		boom(ap + UP * 1.5, GOLD, 10)
		shake(1.4)
		bubble(ap + UP * 5, "HIT!", GOLD, 1.2)
		foeA:pose(150, 120, 25, -20, .1)
		local back = ap + D * 5
		tween(foeA.root, .4, {CFrame = CFrame.lookAt(back, back - D)})
	end)
	hero:slash()
	wait_(.6)
	foeA:idle(.3)
	-- the other one kicks
	local hp0 = hero.root.Position
	local lungeTo = hp0 + D * 3.2
	foeB:go(lungeTo.X, gy, lungeTo.Z, .25, "run")
	foeB:turn(hp0)
	foeB:joint("RightHip", 90, 0, .1)
	wait_(.12)
	boom(hp0 + UP, WHITE, 12)
	ring(hp0 - UP * 2.7, WHITE, 22)
	shake(2.4)
	bubble(hp0 + UP * 5, "!!", RED, 1)
	local lieP = hp0 - D * 16
	local camK = hp0 + S * 14 + UP * 3
	shot(camK, hp0 + UP * 2, hp0 - D * 10 + S * 13 + UP * 3, 1.2, lieP + UP * 2)
	foeB:joint("RightHip", 0, 0, .2)
	knock(hero, lieP, D, .6)
	wait_(.5)

	-- foes close in while the hero lies there
	local standPos = Vector3.new(lieP.X, gy, lieP.Z)
	local nA = standPos + D * 9 - S * 3
	local nB = standPos + D * 9 + S * 3
	local camL = standPos + S * 12 + UP * 4
	shot(camL, standPos + D * 3 + UP * 1.5, standPos + S * 10 + UP * 3, 3.4, standPos + D * 4 + UP * 1.5)
	spawnSafe(function()
		foeA:go(nA.X, gy, nA.Z, 2.2, "walk")
		foeA:turn(standPos)
	end)
	spawnSafe(function()
		foeB:go(nB.X, gy, nB.Z, 2.2, "walk")
		foeB:turn(standPos)
	end)
	wait_(.7)
	hero:getUp(standPos, nA)

	-- ---------- SCENE 7: plants Hope Edge in the ground ----------
	local camP = standPos + S * 7 + UP * 2 + D * 1
	shot(camP, standPos + D * 1.5 + UP * 1.5, camP - S * 1.5 + UP * .5, 2.4, standPos + D * 1.5 + UP * 1)
	hero:joint("RightShoulder", 175, 0, .15)
	hero:joint("Waist", -10, 0, .15)
	wait_(.25)
	hero:joint("RightShoulder", 25, 0, .08)
	hero:joint("Waist", 25, 0, .08)
	wait_(.08)
	local P = Vector3.new(standPos.X, floorY - .3, standPos.Z) + D * 2
	local obj = hero:release()
	if obj then plantItem(obj, P) end
	boom(Vector3.new(P.X, floorY + .3, P.Z), GOLD, 10)
	ring(Vector3.new(P.X, floorY + .1, P.Z), GOLD, 20)
	sparks(Vector3.new(P.X, floorY + .5, P.Z), GOLD, 12)
	shake(1.6)
	wait_(.5)
	hero:idle(.2)
	hero:pose(80, 80, 15, -15, .2)
	hero:joint("Waist", -10, 0, .2)
	wait_(.5)

	-- ---------- SCENE 8: bare hands - knocks both katanas away ----------
	local hs = hero.root.Position
	local cA = hs + D * 5 - S * 2.4
	local cB = hs + D * 5 + S * 2.4
	local camD = hs + S * 12 + UP * 3 - D * 2
	shot(camD, hs + D * 4 + UP * 2, camD + D * 5, 2.6, hs + D * 5 + UP * 2)
	spawnSafe(function() foeA:go(cA.X, gy, cA.Z, .55, "run") end)
	foeB:go(cB.X, gy, cB.Z, .55, "run")
	foeA:joint("RightShoulder", 175, 0, .1)
	foeB:joint("RightShoulder", 175, 0, .1)
	wait_(.15)
	local dashTo = hs + D * 3.2
	hero:go(dashTo.X, gy, dashTo.Z, .18, "run")
	hero:pose(95, 95, 15, -15, .07)
	wait_(.07)
	local itA, itB = foeA:release(), foeB:release()
	flyItem(itA, -S * 18 + UP * 22 + D * 8, Vector3.new(14, 6, 9), 1.8)
	flyItem(itB, S * 18 + UP * 22 + D * 8, Vector3.new(-12, 8, -10), 1.8)
	local hitMid = hero.root.Position + D * 2 + UP * 2
	clashFX(hitMid - S * 1.6)
	clashFX(hitMid + S * 1.6)
	flash(.6, .25)
	shake(2.4)
	bubble(foeA.root.Position + UP * 5, "?!", WHITE, 1.2)
	bubble(foeB.root.Position + UP * 5, "?!", WHITE, 1.2)
	foeA:pose(150, 150, 20, -20, .1)
	foeB:pose(150, 150, 20, -20, .1)
	wait_(.7)

	-- ---------- SCENE 9: takes both of them down ----------
	local camT = hs + S * 12 + UP * 3.5 + D * 6
	shot(camT, hs + D * 6 + UP * 1.5, camT - S * 3, 3, hs + D * 8 + UP * 1.5)
	hero:turn(foeA.root.Position)
	hero:joint("RightShoulder", 100, 0, .06)
	wait_(.06)
	local pa = foeA.root.Position
	boom(pa + UP * 1.5, WHITE, 12)
	shake(2)
	spawnSafe(function()
		knock(foeA, pa + D * 9 - S * 2, -D, .5)
		bubble(foeA.root.Position + UP * 4, "K.O.", RED, 1.6)
	end)
	wait_(.25)
	hero:idle(.1)
	hero:turn(foeB.root.Position)
	hero:joint("RightHip", 90, 0, .08)
	wait_(.1)
	local pb = foeB.root.Position
	boom(pb + UP * 1.5, WHITE, 12)
	ring(pb - UP * 2.7, WHITE, 22)
	flash(.5, .3)
	shake(2.4)
	knock(foeB, pb + D * 9 + S * 2, -D, .5)
	bubble(foeB.root.Position + UP * 4, "K.O.", RED, 1.6)
	hero:idle(.3)
	wait_(.9)

	-- finish: hero stands over them, Hope Edge planted behind him
	local camE = hs - D * 8 + S * 6 + UP * 3
	shot(camE, hs + D * 4 + UP * 2, camE + D * 3, 3.2, hs + D * 5 + UP * 2)
	bubble(hero.root.Position + UP * 5, "🐧", WHITE, 2.4)
	wait_(2.8)
	fade(true, 1)
end

-- =====================  RUN  =====================
cam.CameraType = Enum.CameraType.Scriptable
local ok, err = pcall(movie)
if not ok and not tostring(err):find("SKIP") then warn(err) end

-- =====================  RESTORE THE NORMAL SCREEN  =====================
stopped = true
keepHidden = false
hideConn:Disconnect()
conn:Disconnect()
shakeMag, camA = 0, nil
for _, s in ipairs(sounds) do s:Destroy() end
set:Destroy()
hideReal(false)
if myRoot.Parent then
	myRoot.CFrame = startCF
	myRoot.AssemblyLinearVelocity = Vector3.zero
	myRoot.Anchored = wasAnchored
end
cam.CameraType = oldType
local h = myChar:FindFirstChildOfClass("Humanoid")
if h then cam.CameraSubject = h end
barTop:Destroy(); barBot:Destroy(); sub:Destroy(); skip:Destroy(); flashF:Destroy()

-- closing text over the normal game screen
stopped = false
tween(fader, 1, {BackgroundTransparency = 1})
task.wait(1.3)
title.TextTransparency, title.TextStrokeTransparency = 1, 1
for i, text in ipairs(CLOSING_TEXTS) do
	title.Text = text
	tween(title, 1, {TextTransparency = 0, TextStrokeTransparency = 0})
	task.wait(3.2)
	tween(title, i == #CLOSING_TEXTS and 1 or .6, {TextTransparency = 1, TextStrokeTransparency = 1})
	task.wait(i == #CLOSING_TEXTS and 1.1 or .8)
end
gui:Destroy()

	end
end
