-- Dựng và chuyển động quái ở client (server chỉ gửi vị trí): trồi lên khi sinh, lấy đà, trúng đòn, gầm, vỡ thành pixel khi chết.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Enemies = require(Shared.Config.Enemies)
local EnemyModels = require(Shared.Models.EnemyModels)
local Format = require(Shared.Format)
local Net = require(Shared.Net)
local Effects = require(script.Parent.Effects)
local Motion = require(script.Parent.Motion)
local Pixels = require(script.Parent.Pixels)
local Sound = require(script.Parent.Sound)
local Themes = require(script.Parent.Themes)

local EnemyRenderer = { List = {}, Leave = nil :: any } -- List: [part] = view. Leave(view, dt): cảnh trùm rút lui, BossScene đặt
local FONT = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.Heavy)
local SHOW, HIDE = 260, 300
local GLOWS = 12 -- số Highlight dùng chung cho chớp trắng và phủ màu hiệu ứng hệ
local localPlayer = Players.LocalPlayer
local folder: Folder
local A, CF, V = CFrame.Angles, CFrame.new, Vector3.new
local rgb = Color3.fromRGB
local rnd = Pixels.rnd
local WHITE = Color3.new(1, 1, 1)
local byId = {} -- [mã quái] = view
local born: { [Instance]: number } = {} -- [part] = lúc server vừa sinh ra, để phân biệt với quái có sẵn khi người chơi đi tới

local function round(parent: Instance, r: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(r, 0)
	corner.Parent = parent
end

local function healthBar(view)
	local def, scale = view.Def, view.Scale
	local gui = Instance.new("BillboardGui")
	gui.Name = "Health"
	gui.Size = UDim2.fromScale(if def.Boss then 14 else 6, if def.Boss then 3 else 1.7)
	gui.StudsOffsetWorldSpace = Vector3.new(0, EnemyModels.heightOf(def) * scale + 1, 0)
	gui.MaxDistance = if def.Boss then 200 else 75
	gui.LightInfluence = 0
	local name = Instance.new("TextLabel")
	name.BackgroundTransparency = 1
	name.Size = UDim2.fromScale(1, 0.56)
	name.FontFace = FONT
	name.TextScaled = true
	name.TextColor3 = if def.Boss then Color3.fromRGB(255, 200, 80) elseif view.Elite then Color3.fromRGB(255, 130, 230) else Color3.new(1, 1, 1)
	name.Text = `{if view.Elite then "Elite " else ""}{def.Name}  Lv.{view.Level}`
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Color3.fromRGB(26, 18, 40)
	stroke.Parent = name
	name.Parent = gui
	local back = Instance.new("Frame")
	back.BackgroundColor3 = Color3.fromRGB(30, 22, 44)
	back.Position = UDim2.fromScale(0.08, 0.62)
	back.Size = UDim2.fromScale(0.84, 0.3)
	round(back, 0.5)
	back.Parent = gui
	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = Color3.new(1, 1, 1)
	fill.Size = UDim2.fromScale(1, 1)
	round(fill, 0.5)
	local gradient = Instance.new("UIGradient")
	gradient.Color = if def.Boss then ColorSequence.new(Color3.fromRGB(255, 90, 60), Color3.fromRGB(255, 190, 60)) else ColorSequence.new(Color3.fromRGB(255, 70, 90), Color3.fromRGB(255, 120, 130))
	gradient.Parent = fill
	fill.Parent = back
	gui.Parent = view.Rig.Root
	view.Fill = fill
end

-- ===== Chớp trắng / phủ màu =====
local glows = {}
local TINTS = { slow = rgb(134, 222, 255), burn = rgb(255, 120, 50), mark = rgb(150, 70, 230) }
local SHIELD = rgb(96, 214, 255)

local function glowOf(view)
	if view.Glow then
		return view.Glow
	end
	for _, item in glows do
		if not item.Enabled then
			view.Glow = item
			return item
		end
	end
	if #glows < GLOWS then
		local item = Instance.new("Highlight")
		item.Name = "Glow"
		item.OutlineTransparency = 1
		item.Enabled = false
		item.Parent = Pixels.Folder
		table.insert(glows, item)
		view.Glow = item
		return item
	end
	return nil
end

-- Trả Highlight dùng chung về kho. Phải tắt hẳn: Adornee trống thì Highlight bám theo vật chứa nó
local function release(view)
	if view.Glow and not view.Elite then
		view.Glow.Enabled = false
		view.Glow.Adornee = nil
		view.Glow = nil
	end
end

local function paint(view)
	local tint
	for kind, color in TINTS do
		if view.Tints[kind] then
			tint = color
		end
	end
	if view.Shield then
		tint = SHIELD
	end
	local flash = view.Flash > 0
	if not flash and not tint then
		if view.Elite then
			view.Glow.FillTransparency = 1
		else
			release(view)
		end
		return
	end
	local glow = glowOf(view)
	if glow then
		glow.FillColor = if flash then WHITE else tint
		glow.FillTransparency = if flash then 0.12 else 0.62
		glow.Adornee = view.Rig.Model
		glow.Enabled = true
	end
end

local function chest(view): Vector3
	return view.CFrame.Position + V(0, view.Height * 0.45, 0)
end

-- ===== Gầm: ngửa đầu, dang tay, sóng khối toả ra =====
local function roar(view, power: number)
	if view.Dying then
		return
	end
	view.Roar = 1
	view.NextRoar = os.clock() + rnd(9, 14)
	local at, color = view.CFrame.Position, view.Def.C
	if not Pixels.near(at, 160) then
		return
	end
	for i = 0, 2 do
		Pixels.ring(at + V(0, view.Height * 0.6, 0), (8 + i * 5) * power, color, { Life = 0.45, Delay = 0.18 + i * 0.12, Size = V(1.4, 0.8, 0.5) * power, From = 0.2, Count = 14 })
	end
	if (at - Workspace.CurrentCamera.CFrame.Position).Magnitude < 90 then
		Effects.shake(1.2 * power)
		Sound.play("boom", 0.55)
	end
end

EnemyRenderer.roar = roar

local function build(part: BasePart)
	local def = Enemies.ById[part:GetAttribute("Kind")]
	if not def then
		return nil
	end
	local elite = part:GetAttribute("Elite")
	local rig = EnemyModels.rig(def, elite)
	rig.Root.CFrame = part.CFrame
	rig.Model.Parent = folder
	local scale = def.Scale * (if elite then Enemies.Elite.Scale else 1)
	local since: number = born[part] or -9
	local fresh = os.clock() - since < 2
	local view: any = {
		Id = tonumber(part.Name), Part = part, Def = def, Elite = elite, Rig = rig, Level = part:GetAttribute("Level"), Scale = scale,
		Height = EnemyModels.heightOf(def) * scale, Radius = EnemyModels.Radius[def.Shape] * scale, Theme = Themes.of(def.Element, def.C),
		CFrame = part.CFrame, Phase = math.random() * 6, Move = 0, Attack = 0, Wind = 0, Flash = 0, Roar = 0, Freeze = 0, Hp = part:GetAttribute("Hp"), Tints = {},
		Pop = 0, PopTime = if not fresh then 0.22 elseif def.Boss then 1.3 else 0.5, Knock = V(0, 0, 0), Tilt = 0, Stage = 0, LastHit = 0, NextAtk = 0, NextRoar = os.clock() + rnd(5, 12),
	}
	if elite then
		local highlight = Instance.new("Highlight")
		highlight.FillTransparency = 1
		highlight.OutlineColor = rgb(255, 110, 230)
		highlight.Parent = rig.Model
		view.Glow = highlight
	end
	healthBar(view)
	local function health()
		local hp, max = part:GetAttribute("Hp"), math.max(1, (part:GetAttribute("MaxHp") or 1) :: number)
		if hp < view.Hp then
			view.Flash = 0.09
			view.LastHit = os.clock()
			paint(view)
			-- mất máu tới mốc thì gầm một lần
			local stage = if hp / max < 0.33 then 2 elseif hp / max < 0.66 then 1 else 0
			if def.Boss and stage > view.Stage then
				view.Stage = stage
				roar(view, 1.4)
			end
		end
		view.Hp = hp
		view.Fill.Size = UDim2.fromScale(math.clamp(hp / max, 0, 1), 1)
	end
	view.Conns = {
		part:GetAttributeChangedSignal("Hp"):Connect(health),
		part:GetAttributeChangedSignal("MaxHp"):Connect(health),
		part:GetAttributeChangedSignal("Atk"):Connect(function()
			view.Attack, view.Wind, view.Slam = 1, 0, nil
			view.NextAtk = os.clock() + (if def.Boss then 1.5 else 1.25)
		end),
		part:GetAttributeChangedSignal("Shield"):Connect(function()
			view.Shield = part:GetAttribute("Shield") == true
			paint(view)
			local at = chest(view)
			for i = 1, 2 do
				Pixels.shell(at, view.Radius * (1.3 + i * 0.4), SHIELD, { Delay = i * 0.1, Life = 0.45, Size = view.Radius * 0.22 })
			end
			Sound.play(if view.Shield then "reveal" else "boom", if view.Shield then 0.7 else 1.2)
			if not view.Shield then
				roar(view, 1.4)
			end
		end),
		part:GetAttributeChangedSignal("Dead"):Connect(function()
			view.Dying, view.Flash = 0, 1
			paint(view)
			Effects.clearStatus(part)
			local bar = view.Rig.Root:FindFirstChild("Health")
			if bar then
				bar:Destroy()
			end
		end),
		-- trùm rút lui khi thời tiết tan
		part:GetAttributeChangedSignal("Leaving"):Connect(function()
			view.Dying, view.Leaving = 0, true
			Effects.clearStatus(part)
			local bar = view.Rig.Root:FindFirstChild("Health")
			if bar then
				bar:Destroy()
			end
		end),
	}
	health()
	if part:GetAttribute("Shield") then
		view.Shield = true
		paint(view)
	end
	byId[view.Id] = view
	if fresh then
		-- đất bật tung nơi quái trồi lên
		local at = part.Position
		local dirt = { def.A:Lerp(WHITE, 0.2), def.A, def.B }
		Pixels.burst(at, def.A, if def.Boss then 22 else 7, { Colors = dirt, Speed = if def.Boss then 30 else 15, Up = 1.2, Life = 0.7, Size = 0.5 + scale * 0.25, Spread = view.Radius, Floor = at.Y, Matte = true })
		Pixels.ring(at + V(0, 0.3, 0), view.Radius * 2, def.C, { Life = 0.4, Count = 10 })
		if def.Boss then
			view.Entrance = true
			for i = 1, 3 do
				Pixels.ring(at + V(0, 0.4, 0), view.Radius * (2 + i * 1.4), def.C, { Delay = i * 0.3, Life = 0.6, Size = V(2.2, 2.4, 1.2) })
			end
			if (at - Workspace.CurrentCamera.CFrame.Position).Magnitude < 160 then
				Effects.shake(2)
				Sound.play("boom", 0.7)
			end
		end
	end
	return view
end

local function destroy(part)
	born[part] = nil
	local view = EnemyRenderer.List[part]
	if view then
		for _, conn in view.Conns do
			conn:Disconnect()
		end
		Effects.clearStatus(part)
		release(view)
		view.Rig.Model:Destroy()
		if byId[view.Id] == view then
			byId[view.Id] = nil
		end
		EnemyRenderer.List[part] = nil
	end
end

-- ===== Chết: chớp trắng một nhịp rồi vỡ thành khối đúng màu =====
local function burstOut(view)
	view.Burst = true
	local center, boss = chest(view), view.Def.Boss
	local floor = view.CFrame.Position.Y
	Effects.shatter(view.Rig.Model, center, if boss then 60 elseif view.Elite then 24 else 15, if boss then 2 else 1 + view.Scale * 0.15, floor)
	Themes.blast(view.Theme, center, view.Radius * (if boss then 2 else 1.3), { Small = not boss, Motes = if boss then 16 else 4, Count = if boss then 12 else 3, Clean = not boss, Floor = floor })
	Pixels.ring(V(center.X, floor + 0.3, center.Z), view.Radius * (if boss then 7 else 2.4), view.Def.C, { Life = if boss then 0.8 else 0.35, Size = if boss then V(3, 3.4, 1.6) else V(1, 1, 0.6), Count = if boss then 26 else 10 })
	if boss then
		for i = 0, 5 do
			-- cột khối bắn thẳng lên trời
			Pixels.spawn({ CF = CF(center), To = CF(center + V(0, 8 + i * 7, 0)), Size = 6 - i * 0.7, Life = 0.9 + i * 0.05, Colors = { WHITE, view.Def.C, view.Def.B }, Hold = 0.4 })
		end
		if Pixels.near(center, 120) then
			Effects.shake(4)
			Sound.play("boom", 0.6)
		end
	elseif Pixels.near(center, 60) then
		Sound.play("pop", 0.9)
	end
	release(view)
	view.Rig.Model:Destroy()
end

local function die(view, dt: number)
	view.Dying += dt
	local wait = if view.Def.Boss then 0.5 else 0.07
	if view.Burst then
		return
	elseif view.Dying >= wait then
		burstOut(view)
	elseif view.Def.Boss then
		-- trùm rung lắc, nứt vỡ dần trước khi nổ
		local k = view.Dying / wait
		view.Rig.Root.CFrame = view.CFrame * CF(rnd(-0.4, 0.4), rnd(0, 0.3), rnd(-0.4, 0.4)) * A(-0.25 * k, 0, rnd(-0.06, 0.06))
		if math.random() < dt * 16 then
			Pixels.burst(chest(view) + V(rnd(-1, 1), rnd(-1, 1), rnd(-1, 1)) * view.Radius, view.Def.C, 3, { Speed = 22 })
		end
	end
end

-- Đặt góc một khớp. Khớp con (rig.Parents) đi theo khớp cha, nên cha phải được đặt trước
local function turn(rig, name: string, rotation: CFrame)
	local joint = rig.Joints[name]
	if not joint or not joint.Weld then
		return
	end
	local base = joint.Pivot
	local parent = rig.Joints[rig.Parents[name]]
	if parent and parent.Now then
		base = parent.Now * base
	end
	base *= rotation
	joint.Weld.C0 = base
	joint.Home = joint.Home or joint.Pivot:Inverse()
	joint.Now = base * joint.Home
end

-- ===== Chuyển động mỗi khung =====
local function animate(view, dt: number, now: number, hunted: boolean)
	if view.Dying then
		(if view.Leaving and EnemyRenderer.Leave then EnemyRenderer.Leave else die)(view, dt)
		return
	end
	if view.Flash > 0 then
		view.Flash -= dt
		if view.Flash <= 0 then
			paint(view)
		end
	end
	local rig, def = view.Rig, view.Def
	local scale = view.Scale
	-- khựng lại một thoáng khi trúng đòn
	local flow = dt
	if view.Freeze > 0 then
		view.Freeze -= dt
		flow = dt * 0.08
	end
	local before = view.CFrame.Position
	view.CFrame = view.CFrame:Lerp(view.Part.CFrame, math.min(1, flow * 9))
	local speed = (view.CFrame.Position - before).Magnitude / math.max(dt, 0.001)
	view.Move += (math.min(1, speed / 6) - view.Move) * math.min(1, dt * 8)
	view.Phase += flow * (3 + view.Move * 9 / math.sqrt(scale))
	view.Attack = math.max(0, view.Attack - flow * 2.6)
	view.Roar = math.max(0, view.Roar - flow * 1.1)
	view.Tilt *= math.max(0, 1 - dt * 7)
	view.Knock *= math.max(0, 1 - dt * 9)

	-- lấy đà: nhịp đánh đều nên đoán được lần kế tiếp; đòn dậm của trùm thì theo cảnh báo
	local wind, shaking = 0, 0
	if view.Slam then
		view.Slam.T += dt
		local k = math.min(1, view.Slam.T / view.Slam.Time)
		wind, shaking = math.min(1, k * 1.6), k
		if view.Slam.T > view.Slam.Time + 0.4 then
			view.Slam = nil
		end
	elseif hunted and view.NextAtk > now then
		wind = math.clamp(1 - (view.NextAtk - now) / 0.34, 0, 1)
	end
	view.Wind += (wind - view.Wind) * math.min(1, dt * 18)
	wind = view.Wind

	-- đòn đánh: lao tới rất nhanh rồi thu về chậm
	local strike = 0
	if view.Attack > 0 then
		local k = 1 - view.Attack
		strike = if k < 0.2 then k / 0.2 else (1 - (k - 0.2) / 0.8) ^ 1.6
	end
	local loud = math.sin(math.min(1, view.Roar) * math.pi)
	if def.Boss and now > view.NextRoar and view.Move < 0.3 and strike == 0 and not view.Slam then
		roar(view, 0.8)
	end

	-- dáng chiêu của trùm (BossFx), dáng ra mắt (BossScene)
	local act = view.Act and view.Act(dt)
	if act then
		wind, strike, loud = act.Wind or 0, act.Strike or 0, math.max(loud, act.Loud or 0)
		view.Wind = wind
		view.Phase += dt * (act.Flap or 0) * 9
	end

	local s, c = math.sin(view.Phase), math.cos(view.Phase)
	local y, pitch, roll = 0, -strike * 0.42 + wind * 0.24 + loud * 0.2, 0
	local shape = def.Shape
	if shape == "slime" or shape == "mushroom" then
		y = math.abs(s) * (0.25 + view.Move * 1.5) * scale
		pitch += c * 0.08 * view.Move
	elseif shape == "flyer" or shape == "spirit" or shape == "eye" or rig.Moves.Float then
		y = s * 0.35 * scale + wind * 0.8 * scale
	else
		y = math.abs(s) * 0.18 * view.Move * scale
		roll = s * 0.04 * view.Move
	end
	-- lún người khi trúng đòn, bật dậy sau đó
	local squash = view.Tilt * math.cos(view.Tilt * 9)
	y -= math.abs(squash) * 0.35 * scale
	if shaking > 0.5 then
		roll += rnd(-0.03, 0.03) * shaking
	end
	-- trồi lên từ mặt đất, nảy nhẹ khi xong
	if view.Pop < 1 then
		view.Pop = math.min(1, view.Pop + dt / view.PopTime)
		local k = view.Pop
		local rise = 1 - (1 - k) ^ 3 + math.sin(k * math.pi) * 0.12
		y -= (1 - rise) * (view.Height + 1)
		if view.Entrance and k >= 1 then
			view.Entrance = nil
			roar(view, 1.6)
			Pixels.ring(view.CFrame.Position + V(0, 0.5, 0), 26, def.C, { Life = 0.7, Size = V(3, 3.6, 1.6), Count = 26 })
		end
	end
	y += view.Lift or 0
	local base = CF(view.Knock) * view.CFrame
	if act then
		y += act.Y or 0
		pitch += act.Pitch or 0
		if act.CF then
			base = act.CF
		elseif act.Yaw then
			base = CF(base.Position) * A(0, -act.Yaw - math.pi / 2, 0)
		end
		if act.Hide then
			y -= 600
		end
	end
	if view.Tilt > 0.02 and view.Away then
		-- ngả theo hướng bị đánh
		local dir = view.CFrame:VectorToObjectSpace(view.Away)
		pitch += dir.Z * view.Tilt * 0.5
		roll -= dir.X * view.Tilt * 0.5
	end
	rig.Root.CFrame = base * CF(0, y, (wind * 0.5 - strike * 1.7) * math.min(scale, 1.6)) * A(pitch, 0, roll)

	-- khớp
	local moves = rig.Moves
	local swing = s * 0.7 * view.Move
	local lift = wind * 2.3 - strike * 0.5 + loud * 1.2
	local slow = now * 0.7 + (view.Id or 0) * 1.7 -- nhịp chậm lệch nhau giữa các con: nhìn quanh, giật tai, chớp mắt
	local gape = 0.04 + s * 0.03 + loud * 0.5 + wind * 0.28 + strike * 0.12
	turn(rig, "Body", CF(0, s * 0.035 * scale, 0) * A(c * 0.015, if moves.Coil then math.sin(slow) * 0.09 else 0, 0))
	if shape == "crab" then
		-- chân bò: đưa ra trước sau và nhấc luân phiên
		local up = math.max(0, c) * 0.22 * view.Move
		local down = math.max(0, -c) * 0.22 * view.Move
		turn(rig, "FrontLegL", A(0, swing * 0.4, -up - wind * 0.2))
		turn(rig, "FrontLegR", A(0, swing * 0.4, down + wind * 0.2))
		turn(rig, "BackLegL", A(0, -swing * 0.4, -down))
		turn(rig, "BackLegR", A(0, -swing * 0.4, up))
	else
		turn(rig, "FrontLegL", A(swing + wind * 0.5, 0, 0))
		turn(rig, "FrontLegR", A(-swing + wind * 0.5, 0, 0))
		turn(rig, "BackLegL", A(-swing, 0, 0))
		turn(rig, "BackLegR", A(swing, 0, 0))
	end
	turn(rig, "LegL", A(swing, 0, 0))
	turn(rig, "LegR", A(-swing, 0, 0))
	local armL, armR = -swing * 0.7 + strike * 1.6 + lift, swing * 0.7 + strike * 2 + lift
	if moves.Reach then
		-- tay vốn đã chìa ra trước: chỉ nhấc lên rồi bổ xuống
		local k = math.max(wind, strike, loud)
		armL, armR = s * 0.07 + (armL - moves.Reach) * k * 0.7, -s * 0.07 + (armR - moves.Reach) * k * 0.7
	end
	turn(rig, "ArmL", A(armL, 0, -loud * 0.7 - (1 + s) * 0.02))
	if moves.Staff then
		-- vật dựng đứng: nhấc lên, ngả sau rồi bổ đầu trượng (mũi kiếm) ra trước
		turn(rig, "ArmR", CF(0, (wind + loud) * 0.7 * scale, -strike * 1.1 * scale) * A(wind * 0.45 - strike * 1.15 + swing * 0.12, 0, loud * 0.25))
	else
		turn(rig, "ArmR", A(armR, 0, loud * 0.7 + (1 + s) * 0.02))
	end
	turn(rig, "Arm2L", A(s * 0.08 + wind * 0.5, 0, -loud * 0.5))
	turn(rig, "Arm2R", A(-s * 0.08 + wind * 0.5, 0, loud * 0.5))
	turn(rig, "Tail", A((if moves.Sting then wind * 0.35 - strike * 0.75 else wind * 0.3) + s * 0.1, c * (0.25 + loud * 0.3), 0))
	turn(rig, "Tail2", A(c * 0.12, s * 0.3, 0))
	turn(rig, "TailB", A(-c * 0.09 + wind * 0.2, 0, s * 0.06))
	turn(rig, "Orbit", A(0, view.Phase * (0.5 + wind), 0))
	turn(rig, "Neck", A(s * 0.04 - strike * 0.3 + wind * 0.25 + loud * 0.15, math.sin(slow) * 0.1, 0))
	local bow = CF(0, -math.abs(squash) * 0.2 * scale, 0) * A(s * 0.04 - strike * 0.5 + wind * 0.3 + loud * 0.45, 0, if loud > 0.3 then math.sin(now * 40) * 0.05 else 0)
	local look = math.sin(slow) * 0.16 * (1 - view.Move) * (1 - wind)
	turn(rig, "Head", bow * A(0, look, 0))
	turn(rig, "HeadL", bow * A(c * 0.08, 0.16 + math.sin(slow * 1.3) * 0.12, 0))
	turn(rig, "HeadR", bow * A(-c * 0.08, -0.16 + math.sin(slow * 1.1) * 0.12, 0))
	turn(rig, "Jaw", A(-gape, 0, 0))
	turn(rig, "JawL", A(-gape - math.max(0, c) * 0.12, 0, 0))
	turn(rig, "JawR", A(-gape - math.max(0, -c) * 0.12, 0, 0))
	local twitch = math.max(0, math.sin(slow * 2.3)) ^ 18 * math.sin(now * 28) * 0.3 + loud * 0.3
	turn(rig, "EarL", A(0, 0, twitch))
	turn(rig, "EarR", A(0, 0, -twitch))
	local flying = shape == "flyer"
	local flap = math.sin(view.Phase * (if flying then 3 else 0.9)) * (if flying or shape == "dragon" and not moves.Float then 0.5 else 0.14) - loud * 0.5 - wind * 0.35
	turn(rig, "WingL", A(0, 0, -flap))
	turn(rig, "WingR", A(0, 0, flap))
	local fold = math.sin(view.Phase * (if flying then 3 else 0.9) - 0.9) * 0.35
	turn(rig, "TipL", A(0, 0, -fold))
	turn(rig, "TipR", A(0, 0, fold))
	-- phần mềm và phụ kiện: trễ theo thân
	turn(rig, "Cape", A(c * 0.04 - 0.05 - view.Move * 0.4 - strike * 0.25, 0, s * 0.02))
	turn(rig, "Skirt", A(c * 0.025 - view.Move * 0.08, 0, s * 0.03))
	turn(rig, "Cap", CF(0, c * 0.05 * scale, 0) * A(c * 0.05, 0, s * 0.05))
	turn(rig, "Canopy", A(c * 0.025, 0, s * 0.03))
	turn(rig, "Sprout", A(c * 0.14, 0, s * 0.2))
	turn(rig, "Crown", CF(0, math.max(0, c) * (0.04 + view.Move * 0.16) * scale, 0))
	turn(rig, "Core", CF(0, c * 0.05 * scale, 0) * A(0, math.sin(slow) * 0.3, 0))
	turn(rig, "Flame", CF(0, math.sin(now * 6) * 0.05 * scale, 0) * A(0, math.sin(now * 2.3) * 0.3, 0))
	turn(rig, "Halo", A(0, 0, math.sin(slow) * 0.14))
	turn(rig, "Maw", CF(0, 0, -(strike + loud) * 0.2 * scale))
	local open = loud * 0.7 + wind * 0.3
	turn(rig, "ShellL", A(0, 0, -open))
	turn(rig, "ShellR", A(0, 0, open))
	turn(rig, "Iris", CF(math.sin(slow * 1.4) * 0.22 * scale, math.sin(slow * 0.9) * 0.1 * scale, 0))
	turn(rig, "Lid", A(-(math.max(0, math.sin(slow * 1.9)) ^ 30) * 0.35 + wind * 0.12, 0, 0))

	-- khiên: các tấm sáng bay vòng quanh người
	if view.Shield and now > (view.Plate or 0) then
		view.Plate = now + 0.22
		local at, r = chest(view), view.Radius * 1.7
		local a = now * 2.4
		for i = 0, 2 do
			local b = a + i * math.pi * 2 / 3
			local p = at + V(math.cos(b) * r, (i - 1) * view.Height * 0.24, math.sin(b) * r)
			Pixels.spawn({ CF = CFrame.lookAt(p, V(at.X, p.Y, at.Z)), Size = V(view.Radius * 0.5, view.Radius * 0.5, 0.5), Life = 0.7, Colors = { WHITE, SHIELD }, Alpha = 0.35, Hold = 0.6 })
		end
	end

	-- trùm nổi giận khi còn ít máu
	if view.Stage == 2 and now > (view.Ember or 0) then
		view.Ember = now + 0.14
		Themes.motes(view.Theme, view.CFrame.Position + V(0, 0.5, 0), view.Radius * 1.3, 1)
	end
end

-- Quái gần nhất trong tầm. look: chỉ tính con ở phía trước (tích vô hướng từ 0.5)
function EnemyRenderer.nearest(position: Vector3, range: number, look: Vector3?)
	local best, bestDist = nil, range
	for _, view in EnemyRenderer.List do
		if not view.Dying then
			local to = view.CFrame.Position - position
			local d = to.Magnitude - view.Radius
			if d < bestDist then
				local side = V(to.X, 0, to.Z)
				if not look or side.Magnitude < 1 or side.Unit:Dot(look) >= 0.5 then
					best, bestDist = view, d
				end
			end
		end
	end
	return best, bestDist
end

-- Con quái vừa bị đánh gần đây nhất trong tầm (để pet lao vào)
function EnemyRenderer.prey(position: Vector3, range: number)
	local best, latest = nil, os.clock() - 2.5
	for _, view in EnemyRenderer.List do
		if not view.Dying and view.LastHit > latest and (view.CFrame.Position - position).Magnitude < range + view.Radius then
			best, latest = view, view.LastHit
		end
	end
	return best
end

-- Con quái gần nhất thoả điều kiện. held: con đang nhắm, giữ nguyên trừ khi có con khác gần hơn hẳn
function EnemyRenderer.viewOf(position: Vector3, match: (any) -> boolean, held: any?)
	local best, bestDist, heldDist = nil, math.huge, math.huge
	for _, view in EnemyRenderer.List do
		if not view.Dying and match(view.Def) then
			local d = (view.CFrame.Position - position).Magnitude
			if d < bestDist then
				best, bestDist = view, d
			end
			if view == held then
				heldDist = d
			end
		end
	end
	return if heldDist < bestDist * 1.4 + 15 then held else best
end

-- Vị trí con quái gần nhất thoả điều kiện
function EnemyRenderer.nearestOf(position: Vector3, match: (any) -> boolean): Vector3?
	local view = EnemyRenderer.viewOf(position, match)
	return view and view.CFrame.Position
end

-- Boss đang giao tranh gần người chơi (cho thanh máu lớn trên HUD)
function EnemyRenderer.boss(position: Vector3)
	for part, view in EnemyRenderer.List do
		if view.Def.Boss and not view.Dying and (view.CFrame.Position - position).Magnitude < (if view.Def.Raid then 200 else view.Reach or 95) then
			return view, part
		end
	end
	return nil
end

-- Quái trúng đòn của người chơi trên máy này
local function struck(view, amount: number, crit: boolean, relation: number?, small: boolean)
	local top = view.CFrame.Position + V(0, view.Height * 0.6, 0)
	Effects.number(top, Format.number(amount) .. (if crit then "!" else ""), if crit then rgb(255, 190, 50) else WHITE, crit, relation)
	if view.Dying then
		return
	end
	local root = Effects.rootOf(localPlayer)
	local away = if root then (view.CFrame.Position - root.Position) * V(1, 0, 1) else V(0, 0, 0)
	view.Away = if away.Magnitude > 0.1 then away.Unit else V(0, 0, -1)
	local heavy = crit or relation == 1
	view.Tilt = math.min(1, view.Tilt + (if heavy then 0.9 else 0.55))
	if not view.Def.Boss then
		view.Knock += view.Away * (if heavy then 1.1 else 0.6)
	end
	view.Freeze = if heavy then 0.09 else 0.05
	local side = top - view.Away * view.Radius * 0.8
	Effects.hit(side, if relation == 1 then rgb(255, 150, 50) else view.Def.C, heavy, view.Away, small)
end

function EnemyRenderer.start()
	folder = Instance.new("Folder")
	folder.Name = "EnemyViews"
	folder.Parent = Workspace
	local source = Workspace:WaitForChild("Enemies")
	source.ChildRemoved:Connect(destroy)
	source.ChildAdded:Connect(function(part)
		born[part] = os.clock()
	end)
	function Effects.Find(id: number): Vector3?
		local view = byId[id]
		return if view then chest(view) else nil
	end

	local kicked = 0
	Net.on("Hits", function(report)
		local heavy, any = false, false
		for i, hit in report do
			local view = byId[hit[1]]
			if view then
				any = true
				heavy = heavy or hit[3]
				struck(view, hit[2], hit[3], hit[4], i > 3)
			end
		end
		if not any then
			return
		end
		Sound.play("hit", if heavy then 0.85 else 1)
		-- khựng đòn và giật camera; sát thương cháy theo thời gian thì không
		local now = os.clock()
		if Motion.playing(localPlayer) and now - kicked > 0.14 then
			kicked = now
			Motion.hold(localPlayer, if heavy then 0.085 else 0.05)
			Effects.kick(if heavy then 1.3 else 0.6)
			if heavy then
				Effects.shake(0.7)
			end
		end
	end)

	Net.on("Telegraph", function(position: Vector3, _, time: number, _, listed: boolean?)
		if listed then
			return -- chiêu của trùm: BossFx lo dáng
		end
		local best, bestDist = nil, 45
		for _, view in EnemyRenderer.List do
			local d = (view.CFrame.Position - position).Magnitude
			if view.Def.Boss and not view.Dying and d < bestDist then
				best, bestDist = view, d
			end
		end
		if best then
			best.Slam = { T = 0, Time = time }
		end
	end)

	Effects.listen("Status", function(target: any, kind: string, duration: number)
		local view = type(target) == "number" and byId[target]
		if not view or view.Dying then
			return
		end
		Effects.status(view.Part, kind, duration, function()
			return if view.Dying or not view.Part.Parent then nil else chest(view)
		end, view.Radius, view.Height * 0.55)
		if TINTS[kind] then
			local stamp = {}
			view.Tints[kind] = stamp
			paint(view)
			task.delay(duration, function()
				if view.Tints[kind] == stamp then
					view.Tints[kind] = nil
					if not view.Dying then
						paint(view)
					end
				end
			end)
		end
	end)

	-- Dựng/huỷ theo khoảng cách
	task.spawn(function()
		while true do
			local camera = Workspace.CurrentCamera
			local eye = camera.CFrame.Position
			local built = 0
			for _, part in source:GetChildren() do
				local dist = ((part :: BasePart).Position - eye).Magnitude
				if EnemyRenderer.List[part] then
					if dist > HIDE then
						destroy(part)
					end
				elseif dist < SHOW and not part:GetAttribute("Dead") and not part:GetAttribute("Leaving") and part:GetAttribute("Hp") then
					EnemyRenderer.List[part] = build(part :: BasePart)
					built += 1
					if built >= 6 then
						break
					end
				end
			end
			task.wait(if built >= 6 then 0 else 0.25)
		end
	end)

	RunService.RenderStepped:Connect(function(dt)
		local eye, now = Workspace.CurrentCamera.CFrame.Position, os.clock()
		local spots = {}
		for _, player in Players:GetPlayers() do
			local root = Effects.rootOf(player)
			if root then
				table.insert(spots, root.Position)
			end
		end
		for _, view in EnemyRenderer.List do
			local at = view.CFrame.Position
			local far = (at - eye).Magnitude > 160
			view.Skip = (view.Skip or 0) + dt
			if not far or view.Skip > 0.08 then
				local hunted = false
				for _, spot in spots do
					if (spot - at).Magnitude < 11 + view.Radius then
						hunted = true
						break
					end
				end
				animate(view, view.Skip, now, hunted)
				view.Skip = 0
			end
		end
	end)

	-- Dựng sẵn hình từng loại quái, mỗi lần một con, để lần đầu gặp không bị khựng (Rig giữ lại kết quả)
	task.delay(5, function()
		for _, def in Enemies.List do
			EnemyModels.rig(def).Model:Destroy()
			task.wait(0.35)
		end
	end)
end

return EnemyRenderer
