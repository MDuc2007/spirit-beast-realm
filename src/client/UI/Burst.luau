-- Hiệu ứng ăn mừng trên giao diện: hạt bắn tung (bản mượt là đốm tròn, bản pixel là ô vuông), vòng sáng nở ra, số cấp nảy lên khi nâng cấp.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Look = require(ReplicatedStorage.Shared.Look)
local Kit = require(script.Parent.Kit)

local Burst = {}
local new = Kit.new
local WHITE = Color3.new(1, 1, 1)
local CENTER = Vector2.new(0.5, 0.5)

-- Hạt bắn tung rồi rơi. at: điểm phát trong parent. Trả về hàm cập nhật theo dt (true = đã rơi hết).
function Burst.confetti(parent, colors: { Color3 }, amount: number, at: UDim2?, power: number?): (number) -> boolean
	local origin, force = at or UDim2.fromScale(0.5, 0.46), power or 1
	local list = {}
	for i = 1, amount do
		local size = math.random(6, 15) * math.max(0.6, force)
		local angle, speed = math.random() * math.pi * 2, math.random(260, 900) * force
		list[i] = {
			Frame = new("Frame", { AnchorPoint = CENTER, Position = origin, Size = UDim2.fromOffset(size, size), Color = colors[i % #colors + 1], Corner = if Look.Pixel then nil else 1, ZIndex = 8, Parent = parent }),
			X = 0, Y = 0, VX = math.cos(angle) * speed, VY = math.sin(angle) * speed - 260 * force, Spin = math.random(-400, 400), Life = 1 + math.random() * 0.8,
		}
	end
	return function(dt: number)
		for i = #list, 1, -1 do
			local p = list[i]
			p.Life -= dt
			if p.Life <= 0 then
				p.Frame:Destroy()
				table.remove(list, i)
				continue
			end
			p.VX *= 1 - math.min(1, dt * 1.6)
			p.VY += dt * 1300 * force
			p.X += p.VX * dt
			p.Y += p.VY * dt
			p.Frame.Position = origin + UDim2.fromOffset(p.X, p.Y)
			p.Frame.Rotation += p.Spin * dt
			p.Frame.BackgroundTransparency = math.clamp(1 - p.Life * 2.5, 0, 1)
		end
		return #list == 0
	end
end

-- Tự chạy cho tới khi hết hạt
function Burst.run(update: (number) -> boolean)
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		if update(dt) then
			conn:Disconnect()
		end
	end)
end

-- Vòng vuông viền sáng nở ra rồi tan
function Burst.ring(parent, at: UDim2, size: number, color: Color3, time: number?, thick: number?, delay: number?)
	local life = time or 0.5
	local ring = new("Frame", { Name = "Ring", AnchorPoint = CENTER, Position = at, Size = UDim2.fromOffset(20, 20), Alpha = 1, Corner = 1, Stroke = { thick or 8, color, if delay then 1 else 0 }, ZIndex = 7, Parent = parent })
	local stroke = ring:FindFirstChildOfClass("UIStroke") :: UIStroke
	task.delay(delay or 0, function()
		stroke.Transparency = 0
		Kit.tween(ring, life, { Size = UDim2.fromOffset(size, size) }, Enum.EasingStyle.Quart)
		Kit.tween(stroke, life, { Transparency = 1, Thickness = 1 })
		task.wait(life)
		ring:Destroy()
	end)
end

-- Ăn mừng nâng cấp trong một khung: chớp, hai vòng sáng, hạt pixel, chữ "+7" nảy lên. grand = mốc đổi hào quang
function Burst.upgrade(parent: GuiObject, color: Color3, text: string, at: UDim2, grand: boolean?)
	local flash = new("Frame", { Size = UDim2.fromScale(1, 1), Color = color:Lerp(WHITE, 0.6), Alpha = 0.25, Corner = 12, ZIndex = 9, Parent = parent })
	Kit.tween(flash, 0.4, { BackgroundTransparency = 1 })
	task.delay(0.4, flash.Destroy, flash)
	Burst.ring(parent, at, 260, color, 0.5, 9)
	Burst.ring(parent, at, 190, WHITE, 0.45, 5, 0.1)
	if grand then
		Burst.ring(parent, at, 420, Kit.Colors.Gold, 0.7, 12, 0.18)
	end
	Burst.run(Burst.confetti(parent, { color, color:Lerp(WHITE, 0.5), Kit.Colors.Gold, WHITE }, if grand then 44 else 20, at, if grand then 0.7 else 0.5))
	local label = Kit.text({ Display = true, AnchorPoint = CENTER, Position = at, Size = UDim2.fromOffset(220, 60), Text = text, TextSize = if grand then 46 else 34, TextColor3 = color:Lerp(WHITE, 0.55), ZIndex = 10, Parent = parent })
	local scale = new("UIScale", { Scale = 0.2, Parent = label })
	Kit.tween(scale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	Kit.tween(label, 0.9, { Position = at - UDim2.fromOffset(0, 46) })
	Kit.tween(label, 0.3, { TextTransparency = 1 }, nil, nil, 0.75)
	task.delay(1.1, label.Destroy, label)
end

return Burst
