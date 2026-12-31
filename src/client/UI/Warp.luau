--[[
	Màn dịch chuyển giữa các đảo (bản thường): bay xuyên đường hầm ánh sáng màu của nơi đến, giữa là huy hiệu, dưới là tên, cấp và thanh đường đi.
	Warp.cover(point) che kín màn hình sau Warp.Shut giây, trả về hàm mở màn hình ra lại (chờ đủ Warp.Hold giây rồi mới mở). Bản pixel vẫn dùng Wipe.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Look = require(ReplicatedStorage.Shared.Look)
local Kit = require(script.Parent.Kit)
local Manager = require(script.Parent.Manager)
local Wipe = require(script.Parent.Wipe)

local new, C = Kit.new, Kit.Colors
local WHITE = Color3.new(1, 1, 1)
local CENTER = Vector2.new(0.5, 0.5)
local HEART = 0.42 -- tâm đường hầm, theo chiều cao màn hình
local RINGS, RAYS, SPARKS = 6, 18, 10
local OPEN = 0.45 -- giây mở màn hình ra

local Warp = {
	Shut = 0.34, -- che kín sau chừng này giây
	Hold = 1.15, -- hiện ít nhất chừng này giây rồi mới mở
}

local function ease(t: number): number
	t = math.clamp(t, 0, 1)
	return 1 - (1 - t) ^ 3
end

function Warp.cover(point): () -> ()
	local color: Color3 = point.Color
	local zone = point.Zone
	local note = if zone then `Level {zone.Level} - {zone.MaxLevel}` elseif point.Isle then "Hidden cove" else "Safe zone"
	if Look.Pixel then
		return Wipe.cover(point.Name, color, note)
	end
	local touch = Manager.Touch
	local unit = if touch then 0.62 else 1
	local root = new("Frame", { Name = "Travel", Size = UDim2.fromScale(1, 1), Alpha = 1, Active = true, ClipsDescendants = true, ZIndex = 40, Parent = Manager.Top })
	local function round(name: string, layer: number, props)
		props.Name, props.ZIndex, props.AnchorPoint, props.Position, props.Corner, props.Parent = name, layer, CENTER, props.Position or UDim2.fromScale(0.5, HEART), 1, props.Parent or root
		return new("Frame", props)
	end
	-- vòng tròn theo bề rộng màn hình: cỡ là số lần bề rộng.
	-- Không dùng UIAspectRatioConstraint: nó ép vòng không được cao hơn màn hình, nên hiệu ứng chỉ còn một vòng ở giữa
	local function wide(frame, scale: number)
		frame.Size = UDim2.new(scale, 0, scale, 0)
	end
	local function square(frame)
		frame.SizeConstraint = Enum.SizeConstraint.RelativeXX
		return frame
	end

	local dark = color:Lerp(C.Deep, 0.72)
	-- tấm nền kín cả màn hình, không phụ thuộc cỡ của các vòng
	local sheet = new("Frame", { Name = "Sheet", Size = UDim2.fromScale(1, 1), Color = dark, Alpha = 1, ZIndex = 1, Parent = root })
	local back = square(round("Back", 1, { Size = UDim2.new(), Color = dark }))
	local depth = {}
	for i, tone in { 0.58, 0.42, 0.24 } do -- đáy hầm sáng dần vào giữa
		depth[i] = square(round("Depth", 1 + i, { Size = UDim2.new(), Color = color:Lerp(C.Deep, tone) }))
	end
	local rings = {}
	for i = 1, RINGS do
		local ring = square(round("Ring", 6, { Size = UDim2.new(), Alpha = 1, Stroke = { 3, if i % 2 == 0 then WHITE else color:Lerp(WHITE, 0.45), 1 } }))
		rings[i] = { Frame = ring, Stroke = ring:FindFirstChildOfClass("UIStroke"), Phase = i / RINGS }
	end
	-- vệt sáng phóng từ giữa ra; mỗi vệt nằm trong một khung xoay quanh tâm hầm
	local rays = {}
	for i = 1, RAYS do
		local arm = new("Frame", { Name = "Arm", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, HEART), Size = UDim2.new(1.3, 0, 0, 2), Alpha = 1, Rotation = i * 360 / RAYS + (i % 3) * 5, ZIndex = 5, Parent = root })
		local ray = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.new(), Color = color:Lerp(WHITE, 0.35 + (i % 3) * 0.3), Corner = 1, Alpha = 1, Parent = arm })
		rays[i] = { Frame = ray, Phase = (i * 0.618) % 1, Thick = 3 + i % 3 * 2 }
	end

	-- huy hiệu
	local badge = new("Frame", { Name = "Badge", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, HEART), Size = UDim2.fromOffset(200, 200), Alpha = 1, ZIndex = 9, Parent = root })
	local zoom = new("UIScale", { Scale = 0, Parent = badge })
	local mid = UDim2.fromScale(0.5, 0.5)
	local halo = round("Halo", 1, { Position = mid, Size = UDim2.fromOffset(196, 196), Color = color:Lerp(WHITE, 0.55), Alpha = 0.72, Parent = badge })
	local coin = round("Coin", 2, { Position = mid, Size = UDim2.fromOffset(146, 146), Color = WHITE, Grad = { color:Lerp(WHITE, 0.3), color:Lerp(C.Deep, 0.35), 90 }, Stroke = { 6, WHITE, 0 }, Parent = badge })
	local gloss = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 9), Size = UDim2.fromOffset(98, 46), Corner = 1, Color = WHITE, Alpha = 0.78, Parent = coin })
	local icon = Kit.text({ AnchorPoint = CENTER, Position = mid, Size = UDim2.fromOffset(110, 110), Text = point.Icon, TextSize = 82, Outline = false, ZIndex = 3, Parent = coin })
	local sparks = {}
	for i = 1, SPARKS do
		sparks[i] = round("Spark", 4, { Position = mid, Size = UDim2.fromOffset(if i % 2 == 0 then 13 else 8, if i % 2 == 0 then 13 else 8), Color = if i % 2 == 0 then WHITE else color:Lerp(WHITE, 0.5), Parent = badge })
	end

	-- tên nơi đến
	local plate = new("Frame", { Name = "Plate", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, HEART, math.floor(126 * unit)), Size = UDim2.fromOffset(700, 150), Alpha = 1, ZIndex = 10, Parent = root })
	local rise = new("UIScale", { Scale = unit, Parent = plate })
	local small = Kit.text({ Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0, 24), Text = "TRAVELING TO", TextSize = 18, TextColor3 = color:Lerp(WHITE, 0.6), Parent = plate })
	local name = Kit.text({ Display = true, Position = UDim2.fromOffset(0, 24), Size = UDim2.new(1, 0, 0, 58), Text = point.Name, TextSize = 42, Parent = plate })
	local level = Kit.text({ Position = UDim2.fromOffset(0, 82), Size = UDim2.new(1, 0, 0, 26), Text = note, TextSize = 21, TextColor3 = C.Gold, Parent = plate })
	local bar = Kit.bar({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 118), Size = UDim2.fromOffset(320, 16), A = color:Lerp(WHITE, 0.15), B = WHITE, Parent = plate })
	local flash = new("Frame", { Name = "Flash", Size = UDim2.fromScale(1, 1), Color = color:Lerp(WHITE, 0.8), Alpha = 1, ZIndex = 20, Parent = root })

	local texts = { small, name, level }
	local born, leaving = os.clock(), nil :: number?
	local function draw()
		if not root.Parent then
			return -- vừa gỡ màn, nhịp cuối còn sót
		end
		local t = os.clock() - born
		local out = if leaving then math.clamp((os.clock() - leaving) / OPEN, 0, 1) else 0
		local shut = ease(t / Warp.Shut)
		local fade = out ^ 1.4
		wide(back, 2.4 * shut)
		back.BackgroundTransparency = fade
		sheet.BackgroundTransparency = math.max(fade, 1 - math.clamp(t / Warp.Shut, 0, 1) ^ 2)
		for i, disc in depth do
			wide(disc, ({ 0.86, 0.56, 0.32 })[i] * shut * (1 + math.sin(t * 5 + i) * 0.03 + out * 3))
			disc.BackgroundTransparency = math.max(0.25, math.min(1, fade * 1.5))
		end
		for _, ring in rings do
			local p = (ring.Phase + t * 0.95) % 1
			wide(ring.Frame, 0.06 + p * p * 1.7)
			ring.Stroke.Thickness = 1.5 + p * 9
			ring.Stroke.Transparency = math.clamp(1 - math.min(p * 4, (1 - p) * 1.6, 0.6) * shut * (1 - fade), 0, 1)
		end
		for _, ray in rays do
			local p = (ray.Phase + t * 1.5) % 1
			local far = 0.05 + p * p * 0.5
			ray.Frame.Position = UDim2.new(0.5 + far, 0, 0.5, 0)
			ray.Frame.Size = UDim2.new(0.02 + p * 0.13, 0, 0, ray.Thick)
			ray.Frame.BackgroundTransparency = 1 - math.min(p * 3, 0.8) * shut * (1 - fade)
		end
		-- huy hiệu bật ra, lắc nhẹ; lúc tới nơi thì phóng to rồi tan
		local pop = math.clamp((t - 0.12) / 0.4, 0, 1)
		local back1 = 1 + 2.7 * (pop - 1) ^ 3 + 1.7 * (pop - 1) ^ 2
		zoom.Scale = math.max(0.001, unit * back1 * (1 + out * out * 2.2))
		coin.Rotation = math.sin(t * 6) * 4
		coin.BackgroundTransparency, gloss.BackgroundTransparency, icon.TextTransparency = fade, 0.78 + 0.22 * fade, fade
		halo.BackgroundTransparency = 0.72 + 0.28 * fade
		local line = coin:FindFirstChildOfClass("UIStroke") :: UIStroke
		line.Transparency = fade
		for i, spark in sparks do
			local a = i / SPARKS * math.pi * 2 + t * 3.4
			local r = 0.47 + math.sin(t * 7 + i * 2) * 0.03
			spark.Position = UDim2.fromScale(0.5 + math.cos(a) * r, 0.5 + math.sin(a) * r)
			spark.BackgroundTransparency = fade
		end
		local said = ease((t - 0.2) / 0.3)
		rise.Scale = unit * (0.8 + 0.2 * said)
		for _, text in texts do
			text.TextTransparency = 1 - said * (1 - math.min(1, out * 2))
			local stroke = text:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Transparency = math.max(0.1, text.TextTransparency)
			end
		end
		bar.Root.Visible = said > 0.2 and not leaving
		bar.Fill.Size = UDim2.fromScale(math.min(1, t / Warp.Hold), 1)
		flash.BackgroundTransparency = if leaving then 0.35 + 0.65 * math.min(1, out * 1.6) else 1
	end
	draw()
	local beat = RunService.RenderStepped:Connect(draw)
	return function()
		if leaving then
			return
		end
		local rest = Warp.Hold - (os.clock() - born)
		if rest > 0 then
			task.wait(rest) -- chờ ở đây để hiệu ứng tới nơi chạy đúng lúc màn mở ra
		end
		leaving = os.clock()
		task.delay(OPEN, function()
			beat:Disconnect()
			root:Destroy()
		end)
	end
end

return Warp
