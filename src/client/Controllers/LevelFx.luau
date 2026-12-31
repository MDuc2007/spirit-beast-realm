--[[
	Cảnh lên cấp trong thế giới, bám theo người chơi trong 2 giây:
	ấn vàng trải dưới chân và hạt sáng hút vào người -> cột sáng dựng lên trời, sóng lan trên đất -> dải lụa sáng cuốn quanh, đôi cánh ánh sáng xoè sau lưng -> sao bung trên đầu.
	Mốc 10 cấp: ấn đôi, thêm cột phụ và mưa sao. Người chơi khác lên cấp thì vẽ bản gọn. Thẻ báo trên màn hình ở UI/LevelCard.
]]
local Players = game:GetService("Players")

local Effects = require(script.Parent.Effects)
local Motion = require(script.Parent.Motion)
local Pixels = require(script.Parent.Pixels)
local Shapes = require(script.Parent.Shapes)
local Themes = require(script.Parent.Themes)

local LevelFx = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local PI2 = math.pi * 2
local GOLD = Themes.of("Light", Color3.fromRGB(255, 200, 60))
local rnd = Pixels.rnd

function LevelFx.play(player: Player, level: number?)
	local root = Effects.rootOf(player)
	if not root or not Pixels.near(root.Position) then
		return
	end
	local mine = player == Players.LocalPlayer
	local grand = level ~= nil and level % 10 == 0
	local tint = Effects.themeOf(player) -- màu hệ của nhân vật, chen vào sắc vàng
	local at = root.Position
	local ground = Shapes.ground(at.X, at.Z, at.Y - 3)
	local drop = at.Y - ground
	local function feet(): Vector3
		return root.Position - V(0, drop, 0)
	end
	-- khung ngang dưới chân, bám theo người
	local function under(lift: number)
		return function()
			return if root.Parent then CF(feet() + V(0, lift, 0)) else nil
		end
	end
	Motion.play(player, "cheer")

	-- 1. ấn sáng trải ra, hạt sáng dồn vào người
	local wide = if grand then 8.5 else 6.5
	Shapes.group(GOLD, Shapes.sigil(8, true), { Frame = under(0.32), Scale = wide, Life = 1.9, Grow = 0.14, Hold = 0.8, Spin = V(0, 1.5, 0), Flash = 0.06 })
	Shapes.group(tint, Shapes.mark(tint.Element, true), { Frame = under(0.4), Scale = wide * 0.62, Life = 1.8, Delay = 0.08, Grow = 0.16, Hold = 0.8, Spin = V(0, -2.2, 0), Flash = 0.06 })
	Shapes.inhale(GOLD, function()
		return root.Position
	end, 10, if mine then 16 else 8, 0.34)

	-- 2. bùng lên: cột sáng, sóng đất
	local boom = 0.34
	task.delay(boom, function()
		if not root.Parent then
			return
		end
		local base = feet()
		Shapes.pillar(GOLD, base, if grand then 70 else 46, if grand then 2.6 else 1.9, { Life = 0.85 })
		Shapes.blaze(GOLD, base, wide * 1.2, base.Y, { Life = 0.5 })
		Shapes.shock(GOLD, base, if grand then 20 else 14, base.Y, { Life = 0.6, Height = 2.4 })
		Shapes.shock(tint, base, if grand then 13 else 9, base.Y, { Life = 0.5, Delay = 0.12, Light = true })
		Shapes.sparks(GOLD, root.Position, if mine then 14 else 6, { Speed = 34, Life = 0.55, Up = 0.7 })
		Pixels.flash(root.Position + V(0, 3, 0), GOLD.Color, 44, 5, 0.7)
		if grand then
			for i = 0, 2 do
				local a = i / 3 * PI2 + 0.5
				Shapes.pillar(tint, base + V(math.cos(a) * 9, 0, math.sin(a) * 9), 34, 0.8, { Life = 0.6, Delay = 0.1 + i * 0.09 })
			end
		end
		if mine then
			Effects.shake(if grand then 1.2 else 0.7)
		end
	end)

	-- 3. hai dải lụa sáng cuốn từ chân lên quá đầu
	for i, t in { GOLD, tint } do
		Shapes.helix(t, function()
			return if root.Parent then CF(feet()) * A(math.pi / 2, 0, i * math.pi) else nil
		end, { Radius = 3.4, Radius2 = 1.5, Length = 9, Turns = 1.6, Count = 1, Width = 1.1, Life = 1, Delay = boom + (i - 1) * 0.08, Extend = 0.22, Speed = 7, Move = 2.4 })
	end

	-- 4. đôi cánh ánh sáng xoè ra sau lưng, vỗ một nhịp rồi tan
	if mine or grand then
		Shapes.group(GOLD, Shapes.Wings, { Frame = function(_, T)
			return if root.Parent then root.CFrame * CF(0, 1.1 + math.sin(T * 3) * 0.2, 0.9) * A(0.12 + math.sin(T * 6) * 0.1, 0, 0) else nil
		end, Scale = if grand then 8 else 6, Life = 1.35, Delay = boom + 0.08, Grow = 0.2, Hold = 0.72, Fade = true, Flash = 0.12 })
	end

	-- 5. sao xoáy lên rồi bung trên đầu
	local stars = if mine then 6 else 3
	for i = 1, stars do
		local a = i / stars * PI2
		Shapes.group(if i % 2 == 0 then tint else GOLD, Shapes.gem(4), { Frame = function(k)
			if not root.Parent then
				return nil :: any
			end
			local b, r = a + k * 6.5, 3.6 - k * 1.4
			return Shapes.facing(feet() + V(math.cos(b) * r, 0.5 + k * 9.5, math.sin(b) * r))
		end, Scale = 0.75, Life = 0.95, Delay = boom, Grow = 0.15, Hold = 0.7, Spin = V(5, 0, 0) })
	end
	task.delay(boom + 0.8, function()
		if not root.Parent then
			return
		end
		local top = root.Position + V(0, 6.5, 0)
		Shapes.flare(GOLD, top, if grand then 9 else 6.5, { Life = 0.4 })
		Pixels.sparkle(top, GOLD.Color, if mine then 26 else 10, 20)
		for i = 1, Pixels.amount(if grand then 11 elseif mine then 8 else 4) do
			local dir = V(rnd(-1, 1), rnd(0.3, 1), rnd(-1, 1)).Unit
			local speed = rnd(9, 17)
			Shapes.group(if i % 3 == 0 then tint else GOLD, Shapes.gem(4), { Frame = function(_, T)
				return Shapes.facing(top + dir * speed * T * (1 - T * 0.32) - V(0, 13 * T * T, 0))
			end, Scale = rnd(0.35, 0.6), Life = 0.95, Grow = 0.12, Hold = 0.6, Spin = V(rnd(-6, 6), 0, 0) })
		end
		Themes.motes(tint, root.Position, 5, 8)
	end)
	task.delay(boom + 0.05, Effects.shout, player, if level then `LEVEL {level}!` else "LEVEL UP!", GOLD.Color, true)
end

-- Tên cũ, dùng chung với cảnh pet mừng theo
function Effects.levelUp(player: Player, level: number?)
	Effects.LeveledUp:Fire(player)
	LevelFx.play(player, level)
end

function LevelFx.start() end -- nạp module là đủ: sự kiện LevelUp do Effects nối

return LevelFx
