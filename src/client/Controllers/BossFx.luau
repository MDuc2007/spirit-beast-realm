--[[
	Cảnh các chiêu của trùm vùng, theo gói "BossSkill" máy chủ gửi (xem đầu BossService): vẽ báo đòn (Telegraphs), dáng của trùm (view.Act), cú nổ theo Fx của từng hình,
	kéo đẩy người chơi (Force), tên chiêu trên đầu trùm, lúc nổi giận.
	Hình mềm: cầu, dải sáng (Beam), hạt khói lửa có sẵn của Roblox. Số liệu ở Config/BossSkills, vùng trúng ở Shared.Hazard.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Elements = require(Shared.Config.Elements)
local Hazard = require(Shared.Hazard)
local Look = require(Shared.Look)
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local Danger = require(script.Parent.Danger)
local Effects = require(script.Parent.Effects)
local EnemyRenderer = require(script.Parent.EnemyRenderer)
local Pixels = require(script.Parent.Pixels)
local Shapes = require(script.Parent.Shapes)
local Sound = require(script.Parent.Sound)
local Telegraphs = require(script.Parent.Telegraphs)
local Themes = require(script.Parent.Themes)

local BossFx = {
	Enraged = Signal.new(), -- (def) trùm ở gần vừa nổi giận
	Fired = {} :: { [string]: number }, -- [Fx] = số lần đã diễn (để kiểm thử)
}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local flat = V(1, 0, 1)
local PI, PI2 = math.pi, math.pi * 2
local rnd, spawn = Pixels.rnd, Pixels.spawn
local FIRE, SAND, ICE, VOID, LEAF, SUN = Themes.of("Fire", rgb(255, 120, 40)), Themes.of("Earth", rgb(236, 190, 104)), Themes.of("Ice", rgb(120, 214, 255)), Themes.of("Dark", rgb(176, 84, 255)), Themes.of("Nature", rgb(110, 214, 84)), Themes.of("Light", rgb(255, 206, 84))
local MIRE = { Light = rgb(214, 255, 120), Color = rgb(122, 206, 58), Deep = rgb(44, 96, 58), Ink = rgb(22, 44, 38), Element = "Nature", Smoke = { rgb(150, 196, 120), rgb(58, 92, 66) }, Colors = { WHITE, rgb(214, 255, 120), rgb(122, 206, 58), rgb(44, 96, 58) } } -- độc đầm lầy
local ROSE = Themes.of("Nature", rgb(255, 104, 172)) -- cánh hoa
local VOLT = { Light = rgb(255, 250, 176), Color = rgb(255, 222, 72), Deep = rgb(70, 130, 255), Ink = rgb(26, 40, 110), Element = "Wind", Smoke = { rgb(206, 220, 250), rgb(110, 132, 184) }, Colors = { WHITE, rgb(255, 250, 176), rgb(255, 222, 72), rgb(70, 130, 255) } } -- sét: vàng viền xanh
local BLOOD = rgb(214, 30, 62)
local JELLY = { rgb(150, 226, 255), rgb(72, 180, 255), rgb(44, 120, 226) }
local BARK, BARKDARK = rgb(134, 92, 56), rgb(82, 54, 38)

-- ===== Việc hẹn giờ và việc kéo dài: một vòng lặp, huỷ được theo trùm =====
local agenda: { any } = {} -- { At, Fn, Boss }
local runs: { any } = {} -- { From, To, Fn(t, dt), Boss, Stop? }
local forces: { any } = {}
local function later(boss: number, time: number, fn: () -> ())
	table.insert(agenda, { At = os.clock() + time, Fn = fn, Boss = boss })
end
local function during(boss: number, delay: number, time: number, fn: (number, number) -> (), stop: (() -> ())?)
	local now = os.clock()
	table.insert(runs, { From = now + delay, To = now + delay + time, Fn = fn, Boss = boss, Stop = stop })
end

local function ground(p: Vector3, feet: number?): Vector3
	return V(p.X, Shapes.ground(p.X, p.Z, feet or p.Y), p.Z)
end
local function dirOf(a: number): Vector3
	return V(math.cos(a), 0, math.sin(a))
end
local function close(p: Vector3, range: number): boolean
	return (p - Workspace.CurrentCamera.CFrame.Position).Magnitude < range
end
local mild = false -- đòn của quái thường: rung nhẹ, chỉ người đứng gần nghe
local function boom(p: Vector3, shake: number, pitch: number?, name: string?)
	if close(p, if mild then 60 else 120) then
		Effects.shake(if mild then shake * 0.3 else shake)
		Sound.play(name or "boom", pitch or 0.8)
	end
end

-- ===== Hạt khói, lửa mềm có sẵn của Roblox =====
local JETS = 26
local jets: { any } = {}
local jetAt = 0
local function jet(kind: string, at: Vector3 | CFrame, color: Color3, o): any
	local where = if typeof(at) == "CFrame" then at else CF(at)
	if not Pixels.near(where.Position, 240) then
		return nil
	end
	jetAt = jetAt % JETS + 1
	local item = jets[jetAt]
	if not item then
		local holder, emitter = Instance.new("Attachment"), Instance.new("ParticleEmitter")
		holder.Name = "BossJet"
		holder.Parent = Workspace.Terrain
		emitter.Enabled = false
		emitter.LightInfluence = 0
		emitter.Parent = holder
		item = { Holder = holder, Emitter = emitter }
		jets[jetAt] = item
	end
	item.Use = (item.Use or 0) + 1
	local e, size, life = item.Emitter, o.Size or 5, o.Life or 0.8
	e.Texture = `rbxasset://textures/particles/{kind}_main.dds`
	e.Color = ColorSequence.new(color:Lerp(WHITE, 0.35), o.To or color)
	e.LightEmission = if kind == "fire" then 0.8 else 0.15
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.4), NumberSequenceKeypoint.new(0.3, size), NumberSequenceKeypoint.new(1, if kind == "fire" then size * 0.2 else size * 1.5) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(0.2, o.Alpha or 0.35), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(life * 0.7, life * 1.2)
	e.Speed = NumberRange.new((o.Speed or 10) * 0.6, o.Speed or 10)
	e.SpreadAngle = Vector2.new(o.Spread or 60, o.Spread or 60)
	e.Drag = o.Drag or 1.5
	e.Acceleration = V(0, o.Rise or 0, 0)
	e.RotSpeed = NumberRange.new(-60, 60)
	e.Rotation = NumberRange.new(0, 360)
	item.Holder.WorldCFrame = where
	if o.Rate then
		e.Rate = o.Rate * math.clamp(Pixels.Density, 0.4, 1)
		e.Enabled = true
		local use = item.Use
		return {
			Move = function(cf: CFrame)
				if item.Use == use then
					item.Holder.WorldCFrame = cf
				end
			end,
			Stop = function()
				if item.Use == use then
					e.Enabled = false
				end
			end,
		}
	end
	e.Enabled = false
	e:Emit(math.ceil((o.Count or 10) * math.clamp(Pixels.Density, 0.4, 1)))
	return nil
end

-- Giọt tròn văng ra theo vòng cung
local function drops(at: Vector3, count: number, colors: { Color3 }, speed: number, size: number, floor: number, life: number?)
	for i = 1, Pixels.amount(count) do
		local a, up = i * 2.4 + rnd(-0.4, 0.4), rnd(0.7, 1.5)
		spawn({ Shape = "Ball", Pos = at, Vel = V(math.cos(a), up, math.sin(a)) * speed * rnd(0.5, 1), Gravity = 62, Floor = floor + size * 0.3, Bounce = 0.25, Size = size * rnd(0.5, 1.2), Life = (life or 0.8) * rnd(0.8, 1.2), Colors = { colors[i % #colors + 1] }, Grow = 0.08, Hold = 0.6 })
	end
end

-- Vòng sáng nở sát đất, quầng mềm
local function burst(t, at: Vector3, r: number, o)
	o = o or {}
	Shapes.blaze(t, at, r, at.Y, { Life = 0.4, Lift = 1.1 })
	Shapes.loop(t, { CF = CF(at + V(0, 1.4, 0)), Radius = r, From = 0.25, Width = math.clamp(r * 0.16, 0.8, 3), Life = 0.5, Core = true })
	Shapes.glow(t, at + V(0, r * 0.35, 0), r * (o.Glow or 0.8), { Life = 0.35 })
	Pixels.flash(at + V(0, 3, 0), t.Color, r * 2.6, 5, 0.35)
end

-- Rễ (thân gai) vồng lên khỏi đất thành từng nhịp dọc đường đi
local function arch(from: Vector3, to: Vector3, high: number, wide: number, delay: number, life: number, colors: { Color3 })
	local mid = (from + to) / 2
	local side = (to - from).Magnitude
	for layer, w in { 1, 0.45 } do
		Pixels.beam({
			Life = life, Delay = delay, Grow = 0.01, Hold = 0.8, End = 0.1, Fade = 0.85, Segments = 14, Emission = 0, Z = (layer - 1) * 0.3, Color = { colors[layer], colors[layer + 1] or colors[1], colors[layer] },
			Fn = function(_, T)
				local k = 1 - (1 - math.clamp(T / 0.16, 0, 1)) ^ 3
				local a, b = CFrame.lookAt(from, mid) * CF(0, -1, 0), CFrame.lookAt(to, mid) * CF(0, -1, 0)
				-- trục X hướng lên trời ở gốc, xuống đất ở ngọn: dây cong thành vòm
				local h = high * 1.5 * k
				return CF(a.Position) * A(0, 0, PI / 2), CF(b.Position) * A(0, 0, -PI / 2), h, h, wide * w * (0.4 + 0.6 * k), wide * w * 0.7 * k
			end,
		})
	end
	return side
end

local function eachLine(s, fn: (Vector3, Vector3) -> ())
	for i = 0, (s.Count or 1) - 1 do
		local dir = dirOf(Hazard.turn(s, 0) + i / (s.Count or 1) * PI2)
		fn(if s.Both then s.Pos - dir * s.Length else s.Pos, dir)
	end
end

-- Ngọn lửa mềm: dải sáng nhọn đầu lắc lư, đáy rực
local function tongue(at: Vector3, h: number, wide: number, delay: number, life: number)
	local phase = rnd(0, 6)
	for layer, tone in { { FIRE.Deep, FIRE.Color, 1 }, { FIRE.Color, FIRE.Light, 0.55 } } do
		Pixels.beam({
			Life = life, Delay = delay, Grow = 0.2, Hold = 0.75, End = 0.1, Segments = 8, Emission = 0.5, Alpha = { 0.05, 0.15, 0.9 }, Z = (layer - 1) * 0.3, Color = { tone[1], tone[2] },
			Fn = function(_, T)
				local sway = math.sin(T * 9 + phase) * 0.25
				local tall = h * (0.85 + 0.2 * math.sin(T * 13 + phase * 2)) * (if layer == 1 then 1 else 0.65)
				return CF(at) * A(0, 0, PI / 2), CF(at + V(sway * h * 0.4, tall, sway * h * 0.3)) * A(0, 0, PI / 2 + sway), tall * 0.4, tall * 0.4, wide * tone[3], wide * 0.1
			end,
		})
	end
end

-- ===== Cú nổ theo Fx. fn(s, t = màu của trùm, view, boss): gọi lúc đòn trúng. Lead[fx] = { giây trước đó, fn }: cảnh dẫn vào =====
local Hits: { [string]: (any, any, any, number) -> () } = {}
local Lead: { [string]: (any, any, any, number) -> () } = {}

-- King Slime
function Hits.splash(s)
	local at = ground(s.Pos)
	burst({ Light = JELLY[1], Color = JELLY[2], Deep = JELLY[3], Ink = JELLY[3] }, at + V(0, 0.2, 0), s.Radius)
	drops(at + V(0, 1.5, 0), 18, JELLY, 34, 2, at.Y)
	jet("smoke", at + V(0, 1, 0), rgb(220, 240, 255), { Count = 14, Size = 7, Speed = 26, Spread = 85, Life = 0.7, Alpha = 0.55 })
	boom(at, 3.2, 0.65)
end
function Lead.jelly(s, _, _, boss)
	local at, from = s.Pos, V(rnd(-5, 5), 52, rnd(-5, 5))
	later(boss, s.At - 0.6, function()
		spawn({
			Shape = "Ball", Pos = at + from, Life = 0.6, Colors = { JELLY[2] }, Alpha = 0.12, Hold = 1, Grow = 0.1, Size = s.Radius * 0.85,
			Fn = function(_, k)
				return CF(at + from * (1 - k * k) + V(0, s.Radius * 0.35, 0))
			end,
		})
		Shapes.comet({ Light = JELLY[1], Color = JELLY[2], Deep = JELLY[3], Ink = JELLY[3] }, function(T)
			local k = math.min(1, T / 0.6)
			return at + from * (1 - k * k) + V(0, 2, 0)
		end, { Life = 0.6, Width = s.Radius * 0.6, Lag = 0.12 })
	end)
end
function Hits.jelly(s)
	local at = ground(s.Pos)
	drops(at + V(0, 1, 0), 9, JELLY, 22, 1.4, at.Y, 0.6)
	Shapes.loop({ Light = JELLY[1], Color = JELLY[2], Deep = JELLY[3], Ink = JELLY[3] }, { CF = CF(at + V(0, 1.3, 0)), Radius = s.Radius, From = 0.3, Width = 1.2, Life = 0.35 })
	boom(at, 0.7, 1.4, "pop")
end
function Hits.puddle(s, _, _, boss)
	during(boss, 0, s.Last, function(_, dt)
		if math.random() < dt * 2.5 then
			local a, r = rnd(0, PI2), s.Radius * math.sqrt(rnd(0, 0.8))
			local at = s.Pos + V(math.cos(a) * r, 1, math.sin(a) * r)
			spawn({ Shape = "Ball", CF = CF(at), To = CF(at + V(0, 1.6, 0)), Size = rnd(0.5, 1.2), Life = 0.6, Colors = { JELLY[1] }, Alpha = 0.3, Grow = 0.6, Hold = 0.9 })
		end
	end)
end

-- Elder Treant
function Hits.roots(s)
	eachLine(s, function(from, dir)
		local n = 4
		for i = 0, n - 1 do
			local a, b = 6 + (s.Length - 6) * i / n, 6 + (s.Length - 6) * (i + 1) / n
			local p, q = ground(from + dir * a, s.Pos.Y), ground(from + dir * b, s.Pos.Y)
			arch(p, q, 7 - i * 0.7, s.Width * 0.5, i * 0.05, 0.85, { BARKDARK, BARK, LEAF.Color })
		end
		local mid = ground(from + dir * s.Length * 0.5, s.Pos.Y)
		jet("smoke", mid, rgb(190, 164, 120), { Count = 6, Size = 6, Speed = 12, Spread = 70, Alpha = 0.55 })
	end)
	drops(s.Pos + V(0, 1, 0), 10, { LEAF.Color, LEAF.Light, BARK }, 30, 1, s.Pos.Y)
	boom(s.Pos, 2.2, 0.75)
end
function Hits.thorns(s)
	local inner, n = s.Inner or 0, if s.Inner then 20 else 11
	for i = 1, n do
		local a = i / n * PI2
		local r = if s.Inner then inner + (s.Radius - inner) * (if i % 2 == 0 then 0.32 else 0.74) else s.Radius * (if i % 2 == 0 then 0.75 else 0.45)
		local at = ground(s.Pos + dirOf(a) * r, s.Pos.Y)
		local out = ground(s.Pos + dirOf(a + 0.22) * (r + 5), s.Pos.Y)
		arch(at, out, if s.Inner then 11 else 8, 2.6, rnd(0, 0.08), 0.95, { BARKDARK, BARK, LEAF.Color })
	end
	burst(LEAF, ground(s.Pos), s.Radius, { Glow = 0.4 })
	boom(s.Pos, 2.6, 0.7)
end
function Hits.vine(s)
	local at = ground(s.Pos)
	for i = 0, 2 do
		local a = i / 3 * PI2 + rnd(0, 1)
		arch(at + dirOf(a) * s.Radius * 0.8, at - dirOf(a + 0.5) * s.Radius * 0.5, 9, 2, i * 0.03, 0.7, { BARKDARK, BARK, LEAF.Color })
	end
	drops(at + V(0, 1, 0), 5, { LEAF.Color, LEAF.Light }, 20, 0.8, at.Y, 0.6)
	jet("smoke", at, rgb(186, 206, 140), { Count = 5, Size = 5, Speed = 10, Spread = 80, Alpha = 0.6 })
	boom(at, 0.9, 1.1)
end

-- Undying Pharaoh
function Lead.tomb(s, _, _, boss)
	during(boss, 0, s.At, function(t, dt)
		if math.random() < dt * 14 then
			local a = rnd(0, PI2)
			local at = s.Pos + dirOf(a) * s.Radius
			spawn({ Shape = "Ball", CF = CF(at + V(0, 1, 0)), To = CF(s.Pos + V(0, 0.8, 0)), Size = 0.9, Life = 0.5, Colors = { SAND.Light, SAND.Color }, Hold = 0.6, Matte = true })
		end
	end)
end
function Hits.tomb(s)
	local at = ground(s.Pos)
	-- bốn phiến đá khép lại thành lăng
	for i = 0, 3 do
		local a = i / 4 * PI2 + PI / 4
		local p = at + dirOf(a) * s.Radius * 0.62
		local face = CFrame.lookAt(p, V(at.X, p.Y, at.Z))
		for j, part in { { V(s.Radius * 0.86, 9, 1.4), 0, SAND.Color }, { V(s.Radius * 0.92, 1.1, 1.8), 4.6, SUN.Color }, { V(s.Radius * 0.3, 3, 1.6), 0.4, SUN.Light } } do
			spawn({
				CF = face, Size = part[1], Life = 1.25, Colors = { part[3] }, Matte = j == 1, Grow = 0, Hold = 0.9,
				Fn = function(_, k)
					local up = math.min(1, k * 9)
					local down = math.max(0, (k - 0.84) / 0.16)
					return face * CF(0, -5 + 9 * up - 10 * down * down + part[2], 0) * A(0.16 * up, 0, 0)
				end,
			})
		end
	end
	jet("smoke", at + V(0, 1, 0), SAND.Light, { Count = 14, Size = 7, Speed = 22, Spread = 85, Alpha = 0.4 })
	Shapes.loop(SUN, { CF = CF(at + V(0, 1.4, 0)), Radius = s.Radius, From = 0.4, Width = 1.6, Life = 0.4, Core = true })
	boom(at, 1.8, 0.8)
end
function Hits.sunbeam(s, _, _, boss)
	local start = os.clock() - s.At
	for i = 0, s.Count - 1 do
		local function tip(k: number, up: number): Vector3
			local a = Hazard.turn(s, os.clock() - start) + i / s.Count * PI2
			return s.Pos + dirOf(a) * s.Length * k + V(0, up, 0)
		end
		for j, layer in { { s.Width * 1.5, SUN.Deep, 0.45 }, { s.Width, SUN.Color, 0.15 }, { s.Width * 0.4, WHITE, 0 } } do
			Pixels.beam({
				Life = s.Last, Grow = 0.03, Hold = 0.94, Fade = 0.94, Segments = 2, Emission = 0.7, Color = layer[2], Alpha = { layer[3], layer[3], 0.8 }, Z = j * 0.4,
				Fn = function(_, T)
					local w = layer[1] * (1 + math.sin(T * 22 + j) * 0.07)
					return CF(tip(0.02, 9)), CF(tip(1, 2.6)), 0, 0, w * 0.6, w
				end,
			})
		end
		during(boss, 0, s.Last, function(_, dt)
			if math.random() < dt * 12 then
				local at = tip(rnd(0.2, 1), 1)
				spawn({ Shape = "Ball", Pos = at, Vel = V(rnd(-5, 5), rnd(9, 18), rnd(-5, 5)), Gravity = 26, Size = rnd(0.6, 1.3), Life = 0.6, Colors = { WHITE, SUN.Light, SUN.Color } })
			end
		end)
	end
	Shapes.orb(SUN, 3.6, { At = s.Pos + V(0, 17, 0), Life = s.Last, Grow = 0.05, Hold = 0.93 })
	boom(s.Pos, 2, 1.3, "reveal")
end
function Hits.scarabs(s)
	local from, dir, span = if s.Both then s.Pos - s.Dir * s.Length else s.Pos, s.Dir, if s.Both then s.Length * 2 else s.Length
	local side = V(-dir.Z, 0, dir.X)
	for i = 1, Pixels.amount(9) do
		local x, lag = rnd(-0.4, 0.4) * s.Width, i * 0.045
		spawn({
			Shape = "Ball", Pos = from, Life = 0.75, Delay = lag, Colors = { if i % 3 == 0 then SUN.Color else rgb(70, 44, 96) }, Matte = i % 3 ~= 0, Size = rnd(1.7, 2.6), Grow = 0.1, Hold = 0.85,
			Fn = function(_, k)
				local p = from + dir * span * k + side * (x + math.sin(k * 14 + i) * 0.8)
				return CF(p + V(0, 1.6 + math.abs(math.sin(k * 26 + i)) * 0.8, 0))
			end,
		})
	end
	Shapes.comet(SAND, function(T)
		return from + dir * span * math.min(1, T / 0.8) + V(0, 2.2, 0)
	end, { Life = 0.85, Width = s.Width * 0.75, Lag = 0.34 })
	jet("smoke", s.Pos, SAND.Light, { Count = 8, Size = 8, Speed = 14, Spread = 80, Alpha = 0.5 })
	boom(s.Pos, 1.1, 0.9)
end
function Hits.judgement(s)
	for i = 0, s.Count - 1 do
		local a = Hazard.turn(s, 0) + i / s.Count * PI2
		for j, r in { 0.36, 0.74 } do
			local at = ground(s.Pos + dirOf(a + (if j == 2 then 0.1 else 0)) * s.Radius * r, s.Pos.Y)
			Shapes.pillar(SUN, at, 60, if j == 1 then 2.6 else 4, { Life = 0.55, Delay = (j - 1) * 0.06, Extend = 0.06 })
			Shapes.loop(SUN, { CF = CF(at + V(0, 1.3, 0)), Radius = 8, From = 0.2, Width = 1.5, Life = 0.45, Delay = (j - 1) * 0.06 })
		end
	end
	Pixels.flash(s.Pos + V(0, 8, 0), SUN.Color, 60, 7, 0.4)
	boom(s.Pos, 3, 0.9)
end

-- Ice Queen
local function crystal(at: Vector3, h: number, delay: number?, life: number?, lean: CFrame?)
	Shapes.group(ICE, Shapes.Crystal, { CF = CF(at - V(0, 0.4, 0)) * A(0, rnd(0, 6), 0) * (lean or A(rnd(-0.2, 0.2), 0, rnd(-0.2, 0.2))), Scale = h, Life = life or 0.9, Delay = delay, Grow = 0.12, Hold = 0.85, Flash = true })
end
function Lead.icicle(s, _, _, boss)
	local at, high = s.Pos, 46
	later(boss, math.max(0, s.At - 1.05), function()
		-- treo trên cao một thoáng rồi rơi
		Shapes.group(ICE, Shapes.Crystal, {
			Frame = function(_, T)
				local k = math.clamp((T - 0.6) / 0.45, 0, 1)
				return CF(at + V(0, high * (1 - k * k) + 6, 0)) * A(PI, T * 2, 0)
			end, Scale = 9, Life = 1.05, Grow = 0.2, Hold = 0.99,
		})
	end)
end
function Hits.icicle(s)
	local at = ground(s.Pos)
	crystal(at, 6, 0, 0.7)
	burst(ICE, at, s.Radius, { Glow = 0.6 })
	drops(at + V(0, 1, 0), 6, { WHITE, ICE.Light, ICE.Color }, 22, 0.9, at.Y, 0.6)
	boom(at, 0.9, 1.5)
end
function Hits.shards(s)
	local a = Hazard.turn(s, 0)
	for i = 1, 7 do
		local b, far = a + ((i - 4) / 3) * s.Angle * 0.85, s.Radius * rnd(0.86, 1)
		local dir = dirOf(b)
		Shapes.group(ICE, Shapes.Spike, {
			Frame = function(k)
				return CFrame.lookAt(s.Pos + dir * (4 + far * k) + V(0, 3.4, 0), s.Pos + dir * 200 + V(0, 3.4, 0)) * A(-PI / 2, 0, 0)
			end, Scale = 6, Life = 0.42, Delay = (i % 3) * 0.05, Grow = 0.1, Hold = 0.95,
		})
		Shapes.comet(ICE, function(T)
			return s.Pos + dir * (4 + far * math.min(1, T / 0.42)) + V(0, 3.4, 0)
		end, { Life = 0.42, Delay = (i % 3) * 0.05, Width = 1.7, Lag = 0.12, Lite = true })
	end
	for i = 1, 4 do
		crystal(ground(s.Pos + dirOf(a + rnd(-0.7, 0.7) * s.Angle) * s.Radius * i / 4.4, s.Pos.Y), 3 + i * 0.7, 0.05 + i * 0.05, 0.9)
	end
	boom(s.Pos, 1.5, 1.6)
end
function Hits.icewall(s)
	local side = V(-s.Dir.Z, 0, s.Dir.X)
	local n = math.floor(s.Length * 2 / 6)
	for i = 0, n - 1 do
		local at = ground(s.Pos + s.Dir * (-s.Length + (i + 0.5) * s.Length * 2 / n) + side * (if i % 2 == 0 then 0.8 else -0.8), s.Pos.Y)
		Shapes.group(ICE, Shapes.Spike, { CF = CF(at - V(0, 0.5, 0)) * A(rnd(-0.14, 0.14), rnd(0, 6), rnd(-0.14, 0.14)), Scale = rnd(9, 12.5), Life = s.Stand, Delay = math.abs(i - n / 2) * 0.012, Grow = 0.06, Hold = 0.93, Flash = 0.08 })
	end
	jet("smoke", s.Pos, WHITE, { Count = 8, Size = 8, Speed = 10, Spread = 85, Alpha = 0.6 })
	boom(s.Pos, 1.8, 1.2)
end
function Lead.zero(s, _, view, boss)
	-- bức tường băng che mỗi chỗ an toàn, ngay từ lúc báo
	for _, spot in s.Safe do
		local at = ground(spot, s.Pos.Y)
		local toward = ((s.Pos - at) * flat).Unit
		for i = -2, 2 do
			local p = at + toward * (s.SafeRadius - 1) + V(-toward.Z, 0, toward.X) * i * 2.7
			Shapes.group(ICE, Shapes.Spike, { CF = CF(p - V(0, 0.5, 0)) * A(0, i, i * 0.07), Scale = 13 - math.abs(i) * 1.8, Life = s.At + 0.9, Grow = 0.08, Hold = 0.94, Flash = 0.06 })
		end
	end
	during(boss, 0, s.At, function(t, dt)
		if view and math.random() < dt * 30 then
			local a, r = rnd(0, PI2), rnd(16, 40)
			local c = s.Pos + V(0, 8, 0)
			local from = c + V(math.cos(a) * r, rnd(-5, 14), math.sin(a) * r)
			spawn({ Shape = "Ball", CF = CF(from), To = CF(c), Ease = "In", Size = rnd(0.6, 1.4), Life = 0.7, Colors = { WHITE, ICE.Light, ICE.Color } })
		end
	end)
	Shapes.orb(ICE, 5, { At = s.Pos + V(0, 27, 0), Life = s.At, Grow = 0.8, Hold = 0.97 })
end
function Hits.zero(s)
	local at = ground(s.Pos)
	for i = 1, 3 do
		Shapes.shock(ICE, at, s.Radius * 1.05, at.Y, { Life = 0.5 + i * 0.14, Height = 9 - i * 2, Thick = 2, Delay = (i - 1) * 0.07, Light = i > 1 })
	end
	Shapes.blaze(ICE, at, s.Radius, at.Y, { Life = 0.8, Lift = 1.2 })
	local n = Pixels.amount(20)
	for i = 1, n do
		local p = ground(at + dirOf(i * 2.4) * s.Radius * math.sqrt(i / n), s.Pos.Y)
		if Hazard.covers(s, p, s.At) then
			Shapes.group(ICE, Shapes.Spike, { CF = CF(p - V(0, 0.4, 0)) * A(rnd(-0.3, 0.3), rnd(0, 6), rnd(-0.3, 0.3)), Scale = rnd(5, 9), Life = 1.3, Delay = i / n * 0.22, Grow = 0.1, Hold = 0.85, Flash = true })
		end
	end
	Pixels.flash(at + V(0, 10, 0), ICE.Light, 60, 9, 0.6)
	jet("smoke", at + V(0, 2, 0), WHITE, { Count = 26, Size = 14, Speed = 46, Spread = 88, Life = 1.2, Alpha = 0.5 })
	boom(at, 4.5, 0.6)
end

-- Demon Dragon
function Hits.breath(s, _, view, boss)
	local start = os.clock() - s.At
	local fire = jet("fire", s.Pos + V(0, 9, 0), FIRE.Color, { Rate = 60, Size = 9, Speed = s.Radius * 1.5, Spread = 12, Life = 0.7, Drag = 0.6, Alpha = 0.15, To = FIRE.Deep })
	local smoke = jet("smoke", s.Pos + V(0, 9, 0), rgb(120, 84, 80), { Rate = 14, Size = 9, Speed = s.Radius * 1.2, Spread = 16, Life = 0.9, Alpha = 0.7 })
	local function heading(): number
		return Hazard.turn(s, os.clock() - start)
	end
	local function mouth(): Vector3
		return s.Pos + dirOf(heading()) * 7 + V(0, (view and view.Height or 18) * 0.52, 0)
	end
	-- lõi lửa: các dải sáng loe ra theo quạt
	for i = -2, 2 do
		for j, layer in { { FIRE.Deep, FIRE.Color, 1 }, { FIRE.Light, FIRE.Color, 0.5 } } do
			Pixels.beam({
				Life = s.Last, Grow = 0.06, Hold = 0.9, Fade = 0.9, Segments = 8, Emission = 0.55, Color = { WHITE, layer[2], layer[1] }, Alpha = { 0, 0.15, 0.85 }, Z = j * 0.4,
				Fn = function(_, T)
					local a = heading() + i * s.Angle * 0.42 + math.sin(T * 17 + i * 2) * 0.03
					local from, to = mouth(), s.Pos + dirOf(a) * s.Radius * (0.94 + 0.06 * math.sin(T * 21 + i)) + V(0, 1.5, 0)
					local look = CFrame.lookAt(from, to) * A(0, PI / 2, 0)
					return CF(from) * look.Rotation, CF(to) * look.Rotation, 0, 0, 1.4 * layer[3], s.Radius * s.Angle * 0.62 * layer[3]
				end,
			})
		end
	end
	during(boss, 0, s.Last, function(_, dt)
		local a = heading()
		local from = mouth()
		local aim = CFrame.lookAt(from, s.Pos + dirOf(a) * s.Radius * 0.8) * A(-PI / 2, 0, 0)
		if fire then
			fire.Move(aim)
		end
		if smoke then
			smoke.Move(aim)
		end
		for _ = 1, 2 do
			if math.random() < dt * 22 then
				local b, k = a + rnd(-1, 1) * s.Angle, rnd(0.5, 1)
				local to = s.Pos + dirOf(b) * s.Radius * k + V(0, 1.6, 0)
				spawn({ Shape = "Ball", CF = CF(from), To = CF(to), Ease = "Linear", Life = 0.4, Size = rnd(2.4, 4.4), Colors = { WHITE, FIRE.Light, FIRE.Color, FIRE.Deep }, Grow = 0.9, Hold = 0.92, Alpha = 0.25 })
			end
		end
	end, function()
		if fire then
			fire.Stop()
		end
		if smoke then
			smoke.Stop()
		end
	end)
	boom(s.Pos, 2.4, 0.7)
end
function Hits.firebomb(s)
	local n = math.max(1, math.floor(s.Length / 13))
	for i = 0, n do
		local at = ground(s.Pos + s.Dir * s.Length * i / n, s.Pos.Y)
		local delay = (i / n - 0.5) * 0.5 + 0.25
		Shapes.loop(FIRE, { CF = CF(at + V(0, 1.4, 0)), Radius = s.Width * 0.6, From = 0.3, Width = 1.8, Life = 0.35, Delay = delay })
		Shapes.glow(FIRE, at + V(0, 2.5, 0), s.Width * 0.6, { Life = 0.35, Delay = delay })
		for _ = 1, 2 do
			spawn({ Shape = "Ball", CF = CF(at), To = CF(at + V(rnd(-4, 4), rnd(4, 9), rnd(-4, 4))), Size = rnd(3, 5.5), Life = 0.45, Delay = delay, Colors = { WHITE, FIRE.Light, FIRE.Color, FIRE.Deep }, Alpha = 0.2, Grow = 0.4, Hold = 0.5 })
		end
	end
	boom(s.Pos + s.Dir * s.Length / 2, 3, 0.7)
end
function Hits.firetrail(s, _, _, boss)
	local flames = {}
	for i = 1, 5 do
		flames[i] = jet("fire", ground(s.Pos + s.Dir * s.Length * (i - 0.5) / 5, s.Pos.Y) + V(0, 1, 0), FIRE.Color, { Rate = 9, Size = 6, Speed = 9, Spread = 24, Life = 0.7, Alpha = 0.25, To = FIRE.Deep })
	end
	local n = Pixels.amount(9)
	for i = 1, n do
		local side = V(-s.Dir.Z, 0, s.Dir.X) * rnd(-0.32, 0.32) * s.Width
		tongue(ground(s.Pos + s.Dir * s.Length * (i - 0.5) / n + side, s.Pos.Y) + V(0, 0.6, 0), rnd(4.5, 7.5), rnd(3, 4.4), 0, s.Last)
	end
	during(boss, 0, s.Last, function() end, function()
		for _, item in flames do
			item.Stop()
		end
	end)
end
function Hits.geyser(s)
	local at = ground(s.Pos)
	Shapes.tube(FIRE, CFrame.lookAt(at, at + V(0, 1, 0), V(1, 0, 0)), rnd(20, 27), s.Radius * 0.3, { Life = 0.6, Extend = 0.12, Hold = 0.55, Pulse = true })
	drops(at + V(0, 9, 0), 6, { FIRE.Light, FIRE.Color, FIRE.Deep }, 22, 1.5, at.Y, 0.9)
	Shapes.loop(FIRE, { CF = CF(at + V(0, 1.4, 0)), Radius = s.Radius, From = 0.3, Width = 1.6, Life = 0.4 })
	jet("fire", at + V(0, 1, 0), FIRE.Color, { Count = 7, Size = 6, Speed = 34, Spread = 14, Life = 0.6, Alpha = 0.2 })
	boom(at, 1.1, 0.85)
end
function Hits.firering(s, _, _, boss)
	local flames = {}
	for i = 1, 10 do
		local at = ground(s.Pos + dirOf(i / 10 * PI2) * (s.Inner + s.Radius) / 2, s.Pos.Y)
		flames[i] = jet("fire", at + V(0, 1, 0), FIRE.Color, { Rate = 12, Size = 9, Speed = 12, Spread = 40, Life = 0.8, Alpha = 0.25, To = FIRE.Deep })
	end
	local n = Pixels.amount(26)
	for i = 1, n do
		local r = s.Inner + (s.Radius - s.Inner) * (if i % 2 == 0 then 0.12 else 0.6)
		tongue(ground(s.Pos + dirOf(i / n * PI2) * r, s.Pos.Y) + V(0, 0.6, 0), rnd(7, 11), rnd(4, 6), rnd(0, 0.2), s.Last)
	end
	-- gió thổi từ tâm ra
	during(boss, 0, s.Last, function(_, dt)
		if math.random() < dt * 16 then
			local dir, y = dirOf(rnd(0, PI2)), rnd(1.5, 9)
			Shapes.ray({ Light = WHITE, Color = FIRE.Light, Deep = FIRE.Color, Ink = FIRE.Color }, s.Pos + dir * 8 + V(0, y, 0), s.Pos + dir * s.Inner + V(0, y, 0), { Width = 0.7, Life = 0.4, Extend = 0.25, Lite = true })
		end
	end, function()
		for _, item in flames do
			item.Stop()
		end
	end)
	boom(s.Pos, 3, 0.6)
end

-- Void Lord
function Lead.rift(s, _, _, boss)
	local at = s.Pos
	Shapes.group(VOID, Shapes.sigil(6, true), { CF = CF(at + V(0, 1.5, 0)), Scale = s.Radius * 0.9, Life = s.At + 0.2, Grow = 0.2, Hold = 0.9, Spin = V(0, 2.4, 0), Fade = true })
	Shapes.inhale(VOID, function()
		return at + V(0, 6, 0)
	end, s.Radius * 1.3, 12, s.At)
end
local function dark(at: Vector3, r: number, life: number, frame: ((number, number) -> Vector3)?)
	Shapes.orb(VOID, r, { At = if frame then nil else at, Frame = frame, Life = life, Grow = 0.12, Hold = 0.88, Core = rgb(24, 8, 48), Rim = VOID.Color, Flat = true })
end
function Hits.rift(s)
	local at = ground(s.Pos)
	burst(VOID, at, s.Radius)
	Shapes.shock(VOID, at, s.Radius * 1.05, at.Y, { Life = 0.45, Height = 4, Thick = 1.6 })
	drops(at + V(0, 3, 0), 12, { VOID.Light, VOID.Color, VOID.Deep }, 32, 1.4, at.Y)
	for i = 1, 3 do
		local a = i / 3 * PI2
		Shapes.bolt(VOID, at + dirOf(a) * 2 + V(0, 14, 0), at + dirOf(a) * s.Radius * 0.9 + V(0, 1, 0), { Size = 1.2, Life = 0.3, Forks = 1 })
	end
	boom(at, 3, 0.7)
end
function Hits.blackhole(s, _, _, boss)
	local c = s.Pos + V(0, 8, 0)
	dark(c, 5.4, s.Last)
	for i = 1, 3 do
		Shapes.loop(VOID, {
			Frame = function(T)
				return CF(c) * A(0.35 + i * 0.12, T * (2.4 + i), 0.2 * i)
			end, Radius = 7 + i * 2.6, From = 1, Width = 2.2 - i * 0.4, Life = s.Last, Core = i == 1, Fade = 0.92, Alpha = { 0.05, 0.4 },
		})
	end
	-- các dải xoắn cuốn từ ngoài vào
	for i = 1, 7 do
		Pixels.beam({
			Life = s.Last, Grow = 0.1, Hold = 0.9, Fade = 0.92, Segments = 14, Emission = 0.5, Color = { VOID.Light, VOID.Color, VOID.Deep }, Alpha = { 0, 0.3, 1 },
			Fn = function(_, T)
				local a = i / 7 * PI2 - T * 1.9
				local out = 26 + 5 * math.sin(T * 2 + i)
				local p, q = c + dirOf(a) * 5, s.Pos + dirOf(a + 1.1) * out + V(0, 2, 0)
				return CF(p) * A(0, -a - PI / 2, 0), CF(q) * A(0, -(a + 1.1) - PI / 4, 0), 11, 11, 0.5, 2.4
			end,
		})
	end
	during(boss, 0, s.Last, function(_, dt)
		if math.random() < dt * 20 then
			local a, r = rnd(0, PI2), rnd(18, 34)
			local from = V(math.cos(a) * r, rnd(-7, 6), math.sin(a) * r)
			spawn({
				Shape = "Ball", Pos = c + from, Life = 0.9, Size = rnd(0.7, 1.7), Colors = { VOID.Light, VOID.Color, VOID.Deep }, Grow = 0.2, Hold = 0.7,
				Fn = function(_, k)
					local b, q = a - k * k * 3, r * (1 - k * k)
					return CF(c + V(math.cos(b) * q, from.Y * (1 - k), math.sin(b) * q))
				end,
			})
		end
	end)
	boom(c, 2, 0.5)
end
function Hits.implode(s)
	local at = ground(s.Pos)
	burst(VOID, at, s.Radius, { Glow = 1.2 })
	Shapes.shock(VOID, at, s.Radius * 1.05, at.Y, { Life = 0.5, Height = 6, Thick = 2 })
	Shapes.pillar(VOID, at, 40, 3, { Life = 0.4, Extend = 0.05 })
	drops(at + V(0, 8, 0), 16, { VOID.Light, VOID.Color, WHITE }, 44, 1.6, at.Y)
	boom(at, 4, 0.55)
end
function Hits.voidray(s)
	Shapes.tube(VOID, CFrame.lookAt(s.Pos + V(0, 5, 0), s.Pos + s.Dir * s.Length + V(0, 3, 0)), s.Length, s.Width * 0.36, { Life = 0.55, Extend = 0.08, Pulse = true, Twist = 2 })
	Shapes.glow(VOID, s.Pos + V(0, 5, 0), 5, { Life = 0.4 })
	boom(s.Pos, 1.8, 0.9)
end
-- Chiêu của quái thường, màu theo hệ của con quái
function Hits.fan(s, theme)
	local a = Hazard.turn(s, 0)
	for i = 1, 5 do
		local dir, far = dirOf(a + (i - 3) / 2.5 * s.Angle), s.Radius * rnd(0.88, 1)
		Shapes.comet(theme, function(T)
			return s.Pos + dir * (2 + far * math.min(1, T / 0.3)) + V(0, 2.6, 0)
		end, { Life = 0.36, Delay = math.abs(i - 3) * 0.03, Width = 2.2, Lag = 0.16, Lite = i % 2 == 0 })
	end
	jet("smoke", ground(s.Pos + dirOf(a) * s.Radius * 0.6, s.Pos.Y), theme.Light, { Count = 6, Size = 5, Speed = 14, Spread = 70, Alpha = 0.55 })
	boom(s.Pos, 1.4, 1.2)
end
function Hits.blast(s, theme)
	local at = ground(s.Pos)
	burst(theme, at, s.Radius, { Glow = 0.6 })
	drops(at + V(0, 1, 0), 7, { theme.Light, theme.Color, theme.Deep }, 24, 0.9, at.Y, 0.6)
	jet("smoke", at + V(0, 0.6, 0), rgb(226, 214, 196), { Count = 7, Size = 5, Speed = 16, Spread = 85, Alpha = 0.6 })
	boom(at, 1.8, 0.9)
end
function Hits.charge(s, theme)
	Shapes.comet(theme, function(T)
		return s.Pos + s.Dir * s.Length * math.min(1, T / 0.24) + V(0, 2.4, 0)
	end, { Life = 0.4, Width = s.Width * 0.7, Lag = 0.22 })
	for i = 1, 3 do
		jet("smoke", ground(s.Pos + s.Dir * s.Length * i / 3, s.Pos.Y), rgb(226, 214, 196), { Count = 3, Size = 4, Speed = 9, Spread = 80, Alpha = 0.6 })
	end
	boom(s.Pos + s.Dir * s.Length * 0.6, 1.3, 1.1)
end
function Hits.icebeam(s)
	Shapes.tube(ICE, CFrame.lookAt(s.Pos + V(0, 3, 0), s.Pos + s.Dir * s.Length + V(0, 2, 0)), s.Length, s.Width * 0.34, { Life = 0.5, Extend = 0.08, Pulse = true, Twist = 2 })
	Shapes.glow(ICE, s.Pos + s.Dir * s.Length * 0.8 + V(0, 2, 0), 4, { Life = 0.4 })
	boom(s.Pos, 1.6, 1.2)
end
function Hits.horizon(s)
	local at = ground(s.Pos)
	local inner, outer = s.Inner or 0, s.Radius
	for j = 0, 2 do
		local r = inner + (outer - inner) * (j + 0.5) / 3
		for i = 0, 2 do
			Pixels.beam({
				Life = 0.6, Delay = j * 0.03, Grow = 0.1, Hold = 0.4, Fade = 0.4, Segments = 18, Emission = 0.6, Color = { VOID.Color, VOID.Light, VOID.Color }, Alpha = { 0.15, 0.15 },
				Fn = function(k)
					local a = i / 3 * PI2 + j * 0.7
					local c = Shapes.bend(PI2 / 3, r)
					local base = CF(at + V(0, 1.4 + 9 * (1 - (1 - k) ^ 3), 0))
					return Shapes.onArc(base, r, a, 1), Shapes.onArc(base, r, a + PI2 / 3, 1), c, c, 2.6, 2.6
				end,
			})
		end
	end
	local n = Pixels.amount(math.floor(outer / 3))
	for i = 1, n do
		local p = at + dirOf(i / n * PI2) * (inner + outer) / 2
		spawn({ Shape = "Ball", CF = CF(p), To = CF(p + V(0, rnd(7, 13), 0)), Size = rnd(1.4, 2.6), Life = 0.55, Colors = { WHITE, VOID.Light, VOID.Color, VOID.Deep }, Hold = 0.4 })
	end
	boom(at, 2.4, 0.7)
end

-- Mire Witch
function Hits.bog(s)
	local at = ground(s.Pos)
	burst(MIRE, at, s.Radius, { Glow = 0.5 })
	-- bàn tay bùn vồ lên quanh chỗ đứng
	for i = 0, 4 do
		local a = i / 5 * PI2 + 0.3
		arch(at + dirOf(a) * s.Radius * 0.85, at + dirOf(a + 0.5) * s.Radius * 0.2, 8, 2.4, i * 0.02, 0.9, { MIRE.Ink, MIRE.Deep, MIRE.Color })
	end
	drops(at + V(0, 1, 0), 10, { MIRE.Color, MIRE.Deep, MIRE.Ink }, 26, 1.4, at.Y)
	boom(at, 1.8, 0.65)
end
function Hits.mire(s, _, _, boss)
	during(boss, 0, s.Last, function(_, dt)
		if math.random() < dt * 3 then
			local at = s.Pos + dirOf(rnd(0, PI2)) * s.Radius * math.sqrt(rnd(0, 0.8))
			spawn({ Shape = "Ball", CF = CF(at + V(0, 0.8, 0)), To = CF(at + V(0, 3.4, 0)), Size = rnd(0.6, 1.5), Life = 0.8, Colors = { MIRE.Light, MIRE.Color }, Alpha = 0.3, Grow = 0.6, Hold = 0.85 })
		end
	end)
end
function Lead.brew(s, _, _, boss)
	local at, from = s.Pos, V(rnd(-14, 14), 44, rnd(-14, 14))
	later(boss, math.max(0, s.At - 0.6), function()
		local function path(T: number): Vector3
			local k = math.min(1, T / 0.6)
			return at + from * (1 - k * k) + V(0, 2, 0)
		end
		Shapes.orb(MIRE, 2, { Frame = function(k)
			return path(k * 0.6)
		end, Life = 0.6, Hold = 0.98 })
		Shapes.comet(MIRE, path, { Life = 0.6, Width = 3.2, Lag = 0.14 })
	end)
end
function Hits.brew(s)
	local at = ground(s.Pos)
	Shapes.loop(MIRE, { CF = CF(at + V(0, 1.3, 0)), Radius = s.Radius, From = 0.3, Width = 1.4, Life = 0.4, Core = true })
	drops(at + V(0, 1, 0), 7, { MIRE.Light, MIRE.Color, VOID.Color }, 24, 1.1, at.Y, 0.6)
	jet("smoke", at + V(0, 1, 0), MIRE.Color, { Count = 5, Size = 6, Speed = 10, Spread = 80, Alpha = 0.55 })
	boom(at, 0.8, 1.2)
end
-- Đèn lồng dựng ở mỗi chỗ an toàn, ngay từ lúc báo
function Lead.witching(s, _, _, boss)
	for _, spot in s.Safe do
		local at = ground(spot, s.Pos.Y)
		for _, item in { { V(0.8, 9, 0.8), 4.5, rgb(74, 58, 52), true }, { V(3.4, 0.7, 3.4), 9, rgb(74, 58, 52), true }, { V(2.4, 3, 2.4), 10.8, rgb(255, 214, 110), false }, { V(3.8, 0.9, 3.8), 12.8, rgb(74, 58, 52), true } } do
			spawn({ CF = CF(at + V(0, item[2], 0)), Size = item[1], Life = s.At + 0.5, Colors = { item[3] }, Matte = item[4], Grow = 0.08, Hold = 0.94 })
		end
		Shapes.glow(SUN, at + V(0, 10.8, 0), 6, { Life = s.At + 0.5, Grow = 0.1, Hold = 0.9, End = 0.8 })
		Shapes.loop(SUN, { CF = CF(at + V(0, 1.2, 0)), Radius = s.SafeRadius, From = 0.9, Width = 1, Life = s.At, Even = true })
	end
	-- bóng tối bò vào từ rìa sân
	during(boss, 0, s.At, function(_, dt)
		if math.random() < dt * 26 then
			local p = s.Pos + dirOf(rnd(0, PI2)) * s.Radius * math.sqrt(rnd(0.05, 1))
			if Hazard.covers(s, p, s.At) then
				spawn({ Shape = "Ball", CF = CF(p + V(0, 0.4, 0)), To = CF(p + V(rnd(-3, 3), rnd(3, 7), rnd(-3, 3))), Size = rnd(1.6, 3.6), Life = 0.9, Colors = { VOID.Deep, rgb(30, 14, 48) }, Alpha = 0.35, Matte = true, Grow = 0.4, Hold = 0.6 })
			end
		end
	end)
end
function Hits.witching(s)
	local at = ground(s.Pos)
	Shapes.shock(VOID, at, s.Radius * 1.05, at.Y, { Life = 0.6, Height = 7, Thick = 2 })
	Shapes.shock(MIRE, at, s.Radius, at.Y, { Life = 0.8, Height = 4, Thick = 1.4, Delay = 0.08, Light = true })
	local n = Pixels.amount(16)
	for i = 1, n do
		local p = ground(at + dirOf(i * 2.4) * s.Radius * math.sqrt(i / n), s.Pos.Y)
		if Hazard.covers(s, p, s.At) then
			Shapes.flame(if i % 2 == 0 then MIRE else VOID, p + V(0, 0.6, 0), rnd(6, 10), i / n * 0.15, 0.8)
		end
	end
	Pixels.flash(at + V(0, 10, 0), MIRE.Color, 60, 7, 0.5)
	boom(at, 3.6, 0.55)
end

-- Crimson Shogun
local function cut(from: Vector3, to: Vector3, wide: number, t, delay: number?)
	for i, layer in { { 1, t.Color, 0.2 }, { 0.34, WHITE, 0 } } do
		Pixels.beam({
			Life = 0.38, Delay = delay, Grow = 0.05, Hold = 0.35, Fade = 0.4, Segments = 2, Emission = 0.8, Z = i * 0.4, Color = { t.Deep, layer[2], t.Deep }, Alpha = { layer[3], layer[3] },
			Fn = function(k)
				local w = wide * layer[1] * (1 - k) ^ 0.7
				return CF(from), CF(from:Lerp(to, math.min(1, k * 7))), 0, 0, w * 0.3, w
			end,
		})
	end
end
local function bloom(at: Vector3, count: number, spread: number, delay: number?)
	for _ = 1, Pixels.amount(count) do
		local p = at + V(rnd(-1, 1) * spread, rnd(1, 5), rnd(-1, 1) * spread)
		spawn({ CF = CF(p) * A(rnd(0, 3), rnd(0, 3), 0), Vel = V(rnd(-6, 6), rnd(2, 9), rnd(-6, 6)), Gravity = 9, Spin = V(rnd(-5, 5), rnd(-5, 5), 0), Size = V(0.9, 0.12, 0.6), Life = rnd(0.7, 1.3), Delay = delay, Colors = { ROSE.Light, ROSE.Color }, Hold = 0.8, Low = true })
	end
end
function Hits.slash(s, theme)
	local tone = if mild then theme else ROSE
	local to = s.Pos + s.Dir * s.Length
	cut(s.Pos + V(0, 3, 0), to + V(0, 3, 0), s.Width * 0.7, tone)
	Shapes.comet(tone, function(T)
		return s.Pos + s.Dir * s.Length * math.min(1, T / 0.16) + V(0, 3, 0)
	end, { Life = 0.4, Width = s.Width * 0.6, Lag = 0.16 })
	if not mild then
		for i = 1, 3 do
			bloom(s.Pos + s.Dir * s.Length * i / 3.5, 5, s.Width * 0.5, i * 0.05)
		end
	end
	boom(s.Pos + s.Dir * s.Length * 0.6, 1.7, 1.5)
end
function Hits.crescent(s)
	local a = Hazard.turn(s, 0)
	local base = CF(ground(s.Pos) + V(0, 3, 0))
	for i = 1, 3 do
		local r = s.Radius * (0.3 + i * 0.22)
		for j, layer in { { 1, ROSE.Color, 0.15 }, { 0.35, WHITE, 0 } } do
			Pixels.beam({
				Life = 0.5, Delay = (i - 1) * 0.05, Grow = 0.1, Hold = 0.4, Fade = 0.45, Segments = 16, Emission = 0.7, Z = j * 0.4, Color = { BLOOD, layer[2], BLOOD }, Alpha = { 1, layer[3], 1 },
				Fn = function(k)
					local span = s.Angle * 1.9 * math.min(1, k * 4)
					local curve = Shapes.bend(span, r)
					return Shapes.onArc(base, r, a - s.Angle * 0.95, 1), Shapes.onArc(base, r, a - s.Angle * 0.95 + span, 1), curve, curve, 7 * layer[1], 7 * layer[1]
				end,
			})
		end
	end
	for i = -1, 1 do
		bloom(s.Pos + dirOf(a + i * 0.8) * s.Radius * 0.55, 6, 7, 0.08)
	end
	boom(s.Pos, 2.4, 1.1)
end
function Hits.petals(s, _, _, boss)
	local start = os.clock() - s.At
	for i = 0, s.Count - 1 do
		local function tip(k: number, up: number): Vector3
			return s.Pos + dirOf(Hazard.turn(s, os.clock() - start) + i / s.Count * PI2) * s.Length * k + V(0, up, 0)
		end
		for j, layer in { { s.Width * 1.2, ROSE.Deep, 0.5 }, { s.Width * 0.8, ROSE.Color, 0.3 } } do
			Pixels.beam({
				Life = s.Last, Grow = 0.04, Hold = 0.94, Fade = 0.94, Segments = 6, Emission = 0.4, Color = { ROSE.Light, layer[2] }, Alpha = { layer[3], layer[3], 0.85 }, Z = j * 0.4,
				Fn = function(_, T)
					return CF(tip(0.04, 3)), CF(tip(1, 2.2)), 0, 0, layer[1] * 0.5, layer[1] * (1 + math.sin(T * 14 + j) * 0.08)
				end,
			})
		end
		during(boss, 0, s.Last, function(_, dt)
			if math.random() < dt * 24 then
				local dir = dirOf(Hazard.turn(s, os.clock() - start) + i / s.Count * PI2)
				spawn({ CF = CF(tip(rnd(0.1, 1), rnd(1, 5))) * A(rnd(0, 3), rnd(0, 3), 0), Vel = V(-dir.Z, 0.2, dir.X) * (if s.Spin > 0 then 14 else -14), Spin = V(6, 5, 0), Size = V(1.2, 0.14, 0.8), Life = 0.6, Colors = { ROSE.Light, ROSE.Color }, Hold = 0.8 })
			end
		end)
	end
	Shapes.tornado(ROSE, function()
		return s.Pos
	end, 24, 8, { Life = s.Last, Levels = 4, Per = 4, Turn = if s.Spin > 0 then 9 else -9 })
	boom(s.Pos, 1.8, 1.2)
end
function Hits.cut(s)
	local from, to = s.Pos - s.Dir * s.Length, s.Pos + s.Dir * s.Length
	cut(from + V(0, 3.4, 0), to + V(0, 3.4, 0), s.Width * 0.8, { Color = BLOOD, Deep = ROSE.Deep })
	bloom(s.Pos + s.Dir * rnd(-0.5, 0.5) * s.Length, 5, 6, 0.06)
	boom(s.Pos, 0.9, 1.6)
end

-- Thunder Roc
function Hits.bolt(s)
	-- quái thường lao theo dải thì sét chạy dọc dải; còn lại sét giáng xuống tâm
	if s.Kind == "line" then
		local from, to = s.Pos + V(0, 2.6, 0), s.Pos + s.Dir * s.Length + V(0, 2.6, 0)
		Shapes.bolt(VOLT, from, to, { Size = 1.3, Life = 0.35, Forks = 2 })
		Shapes.comet(VOLT, function(T)
			return from:Lerp(to, math.min(1, T / 0.2))
		end, { Life = 0.36, Width = s.Width * 0.6, Lag = 0.18 })
		boom(to, 1.3, 1.3)
		return
	end
	local at = ground(s.Pos)
	Shapes.bolt(VOLT, at + V(rnd(-8, 8), 52, rnd(-8, 8)), at, { Size = if mild then 1.3 else 2, Life = 0.32, Forks = 2, Jag = 4 })
	Shapes.loop(VOLT, { CF = CF(at + V(0, 1.3, 0)), Radius = s.Radius, From = 0.25, Width = 1.4, Life = 0.4, Core = true })
	Shapes.glow(VOLT, at + V(0, 3, 0), s.Radius * 0.7, { Life = 0.3 })
	Shapes.sparks(VOLT, at + V(0, 1.4, 0), 4, { Speed = 30 })
	Pixels.flash(at + V(0, 4, 0), VOLT.Light, s.Radius * 3, 4, 0.25)
	boom(at, 1.2, 1.4)
end
function Hits.swoop(s)
	local from, to = s.Pos + V(0, 4, 0), s.Pos + s.Dir * s.Length + V(0, 4, 0)
	Shapes.comet(VOLT, function(T)
		return from:Lerp(to, math.min(1, T / 0.35))
	end, { Life = 0.55, Width = s.Width * 0.8, Lag = 0.28 })
	for i = 1, 4 do
		local at = ground(s.Pos + s.Dir * s.Length * (i - 0.5) / 4, s.Pos.Y)
		Shapes.bolt(VOLT, at + V(0, 34, 0), at, { Size = 1.5, Life = 0.28, Delay = i * 0.06, Forks = 1, Jag = 3 })
	end
	boom(s.Pos + s.Dir * s.Length / 2, 3, 0.9)
end
function Hits.static(s, _, _, boss)
	local side = V(-s.Dir.Z, 0, s.Dir.X)
	during(boss, 0, s.Last, function(_, dt)
		if math.random() < dt * 11 then
			local k, x = rnd(0, 0.88), rnd(-0.4, 0.4) * s.Width
			local a = ground(s.Pos + s.Dir * s.Length * k + side * x, s.Pos.Y)
			local b = ground(s.Pos + s.Dir * s.Length * (k + 0.12) - side * x, s.Pos.Y)
			Shapes.bolt(VOLT, a + V(0, 0.8, 0), b + V(0, rnd(0.8, 3), 0), { Size = 0.6, Life = 0.2, Forks = 0, Jag = 1.6 })
		end
	end)
end
function Hits.stormring(s, _, _, boss)
	local mid = (s.Inner + s.Radius) / 2
	for i = 0, 2 do
		local start = i / 3 * PI2
		local t0 = os.clock()
		Shapes.tornado(VOLT, function()
			return ground(s.Pos + dirOf(start + (os.clock() - t0) * 0.9) * mid, s.Pos.Y)
		end, 30, 9, { Life = s.Last, Levels = 4, Per = 4, Turn = 10 })
	end
	Shapes.loop(VOLT, { CF = CF(s.Pos + V(0, 1.6, 0)), Radius = s.Inner, From = 0.95, Width = 1.4, Life = s.Last, Even = true, Core = true })
	during(boss, 0, s.Last, function(_, dt)
		if math.random() < dt * 7 then
			local at = ground(s.Pos + dirOf(rnd(0, PI2)) * rnd(s.Inner + 3, s.Radius), s.Pos.Y)
			Shapes.bolt(VOLT, at + V(rnd(-6, 6), 46, rnd(-6, 6)), at, { Size = 1.3, Life = 0.26, Forks = 1, Jag = 3 })
			Shapes.sparks(VOLT, at + V(0, 1, 0), 2, { Speed = 24 })
		end
	end)
	boom(s.Pos, 3, 0.6)
end

-- Fallen Archon
function Lead.spear(s, _, _, boss)
	if s.Count then
		return -- thập tự toả từ người trùm, không có thương bay tới
	end
	local from = s.Pos - s.Dir * (s.Length + 4) + V(0, 6, 0)
	later(boss, math.max(0, s.At - 0.7), function()
		-- mũi thương hiện ở rìa sân, chờ phóng
		Shapes.group(SUN, Shapes.Spike, { CF = CFrame.lookAt(from, from + s.Dir) * A(-PI / 2, 0, 0), Scale = 9, Life = 0.7, Grow = 0.3, Hold = 0.98 })
		Shapes.glow(SUN, from, 3.4, { Life = 0.7, Grow = 0.5 })
	end)
end
function Hits.spear(s)
	eachLine(s, function(from, dir)
		local long = if s.Both then s.Length * 2 else s.Length
		Shapes.tube(SUN, CFrame.lookAt(from + V(0, 3.4, 0), from + dir * long + V(0, 3.4, 0)), long, s.Width * 0.3, { Life = 0.4, Extend = 0.1, Pulse = true })
		Shapes.glow(SUN, from + dir * long * 0.9 + V(0, 3, 0), 4, { Life = 0.35 })
	end)
	boom(s.Pos, if s.Count then 2.4 else 1, 1.4)
end
function Lead.halo(s, _, _, boss)
	local at = s.Pos
	Shapes.loop(SUN, { Frame = function(T)
		local k = math.min(1, T / s.At)
		return CF(at + V(0, 34 * (1 - k * k) + 1.4, 0))
	end, Radius = (s.Inner + s.Radius) / 2, From = 1, Width = 3.4, Life = s.At, Even = true, Core = true })
end
function Hits.halo(s)
	local at = ground(s.Pos)
	Shapes.shock(SUN, at, s.Radius, at.Y, { Life = 0.45, Height = 4, Thick = 1.6 })
	for i = 1, 8 do
		local p = at + dirOf(i / 8 * PI2) * (s.Inner + s.Radius) / 2
		Shapes.pillar(SUN, p, 26, 1.6, { Life = 0.4, Extend = 0.06 })
	end
	boom(at, 2, 1.2)
end
function Hits.holy(s)
	local at = ground(s.Pos)
	Shapes.pillar(SUN, at, 48, s.Radius * 0.3, { Life = 0.5, Extend = 0.06 })
	burst(SUN, at, s.Radius, { Glow = 0.6 })
	drops(at + V(0, 2, 0), 6, { WHITE, SUN.Light, SUN.Color }, 26, 1, at.Y, 0.7)
	boom(at, 1.6, 1.3)
end
function Hits.wing(s, _, _, boss)
	local start = os.clock() - s.At
	for i = 0, s.Count - 1 do
		local function heading(): number
			return Hazard.turn(s, os.clock() - start) + i / s.Count * PI2
		end
		-- mỗi cánh là năm lông vũ sáng xoè trong góc quạt
		for j = -2, 2 do
			local far = s.Radius * (1 - math.abs(j) * 0.05)
			Pixels.beam({
				Life = s.Last, Grow = 0.05, Hold = 0.93, Fade = 0.93, Segments = 6, Emission = 0.65, Z = (j % 2) * 0.3, Color = { WHITE, SUN.Light, SUN.Color }, Alpha = { 0.05, 0.2, 0.8 },
				Fn = function(_, T)
					local a = heading() + j * s.Angle * 0.42
					local from, to = s.Pos + dirOf(a) * 4 + V(0, 9, 0), s.Pos + dirOf(a) * far + V(0, 2 + math.sin(T * 6 + j) * 0.5, 0)
					return CF(from), CF(to), 0, 0, 2, far * s.Angle * 0.4
				end,
			})
		end
		during(boss, 0, s.Last, function(_, dt)
			if math.random() < dt * 10 then
				local p = s.Pos + dirOf(heading() + rnd(-0.9, 0.9) * s.Angle) * rnd(10, s.Radius) + V(0, rnd(1, 4), 0)
				spawn({ CF = CF(p) * A(rnd(0, 3), rnd(0, 3), 0), Vel = V(rnd(-3, 3), rnd(3, 8), rnd(-3, 3)), Spin = V(2, 3, 0), Size = V(0.5, 0.12, 1.7), Life = 0.9, Colors = { WHITE, SUN.Light }, Hold = 0.7 })
			end
		end)
	end
	boom(s.Pos, 2.2, 1.1, "reveal")
end
function Lead.final(s, _, _, boss)
	for _, spot in s.Safe do
		local at = ground(spot, s.Pos.Y)
		Shapes.loop(VOLT, { CF = CF(at + V(0, 1.3, 0)), Radius = s.SafeRadius, From = 0.9, Width = 1.4, Life = s.At, Even = true })
		Shapes.orb(ICE, 1.6, { At = at + V(0, 9, 0), Life = s.At, Grow = 0.1, Hold = 0.95 })
		Shapes.gust(ICE, at, s.SafeRadius * 0.9, { Life = s.At, High = 7, Count = 4 })
	end
	Shapes.orb(SUN, 7, { At = s.Pos + V(0, 34, 0), Life = s.At, Grow = 0.85, Hold = 0.97 })
	Shapes.inhale(SUN, function()
		return s.Pos + V(0, 34, 0)
	end, 34, 26, s.At)
	during(boss, 0, s.At, function(t, dt)
		if math.random() < dt * 12 * t then
			local p = s.Pos + dirOf(rnd(0, PI2)) * s.Radius * math.sqrt(rnd(0, 1))
			spawn({ CF = CF(p + V(0, 1, 0)), To = CF(p + V(0, 12, 0)), Size = V(0.3, 2.6, 0.3), Life = 0.6, Colors = { WHITE, SUN.Light }, Hold = 0.6 })
		end
	end)
end
function Hits.final(s)
	local at = ground(s.Pos)
	Shapes.pillar(SUN, at, 80, 9, { Life = 0.8, Extend = 0.05 })
	for i = 1, 3 do
		Shapes.shock(SUN, at, s.Radius * 1.05, at.Y, { Life = 0.45 + i * 0.14, Height = 9 - i * 2, Thick = 2, Delay = (i - 1) * 0.07, Light = i > 1 })
	end
	local n = Pixels.amount(14)
	for i = 1, n do
		local p = ground(at + dirOf(i * 2.4) * s.Radius * math.sqrt(i / n), s.Pos.Y)
		if Hazard.covers(s, p, s.At) then
			Shapes.pillar(SUN, p, 40, 1.8, { Life = 0.5, Delay = i / n * 0.2, Extend = 0.06 })
		end
	end
	Pixels.flash(at + V(0, 12, 0), SUN.Light, 60, 9, 0.6)
	boom(at, 4.5, 0.7)
end

-- Quái thường của bốn vùng cuối
function Hits.wisp(s, theme)
	local at = ground(s.Pos)
	Shapes.flame(theme, at + V(0, 0.6, 0), s.Radius * 1.1, 0, 0.7)
	for i = 1, 3 do
		Shapes.flame(theme, at + dirOf(i / 3 * PI2) * s.Radius * 0.6 + V(0, 0.5, 0), s.Radius * 0.6, 0.04 * i, 0.6)
	end
	Shapes.loop(theme, { CF = CF(at + V(0, 1.2, 0)), Radius = s.Radius, From = 0.3, Width = 1.1, Life = 0.35 })
	boom(at, 0.9, 1.4)
end
function Hits.miasma(s)
	local a = Hazard.turn(s, 0)
	for i = 1, 4 do
		jet("smoke", ground(s.Pos + dirOf(a + rnd(-0.6, 0.6) * s.Angle) * s.Radius * i / 4.4, s.Pos.Y) + V(0, 1.4, 0), MIRE.Color, { Count = 4, Size = 3 + i * 1.4, Speed = 7, Spread = 80, Alpha = 0.4 })
	end
	for i = -1, 1 do
		local dir = dirOf(a + i * s.Angle * 0.6)
		Shapes.comet(MIRE, function(T)
			return s.Pos + dir * (2 + s.Radius * 0.9 * math.min(1, T / 0.35)) + V(0, 2.4, 0)
		end, { Life = 0.42, Width = 2.6, Lag = 0.18, Lite = i ~= 0 })
	end
	boom(s.Pos, 1.2, 0.9)
end
function Hits.holyray(s)
	Shapes.tube(SUN, CFrame.lookAt(s.Pos + V(0, 3.4, 0), s.Pos + s.Dir * s.Length + V(0, 2, 0)), s.Length, s.Width * 0.32, { Life = 0.45, Extend = 0.08, Pulse = true })
	Shapes.glow(SUN, s.Pos + s.Dir * s.Length * 0.8 + V(0, 2, 0), 3.4, { Life = 0.35 })
	boom(s.Pos, 1.4, 1.4)
end

-- ===== Dáng trùm. Trả về bảng số cho EnemyRenderer: Y (nâng), Pitch, Wind, Strike, Loud (0-1), Yaw (hướng thế giới, radian), Hide, Flap =====
local Poses: { [string]: (number, any, any) -> any } = {}
local out = {}
local function pose(o)
	table.clear(out)
	for key, value in o do
		out[key] = value
	end
	return out
end
-- đòn bổ xuống tại giây at: lấy đà rồi đánh
local function chop(t: number, at: number): (number, number)
	if t < at then
		return math.clamp(t / math.max(0.1, at - 0.12), 0, 1), if t > at - 0.12 then (t - at + 0.12) / 0.12 else 0
	end
	return 0, math.max(0, 1 - (t - at) / 0.45)
end
function Poses.leap(t, act)
	local at = act.Time
	if t < 0.35 then
		return pose({ Y = -2.6 * math.sin(t / 0.35 * PI / 2), Wind = t / 0.35 })
	elseif t < at then
		local k = (t - 0.35) / (at - 0.35)
		return pose({ Y = act.High * 4 * k * (1 - k), Pitch = (k - 0.5) * 0.7, Loud = 0.4 })
	end
	local k = (t - at) / 0.4
	return pose({ Y = -2.4 * math.max(0, 1 - k), Strike = math.max(0, 1 - k) })
end
function Poses.cast(t, act)
	local wind, strike = chop(t, act.Time * 0.8)
	return pose({ Wind = wind, Loud = wind * 0.7, Y = wind * 1.2, Strike = strike * 0.6 })
end
function Poses.slam(t, act)
	local wind, strike = chop(t, act.Time)
	return pose({ Wind = wind, Strike = strike, Y = wind * 1.6 - strike * 0.8 })
end
function Poses.pound(t, act)
	local y, strike = 0, 0
	for _, beat in act.Beats do
		local d = t - beat
		if d > -0.55 and d < 0 then
			local k = (d + 0.55) / 0.55
			y = 13 * 4 * k * (1 - k)
		elseif d >= 0 and d < 0.35 then
			y, strike = -2.2 * (1 - d / 0.35), 1 - d / 0.35
		end
	end
	return pose({ Y = y, Strike = strike, Wind = if y > 0 then 0.5 else 0 })
end
function Poses.channel(t, act)
	local k = math.min(1, t / 0.5) * math.clamp((act.Time - t) / 0.3, 0, 1)
	return pose({ Y = (2.4 + math.sin(t * 5) * 0.4) * k, Loud = k * (0.75 + math.sin(t * 7) * 0.2), Wind = k * 0.5 })
end
function Poses.breath(t, act)
	local yaw = if act.Shape then Hazard.turn(act.Shape, t) else nil
	if t < act.At then
		return pose({ Wind = t / act.At, Y = t / act.At * 1.5, Yaw = yaw })
	end
	return pose({ Strike = 0.35, Loud = 0.55, Yaw = yaw })
end
function Poses.fly(t, act)
	local k = math.clamp(t / 0.7, 0, 1) * math.clamp((act.Time - t) / 0.6, 0, 1)
	k = k * k * (3 - 2 * k)
	return pose({ Y = act.High * k, Pitch = -0.22 * k, Flap = k, Strike = if t > act.Time then math.max(0, 1 - (t - act.Time) / 0.3) else 0 })
end
function Poses.gale(t, act)
	if t < act.At then
		return pose({ Wind = t / act.At, Y = 3 * t / act.At })
	end
	return pose({ Y = 3 + math.sin(t * 12) * 0.7, Flap = 1, Loud = 0.5, Wind = 0.4 + math.sin(t * 12) * 0.4 })
end
function Poses.blink(t, act, view)
	local at = act.Time
	if t < at - 0.3 then
		return pose({ Wind = t / at })
	elseif t < at - 0.06 then
		if not act.Gone then
			act.Gone = true
			dark(view.CFrame.Position + V(0, view.Height * 0.45, 0), view.Radius * 1.3, 0.35)
			Shapes.sparks(VOID, view.CFrame.Position + V(0, view.Height * 0.45, 0), 8, { Speed = 34 })
		end
		return pose({ Hide = true })
	elseif not act.Back then
		act.Back = true
		view.CFrame = view.Part.CFrame -- hiện thẳng ở chỗ mới, không trượt qua sân
	end
	return pose({ Strike = math.max(0, 1 - (t - at) / 0.45) })
end
function Poses.rage(t, act)
	local k = math.min(1, t / 0.3) * math.clamp((act.Time - t) / 0.3, 0, 1)
	return pose({ Loud = k * (0.85 + math.sin(t * 26) * 0.12), Y = 1.8 * k, Wind = 0.2 * k })
end

local function act(view, data, shapes)
	local fn = Poses[data.Kind]
	if not view or not fn or view.Staged then
		return
	end
	local start = os.clock()
	local item = table.clone(data)
	for _, s in shapes or {} do
		if s.Spin then
			item.Shape = s
		end
	end
	view.Act = function()
		local t = os.clock() - start
		if t > data.Time + 0.5 then
			view.Act = nil
			return nil
		end
		return fn(t, item, view)
	end
	view.Slam, view.Attack = nil, 0
end

-- ===== Nổi giận =====
local function rage(view, theme, boss: number, time: number)
	local at, r = view.CFrame.Position, view.Radius
	EnemyRenderer.roar(view, 1.6)
	Shapes.inhale(theme, function()
		return view.CFrame.Position + V(0, view.Height * 0.5, 0)
	end, r * 4, 18, time * 0.4)
	for i = 1, 3 do
		later(boss, time * (0.3 + i * 0.16), function()
			local p = view.CFrame.Position
			Shapes.shock(theme, p, r * (3 + i * 1.5), p.Y, { Life = 0.55, Height = 4, Thick = 1.5, Light = i > 1 })
			boom(p, 1.6, 0.6)
		end)
	end
	Shapes.pillar(theme, at, view.Height * 3, r * 0.6, { Life = 0.8, Delay = time * 0.45 })
	BossFx.Enraged:Fire(view.Def)
end

-- Quầng của trùm đang giận: hai dải sáng cuốn quanh người
local aura: { [any]: number } = setmetatable({}, { __mode = "k" }) :: any
local function auras(now: number)
	for part, view in EnemyRenderer.List do
		if view.Def.Boss and not view.Dying and part:GetAttribute("Rage") and now > (aura[view] or 0) and Pixels.near(view.CFrame.Position, 150) then
			aura[view] = now + 1.1
			local theme = Themes.of(Elements.ofEnemy(view.Def), view.Def.C)
			Shapes.gust(theme, function()
				return view.CFrame.Position + V(0, view.Lift or 0, 0)
			end, view.Radius * 1.35, { Life = 1.2, High = view.Height * 0.7, Count = 3, Width = 0.9 })
		end
	end
end

-- Tên chiêu trên đầu trùm
local function say(view, text: string, color: Color3)
	local anchor = Instance.new("Attachment")
	anchor.Name = "BossSay"
	anchor.Parent = Workspace.Terrain
	anchor.WorldPosition = view.CFrame.Position + V(0, view.Height + 4, 0)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(420, 60)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = if view.Def.Boss then 190 else 80
	gui.Adornee = anchor
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.FontFace = Look.Damage
	label.Text = text
	label.TextColor3 = color:Lerp(WHITE, 0.3)
	label.TextSize = if view.Def.Boss then 26 else 17
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Color = rgb(30, 16, 40)
	stroke.Parent = label
	label.Parent = gui
	gui.Parent = anchor
	task.delay(1.5, function()
		anchor:Destroy()
	end)
end

-- ===== Nhận gói =====
function BossFx.play(pack)
	local boss, color = pack.Boss, pack.Color
	local view
	for _, item in EnemyRenderer.List do
		if item.Id == boss then
			view = item
			break
		end
	end
	if pack.Cancel then
		for _, list in { agenda, runs, forces } do
			for i = #list, 1, -1 do
				if list[i].Boss == boss then
					if list[i].Stop then
						list[i].Stop()
					end
					table.remove(list, i)
				end
			end
		end
		Telegraphs.stop(boss)
		if view and not view.Staged then
			view.Act = nil
		end
		return
	end
	local theme = Themes.of(if view then Elements.ofEnemy(view.Def) else nil, color)
	for _, s in pack.Shapes or {} do
		Telegraphs.draw(s, if s.Fx == "puddle" then JELLY[2] elseif s.Fx == "mire" then MIRE.Color else color, boss)
		local fx = s.Fx
		if fx and Pixels.near(s.Pos, 260) then
			if Lead[fx] then
				Lead[fx](s, theme, view, boss)
			end
			if Hits[fx] then
				later(boss, s.At, function()
					BossFx.Fired[fx] = (BossFx.Fired[fx] or 0) + 1
					mild = pack.Mild == true
					Hits[fx](s, theme, view, boss)
					mild = false
				end)
			end
		end
	end
	if pack.Force then
		table.insert(forces, { Boss = boss, Start = os.clock(), Force = pack.Force })
	end
	if view then
		if pack.Pose then
			act(view, pack.Pose, pack.Shapes)
		end
		if pack.Say then
			say(view, pack.Say, color)
		end
		if pack.Rage then
			rage(view, theme, boss, pack.Pose.Time)
		end
		for _, from in pack.Heal or {} do
			local start = from + V(0, 3, 0)
			Shapes.orb(theme, 1.6, {
				Frame = function(k)
					return start:Lerp(view.CFrame.Position + V(0, view.Height * 0.5, 0), k * k) + V(0, math.sin(k * PI) * 8, 0)
				end, Life = 0.7, Hold = 0.95,
			})
		end
	end
end

-- Kéo, đẩy nhân vật của mình: chỉ dời theo mặt đất, không đụng tới đi lại và nhảy
local function push(dt: number, now: number)
	for i = #forces, 1, -1 do
		local item = forces[i]
		local f, t = item.Force, now - item.Start
		if t > f.At + f.Last then
			table.remove(forces, i)
		elseif t > f.At then
			local root = Effects.rootOf(Players.LocalPlayer)
			local gap = root and (f.Pos - root.Position) * flat
			if root and not root.Anchored and gap.Magnitude > 1 and gap.Magnitude < f.Radius and math.abs(f.Pos.Y - root.Position.Y) < 20 then
				root.CFrame += gap.Unit * math.min(f.Speed * dt, gap.Magnitude)
			end
		end
	end
end

function BossFx.start()
	Danger.start()
	Net.on("BossSkill", BossFx.play)
	RunService.RenderStepped:Connect(function(dt)
		local now = os.clock()
		for i = #agenda, 1, -1 do
			local item = agenda[i]
			if item and now >= item.At then
				table.remove(agenda, i)
				item.Fn()
			end
		end
		for i = #runs, 1, -1 do
			local item = runs[i]
			if now >= item.To then
				table.remove(runs, i)
				if item.Stop then
					item.Stop()
				end
			elseif now >= item.From then
				item.Fn(now - item.From, dt)
			end
		end
		push(dt, now)
		auras(now)
	end)
end

return BossFx
