--[[
	Hình ảnh thời tiết riêng của các đảo (lịch và tên: Config/Weather): bão cát, bão tuyết, bão hư không, giông sét.
	Mỗi loại có diện mạo bầu trời (Ambience phủ lên đảo đang đứng), dòng hạt dày bay xiên theo gió, và thỉnh thoảng một cảnh lớn: cột cát xoáy, đợt gió tuyết, tia sét.
	Hạt gió đều là hạt Low nên nhường khối cho chiêu thức; không lớp phủ nào sát ống kính để còn nhìn rõ mà đánh.
]]
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local WorldMap = require(ReplicatedStorage.Shared.WorldMap)
local Effects = require(script.Parent.Effects)
local Pixels = require(script.Parent.Pixels)
local Shapes = require(script.Parent.Shapes)
local Sound = require(script.Parent.Sound)
local Themes = require(script.Parent.Themes)

local V, CF = Vector3.new, CFrame.new
local rgb = Color3.fromRGB
local rnd = Pixels.rnd
local WHITE = Color3.new(1, 1, 1)

local Storms = {
	-- Diện mạo theo vùng, cùng cách ghi với LOOKS trong Ambience; thêm Haze, Glare, Saturation, Contrast, Cover, và Every = số cảnh lớn mỗi giây
	LOOKS = {
		desert = {
			Fog = rgb(226, 158, 82), Density = 0.5, Tint = rgb(255, 226, 184), Ambient = rgb(150, 116, 88), Blend = 0.92, Weather = "Sandstorm",
			Haze = 3.2, Glare = 0.1, Saturation = 0.02, Contrast = 0.12, Cover = 0.88, Every = 0.16,
		},
		snow = {
			Fog = rgb(222, 236, 250), Density = 0.52, Tint = rgb(222, 236, 255), Ambient = rgb(132, 146, 172), Blend = 0.92, Weather = "Blizzard",
			Haze = 3.4, Glare = 0, Saturation = -0.08, Contrast = 0.08, Cover = 0.95, Every = 0.22,
		},
		crystal = {
			Clock = 19.3, Fog = rgb(116, 66, 186), Density = 0.46, Tint = rgb(232, 214, 255), Ambient = rgb(140, 118, 186), Blend = 0.95, Weather = "Voidstorm",
			Haze = 2.4, Glare = 0.2, Saturation = 0.2, Contrast = 0.16, Cover = 0.95, Every = 0.24,
		},
		thunder = {
			Clock = 17.9, Fog = rgb(92, 108, 150), Density = 0.48, Tint = rgb(224, 232, 255), Ambient = rgb(116, 126, 164), Blend = 0.94, Weather = "Thunderstorm",
			Haze = 2.8, Glare = 0.05, Saturation = 0.04, Contrast = 0.16, Cover = 1, Every = 0.3,
		},
	} :: { [string]: any },
}

-- Màu tia sét: { viền sáng, viền đậm, ánh của lõi }. Mặc định là tím hư không
local VIOLET = { rgb(190, 110, 255), rgb(96, 34, 190), rgb(236, 206, 255) }
Storms.GOLD = { rgb(255, 224, 96), rgb(72, 116, 255), rgb(255, 250, 190) }

local function land(x: number, z: number): Vector3
	return V(x, math.max(WorldMap.height(x, z), WorldMap.WaterLevel), z)
end

-- Điểm ngẫu nhiên trong hộp trước ống kính, lùi về phía đầu gió để hạt bay ngang qua tầm nhìn
local function upwind(wind: Vector3, back: number, width: number, low: number, high: number): Vector3
	local camera = Workspace.CurrentCamera
	return camera.CFrame.Position + camera.CFrame.LookVector * 21 - wind.Unit * back + V(rnd(-width, width), rnd(low, high), rnd(-width, width))
end

local function drop(o)
	o.Low, o.Grow, o.Hold = true, o.Grow or 0.15, o.Hold or 0.75
	Pixels.spawn(o)
end

-- vệt mảnh dài nằm dọc theo hướng bay
local function streak(at: Vector3, vel: Vector3, long: number, thick: number, life: number, colors)
	drop({ CF = CFrame.lookAt(at, at + vel), Vel = vel, Size = V(thick, thick, long), Life = life, Colors = colors })
end

-- dải bụi dẹt trườn sát mặt đất
local function crawl(wind: Vector3, color: Color3)
	local at = upwind(wind, rnd(0, 40), 34, 0, 0)
	local from = land(at.X, at.Z) + V(0, rnd(0.3, 0.9), 0)
	local to = land(from.X + wind.X * 0.9, from.Z + wind.Z * 0.9) + V(0, 0.5, 0)
	local life = rnd(0.9, 1.4)
	drop({
		CF = CFrame.lookAt(from, to), To = CFrame.lookAt(to, to + (to - from)), Ease = "Linear", Size = V(rnd(0.5, 1.7), 0.1, rnd(8, 15)), Life = life, Grow = 0.3,
		Stages = { { 0, color, 0.75 }, { 0.2, color, 0.5 }, { 0.7, color, 0.7 }, { 0.88, color, 0.88 } },
	})
end

local SAND, SNOW, VOID, RAIN = V(44, 0, 15), V(-30, 0, 12), V(20, 0, -26), V(24, 0, 14)
local GRAIN = { { rgb(255, 232, 178), rgb(240, 190, 112) }, { rgb(255, 214, 140), rgb(206, 142, 66) }, { rgb(232, 176, 98), rgb(170, 108, 52) } }

-- { hạt mỗi giây, hàm thả một hạt }, Ambience chép vào bảng WEATHER của nó
Storms.WEATHER = {
	Sandstorm = { 74, function()
		local roll = math.random()
		if roll < 0.22 then
			crawl(SAND, rgb(255, 226, 168))
		elseif roll < 0.38 then
			-- sỏi nhỏ lăn sát đất
			local at = upwind(SAND, rnd(0, 30), 26, -12, -4)
			drop({ Pos = at, Vel = SAND * rnd(0.6, 0.9) + V(0, rnd(1, 5), 0), Gravity = 12, Spin = V(6, 9, 0), Size = rnd(0.2, 0.46), Life = rnd(0.9, 1.5), Colors = GRAIN[math.random(#GRAIN)], Matte = true })
		else
			local at = upwind(SAND, rnd(-4, 36), 23, -10, 12)
			streak(at, SAND * rnd(0.85, 1.25) + V(0, rnd(-2, 2), 0), rnd(3.5, 9), rnd(0.12, 0.26), rnd(0.8, 1.2), GRAIN[math.random(#GRAIN)])
		end
	end },
	Blizzard = { 86, function()
		local roll = math.random()
		if roll < 0.14 then
			crawl(SNOW, WHITE)
		elseif roll < 0.32 then
			local at = upwind(SNOW, rnd(-4, 32), 24, -8, 12)
			streak(at, SNOW * rnd(1.2, 1.6) + V(0, rnd(-5, -1), 0), rnd(4, 9), 0.14, rnd(0.7, 1.1), { WHITE, rgb(176, 216, 255) })
		else
			local at = upwind(SNOW, rnd(-10, 24), 22, 0, 15)
			drop({ Pos = at, Vel = SNOW * rnd(0.6, 1.05) + V(0, rnd(-15, -9), 0), Size = rnd(0.24, 0.58), Life = rnd(1.2, 1.9), Colors = { WHITE }, Hold = 0.85 })
		end
	end },
	Voidstorm = { 62, function()
		local roll = math.random()
		if roll < 0.12 then
			crawl(VOID, rgb(168, 104, 255))
		elseif roll < 0.42 then
			-- mảnh hư không bị hút ngược lên trời
			local at = upwind(VOID, rnd(-10, 22), 28, -12, 3)
			drop({
				CF = CF(at) * CFrame.Angles(rnd(0, 3), rnd(0, 3), 0), Vel = VOID * 0.2 + V(0, rnd(5, 12), 0), Spin = V(rnd(-3, 3), rnd(-3, 3), 0), Size = V(0.34, rnd(0.8, 1.8), 0.34), Life = rnd(1.6, 2.6),
				Colors = { rgb(236, 190, 255), rgb(170, 84, 255), rgb(74, 24, 150) }, Hold = 0.6,
			})
		else
			local at = upwind(VOID, rnd(-2, 28), 26, -8, 14)
			streak(at, VOID * rnd(0.9, 1.3) + V(0, rnd(-9, -4), 0), rnd(2, 5.4), 0.12, rnd(0.8, 1.2), { rgb(240, 214, 255), rgb(176, 104, 255) })
		end
	end },
	Thunderstorm = { 84, function()
		local roll = math.random()
		if roll < 0.08 then
			crawl(RAIN, rgb(206, 220, 250))
		elseif roll < 0.18 then
			-- giọt mưa vỡ trên mặt đất
			local at = upwind(RAIN, rnd(-6, 20), 26, 0, 0)
			local spot = land(at.X, at.Z) + V(0, 0.2, 0)
			drop({ CF = CF(spot), To = CF(spot + V(0, 0.7, 0)), Size = rnd(0.3, 0.6), Life = 0.25, Colors = { rgb(214, 228, 255) }, Alpha = 0.3 })
		elseif roll < 0.24 then
			-- đốm điện lơ lửng
			drop({ Pos = upwind(RAIN, rnd(-10, 20), 26, -8, 8), Vel = V(rnd(-3, 3), rnd(2, 6), rnd(-3, 3)), Size = rnd(0.2, 0.42), Life = rnd(0.6, 1.1), Colors = { WHITE, rgb(255, 232, 110) } })
		else
			local at = upwind(RAIN, rnd(-8, 26), 25, 2, 18)
			streak(at, RAIN * rnd(0.8, 1.1) + V(0, rnd(-62, -48), 0), rnd(2.6, 5), 0.09, rnd(0.4, 0.6), { rgb(214, 226, 255), rgb(140, 168, 230) })
		end
	end },
}

-- ===== Cảnh lớn, ở xa người chơi =====
local function away(near: number, far: number): Vector3
	local camera = Workspace.CurrentCamera
	local look = camera.CFrame.LookVector
	-- phần lớn rơi vào phía đang nhìn
	local a = math.atan2(look.Z, look.X) + rnd(-1.1, 1.1)
	local at = camera.CFrame.Position + V(math.cos(a), 0, math.sin(a)) * rnd(near, far)
	return land(at.X, at.Z)
end

local flash: ColorCorrectionEffect? = nil
-- Chớp sáng dịu cả màn hình rồi tắt, không nháy liên tiếp
local function blink(amount: number)
	local grade = flash
	if not grade then
		grade = Instance.new("ColorCorrectionEffect")
		grade.Name = "StormFlash"
		grade.Parent = Lighting
		flash = grade
	end
	(grade :: ColorCorrectionEffect).Brightness = amount
	TweenService:Create(grade :: Instance, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { Brightness = 0 }):Play()
end

-- Tia sét gấp khúc từ mây xuống: viền màu rộng, lõi trắng, thêm vài nhánh cụt
function Storms.bolt(at: Vector3, height: number, wide: number?, tone: { Color3 }?)
	local ink = tone or VIOLET
	local w = wide or 1
	local from = at + V(rnd(-14, 14), height, rnd(-14, 14))
	local n = 6
	local points = { from }
	for i = 1, n do
		local spot = from:Lerp(at, i / n)
		points[i + 1] = if i == n then at else spot + V(rnd(-1, 1), rnd(-0.3, 0.3), rnd(-1, 1)) * height * 0.075
	end
	local function bar(a: Vector3, b: Vector3, thick: number, life: number)
		local cf, long = CFrame.lookAt((a + b) / 2, b), (b - a).Magnitude
		Pixels.spawn({ CF = cf, Size = V(thick * 2.6, thick * 2.6, long * 1.04), Life = life, Colors = { ink[1], ink[2] }, Alpha = 0.35, Hold = 0.35 })
		Pixels.spawn({ CF = cf, Size = V(thick, thick, long * 1.06), Life = life * 1.15, Colors = { WHITE, ink[3] }, Hold = 0.4 })
	end
	for i = 1, n do
		bar(points[i], points[i + 1], 0.9 * w, 0.34)
		if i == 2 or i == 4 then
			bar(points[i + 1], points[i + 1] + V(rnd(-1, 1), -0.7, rnd(-1, 1)) * height * 0.16, 0.5 * w, 0.26)
		end
	end
end

local VOIDTHEME, SANDTHEME, ICETHEME, SUNTHEME = Themes.of("Dark"), Themes.of("Earth"), Themes.of("Ice"), Themes.of("Light")
Storms.STRIKE = {
	-- cột cát xoáy lướt ngang ở xa
	desert = function()
		if Pixels.Density < 1 then
			return
		end
		local at, drift, began = away(52, 95), SAND.Unit * rnd(9, 14), os.clock()
		Shapes.tornado(SANDTHEME, function()
			local p = at + drift * (os.clock() - began)
			return land(p.X, p.Z)
		end, rnd(24, 34), rnd(8, 12), { Life = 3.6, Levels = 6, Per = 7, Turn = 6, Matte = true })
	end,
	-- đợt gió giật: loạt vệt trắng dài lao qua cùng lúc
	snow = function()
		for _ = 1, Pixels.amount(18) do
			local at = upwind(SNOW, rnd(30, 56), 34, -9, 10)
			drop({ CF = CFrame.lookAt(at, at + SNOW), Vel = SNOW * rnd(2, 2.6), Size = V(0.14, 0.14, rnd(6, 11)), Life = rnd(0.7, 1), Delay = rnd(0, 0.35), Colors = { WHITE, rgb(206, 232, 255) } })
		end
		Themes.motes(ICETHEME, away(20, 40), 8, 6, { Over = 0.4 })
	end,
	crystal = function()
		local at = away(48, 120)
		Storms.bolt(at, rnd(90, 130), 1.3)
		Shapes.shock(VOIDTHEME, at, 13, at.Y, { Life = 0.5, Light = true, Count = 10 })
		Pixels.burst(at + V(0, 1, 0), VOIDTHEME.Color, 6, { Speed = 24, Up = 1.1, Size = 0.8, Floor = at.Y })
		Pixels.flash(at + V(0, 6, 0), rgb(196, 130, 255), 60, 6, 0.4)
		blink(0.09)
		task.delay(rnd(0.25, 0.6), function()
			Sound.play("boom", rnd(0.36, 0.5)) -- sấm tới sau ánh chớp
			Effects.shake(0.5)
		end)
	end,
	-- sét vàng giáng xuống núi, đôi khi hai tia liền nhau
	thunder = function()
		local at = away(44, 120)
		for i = 1, if math.random() < 0.35 then 2 else 1 do
			task.delay((i - 1) * 0.16, function()
				local spot = if i == 1 then at else land(at.X + rnd(-16, 16), at.Z + rnd(-16, 16))
				Storms.bolt(spot, rnd(90, 130), 1.4, Storms.GOLD)
				Shapes.shock(SUNTHEME, spot, 12, spot.Y, { Life = 0.45, Light = true, Count = 10 })
				Pixels.burst(spot + V(0, 1, 0), rgb(255, 226, 96), 6, { Speed = 26, Up = 1.1, Size = 0.7, Floor = spot.Y })
				Pixels.flash(spot + V(0, 6, 0), rgb(255, 240, 170), 60, 6, 0.35)
			end)
		end
		blink(0.1)
		task.delay(rnd(0.2, 0.6), function()
			Sound.play("boom", rnd(0.34, 0.48))
			Effects.shake(0.6)
		end)
	end,
} :: { [string]: () -> () }

return Storms
