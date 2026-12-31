--[[
	Khu trùm của từng đảo: biết người chơi vừa bước vào sân nào, và diễn màn ra mắt của trùm.
	- Bước vào khi trùm đang chờ và chưa ai đánh: máy chủ (BossService.doorStep) báo "BossScene", diễn khoảng 3,7 giây có máy quay riêng, tên trùm, bấm để bỏ qua.
	  Mỗi trùm một cách ra mắt (bảng Stages). Trong lúc đó nhân vật đứng yên, không ai đánh được; trận đang đánh dở thì vào thẳng.
	- Trùm trồi lên khi đang đứng trong sân: thêm vòng phép và cú nổ theo hệ vào cảnh trồi lên có sẵn của EnemyRenderer.
	- Trùm rút lui khi thời tiết tan: chìm xuống trong cột xoáy.
	Tiêu đề và bảng giờ nằm ở UI/Lairs, lớp phủ của màn ra mắt ở UI/BossTitle.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Elements = require(Shared.Config.Elements)
local Net = require(Shared.Net)
local Signal = require(Shared.Signal)
local WorldMap = require(Shared.WorldMap)
local Bosses = require(script.Parent.Parent.UI.Bosses)
local BossTitle = require(script.Parent.Parent.UI.BossTitle)
local Ambience = require(script.Parent.Ambience)
local Combat = require(script.Parent.Combat)
local Effects = require(script.Parent.Effects)
local EnemyRenderer = require(script.Parent.EnemyRenderer)
local Pixels = require(script.Parent.Pixels)
local Shapes = require(script.Parent.Shapes)
local Sound = require(script.Parent.Sound)
local Storms = require(script.Parent.Storms)
local Themes = require(script.Parent.Themes)

local BossScene = {
	Inside = nil :: any, -- mục trùm (UI/Bosses) của sân đang đứng trong
	Entered = Signal.new(), -- (mục) vừa bước vào khu trùm
	Appeared = Signal.new(), -- (mục) trùm trồi lên lúc đang đứng trong sân
	Playing = nil :: any, -- mục trùm đang diễn màn ra mắt
	Skip = nil :: (() -> ())?, -- kết thúc sớm màn đang diễn
	Played = {} :: { [string]: number }, -- [mã trùm] = số màn ra mắt đã diễn
}
local LENGTH, BLEND = 3.7, 0.5 -- giây cả màn, trong đó đoạn cuối máy quay trở về sau lưng người chơi
local REACH = 34 -- máy quay đứng cách tâm sân xa nhất chừng này
local SINK = 1.4 -- giây chìm xuống khi rút lui
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rnd, spawn = Pixels.rnd, Pixels.spawn
local PI, PI2 = math.pi, math.pi * 2

-- Đang ở cõi AFK hoặc trong phòng chế độ: không làm phiền
function BossScene.absent(): boolean
	return Ambience.Scene ~= nil
end

local function themeOf(def)
	return Themes.of(Elements.ofEnemy(def), def.C)
end

local function untouched(view): boolean
	return view.Hp >= ((view.Part:GetAttribute("MaxHp") or 1) :: number)
end

local function present(view): boolean
	return EnemyRenderer.List[view.Part] == view and not view.Dying
end

-- Con trùm thường trực của sân (không tính con do sự kiện thả ở chỗ khác)
local function find(entry)
	local arena = entry.Zone.Arena
	for _, view in EnemyRenderer.List do
		if view.Def == entry.Def and not view.Dying then
			local home = view.Part.Position
			if (Vector2.new(home.X, home.Z) - arena).Magnitude < entry.Zone.Lair.Radius then
				return view
			end
		end
	end
	return nil
end

-- ===== Các mảnh của màn ra mắt =====
-- Vòng phép dưới chân và hạt bị hút vào người trùm
local function omen(view, theme, time: number)
	local at, r = view.Part.Position, view.Radius
	Shapes.group(theme, Shapes.sigil(5, true), { CF = CF(at + V(0, 0.5, 0)), Scale = r * 2.6, Life = time + 0.5, Grow = 0.22, Hold = 0.8, Spin = V(0, 1.4, 0), Fade = true, Flash = true })
	Pixels.gather(at + V(0, view.Height * 0.45, 0), r * 3.4, theme.Color, 24, time, { Colors = theme.Colors, Size = 0.8 })
	Themes.motes(theme, at, r * 2.2, 10, { Over = time })
end

-- Nét riêng của trùm đi theo thời tiết: cột cát xoáy, vành tinh thể băng, sét đánh quanh sân
local function signature(entry, view, theme)
	local at, r = view.Part.Position, view.Radius
	if entry.Zone.Id == "desert" then
		Shapes.tornado(theme, function()
			return at
		end, view.Height * 1.9, r * 2.2, { Life = 1.3, Levels = 5, Per = 6, Turn = 11, Matte = true })
	elseif entry.Zone.Id == "crystal" then
		for i = 1, 3 do
			task.delay((i - 1) * 0.13, function()
				local a = i / 3 * PI2 + 0.6
				local spot = at + V(math.cos(a), 0, math.sin(a)) * r * 3
				Storms.bolt(spot, 60, 0.8)
				Pixels.flash(spot + V(0, 4, 0), theme.Color, 44, 6, 0.3)
			end)
		end
	elseif entry.Zone.Id == "thunder" then
		for i = 1, 4 do
			task.delay((i - 1) * 0.09, function()
				local a = i / 4 * PI2 + 0.4
				local spot = at + V(math.cos(a), 0, math.sin(a)) * r * 2.4
				Storms.bolt(spot, 64, 0.9, Storms.GOLD)
				Pixels.flash(spot + V(0, 4, 0), Color3.fromRGB(255, 232, 120), 44, 6, 0.3)
			end)
		end
	else
		Shapes.pillar(theme, at, view.Height * 3.4, r * 0.5, { Life = 0.55, Extend = 0.1 })
	end
end

-- Chạm đất: sóng xung kích, hai vành gai của hệ, cú nổ
local function impact(entry, view, theme)
	local at, r = view.Part.Position, view.Radius
	local tall = math.min(8.5, view.Height * 0.6) -- gai không cao quá để còn thấy mặt trùm
	signature(entry, view, theme)
	Shapes.shock(theme, at, r * 7, at.Y, { Life = 0.7, Height = 4.2, Thick = 1.8 })
	Shapes.shock(theme, at, r * 11, at.Y, { Life = 0.95, Height = 2.6, Delay = 0.12, Light = true })
	Themes.spikes(theme, at, r * 2.6, 8, tall, 0.04, at.Y)
	Themes.spikes(theme, at, r * 4.2, 11, tall * 0.7, 0.14, at.Y)
	Shapes.flare(theme, at + V(0, r * 0.6, 0), r * 2.2, { Life = 0.26 })
	Shapes.blaze(theme, at, r * 3, at.Y, { Life = 0.5, Lift = 1.1 })
	Shapes.sparks(theme, at + V(0, r * 0.6, 0), 9, { Speed = r * 9, Size = 1.4 })
	Pixels.flash(at + V(0, r, 0), theme.Color, 60, 7, 0.4)
	for i = 1, Pixels.amount(14) do
		local a = i * 2.4
		spawn({ Shape = "Ball", Pos = at + V(0, 1, 0), Vel = V(math.cos(a), rnd(0.8, 1.7), math.sin(a)) * rnd(14, 34), Gravity = 60, Floor = at.Y + 1, Size = rnd(0.8, 2), Life = rnd(0.7, 1.1), Colors = { theme.Light, theme.Color, theme.Deep } })
	end
	Themes.motes(theme, at, r * 3.4, 14, { Delay = 0.3, Over = 0.9 })
	Effects.shake(2.6)
	Sound.play("boom", 0.6)
end

local function stamp(entry)
	local id = entry.Def.Id
	BossScene.Played[id] = (BossScene.Played[id] or 0) + 1
end

-- ===== Màn ra mắt có máy quay =====
local function ease(k: number): number
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end
local function dirOf(a: number): Vector3
	return V(math.cos(a), 0, math.sin(a))
end

--[[
	Mỗi trùm một cảnh. Khung `front`: gốc ở chân trùm, -Z hướng ra cửa sân; h = chiều cao, r = bán kính trùm.
	  Reach: máy quay xa nhất (cổng của sân dựng gần). Land: giây chạm đất (cú nổ, tên trùm hiện sau đó một nhịp). Roar: giây gầm
	  Cam: { giây, vị trí (theo h, trong khung front, Z âm = phía cửa), điểm nhìn cao (theo h), nghiêng? }
	  Start(c): cảnh dẫn. Pose(t, c) -> dáng cho EnemyRenderer (như view.Act). Hit(c): lúc chạm đất
	c = { View, Theme, At, Front, H, R, Later(giây, hàm) }
]]
local Stages: { [string]: any } = {}

-- King Slime: rơi từ trên trời xuống, bẹp ra rồi nảy hai cái
Stages.slimeking = {
	Land = 1.25, Roar = 2.25,
	Cam = { { 0, V(1.4, 0.35, -2.9), 3.2 }, { 0.75, V(1.3, 0.35, -2.8), 2.6 }, { 1.25, V(1.1, 0.4, -2.9), 0.7 }, { 2.2, V(-0.7, 0.45, -2.5), 0.62 }, { 3.2, V(-0.9, 0.5, -2.2), 0.6 } },
	Start = function(c)
		-- bóng đen dưới đất lớn dần
		spawn({ Shape = "Cylinder", CF = CF(c.At + V(0, 0.95, 0)) * Shapes.Upright, Life = 1.25, Colors = { Color3.fromRGB(24, 20, 50) }, Matte = true, Alpha = 0.45, SizeFn = function(_, k)
			return V(0.08, c.R * 2.6 * k + 0.5, c.R * 2.6 * k + 0.5)
		end })
		Shapes.comet(c.Theme, function(T)
			local k = math.clamp((T - 0.35) / 0.9, 0, 1)
			return c.At + V(0, 95 * (1 - k * k) + c.H * 0.6, 0)
		end, { Life = 1.25, Width = c.R * 1.7, Lag = 0.12 })
	end,
	Pose = function(t, c)
		if t < 1.25 then
			local k = math.clamp((t - 0.35) / 0.9, 0, 1)
			return { Y = 95 * (1 - k * k), Pitch = 0.1 }
		end
		-- nảy: 2 cái thấp dần
		local d = t - 1.25
		local y = if d < 0.16 then -c.H * 0.3 * math.sin(d / 0.16 * PI) elseif d < 0.62 then c.H * 0.42 * 4 * ((d - 0.16) / 0.46) * (1 - (d - 0.16) / 0.46) elseif d < 0.9 then c.H * 0.14 * 4 * ((d - 0.62) / 0.28) * (1 - (d - 0.62) / 0.28) else 0
		return { Y = y }
	end,
	Hit = function(c)
		local blue, light = c.View.Def.A, c.View.Def.A:Lerp(Color3.new(1, 1, 1), 0.5)
		for i = 1, Pixels.amount(26) do
			local a = i * 2.4
			spawn({ Shape = "Ball", Pos = c.At + V(0, 2, 0), Vel = V(math.cos(a), rnd(0.9, 1.8), math.sin(a)) * rnd(16, 38), Gravity = 60, Floor = c.At.Y + 1.2, Size = rnd(1, 3), Life = rnd(0.9, 1.4), Colors = { if i % 3 == 0 then light else blue }, Hold = 0.6 })
		end
	end,
}

-- Elder Treant: rễ trồi lên quanh sân, thân cây vươn khỏi mặt đất
Stages.elder = {
	Land = 1.75, Roar = 2.1, Reach = 31,
	Cam = { { 0, V(-1.3, 0.16, -1.7), 0.05 }, { 0.9, V(-1.2, 0.2, -1.8), 0.3 }, { 1.8, V(-0.3, 0.34, -1.95), 0.6 }, { 3.2, V(0.45, 0.42, -1.75), 0.62 } },
	Start = function(c)
		for i = 1, 9 do
			local a = i / 9 * PI2
			c.Later(0.1 + i * 0.11, function()
				Themes.spike(c.Theme, c.At + dirOf(a) * c.R * 2.4 + V(0, 0.6, 0), c.H * 0.4)
				Pixels.burst(c.At + dirOf(a) * c.R * 1.8 + V(0, 1, 0), Color3.fromRGB(122, 90, 60), 4, { Speed = 16, Up = 1.2, Matte = true })
			end)
		end
		for i = 0, 5 do
			c.Later(i * 0.26, function()
				Effects.shake(0.9)
				Themes.motes(c.Theme, c.At + V(0, c.H * 0.4, 0), c.R * 3, 6, { Over = 0.3 })
			end)
		end
	end,
	Pose = function(t, c)
		local k = ease((t - 0.35) / 1.35)
		local shake = if k > 0 and k < 1 then math.sin(t * 60) * 0.02 else 0
		return { Y = -(c.H + 3) * (1 - k), Pitch = shake, Wind = if t < 1.75 then 0.7 * k else 0 }
	end,
	Hit = function(c)
		Shapes.gust(c.Theme, c.At + V(0, 1, 0), c.R * 2.2, { Life = 0.9, High = c.H * 0.8, Count = 5, Width = 1.2 })
	end,
}

-- Undying Pharaoh: cột nắng giáng vào bão cát, bão tan thì hiện ra
Stages.pharaoh = {
	Land = 1.5, Roar = 2.2, Reach = 31,
	Cam = { { 0, V(1.7, 1.5, -2), 0.7 }, { 1.4, V(0.9, 0.7, -2.3), 0.6 }, { 2, V(0.2, 0.42, -2), 0.6 }, { 3.2, V(-0.3, 0.4, -1.6), 0.64 } },
	Start = function(c)
		local sand = Themes.of("Earth", Color3.fromRGB(236, 190, 104))
		Shapes.tornado(sand, function()
			return c.At
		end, c.H * 1.6, c.R * 3, { Life = 1.6, Levels = 5, Per = 5, Turn = 12, Ribbons = 10 })
		Shapes.inhale(c.Theme, function()
			return c.At + V(0, c.H * 0.5, 0)
		end, c.R * 5, 16, 1.3)
		Shapes.pillar(Themes.of("Light", Color3.fromRGB(255, 206, 84)), c.At, 90, c.R * 0.9, { Life = 1, Delay = 1.25, Extend = 0.12 })
	end,
	Pose = function(t, c)
		if t < 1.35 then
			return { Hide = true }
		end
		return { Y = c.H * 0.34 * (1 - ease((t - 1.35) / 0.8)), Loud = 0.6 * (1 - ease((t - 1.35) / 0.8)) }
	end,
}

-- Ice Queen: hạ xuống từ từ giữa vòng tuyết xoáy, chạm đất thì tinh thể nở quanh chân
Stages.icequeen = {
	Land = 1.9, Roar = 2.35,
	Cam = { { 0, V(-1.2, 1.7, -1.5), 1.8 }, { 1, V(-0.5, 1.1, -1.8), 1.1 }, { 1.9, V(0.4, 0.5, -2), 0.6 }, { 3.2, V(0.6, 0.46, -1.6), 0.62 } },
	Start = function(c)
		Shapes.helix(c.Theme, CFrame.lookAt(c.At, c.At + V(0, 1, 0), V(1, 0, 0)), { Length = c.H * 2.2, Radius = c.R * 1.4, Radius2 = c.R * 3.4, Turns = 2.2, Count = 3, Width = 1.4, Life = 1.9, Speed = 5, Extend = 0.5 })
		for i = 0, 7 do
			c.Later(i * 0.22, function()
				Themes.motes(c.Theme, c.At + V(0, c.H * (1.5 - i * 0.15), 0), c.R * 2.4, 5, { Over = 0.3 })
			end)
		end
	end,
	Pose = function(t, c)
		local k = ease(t / 1.85)
		return { Y = c.H * 1.35 * (1 - k), Yaw = c.Yaw + (1 - k) * PI * 1.5, Loud = 0.5 * (1 - k) }
	end,
	Hit = function(c)
		for ring = 1, 2 do
			for i = 1, 7 + ring * 3 do
				local a = i / (7 + ring * 3) * PI2
				local at = c.At + dirOf(a) * c.R * (1.3 + ring * 1.5)
				Shapes.group(c.Theme, Shapes.Spike, { CF = CF(at) * CFrame.Angles(math.sin(a) * 0.35, 0, -math.cos(a) * 0.35), Scale = c.H * (0.36 - ring * 0.07), Life = 1.8, Delay = ring * 0.08, Grow = 0.08, Hold = 0.88, Flash = 0.08 })
			end
		end
	end,
}

-- Demon Dragon: bay qua đầu máy quay rồi đáp xuống giữa sân
Stages.dragon = {
	Land = 1.7, Roar = 2.1,
	Cam = { { 0, V(0.3, 0.12, -2.6), 2.4 }, { 0.8, V(0.3, 0.14, -2.6), 1.5 }, { 1.7, V(0.1, 0.2, -2.4), 0.6 }, { 3.2, V(-0.25, 0.3, -1.9), 0.62 } },
	Pose = function(t, c)
		if t > 1.75 then
			return { Strike = math.max(0, 1 - (t - 1.75) / 0.4) }
		end
		local k = math.clamp(t / 1.7, 0, 1)
		-- từ sau lưng máy quay lao tới, bổ nhào rồi ngửa thân đáp
		local z = -c.H * 6 * (1 - k) ^ 1.3
		local y = c.H * (2.3 * (1 - k) ^ 0.8) * (1 - ease((k - 0.75) / 0.25) * 0.5)
		local cf = c.Front * CF(math.sin(k * PI) * c.H * 0.5, y, z) * A(0, PI * (1 - ease((k - 0.55) / 0.4)), math.sin(k * PI2) * 0.2)
		return { CF = cf, Flap = 1, Loud = if k > 0.8 then 0.4 else 0, Pitch = -0.15 + 0.5 * ease((k - 0.7) / 0.3) }
	end,
	Hit = function(c)
		for i = 1, 9 do
			Shapes.flame(c.Theme, c.At + dirOf(i / 9 * PI2) * c.R * 2.3 + V(0, 0.8, 0), c.H * 0.45, i * 0.02, 1.4)
		end
	end,
}

-- Void Lord: cổng hư không mở giữa không trung, bước ra
Stages.voidlord = {
	Land = 1.6, Roar = 2.15,
	Cam = { { 0, V(1.5, 0.7, -2.1), 0.6, 0.2 }, { 1.1, V(0.7, 0.4, -2.2), 0.55, 0.08 }, { 1.8, V(0, 0.3, -2.1), 0.58, 0 }, { 3.2, V(-0.4, 0.34, -1.75), 0.62, -0.05 } },
	Start = function(c)
		local gate = c.Front * CF(0, c.H * 0.52, c.R * 0.9)
		local face = gate * A(PI / 2, 0, 0)
		for i = 1, 3 do
			Shapes.loop(c.Theme, { CF = face * CF(0, i * 0.4, 0), Radius = c.H * (0.4 + i * 0.09), From = 0.05, Width = 3 - i * 0.7, Life = 2.2, Core = i == 2, Even = true })
		end
		spawn({ Shape = "Cylinder", CF = gate * A(0, PI / 2, 0), Life = 2.1, Colors = { Color3.fromRGB(20, 8, 44) }, Matte = true, SizeFn = function(_, k)
			local d = c.H * 0.94 * ease(k * 5) * (1 - ease((k - 0.85) / 0.15)) + 0.1
			return V(0.3, d, d)
		end })
		Shapes.inhale(c.Theme, function()
			return gate.Position
		end, c.H * 1.1, 22, 1.3)
		for i = 1, 4 do
			c.Later(0.25 + i * 0.27, function()
				local spot = c.At + dirOf(i * 1.9) * c.R * 3
				Shapes.bolt(c.Theme, gate.Position + V(0, c.H * 0.4, 0), spot + V(0, 1, 0), { Size = 1.6, Life = 0.28, Forks = 2 })
				Pixels.flash(spot + V(0, 4, 0), c.Theme.Color, 40, 6, 0.25)
				Sound.play("boom", 1.3)
			end)
		end
	end,
	Pose = function(t, c)
		if t < 0.95 then
			return { Hide = true }
		end
		local k = ease((t - 0.95) / 0.7)
		return { CF = c.Front * CF(0, 0, c.R * 1.5 * (1 - k)), Y = c.H * 0.2 * (1 - k), Wind = 0.5 * (1 - k) }
	end,
}

-- Mire Witch: vạc bùn sôi sủi giữa sân, phù thuỷ xoay tròn trồi lên trong khói độc
Stages.mirewitch = {
	Land = 1.8, Roar = 2.25, Reach = 31,
	Cam = { { 0, V(-1.5, 0.5, -1.7), 0.1 }, { 1, V(-1, 0.45, -1.9), 0.35 }, { 1.9, V(0.3, 0.42, -2), 0.58 }, { 3.2, V(0.55, 0.45, -1.6), 0.62 } },
	Start = function(c)
		local mud, slime = Color3.fromRGB(38, 62, 46), Color3.fromRGB(150, 226, 74)
		spawn({ Shape = "Cylinder", CF = CF(c.At + V(0, 0.95, 0)) * Shapes.Upright, Life = 2.3, Colors = { mud }, Matte = true, SizeFn = function(_, k)
			local d = c.R * 4.4 * ease(k * 4) * (1 - ease((k - 0.85) / 0.15)) + 0.1
			return V(0.12, d, d)
		end })
		for i = 1, Pixels.amount(26) do
			local p = c.At + dirOf(i * 2.4) * c.R * 2 * math.sqrt(rnd(0, 1))
			spawn({ Shape = "Ball", CF = CF(p + V(0, 0.8, 0)), To = CF(p + V(0, rnd(3, 7), 0)), Size = rnd(0.8, 2.2), Life = 0.7, Delay = i * 0.06, Colors = { slime, mud }, Alpha = 0.15, Grow = 0.6, Hold = 0.85 })
		end
		Shapes.tornado(c.Theme, function()
			return c.At
		end, c.H * 1.4, c.R * 2.2, { Life = 1.5, Delay = 0.4, Levels = 5, Per = 5, Turn = 8 })
	end,
	Pose = function(t, c)
		local k = ease((t - 0.5) / 1.25)
		return { Y = -(c.H + 3) * (1 - k), Yaw = c.Yaw + (1 - k) * PI * 2, Wind = 0.6 * k * (1 - ease((t - 1.6) / 0.4)), Loud = if t < 1.8 then 0.4 * k else 0 }
	end,
	Hit = function(c)
		for i = 1, 8 do
			Shapes.flame(c.Theme, c.At + dirOf(i / 8 * PI2) * c.R * 2.4 + V(0, 0.8, 0), c.H * 0.36, i * 0.03, 1.2)
		end
	end,
}

-- Crimson Shogun: cánh hoa bay ngang, một vệt chém loé lên, tướng quân lướt từ cuối sân tới rồi dừng khựng
Stages.shogun = {
	Land = 1.45, Roar = 2.2, Reach = 31,
	Cam = { { 0, V(1.6, 0.25, -1.9), 0.5 }, { 1, V(1.1, 0.3, -2.1), 0.5 }, { 1.45, V(0.2, 0.34, -2.2), 0.55 }, { 3.2, V(-0.5, 0.4, -1.65), 0.62 } },
	Start = function(c)
		local rose = Themes.of("Nature", Color3.fromRGB(255, 104, 172))
		for i = 1, Pixels.amount(44) do
			local p = (c.Front * CF(rnd(-26, -8), rnd(1, 14), rnd(-22, 12))).Position
			spawn({ CF = CF(p) * A(rnd(0, 3), rnd(0, 3), 0), Vel = c.Front.RightVector * rnd(12, 24) + V(0, rnd(-2, 2), 0), Spin = V(rnd(-5, 5), rnd(-5, 5), 0), Size = V(0.9, 0.12, 0.6), Life = rnd(1.4, 2.2), Delay = i * 0.03, Colors = { rose.Light, rose.Color }, Hold = 0.85 })
		end
		c.Later(1.3, function()
			-- một đường kiếm ngang màn hình, đúng lúc tướng quân dừng lại
			local mid = c.Front * CF(0, c.H * 0.5, -c.R * 1.6)
			Shapes.ray(rose, (mid * CF(-c.H * 1.7, -2, 0)).Position, (mid * CF(c.H * 1.7, 3, 0)).Position, { Width = 1.6, Life = 0.35, Extend = 0.12 })
			Sound.play("boom", 1.7)
		end)
	end,
	Pose = function(t, c)
		if t < 0.85 then
			return { Hide = true }
		end
		local k = 1 - (1 - math.clamp((t - 0.85) / 0.55, 0, 1)) ^ 3
		return { CF = c.Front * CF(0, 0, c.H * 1.8 * (1 - k)), Pitch = -0.2 * (1 - k), Wind = 0.8 * (1 - k), Strike = if t > 1.35 then math.max(0, 1 - (t - 1.35) / 0.5) else 0 }
	end,
	Hit = function(c)
		local rose = Themes.of("Nature", Color3.fromRGB(255, 104, 172))
		for i = 1, Pixels.amount(30) do
			local a = i * 2.4
			spawn({ CF = CF(c.At + V(0, 2, 0)) * A(rnd(0, 3), a, 0), Vel = V(math.cos(a), rnd(0.5, 1.2), math.sin(a)) * rnd(12, 30), Gravity = 16, Spin = V(4, 5, 0), Size = V(1, 0.14, 0.7), Life = rnd(1, 1.7), Colors = { rose.Light, rose.Color }, Hold = 0.8 })
		end
	end,
}

-- Thunder Roc: sét đánh quanh sân, chim lượn vòng trên cao rồi bổ thẳng xuống
Stages.thunderroc = {
	Land = 1.7, Roar = 2.1,
	Cam = { { 0, V(-0.5, 0.14, -2.6), 2.6 }, { 1, V(-0.4, 0.14, -2.6), 2 }, { 1.7, V(0, 0.22, -2.4), 0.6 }, { 3.2, V(0.35, 0.34, -1.9), 0.6 } },
	Start = function(c)
		for i = 1, 5 do
			c.Later(i * 0.26, function()
				local spot = c.At + dirOf(i * 2.2) * c.R * 3.2
				Storms.bolt(spot, 70, 1, Storms.GOLD)
				Pixels.flash(spot + V(0, 5, 0), Color3.fromRGB(255, 236, 130), 46, 5, 0.25)
				Sound.play("boom", 1.4)
			end)
		end
	end,
	Pose = function(t, c)
		if t > 1.75 then
			return { Strike = math.max(0, 1 - (t - 1.75) / 0.4) }
		elseif t < 1.15 then
			-- một vòng lượn trên đầu, nghiêng cánh vào trong
			local a = -PI / 2 + t / 1.15 * PI2
			local p = V(math.cos(a), 0, math.sin(a)) * c.H * 1.5
			local at = c.Front * CF(p.X, c.H * 2.5, p.Z + c.H * 1.5) * A(0, -a + PI, 0) * A(0, 0, -0.45)
			return { CF = at, Flap = 0.8 }
		end
		local k = math.clamp((t - 1.15) / 0.55, 0, 1)
		return { CF = c.Front * CF(0, c.H * 2.5 * (1 - k * k), 0), Pitch = -0.8 * (1 - k), Flap = 1, Loud = if k > 0.7 then 0.5 else 0 }
	end,
	Hit = function(c)
		Shapes.gust(c.Theme, c.At + V(0, 1, 0), c.R * 2.4, { Life = 0.8, High = c.H * 0.6, Count = 5, Width = 1.3 })
	end,
}

-- Fallen Archon: cột sáng mở ra giữa trời, hạ xuống chậm, chạm đất thì cánh sáng bung
Stages.archon = {
	Land = 1.95, Roar = 2.4, Reach = 31,
	Cam = { { 0, V(0.9, 0.2, -2.1), 2.2 }, { 1.1, V(0.6, 0.28, -2.2), 1.3 }, { 1.95, V(0, 0.32, -2.15), 0.6 }, { 3.2, V(-0.4, 0.38, -1.7), 0.64 } },
	Start = function(c)
		local dawn = Themes.of("Light", Color3.fromRGB(255, 206, 84))
		Shapes.pillar(dawn, c.At, 90, c.R * 0.8, { Life = 1.9, Extend = 0.2 })
		for i = 1, 3 do
			Shapes.loop(dawn, { Frame = function(T)
				return CF(c.At + V(0, c.H * (2.6 - i * 0.5) * (1 - ease(T / 1.9)) + 1.4 + i * 0.3, 0)) * A(0.12 * i, T * 2, 0)
			end, Radius = c.R * (1.4 + i * 0.7), From = 0.4, Width = 1.6, Life = 2, Even = true, Core = i == 2 })
		end
		for i = 1, Pixels.amount(24) do
			local p = c.At + V(rnd(-1, 1) * c.R * 4, c.H * rnd(1.2, 2.4), rnd(-1, 1) * c.R * 4)
			spawn({ CF = CF(p) * A(rnd(0, 3), rnd(0, 3), 0), Vel = V(rnd(-2, 2), rnd(-9, -5), rnd(-2, 2)), Spin = V(1.4, 2, 0), Size = V(0.5, 0.12, 1.8), Life = rnd(1.8, 2.8), Delay = i * 0.05, Colors = { Color3.new(1, 1, 1), dawn.Light }, Hold = 0.85 })
		end
	end,
	Pose = function(t, c)
		local k = ease((t - 0.3) / 1.6)
		return { Y = c.H * 2.1 * (1 - k), Loud = 0.7 * (1 - k), Flap = 0.5 * (1 - k) }
	end,
	Hit = function(c)
		local dawn = Themes.of("Light", Color3.fromRGB(255, 206, 84))
		for i = 1, 8 do
			Shapes.pillar(dawn, c.At + dirOf(i / 8 * PI2) * c.R * 3, 34, 1.4, { Life = 0.6, Delay = i * 0.03, Extend = 0.08 })
		end
	end,
}

-- Máy quay lúc t: đi mượt qua các mốc
local function lens(stage, c, t: number): CFrame
	local keys = stage.Cam
	local a, b = keys[1], keys[#keys]
	for i = 1, #keys - 1 do
		if t >= keys[i][1] and t < keys[i + 1][1] then
			a, b = keys[i], keys[i + 1]
		end
	end
	local k = if t >= keys[#keys][1] then 1 else ease((t - a[1]) / math.max(0.01, b[1] - a[1]))
	local way = a[2]:Lerp(b[2], k) * c.H
	-- ở trong sân: cổng và cột dựng ngoài vòng này
	local far = math.sqrt(way.X * way.X + way.Z * way.Z)
	local reach = stage.Reach or REACH
	if far > reach then
		way = V(way.X * reach / far, way.Y, way.Z * reach / far)
	end
	local eye = (c.Front * CF(way)).Position
	-- không chui xuống đất
	local floor = WorldMap.height(eye.X, eye.Z) + 2.5
	if eye.Y < floor then
		eye = V(eye.X, floor, eye.Z)
	end
	local look = c.At + V(0, (a[3] + (b[3] - a[3]) * k) * c.H, 0)
	return CFrame.lookAt(eye, look) * A(0, 0, (a[4] or 0) + ((b[4] or 0) - (a[4] or 0)) * k)
end

-- Trùm đang đứng chờ, người chơi vừa bước vào. done() gọi khi xong hoặc bị bỏ qua
function BossScene.entrance(entry, view, done: (() -> ())?)
	if BossScene.Skip then
		BossScene.Skip()
	end
	stamp(entry)
	BossScene.Playing = entry
	Combat.Locked = true
	local camera = Workspace.CurrentCamera
	local root = Effects.rootOf(Players.LocalPlayer)
	local character = root and root.Parent
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local at = view.Part.Position
	local way = WorldMap.LairFront[entry.Zone.Id]
	local front = CFrame.lookAt(at, at + V(way.X, 0, way.Y))
	local home, was = camera.CFrame, camera.CameraType
	local stage, theme = Stages[entry.Def.Id] or Stages.elder, themeOf(view.Def)
	local agenda: { any } = {}
	local c: any = { View = view, Theme = theme, At = at, Front = front, Yaw = math.atan2(way.Y, way.X), H = view.Height, R = view.Radius, Later = function(time: number, fn: () -> ())
		table.insert(agenda, { time, fn })
	end }
	local t, over, roared = 0, false, false
	local title = BossTitle.show(entry.Def.Name, `Lv.{entry.Def.Level}   {entry.Zone.Lair.Name}`, entry.Zone.Color, function()
		if BossScene.Skip then
			BossScene.Skip()
		end
	end)
	if root then
		root.Anchored = true
	end
	camera.CameraType = Enum.CameraType.Scriptable
	view.Reach = 0 -- thanh máu trùm trượt xuống khi vào trận
	view.Staged = true -- BossFx không chen dáng chiêu vào
	local bar = view.Rig.Root:FindFirstChild("Health")
	if bar then
		bar.Enabled = false
	end
	view.Act = function()
		local pose = if roared then {} else stage.Pose(t, c)
		-- đứng đúng chỗ máy quay nhìn, dù hình còn đang trượt theo vị trí máy chủ
		pose.CF = pose.CF or if pose.Yaw then CF(at) * A(0, -pose.Yaw - PI / 2, 0) else front
		return pose
	end
	if stage.Start then
		stage.Start(c)
	end
	c.Later(stage.Land, function()
		impact(entry, view, theme)
		if stage.Hit then
			stage.Hit(c)
		end
	end)
	c.Later(stage.Land + 0.25, title.Name)
	c.Later(stage.Roar, function()
		EnemyRenderer.roar(view, 1.8)
		roared = true -- dáng gầm thường của EnemyRenderer
	end)
	Sound.play("reveal", 0.5)

	local function finish()
		if over then
			return
		end
		over = true
		RunService:UnbindFromRenderStep("BossScene")
		BossScene.Skip, BossScene.Playing = nil, nil
		Combat.Locked = false
		view.Act, view.Reach, view.Staged = nil, nil, nil
		view.CFrame = front.Rotation + view.Part.Position
		if bar and bar.Parent then
			bar.Enabled = true
		end
		if root and root.Parent then
			root.Anchored = false
		end
		title.Close()
		-- vào phòng, vào cõi AFK giữa chừng thì chỗ khác đã cầm máy quay
		if not BossScene.absent() then
			camera.CameraType = if was == Enum.CameraType.Scriptable then was else Enum.CameraType.Custom
			camera.CFrame = home
			if humanoid and humanoid.Parent then
				camera.CameraSubject = humanoid
			end
		end
		if done then
			done()
		end
	end
	BossScene.Skip = finish
	RunService:BindToRenderStep("BossScene", Enum.RenderPriority.Camera.Value, function(dt)
		t += dt
		if t >= LENGTH or not present(view) or not root or not root.Parent or not humanoid or humanoid.Health <= 0 or BossScene.absent() then
			finish()
			return
		end
		for i = #agenda, 1, -1 do
			local item = agenda[i]
			if t >= item[1] then
				table.remove(agenda, i)
				item[2]()
			end
		end
		local cf = lens(stage, c, t)
		if t > LENGTH - BLEND then
			cf = cf:Lerp(home, ease((t - LENGTH + BLEND) / BLEND))
		end
		camera.CFrame = cf
	end)
end

-- Máy chủ báo: mình vừa bước vào sân của con trùm chưa ai đánh
local function invited(id: number)
	local limit = os.clock() + 1.5
	local function finished()
		task.spawn(Net.call, "BossSceneDone")
	end
	repeat
		for _, view in EnemyRenderer.List do
			local entry = Bosses.ById[view.Def.Id]
			if view.Id == id and entry then
				if untouched(view) and not view.Entrance then
					BossScene.entrance(entry, view, finished)
				else
					finished()
				end
				return
			end
		end
		task.wait(0.1)
	until os.clock() > limit
	finished()
end

-- Trùm đang trồi lên từ đất ngay trước mặt
function BossScene.rising(entry, view)
	stamp(entry)
	view.Scened = true
	local theme = themeOf(view.Def)
	local left = view.PopTime * (1 - view.Pop)
	view.Reach = 0
	omen(view, theme, math.max(0.3, left - 0.1))
	BossScene.Appeared:Fire(entry)
	task.delay(left, function()
		view.Reach = nil
		if present(view) then
			impact(entry, view, theme) -- tiếng gầm do EnemyRenderer lo
		end
	end)
end

-- Rút lui: xoay tít rồi chìm xuống trong cột xoáy
local function leave(view, dt: number)
	local theme = themeOf(view.Def)
	if view.Dying == 0 then
		local at = view.CFrame.Position
		Shapes.group(theme, Shapes.sigil(5, true), { CF = CF(at + V(0, 0.5, 0)), Scale = view.Radius * 2.4, Life = SINK + 0.2, Spin = V(0, -2, 0), Fade = true })
		Shapes.tornado(theme, function()
			return at
		end, view.Height * 1.5, view.Radius * 1.9, { Life = SINK, Levels = 5, Per = 6, Turn = 12, Close = 0.6, Matte = true })
		Themes.motes(theme, at, view.Radius * 2.2, 14, { Over = SINK })
		if Pixels.near(at, 120) then
			Sound.play("reveal", 0.45)
			Effects.shake(0.8)
		end
	end
	view.Dying += dt
	local k = math.min(1, view.Dying / SINK)
	view.Rig.Root.CFrame = view.CFrame * CF(0, -(view.Height + 3) * k * k, 0) * A(0, k * k * 7, 0)
	if k >= 1 and not view.Burst then
		view.Burst = true
		Shapes.puffs(theme, view.CFrame.Position + V(0, 1, 0), view.Radius * 1.4, 7, { Flat = true })
	end
end

-- ===== Theo dõi người chơi =====
local function lairAt(position: Vector3)
	if position.Y > 280 or position.X > 1500 or BossScene.absent() then
		return nil -- đang ở phòng riêng hoặc cõi AFK
	end
	local spot = Vector2.new(position.X, position.Z)
	for _, entry in Bosses.List do
		-- đã ở trong thì ra hẳn ngoài vài stud mới tính là rời đi
		if (spot - entry.Zone.Arena).Magnitude < entry.Zone.Lair.Radius + (if BossScene.Inside == entry then 8 else 0) then
			return entry
		end
	end
	return nil
end

function BossScene.start()
	EnemyRenderer.Leave = leave
	Net.on("BossScene", invited)
	local tremor = 0
	task.spawn(function()
		while true do
			task.wait(0.2)
			local root = Effects.rootOf(Players.LocalPlayer)
			local entry = if root then lairAt(root.Position) else nil
			local now = os.clock()
			if entry ~= BossScene.Inside then
				BossScene.Inside = entry
				if entry then
					BossScene.Entered:Fire(entry)
				end
			end
			-- trùm chưa ai đánh: thanh máu chỉ hiện khi đã vào sân
			local near = if entry then entry elseif Ambience.Zone then Bosses.ByZone[Ambience.Zone.Id] else nil
			local view = near and find(near)
			if view and view.Reach ~= 0 and not BossScene.Playing then
				view.Reach = if entry or not untouched(view) then nil else near.Zone.Lair.Radius - 8
			end
			if not entry then
				continue
			elseif view and view.Entrance and not view.Scened then
				BossScene.rising(entry, view)
			elseif not Bosses.alive(entry) then
				-- vài giây cuối trước khi trùm ra: mặt đất rung nhẹ, hạt tụ lại giữa sân
				local left = Bosses.left(entry)
				if left > 0 and left < 5 and now > tremor then
					tremor = now + 0.7
					local theme, at = themeOf(entry.Def), WorldMap.ground(entry.Zone.Arena.X, entry.Zone.Arena.Y, 0.6)
					Themes.motes(theme, at, 9, 7, { Over = 0.6 })
					Pixels.gather(at + V(0, 3, 0), rnd(10, 14), theme.Color, 8, 0.6, { Colors = theme.Colors })
					Effects.shake(0.45)
				end
			end
		end
	end)
end

return BossScene
