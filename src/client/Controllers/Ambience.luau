-- Ánh sáng, sương mù, thời tiết khối pixel theo vùng; ngày đêm; bầu trời riêng cho từng sự kiện thế giới; vật trang trí chuyển động.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Events = require(Shared.Config.Events)
local Signal = require(Shared.Signal)
local Weather = require(Shared.Config.Weather)
local WorldMap = require(Shared.WorldMap)
local Foliage = require(script.Parent.Foliage)
local Pixels = require(script.Parent.Pixels)
local Storms = require(script.Parent.Storms)

local Ambience = {
	Zone = nil :: any,
	Event = nil :: string?, -- mã sự kiện đang đổi bầu trời
	Weather = nil :: string?, -- thời tiết đang chạy
	Storm = nil :: string?, -- đảo đang đứng có thời tiết riêng (bão): mã đảo
	ZoneChanged = Signal.new(), -- (zone hoặc nil)
	Refresh = nil :: any,
	Scene = nil :: string?, -- đang ở cõi AFK (dream) hoặc trong phòng của chế độ nào
}

local rgb = Color3.fromRGB
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rnd, spawn = Pixels.rnd, Pixels.spawn
local WHITE = Color3.new(1, 1, 1)
local HUB = { Fog = rgb(206, 220, 250), Density = 0.27, Tint = rgb(255, 250, 244) }
-- Không khí riêng từng đảo: độ mờ hơi nước, chói quanh mặt trời, độ rực màu, mây, màu nước biển;
-- Decay: màu chân trời ngược nắng, Shade: màu bóng râm, Bloom, Rays: tia nắng, Clear: độ trong của nước
local MOOD: { [string]: any } = {
	hub = { Haze = 1.3, Glare = 0.25, Saturation = 0.12, Contrast = 0.08, Cover = 0.52, Clouds = rgb(255, 250, 250), Water = rgb(24, 146, 196), Decay = rgb(132, 140, 196), Shade = rgb(134, 132, 158), Bloom = 0.42, Rays = 0.12, Clear = 0.55 },
	meadow = { Haze = 1.2, Glare = 0.3, Saturation = 0.14, Contrast = 0.08, Cover = 0.5, Clouds = rgb(255, 252, 248), Water = rgb(28, 150, 190), Decay = rgb(122, 150, 196), Shade = rgb(132, 138, 154), Bloom = 0.42, Rays = 0.14, Clear = 0.58 },
	forest = { Haze = 2, Glare = 0.35, Saturation = 0.08, Contrast = 0.1, Cover = 0.62, Clouds = rgb(236, 246, 240), Water = rgb(26, 128, 136), Decay = rgb(92, 128, 112), Shade = rgb(112, 134, 126), Bloom = 0.5, Rays = 0.22, Clear = 0.45 },
	desert = { Haze = 2.2, Glare = 0.6, Saturation = 0.1, Contrast = 0.1, Cover = 0.28, Clouds = rgb(255, 240, 220), Water = rgb(20, 160, 184), Decay = rgb(214, 150, 104), Shade = rgb(152, 136, 134), Bloom = 0.46, Rays = 0.16, Clear = 0.66 },
	snow = { Haze = 2.4, Glare = 0.2, Saturation = 0.02, Contrast = 0.06, Cover = 0.74, Clouds = rgb(232, 240, 250), Water = rgb(40, 118, 170), Decay = rgb(132, 158, 206), Shade = rgb(134, 146, 178), Bloom = 0.36, Rays = 0.08, Clear = 0.42 },
	volcano = { Haze = 2.8, Glare = 0.4, Saturation = 0.1, Contrast = 0.14, Cover = 0.82, Clouds = rgb(150, 120, 122), Water = rgb(28, 92, 118), Decay = rgb(150, 74, 62), Shade = rgb(142, 116, 120), Bloom = 0.62, Rays = 0.1, Clear = 0.35 },
	crystal = { Haze = 1.9, Glare = 0.35, Saturation = 0.16, Contrast = 0.1, Cover = 0.6, Clouds = rgb(226, 206, 255), Water = rgb(64, 108, 196), Decay = rgb(140, 96, 206), Shade = rgb(136, 122, 172), Bloom = 0.62, Rays = 0.12, Clear = 0.5 },
	swamp = { Haze = 3, Glare = 0.1, Saturation = -0.06, Contrast = 0.1, Cover = 0.86, Clouds = rgb(150, 172, 160), Water = rgb(52, 96, 76), Decay = rgb(72, 104, 92), Shade = rgb(112, 130, 124), Bloom = 0.58, Rays = 0.06, Clear = 0.22 },
	sakura = { Haze = 1.5, Glare = 0.4, Saturation = 0.16, Contrast = 0.07, Cover = 0.46, Clouds = rgb(255, 236, 242), Water = rgb(62, 158, 190), Decay = rgb(214, 146, 180), Shade = rgb(150, 134, 154), Bloom = 0.5, Rays = 0.2, Clear = 0.6 },
	thunder = { Haze = 2.4, Glare = 0.2, Saturation = 0.02, Contrast = 0.14, Cover = 0.88, Clouds = rgb(142, 152, 184), Water = rgb(44, 92, 146), Decay = rgb(96, 108, 160), Shade = rgb(120, 128, 160), Bloom = 0.56, Rays = 0.08, Clear = 0.4 },
	sky = { Haze = 1.1, Glare = 0.6, Saturation = 0.12, Contrast = 0.05, Cover = 0.64, Clouds = rgb(255, 252, 244), Water = rgb(96, 190, 232), Decay = rgb(244, 208, 142), Shade = rgb(158, 152, 160), Bloom = 0.6, Rays = 0.24, Clear = 0.7 },
}
local AMBIENT, OUTDOOR = rgb(96, 92, 120), rgb(130, 130, 156)
local AIR = 0.85 -- sương mỏng hơn mức gốc của vùng cho cảnh gần rõ, cảnh xa vẫn nhạt dần
local DAY_LENGTH = 900 -- giây cho một ngày đêm

-- ===== Thời tiết =====
-- Khối rơi trong một hộp quanh ống kính. { hạt mỗi giây, hàm thả một hạt }. Đều là hạt Low nên nhường chỗ cho chiêu thức.
local center = Vector3.zero
local function around(width: number, low: number, high: number): Vector3
	return center + V(rnd(-width, width), rnd(low, high), rnd(-width, width))
end
local function drop(o)
	o.Low, o.Grow = true, 0.15
	o.Hold = o.Hold or 0.75
	spawn(o)
end
local PETALS = { rgb(196, 246, 140), rgb(122, 206, 96), rgb(240, 214, 96) }
local CHERRY = { rgb(255, 178, 208), rgb(255, 214, 230), rgb(246, 146, 186) }
local FESTIVE = { rgb(255, 96, 120), rgb(255, 214, 84), rgb(96, 226, 214), rgb(178, 120, 255) }

-- ngôi sao bốn cánh ghép từ hai thanh
local function star(at: Vector3, size: number, color: Color3, vel: Vector3, life: number)
	local turn = A(0, rnd(0, 3), 0)
	for i = 1, 2 do
		drop({ CF = CF(at) * turn, Vel = vel, Size = if i == 1 then V(size, size * 0.3, size * 0.3) else V(size * 0.3, size, size * 0.3), Life = life, Colors = { WHITE, color } })
	end
end

local dark = 0 -- 0 ban ngày, 1 ban đêm
-- đom đóm bay lượn, nhấp nháy
local function firefly(color: Color3)
	local at, phase = around(26, -8, 4), rnd(0, 6)
	drop({
		Pos = at, Size = 0.22, Life = rnd(3, 5), Colors = { WHITE, color },
		Fn = function(p)
			return CF(at + V(math.sin(p.T * 1.1 + phase) * 1.6, math.sin(p.T * 1.9 + phase) * 0.7, math.cos(p.T * 0.9 + phase) * 1.6))
		end,
	})
end
-- bướm: hai cánh vỗ quanh thân
local function butterfly(color: Color3)
	local at, dir, phase = around(24, -7, 3), rnd(0, 6), rnd(0, 6)
	local life = rnd(4, 6)
	for _, s in { -1, 1 } do
		drop({
			Pos = at, Size = V(0.42, 0.06, 0.5), Life = life, Colors = { color }, Matte = true,
			Fn = function(p)
				local body = CF(at + V(math.cos(dir) * p.T * 2.4, math.sin(p.T * 2.6 + phase) * 0.8, math.sin(dir) * p.T * 2.4)) * A(0, -dir + math.sin(p.T + phase) * 0.6, 0)
				return body * A(0, 0, s * (0.25 + math.abs(math.sin(p.T * 11)) * 1)) * CF(s * 0.24, 0, 0)
			end,
		})
	end
end
local BUTTERFLY = { rgb(255, 170, 84), rgb(124, 190, 255), rgb(255, 240, 150), rgb(244, 150, 206) }

local WEATHER = {
	Pollen = { 9, function()
		if math.random() < 0.09 then
			if dark > 0.5 then
				firefly(rgb(214, 255, 120))
			else
				butterfly(BUTTERFLY[math.random(#BUTTERFLY)])
			end
			return
		end
		drop({ Pos = around(34, -8, 10), Vel = V(rnd(0.5, 2), rnd(-0.4, 0.8), rnd(-1, 1)), Size = rnd(0.16, 0.32), Life = rnd(3, 5), Colors = { rgb(255, 250, 190), rgb(255, 232, 130) } })
	end },
	Leaves = { 10, function()
		if math.random() < 0.2 + dark * 0.3 then
			firefly(rgb(186, 255, 130))
			return
		end
		drop({
			CF = CF(around(32, 4, 16)) * A(rnd(0, 3), rnd(0, 3), 0), Vel = V(rnd(1.5, 4), rnd(-5, -3), rnd(-1.5, 1.5)), Spin = V(rnd(-2, 2), rnd(-3, 3), rnd(-1, 1)), Size = V(0.55, 0.1, 0.4), Life = rnd(3.5, 5),
			Colors = { PETALS[math.random(#PETALS)] }, Matte = true,
		})
	end },
	Dust = { 15, function()
		-- vệt cát bay sát đất theo gió
		local at = around(38, -8, 5)
		drop({ CF = CFrame.lookAt(at, at + V(3, 0, 1)), Vel = V(rnd(20, 30), rnd(-0.5, 0.5), rnd(6, 10)), Size = V(0.14, 0.14, rnd(0.8, 2.2)), Life = rnd(1.4, 2.2), Colors = { rgb(255, 226, 168), rgb(232, 188, 120) } })
	end },
	Snow = { 24, function()
		if math.random() < 0.12 then
			-- hạt băng lấp lánh lơ lửng
			drop({ Pos = around(26, -7, 6), Vel = V(rnd(-0.4, 0.4), -0.4, rnd(-0.4, 0.4)), Spin = V(2, 3, 0), Size = 0.16, Life = rnd(1.4, 2.4), Colors = { WHITE, rgb(170, 226, 255) } })
			return
		end
		drop({ Pos = around(34, 8, 18), Vel = V(rnd(0.5, 2.5), rnd(-10, -7), rnd(-1, 1)), Size = rnd(0.2, 0.42), Life = rnd(2.4, 3.2), Colors = { WHITE }, Matte = true, Hold = 0.85 })
	end },
	Embers = { 18, function()
		if math.random() < 0.4 then
			-- tro xám rơi chậm, lật nghiêng
			drop({ CF = CF(around(32, 4, 15)) * A(rnd(0, 3), rnd(0, 3), 0), Vel = V(rnd(0.5, 2), rnd(-3, -1.6), rnd(-1, 1)), Spin = V(rnd(-2, 2), rnd(-2, 2), 0), Size = V(0.34, 0.06, 0.26), Life = rnd(3.5, 5), Colors = { rgb(96, 84, 90) }, Matte = true })
			return
		end
		drop({ Pos = around(32, -9, 4), Vel = V(rnd(-1, 2.5), rnd(3, 7), rnd(-1.5, 1.5)), Size = rnd(0.2, 0.45), Life = rnd(2.4, 3.6), Colors = { rgb(255, 232, 130), rgb(255, 140, 50), rgb(190, 40, 30) }, Hold = 0.5 })
	end },
	Stars = { 13, function()
		if math.random() < 0.22 then
			-- mảnh sáng dài trôi lên
			drop({ CF = CF(around(32, -8, 8)) * A(0.3, rnd(0, 3), 0.3), Vel = V(0, rnd(0.8, 1.8), 0), Spin = V(0, 1.2, 0), Size = V(0.16, rnd(0.6, 1.1), 0.16), Life = rnd(3, 5), Colors = { WHITE, rgb(236, 140, 230) } })
			return
		end
		drop({ Pos = around(36, -8, 14), Vel = V(rnd(-0.5, 0.5), rnd(0.5, 1.6), rnd(-0.5, 0.5)), Spin = V(1, 1.4, 0), Size = rnd(0.2, 0.5), Life = rnd(3, 5), Colors = { WHITE, rgb(210, 160, 255), rgb(130, 200, 255) } })
	end },
	-- đầm ma: vệt sương trôi ngang và đốm hồn xanh
	Miasma = { 11, function()
		if math.random() < 0.2 + dark * 0.25 then
			firefly(rgb(110, 255, 196))
			return
		end
		local at = around(34, -9, 0)
		drop({ CF = CF(at) * A(0, rnd(0, 3), 0), Vel = V(rnd(0.8, 2.2), rnd(-0.1, 0.3), rnd(-0.8, 0.8)), Size = V(rnd(1.6, 3.4), 0.12, rnd(0.6, 1.2)), Life = rnd(4, 6), Colors = { rgb(176, 206, 180), rgb(142, 178, 158) }, Matte = true, Hold = 0.4 })
	end },
	-- cánh anh đào bay nghiêng
	Petals = { 16, function()
		drop({
			CF = CF(around(34, 3, 16)) * A(rnd(0, 3), rnd(0, 3), 0), Vel = V(rnd(2, 5), rnd(-4, -2.2), rnd(-1.5, 1.5)), Spin = V(rnd(-3, 3), rnd(-2, 2), rnd(-2, 2)), Size = V(rnd(0.3, 0.5), 0.07, 0.3), Life = rnd(4, 5.5),
			Colors = { CHERRY[math.random(#CHERRY)] }, Matte = true, Hold = 0.85,
		})
	end },
	-- tĩnh điện: tia ngắn giật gãy khúc, gió xám lướt ngang
	Sparks = { 13, function()
		if math.random() < 0.4 then
			local at = around(28, -8, 6)
			local color = if math.random() < 0.6 then rgb(255, 232, 110) else rgb(150, 206, 255)
			for _ = 1, 3 do
				local to = at + V(rnd(-1, 1), rnd(0.4, 1.2), rnd(-1, 1))
				drop({ CF = CFrame.lookAt((at + to) / 2, to), Size = V(0.12, 0.12, (to - at).Magnitude), Life = rnd(0.18, 0.4), Colors = { WHITE, color }, Hold = 0.6 })
				at = to
			end
			return
		end
		local at = around(38, -7, 10)
		drop({ CF = CFrame.lookAt(at, at + V(3, 0, 0.6)), Vel = V(rnd(16, 24), 0, rnd(2, 5)), Size = V(0.1, 0.1, rnd(1.2, 2.6)), Life = rnd(1.2, 2), Colors = { rgb(214, 226, 248) }, Matte = true })
	end },
	-- lông vũ đung đưa rơi chậm, bụi vàng bay lên
	Feathers = { 10, function()
		if math.random() < 0.45 then
			drop({ Pos = around(34, -8, 10), Vel = V(rnd(-0.4, 0.4), rnd(0.5, 1.4), rnd(-0.4, 0.4)), Size = rnd(0.14, 0.3), Life = rnd(3, 5), Colors = { WHITE, rgb(255, 222, 120) } })
			return
		end
		local at, phase, turn = around(30, 3, 14), rnd(0, 6), rnd(0, 6)
		drop({
			Pos = at, Size = V(0.95, 0.07, 0.3), Life = rnd(4.5, 6), Colors = { rgb(255, 254, 248) }, Matte = true, Hold = 0.85,
			Fn = function(p)
				local swing = math.sin(p.T * 1.7 + phase)
				return CF(at + V(swing * 1.5, -p.T * 1.7, math.cos(p.T * 1.1 + phase) * 0.6)) * A(0, turn, 0) * A(0, 0, swing * 0.5)
			end,
		})
	end },
	-- thời tiết của sự kiện
	Blood = { 16, function()
		drop({ Pos = around(34, -8, 8), Vel = V(rnd(-1, 1), rnd(1.5, 4), rnd(-1, 1)), Spin = V(1, 1, 0), Size = rnd(0.2, 0.5), Life = rnd(2.5, 4), Colors = { rgb(255, 110, 110), rgb(214, 36, 60), rgb(84, 10, 30) }, Hold = 0.5 })
	end },
	Gold = { 15, function()
		-- đồng vàng nhỏ vừa rơi vừa lật
		drop({ CF = CF(around(32, 5, 16)) * A(0, rnd(0, 3), 0), Vel = V(0, rnd(-8, -5), 0), Spin = V(rnd(5, 9), 0, 0), Size = V(0.5, 0.5, 0.14), Life = rnd(2.4, 3.4), Colors = { rgb(255, 240, 160), rgb(255, 208, 60) }, Hold = 0.85 })
	end },
	Lucky = { 7, function()
		local color = if math.random() < 0.5 then rgb(122, 240, 150) else rgb(255, 224, 110)
		star(around(34, 6, 18), rnd(0.6, 1.2), color, V(rnd(-3, -1), rnd(-6, -3), rnd(-1, 1)), rnd(2.6, 3.8))
	end },
	Wisdom = { 13, function()
		-- dải gió xanh lượn sóng
		local at, phase = around(36, -6, 10), rnd(0, 6)
		drop({
			Pos = at, Size = V(0.16, 0.16, rnd(1.6, 3)), Life = rnd(1.6, 2.4), Colors = { WHITE, rgb(150, 206, 255), rgb(92, 178, 255) },
			Fn = function(p)
				local x = at + V(p.T * 16, math.sin(p.T * 4 + phase) * 1.4, p.T * 5)
				return CFrame.lookAt(x, x + V(16, math.cos(p.T * 4 + phase) * 5.6, 5))
			end,
		})
	end },
	War = { 15, function()
		drop({ Pos = around(32, -8, 6), Vel = V(rnd(-2, 2), rnd(3, 7), rnd(-2, 2)), Size = rnd(0.2, 0.5), Life = rnd(2, 3.2), Colors = { rgb(255, 190, 120), rgb(255, 72, 60), rgb(60, 30, 40) }, Hold = 0.45 })
	end },
	Festival = { 13, function()
		drop({
			CF = CF(around(32, 5, 16)) * A(rnd(0, 3), rnd(0, 3), 0), Vel = V(rnd(-1.5, 1.5), rnd(-6, -4), rnd(-1.5, 1.5)), Spin = V(rnd(-6, 6), rnd(-6, 6), 0), Size = V(0.45, 0.1, 0.3), Life = rnd(3, 4),
			Colors = { FESTIVE[math.random(#FESTIVE)] },
		})
	end },
	Arena = { 13, function()
		drop({ Pos = around(32, -8, 8), Vel = V(rnd(-1, 1), rnd(3, 6), rnd(-1, 1)), Size = V(0.16, rnd(0.6, 1.4), 0.16), Life = rnd(1.8, 2.8), Colors = { WHITE, rgb(196, 84, 255), rgb(90, 40, 190) }, Hold = 0.5 })
	end },
}
for name, def in Storms.WEATHER do
	WEATHER[name] = def
end

-- Sao băng xa trên trời: đầu khối sáng kéo theo đuôi vuông nhỏ dần
local function streak(target: Vector3?)
	local a = rnd(0, 6.28)
	local spot = target or (center + V(math.cos(a), 0, math.sin(a)) * rnd(140, 420))
	local from = V(spot.X, 0, spot.Z) + V(rnd(-60, 60) - 150, rnd(230, 330), rnd(-60, 60))
	local to = V(spot.X, rnd(20, 60), spot.Z)
	local life = rnd(1, 1.5)
	for i = 0, 6 do
		local s = if i == 0 then 6 else 4.6 - i * 0.55
		spawn({
			CF = CF(from), Size = s, Life = life, Delay = i * 0.045, Low = i > 2, Hold = 0.85, Spin = V(4, 3, 0),
			Colors = if i == 0 then { WHITE } else { rgb(255, 236, 150), rgb(255, 150, 50), rgb(200, 60, 40) }, To = CF(to), Ease = "In",
		})
	end
end

-- ===== Diện mạo sự kiện =====
-- Clock: giờ trên bầu trời. Blend: mức phủ màu lên vùng hiện tại. Local: chỉ đổi khi đứng đúng đảo có sự kiện
local LOOKS = {
	bloodmoon = { Clock = 0.2, Fog = rgb(120, 18, 40), Density = 0.42, Tint = rgb(255, 186, 186), Ambient = rgb(120, 46, 64), Blend = 1, Weather = "Blood", Moon = rgb(255, 44, 62) },
	goldenhour = { Clock = 17.5, Fog = rgb(255, 196, 96), Density = 0.36, Tint = rgb(255, 238, 190), Ambient = rgb(140, 110, 80), Blend = 1, Weather = "Gold" },
	luckystars = { Clock = 21.8, Fog = rgb(70, 86, 170), Density = 0.3, Tint = rgb(226, 255, 236), Ambient = rgb(92, 104, 150), Blend = 1, Weather = "Lucky", Moon = rgb(255, 246, 190), Streaks = 0.5 },
	meteor = { Clock = 19.2, Fog = rgb(176, 96, 96), Density = 0.34, Tint = rgb(255, 226, 206), Ambient = rgb(116, 84, 104), Blend = 0.9, Streaks = 1.1 },
	wisdom = { Fog = rgb(140, 196, 255), Tint = rgb(226, 242, 255), Blend = 0.6, Weather = "Wisdom" },
	invasion = { Fog = rgb(190, 70, 70), Tint = rgb(255, 214, 206), Blend = 0.8, Weather = "War", Local = true },
	rampage = { Fog = rgb(210, 90, 50), Tint = rgb(255, 220, 200), Blend = 0.8, Weather = "War", Local = true },
	goldrush = { Fog = rgb(255, 224, 140), Tint = rgb(255, 246, 214), Blend = 0.5, Weather = "Gold" },
	market = { Fog = rgb(170, 236, 236), Tint = rgb(240, 255, 252), Blend = 0.4, Weather = "Festival" },
	frenzy = { Fog = rgb(130, 70, 190), Tint = rgb(244, 222, 255), Blend = 0.7, Weather = "Arena" },
}

-- Trời đêm tím của cõi AFK, phủ lên mọi vùng và sự kiện
local DREAM = { Clock = 0.4, Fog = rgb(92, 70, 176), Density = 0.3, Tint = rgb(236, 226, 255), Ambient = rgb(116, 100, 168), Blend = 1, Weather = "Stars", Moon = rgb(255, 238, 200), Streaks = 0.35 }

-- Bầu trời riêng của từng chế độ chơi trong phòng
local SCENES = {
	dream = DREAM,
	dungeon = { Clock = 0.8, Fog = rgb(44, 34, 66), Density = 0.44, Tint = rgb(238, 226, 255), Ambient = rgb(120, 108, 142), Blend = 0.85, Weather = "Embers" },
	cave = { Clock = 0.2, Fog = rgb(24, 18, 40), Density = 0.4, Tint = rgb(255, 240, 222), Ambient = rgb(96, 84, 112), Blend = 0.95, Haze = 0, Glare = 0 }, -- hầm mỏ (Controllers/Gather bật)
	raid = { Clock = 19.4, Fog = rgb(120, 44, 84), Density = 0.36, Tint = rgb(255, 224, 232), Ambient = rgb(126, 96, 122), Blend = 0.9, Weather = "War", Moon = rgb(255, 120, 150) },
	tower = { Clock = 9, Fog = rgb(176, 214, 255), Density = 0.26, Tint = rgb(244, 250, 255), Ambient = rgb(132, 146, 176), Blend = 0.9, Weather = "Stars" },
	boss = { Clock = 18.6, Fog = rgb(150, 72, 72), Density = 0.34, Tint = rgb(255, 230, 220), Ambient = rgb(124, 98, 110), Blend = 0.8, Weather = "War" },
	rush = { Clock = 18.6, Fog = rgb(170, 96, 60), Density = 0.34, Tint = rgb(255, 234, 214), Ambient = rgb(126, 104, 100), Blend = 0.8, Weather = "War" },
	arena = { Fog = rgb(130, 70, 190), Tint = rgb(244, 222, 255), Blend = 0.6, Weather = "Arena" },
}

-- Mặt trăng pixel: đĩa khối vuông trên trời, có vài ô tối làm hố
local DISC = { "..xxxx..", ".xxxxox.", "xxoxxxxx", "xxxxxxxx", "xoxxxoxx", "xxxxxxxx", ".xxoxxx.", "..xxxx.." }
local moon: any = nil
local function showMoon(color: Color3?)
	if not color then
		if moon then
			moon.Folder:Destroy()
			moon = nil
		end
		return
	elseif moon then
		if moon.Color == color then
			return
		end
		moon.Folder:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Moon"
	moon = { Folder = folder, Color = color, Parts = {}, Offsets = {}, Frames = {} }
	for y, row in DISC do
		-- gộp các ô liền nhau cùng màu thành một thanh
		local x = 1
		while x <= #row do
			local kind, from = string.sub(row, x, x), x
			while x <= #row and string.sub(row, x, x) == kind do
				x += 1
			end
			if kind ~= "." then
				local part = Instance.new("Part")
				part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
				part.Material = Enum.Material.Neon
				part.Color = if kind == "o" then color:Lerp(rgb(40, 16, 40), 0.35) else color
				part.Size = V((x - from) * 14, 14, 6)
				part.Parent = folder
				table.insert(moon.Parts, part)
				table.insert(moon.Offsets, CF(((from + x - 1) / 2 - 4.5) * 14, (4.5 - y) * 14, 0))
			end
		end
	end
	folder.Parent = Workspace
end

-- Đổi sang bầu trời của một chế độ, nil = trở lại thế giới bên ngoài
function Ambience.scene(id: string?)
	if Ambience.Scene ~= id then
		Ambience.Scene = id
		if Ambience.Refresh then
			Ambience.Refresh()
		end
	end
end

function Ambience.start()
	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = HUB.Density * AIR
	atmosphere.Offset = 0.2
	atmosphere.Color = HUB.Fog
	atmosphere.Decay = rgb(120, 130, 180)
	atmosphere.Glare = 0.2
	atmosphere.Haze = MOOD.hub.Haze
	atmosphere.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.42
	bloom.Size = 30
	bloom.Threshold = 1.5
	bloom.Parent = Lighting
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Saturation = 0.16
	grade.Contrast = 0.08
	grade.TintColor = HUB.Tint
	grade.Parent = Lighting
	local rays = Instance.new("SunRaysEffect")
	rays.Intensity = 0.11
	rays.Spread = 0.9
	rays.Parent = Lighting
	local clouds = Instance.new("Clouds")
	clouds.Cover = 0.55
	clouds.Density = 0.5
	clouds.Color = rgb(255, 250, 255)
	clouds.Parent = Workspace.Terrain
	Lighting.Ambient = AMBIENT
	Lighting.OutdoorAmbient = OUTDOOR
	Lighting.ColorShift_Top = rgb(255, 236, 206)
	Foliage.start()

	local weather: any, streaks: any = nil, nil
	local look: any = nil -- diện mạo sự kiện đang áp dụng
	local clockBlend, clockGoal = 0, 12
	local dusk, decay = -1, MOOD.hub.Decay :: Color3

	local function setWeather(name: string?)
		if name == Ambience.Weather then
			return
		end
		Ambience.Weather = name
		if weather then
			weather.Stop()
			weather = nil
		end
		local def = name and WEATHER[name]
		if def then
			weather = Pixels.emitter(def[1] * Pixels.Density, def[2])
		end
	end

	local function apply()
		local zone, event = Ambience.Zone, Events.current()
		local def = event and LOOKS[event.Id]
		if def and def.Local and not (zone and event.Zone == zone.Id) then
			def = nil
		end
		-- bão của đảo đang đứng đè lên bầu trời sự kiện
		local storm = if zone and not Ambience.Scene and Weather.active(zone.Id) then Storms.LOOKS[zone.Id] else nil
		Ambience.Storm = if storm then zone.Id else nil
		if Ambience.Scene then
			def = SCENES[Ambience.Scene]
		elseif storm then
			def = storm
		end
		look = def
		Ambience.Event = if def and event and not Ambience.Scene and not storm then event.Id else nil
		local base = zone or HUB
		local mix = if def then def.Blend else 0
		local info = TweenInfo.new(2.5, Enum.EasingStyle.Sine)
		TweenService:Create(atmosphere, info, {
			Color = if def then base.Fog:Lerp(def.Fog, mix) else base.Fog, Density = if def and def.Density then def.Density else base.Density * AIR,
		}):Play()
		local mood = MOOD[if zone then zone.Id else "hub"] or MOOD.hub
		TweenService:Create(atmosphere, info, { Haze = def and def.Haze or mood.Haze, Glare = def and def.Glare or mood.Glare }):Play()
		TweenService:Create(clouds, info, { Cover = def and def.Cover or mood.Cover, Color = if def then mood.Clouds:Lerp(def.Fog, mix * 0.5) else mood.Clouds }):Play()
		TweenService:Create(Workspace.Terrain, info, { WaterColor = if def then mood.Water:Lerp(def.Fog, mix * 0.3) else mood.Water, WaterTransparency = mood.Clear }):Play()
		TweenService:Create(bloom, info, { Intensity = mood.Bloom }):Play()
		TweenService:Create(rays, info, { Intensity = mood.Rays }):Play()
		decay = mood.Decay
		dusk = -1 -- tính lại màu chân trời
		TweenService:Create(grade, info, { TintColor = if def then base.Tint:Lerp(def.Tint, mix) else base.Tint, Saturation = def and def.Saturation or mood.Saturation, Contrast = def and def.Contrast or mood.Contrast }):Play()
		TweenService:Create(Lighting, info, {
			Ambient = if def and def.Ambient then def.Ambient else AMBIENT, OutdoorAmbient = if def and def.Ambient then def.Ambient:Lerp(OUTDOOR, 0.3) else mood.Shade,
		}):Play()
		if def and def.Clock then
			clockGoal = def.Clock
		end
		setWeather(if def and def.Weather then def.Weather elseif zone then zone.Weather else nil)
		showMoon(def and def.Moon)
		if streaks then
			streaks.Stop()
			streaks = nil
		end
		if storm then
			streaks = Pixels.emitter(storm.Every, Storms.STRIKE[zone.Id])
		elseif def and def.Streaks then
			streaks = Pixels.emitter(def.Streaks, function()
				local now = if Ambience.Scene then nil else Events.current()
				-- thỉnh thoảng rơi đúng chỗ thiên thạch thật
				streak(if now and now.X and now.Z and math.random() < 0.4 then V(now.X, 0, now.Z) else nil)
			end)
		end
	end
	apply()
	Ambience.Refresh = apply
	ReplicatedStorage:GetAttributeChangedSignal("WorldEvent"):Connect(apply)
	for _, def in Weather.List do
		ReplicatedStorage:GetAttributeChangedSignal("Weather_" .. def.Zone):Connect(function()
			if Ambience.Zone and Ambience.Zone.Id == def.Zone then
				apply()
			end
		end)
	end

	task.spawn(function()
		while true do
			task.wait(0.4)
			local character = Players.LocalPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root and root.Position.X < 1500 then
				local zone = WorldMap.zoneAt(root.Position.X, root.Position.Z)
				if zone ~= Ambience.Zone then
					Ambience.Zone = zone
					apply()
					Ambience.ZoneChanged:Fire(zone)
				end
			end
		end
	end)

	-- Đèn đường và đèn nhà (tag NightLight) sáng dần khi trời tối, ban ngày chỉ hơi ấm
	local lamps = {}
	local function lampOf(light)
		if light:IsA("PointLight") then
			lamps[light] = light.Brightness
			light.Brightness = lamps[light] * math.max(dusk, 0.25)
		end
	end
	CollectionService:GetInstanceAddedSignal("NightLight"):Connect(lampOf)
	CollectionService:GetInstanceRemovedSignal("NightLight"):Connect(function(light)
		lamps[light] = nil
	end)
	for _, light in CollectionService:GetTagged("NightLight") do
		lampOf(light)
	end
	-- Nắng ngả vàng lúc bình minh, hoàng hôn; đêm xanh dịu
	local function daylight(clock: number)
		local low = math.max(0, 1 - math.abs(clock - 6.3) / 1.6, 1 - math.abs(clock - 17.7) / 1.6)
		local night = if clock < 5.5 or clock > 18.5 then 1 else math.clamp(math.max(6.5 - clock, clock - 17.5), 0, 1)
		if math.abs(night + low * 2 - dusk) < 0.02 and dusk >= 0 then
			return
		end
		dusk, dark = night + low * 2, night
		Lighting.ColorShift_Top = rgb(255, 236, 206):Lerp(rgb(255, 176, 104), low):Lerp(rgb(150, 176, 255), night * (1 - low))
		Lighting.Brightness = 2.6 - night * 1.2
		atmosphere.Decay = decay:Lerp(rgb(255, 150, 96), low)
		local glow = math.clamp(night + low * 0.6, 0.25, 1)
		for light, full in lamps do
			light.Brightness = full * (0.2 + glow * 1.2)
		end
	end

	-- Vật thể xoay / nhấp nhô gắn tag từ server
	local moving = {}
	for _, tag in { "SpinY", "SpinZ", "Bob", "Flame" } do
		local function add(object)
			task.defer(function()
				if object:IsA("Model") then
					moving[object] = { Tag = tag, Base = object:GetPivot(), Phase = math.random() * 6 }
				end
			end)
		end
		CollectionService:GetInstanceAddedSignal(tag):Connect(add)
		CollectionService:GetInstanceRemovedSignal(tag):Connect(function(object)
			moving[object] = nil
		end)
		for _, object in CollectionService:GetTagged(tag) do
			add(object)
		end
	end
	RunService.RenderStepped:Connect(function(dt)
		local camera = Workspace.CurrentCamera
		local eye = camera.CFrame.Position
		center = eye + camera.CFrame.LookVector * 24
		local now = Workspace:GetServerTimeNow()
		-- giờ trong ngày; sự kiện kéo mặt trời tới giờ riêng theo đường ngắn nhất
		local clock = (8 + now % DAY_LENGTH / DAY_LENGTH * 24) % 24
		clockBlend = math.clamp(clockBlend + (if look and look.Clock then dt else -dt) / 3, 0, 1)
		if clockBlend > 0 then
			local gap = (clockGoal - clock + 12) % 24 - 12
			clock = (clock + gap * clockBlend * clockBlend * (3 - 2 * clockBlend)) % 24
		end
		Lighting.ClockTime = clock
		daylight(clock)
		if moon then
			local at = eye + V(-420, 330, -620)
			local face = CFrame.lookAt(at, eye)
			for i, offset in moon.Offsets do
				moon.Frames[i] = face * offset
			end
			Workspace:BulkMoveTo(moon.Parts, moon.Frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
		for object, info in moving do
			if (info.Base.Position - eye).Magnitude < 320 then
				local t = now % 3600 + info.Phase
				if info.Tag == "SpinY" then
					object:PivotTo(info.Base * CFrame.new(0, math.sin(t) * 0.8, 0) * CFrame.Angles(0, t * 0.5, 0))
				elseif info.Tag == "Flame" then
					-- ngọn lửa trại chập chờn
					object:PivotTo(info.Base * CFrame.new(0, math.sin(t * 9) * 0.1 + math.sin(t * 5.3) * 0.08, 0) * CFrame.Angles(math.sin(t * 6.1) * 0.07, math.sin(t * 2.3) * 0.5, math.sin(t * 7.7) * 0.07))
				elseif info.Tag == "SpinZ" then
					object:PivotTo(info.Base * CFrame.Angles(0, 0, t * 0.6))
				else
					object:PivotTo(info.Base * CFrame.new(0, math.sin(t * 1.6) * 0.3 + 0.3, 0) * CFrame.Angles(0, t * 0.6, 0))
				end
			end
		end
	end)
end

return Ambience
