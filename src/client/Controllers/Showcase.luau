-- Cảnh diễn trong thế giới mà ai đứng gần cũng thấy: cột sáng theo kiểu của từng tướng khi quay trúng tướng hiếm nhất, đổi nhân vật, hào quang vũ khí đã nâng cấp, hạt mơ quanh người đang AFK.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Heroes = require(Shared.Config.Heroes)
local Rarities = require(Shared.Config.Rarities)
local Effects = require(script.Parent.Effects)
local Motion = require(script.Parent.Motion)
local Pixels = require(script.Parent.Pixels)
local Shapes = require(script.Parent.Shapes)
local Sound = require(script.Parent.Sound)
local State = require(script.Parent.State)
local Themes = require(script.Parent.Themes)

local Showcase = {}
local localPlayer = Players.LocalPlayer
local V, CF = Vector3.new, CFrame.new
local rnd, spawn = Pixels.rnd, Pixels.spawn
local WHITE = Color3.new(1, 1, 1)
local DREAM = { Color3.fromRGB(236, 226, 255), Color3.fromRGB(170, 140, 255), Color3.fromRGB(110, 200, 255) }

-- Đổi nhân vật: hạt tụ vào, vỏ khối nở ra, vòng sáng dưới chân
local function change(player: Player, hero)
	local root = Effects.rootOf(player)
	if not root or not Pixels.near(root.Position) then
		return
	end
	local theme = Themes.of(hero.Element)
	local feet = root.Position - V(0, 2.9, 0)
	Pixels.gather(root.Position, 7, theme.Color, 12, 0.3, { Colors = theme.Colors })
	Pixels.shell(root.Position, 5.5, theme.Color, { Delay = 0.22, Colors = theme.Colors })
	Pixels.ring(feet + V(0, 0.4, 0), 9, theme.Color, { Delay = 0.22, Life = 0.5 })
	Pixels.burst(root.Position, theme.Color, 14, { Delay = 0.22, Speed = 20, Up = 0.8, Life = 0.7, Size = 0.6, Floor = feet.Y, Colors = theme.Colors })
	Pixels.flash(root.Position, theme.Color, 24, 4, 0.4)
	Motion.play(player, "cheer")
end

-- Người khác thấy gì khi có người quay trúng: bản thu nhỏ của phim ra mắt tướng đó (UI/Legends), dựng quanh người chơi. s: { Feet, T (màu), At() giữa người }
local A, PI = CFrame.Angles, math.pi
local SCENES: { [string]: (any) -> () } = {
	-- cột lửa giáng xuống, đầu rồng cuốn quanh cột bay lên, vòng lửa trên đất
	dragoon = function(s)
		Shapes.pillar(s.T, s.Feet, 46, 2.4, { Life = 1.5, Extend = 0.12, Pulse = true, Twist = 2, Hold = 0.7 })
		Shapes.shock(s.T, s.Feet, 15, s.Feet.Y, { Life = 0.6, Height = 3.4 })
		Shapes.group(s.T, Shapes.Dragon, { Frame = function(k)
			local a = k * 8
			local at = s.At() + V(math.cos(a) * 6.5, -1 + k * k * 30, math.sin(a) * 6.5)
			return CFrame.lookAt(at, at + V(-math.sin(a), 0.7, math.cos(a)))
		end, Scale = 5, Life = 1.7, Delay = 0.15, Grow = 0.1, Hold = 0.86 })
		for i = 0, 11 do
			local a = i / 12 * PI * 2
			for wave = 0, 2 do
				Shapes.flame(s.T, s.Feet + V(math.cos(a) * 8, 0, math.sin(a) * 8), rnd(3, 4.6), 0.12 + wave * 0.5 + i * 0.012, 0.8)
			end
		end
	end,
	-- luồng nắng rọi xuống, đôi cánh ánh sáng xoè sau lưng, các vòng hào quang bay lên
	saint = function(s)
		Shapes.pillar(s.T, s.Feet, 50, 2, { Life = 1.8, Extend = 0.2, Hold = 0.75 })
		for i = 0, 4 do
			local a = i / 5 * PI * 2
			local foot = s.Feet + V(math.cos(a) * 9, 0, math.sin(a) * 9)
			Shapes.ray(s.T, foot + V(math.cos(a) * -7, 40, math.sin(a) * -7), foot, { Width = 2.6, Life = 1.5, Delay = 0.1 + i * 0.06, Extend = 0.25 })
		end
		local look = s.Look
		Shapes.group(s.T, Shapes.Wings, { Frame = function(_, T)
			local c = s.At()
			return CFrame.lookAt(c, c + look) * CF(0, 1.8, 1.3) * A(math.sin(T * 5) * 0.06, 0, 0)
		end, Scale = 9, Life = 1.9, Delay = 0.35, Grow = 0.14, Hold = 0.86, Flash = true })
		for i = 0, 3 do
			Shapes.loop(s.T, { Frame = function(T)
				return CF(s.At() + V(0, -2 + T * 11, 0))
			end, Radius = 4.6 - i * 0.5, Width = 0.5, Life = 1.3, Delay = 0.35 + i * 0.22, Core = true, Even = true, Lite = i > 0 })
		end
	end,
	-- quả cầu bóng tối phủ kín người, bị chém rách bằng ba nhát rồi vỡ ra
	assassin = function(s)
		local dark = { Light = s.T.Color, Color = s.T.Deep, Deep = s.T.Ink, Ink = s.T.Ink }
		Shapes.orb(dark, 6.5, { Frame = function()
			return s.At() + V(0, 1, 0)
		end, Life = 0.75, Grow = 0.3, Hold = 0.85, Flat = true, Rim = s.T.Color })
		for i, turn in { 0.6, -0.8, 0.15 } do
			local at = s.Feet + V(0, 4, 0)
			Shapes.group(s.T, Shapes.lens(0.09), { CF = Shapes.facing(at) * A(turn, 0, 0) * A(PI / 2, 0, 0), Scale = 26 + i * 3, Life = 0.45, Delay = 0.28 + i * 0.14, Grow = 0.16, Hold = 0.4, Flash = true })
		end
		Shapes.pillar(s.T, s.Feet, 46, 1.8, { Life = 1.1, Delay = 0.72, Extend = 0.06, Twist = 3, Hold = 0.6 })
		Shapes.shock(s.T, s.Feet, 16, s.Feet.Y, { Life = 0.55, Delay = 0.72, Height = 3, Light = true })
	end,
	-- hố đen mở ra trên đầu hút mọi thứ vào, sụp lại rồi nổ thành cột bóng tối
	voidking = function(s)
		local hole = s.Feet + V(0, 15, 0)
		local dark = { Light = s.T.Color, Color = s.T.Ink, Deep = s.T.Ink, Ink = s.T.Ink }
		Shapes.orb(dark, 3.6, { At = hole, Life = 1.5, Grow = 0.4, Hold = 0.9, Flat = true, Rim = s.T.Color })
		Shapes.glow(s.T, hole, 11, { Life = 1.5, Hold = 0.8, Power = 0.8 })
		for i = 0, 3 do
			Shapes.loop(s.T, { Frame = function(T)
				return CF(hole) * A(0.42, T * 5, 0.2)
			end, Radius = 5 + i * 1.6, Width = 1.5 - i * 0.2, Life = 1.45, Core = i == 0, Even = true, Tone = 1 + i * 0.5, Lite = i > 1 })
		end
		Shapes.tornado(s.T, function()
			return s.Feet
		end, 14, 5, { Life = 1.4, Turn = 12, Levels = 5, Per = 5 })
		Shapes.inhale(s.T, function()
			return hole
		end, 20, 26, 1.2)
		Shapes.pillar(s.T, s.Feet, 60, 3.4, { Life = 1.4, Delay = 1.5, Extend = 0.07, Pulse = true, Twist = 3, Hold = 0.65 })
		Shapes.shock(s.T, s.Feet, 26, s.Feet.Y, { Life = 0.8, Delay = 1.5, Height = 4.6 })
		Shapes.shock(s.T, s.Feet, 34, s.Feet.Y, { Life = 1, Delay = 1.62, Height = 2.4, Light = true })
	end,
	-- hai vòng kiếm vàng xoay sau lưng, cột nắng vàng từ cổng trời giáng xuống
	emperor = function(s)
		local gate = CF(s.Feet + V(0, 40, 0))
		Shapes.group(s.T, Shapes.sigil(8, true), { CF = gate, Scale = 13, Life = 2.6, Grow = 0.1, Hold = 0.9, Spin = V(0, 1.4, 0) })
		Shapes.loop(s.T, { CF = gate, Radius = 15, Width = 1.2, Life = 2.6, Even = true, Core = true })
		Shapes.pillar(s.T, s.Feet, 40, 3, { Life = 2.3, Delay = 0.3, Extend = 0.16, Pulse = true, Twist = 2, Hold = 0.75 })
		Shapes.shock(s.T, s.Feet, 24, s.Feet.Y, { Life = 0.8, Delay = 0.45, Height = 4 })
		local look = s.Look
		for ring = 0, 1 do
			local count = if ring == 0 then 10 else 14
			for i = 1, count do
				local a = i / count * PI * 2
				Shapes.group(s.T, Shapes.SwordLite, { Frame = function(_, T)
					local c = s.At() + V(0, 3, 0)
					local far = (if ring == 0 then 6.4 else 10.4) * math.min(1, 0.3 + T * 3)
					-- mặt phẳng vòng kiếm đứng sau lưng, mũi chĩa ra ngoài
					return CFrame.lookAt(c, c + look) * CF(0, 0, 2.6) * A(0, 0, a + T * (if ring == 0 then 1.1 else -0.8)) * CF(0, far, 0) * A(PI / 2, 0, 0)
				end, Scale = 4.4, Life = 2.3 - i * 0.02, Delay = 0.3 + ring * 0.2 + i * 0.03, Grow = 0.08, Hold = 0.88 })
			end
		end
	end,
}

-- Quay trúng tướng hiếm nhất: cảnh riêng của tướng, tên hiện trên đầu
local function summon(player: Player, hero)
	local root = Effects.rootOf(player)
	if not root or not Pixels.near(root.Position) then
		return
	end
	local theme, rarity = Themes.of(hero.Element), Rarities[hero.Rarity]
	local feet = root.Position - V(0, 2.9, 0)
	local seen = root.Position
	local look = root.CFrame.LookVector * V(1, 0, 1)
	local scene = SCENES[hero.Id]
	if scene then
		scene({ T = theme, Feet = feet, Look = if look.Magnitude > 0.1 then look.Unit else V(0, 0, -1), At = function(): Vector3
			seen = if root.Parent then root.Position else seen
			return seen
		end })
	else
		Shapes.pillar(theme, feet, 44, 2.2, { Life = 1.4, Extend = 0.1, Twist = 2, Hold = 0.7 })
		Shapes.shock(theme, feet, 14, feet.Y, { Life = 0.6 })
	end
	Pixels.flash(root.Position + V(0, 6, 0), rarity.Color, 60, 7, 0.9)
	Effects.shout(player, hero.Name .. "!", rarity.Color)
	Motion.play(player, "cheer")
	if player == localPlayer then
		Effects.shake(1.2)
	end
end

-- Hạt lấp lánh dọc lưỡi vũ khí: +5 thưa, +10 dày hơn, +15 thêm tia trắng
local function weaponGlow(tool: Instance)
	local tier = tool:GetAttribute("Glow")
	local handle = tool:FindFirstChild("Handle") :: BasePart?
	if type(tier) ~= "number" or tier < 1 or not handle then
		return
	end
	local color = tool:GetAttribute("Color") or WHITE
	local ends = {}
	for _, child in handle:GetChildren() do
		if child:IsA("Attachment") then
			table.insert(ends, child.WorldPosition)
		end
	end
	local a, b = ends[1] or handle.Position, ends[2] or handle.Position + handle.CFrame.LookVector * 3
	for _ = 1, tier do
		if math.random() < 0.55 then
			local at = a:Lerp(b, math.random())
			spawn({
				Pos = at + V(rnd(-0.3, 0.3), rnd(-0.3, 0.3), rnd(-0.3, 0.3)), Vel = V(rnd(-0.6, 0.6), rnd(0.8, 2.4), rnd(-0.6, 0.6)), Life = rnd(0.4, 0.8), Size = rnd(0.14, 0.24) + tier * 0.02, Low = true,
				Colors = if tier >= 3 and math.random() < 0.35 then { WHITE, color } else { color:Lerp(WHITE, 0.5), color },
			})
		end
	end
end

local function dream(root: BasePart)
	local a, r = rnd(0, math.pi * 2), rnd(1.5, 3.4)
	spawn({ Pos = root.Position + V(math.cos(a) * r, -2.4, math.sin(a) * r), Vel = V(0, rnd(1.2, 2.6), 0), Spin = V(1, 1.4, 0), Life = rnd(1.4, 2.4), Size = rnd(0.16, 0.36), Low = true, Colors = DREAM, Hold = 0.6 })
end

function Showcase.start()
	Effects.listen("Showcase", function(player: Player, kind: string, heroId: string)
		local hero = Heroes.ById[heroId]
		if not hero or player ~= localPlayer and not State.Data.Settings.OtherFx then
			return
		end
		if kind == "summon" then
			summon(player, hero)
		else
			change(player, hero)
			if player == localPlayer then
				Sound.play("reveal", 1.3)
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.12)
			for _, player in Players:GetPlayers() do
				local character = player.Character
				local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if character and root and (player == localPlayer or State.Data.Settings.OtherFx) and Pixels.near(root.Position, 90) then
					if player:GetAttribute("Afk") then
						dream(root)
					else
						local tool = character:FindFirstChild("Weapon")
						if tool then
							weaponGlow(tool)
						end
					end
				end
			end
		end
	end)
end

return Showcase
