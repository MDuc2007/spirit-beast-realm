-- Màn hình tiêu đề, hiện trong lúc server dựng thế giới và nạp dữ liệu. Bản pixel ở đây: tên game ghép từ khối vuông, trời đêm. Bản thường ở UI/Dawn.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Look = require(ReplicatedStorage.Shared.Look)
local Kit = require(script.Parent.Kit)
local Manager = require(script.Parent.Manager)

local new, C = Kit.new, Kit.Colors
local rgb = Color3.fromRGB
local Loading = {}

local GLYPHS = {
	A = { ".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#" },
	B = { "####.", "#...#", "#...#", "####.", "#...#", "#...#", "####." },
	E = { "#####", "#....", "#....", "####.", "#....", "#....", "#####" },
	I = { "###", ".#.", ".#.", ".#.", ".#.", ".#.", "###" },
	L = { "#....", "#....", "#....", "#....", "#....", "#....", "#####" },
	M = { "#...#", "##.##", "#.#.#", "#.#.#", "#...#", "#...#", "#...#" },
	P = { "####.", "#...#", "#...#", "####.", "#....", "#....", "#...." },
	R = { "####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#" },
	S = { ".####", "#....", "#....", ".###.", "....#", "....#", "####." },
	T = { "#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.." },
}
local GOLD = { rgb(255, 250, 200), rgb(255, 236, 140), rgb(255, 218, 92), rgb(255, 196, 60), rgb(255, 170, 48), rgb(255, 142, 44), rgb(240, 112, 44) }
local SKY = { rgb(236, 252, 255), rgb(190, 240, 255), rgb(140, 222, 255), rgb(98, 200, 255), rgb(72, 170, 255), rgb(66, 136, 250), rgb(72, 108, 230) }

-- Dòng chữ khối. Mỗi đoạn liền nhau trong một hàng là một Frame; trả về danh sách khung chữ để làm chuyển động.
local function blocks(parent, text: string, cell: number, y: number, ramp)
	local width = 0
	for char in text:gmatch(".") do
		width += (if char == " " then 3 else #GLYPHS[char][1] + 1) * cell
	end
	local x, out = -(width - cell) / 2, {}
	for char in text:gmatch(".") do
		if char == " " then
			x += 3 * cell
			continue
		end
		local rows = GLYPHS[char]
		local w = #rows[1] * cell
		local letter = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, x + w / 2, 0, y - 60), Size = UDim2.fromOffset(w, 7 * cell), Alpha = 1, Parent = parent })
		for pass = 1, 2 do -- lượt 1: bóng đổ, lượt 2: mặt chữ
			for r, row in rows do
				local c = 1
				while c <= #row do
					local n = 0
					while row:sub(c + n, c + n) == "#" do
						n += 1
					end
					if n > 0 then
						local drop = if pass == 1 then cell * 0.55 else 0
						new("Frame", {
							Position = UDim2.fromOffset((c - 1) * cell + (if pass == 1 then -3 else 0), (r - 1) * cell + (if pass == 1 then -3 else 0)),
							Size = UDim2.fromOffset(n * cell + (if pass == 1 then 6 else 0), cell + (if pass == 1 then 6 + drop else 0)),
							Color = if pass == 1 then rgb(34, 20, 74) else ramp[r], ZIndex = pass, Parent = letter,
						})
					end
					c += n + 1
				end
			end
		end
		table.insert(out, { Frame = letter, X = x + w / 2, Y = y })
		x += w + cell
	end
	return out
end

-- Nền: trời sao và dãy đảo ghép khối
local function nightSky(root)
	local rng = Random.new(7)
	for _ = 1, 46 do
		local s = rng:NextInteger(2, 5)
		new("Frame", { Position = UDim2.fromScale(rng:NextNumber(), rng:NextNumber() * 0.7), Size = UDim2.fromOffset(s, s), Color = rgb(214, 220, 255), Alpha = rng:NextNumber(0.2, 0.75), Parent = root })
	end
	for layer, color in { rgb(48, 38, 118), rgb(32, 26, 82) } do
		for i = 0, 23 do
			local h = 0.09 + 0.07 * math.abs(math.sin(i * 0.9 + layer * 2)) + 0.03 * math.sin(i * 2.3)
			new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(i / 24, 1), Size = UDim2.new(1 / 24, 1, h * (1.7 - layer * 0.45), 0), Color = color, ZIndex = layer, Parent = root })
		end
	end
end

local function pixelShow(): () -> ()
	local root = new("CanvasGroup", { Name = "Loading", Size = UDim2.fromScale(1, 1), Grad = { rgb(74, 58, 168), rgb(22, 16, 58), 90 }, ZIndex = 50, Active = true, Parent = Manager.Top })
	nightSky(root)
	local stage = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(1100, 340), Alpha = 1, ZIndex = 5, Parent = root })
	Manager.autoScale(stage, 0.4, 1.6)
	local letters = blocks(stage, "SPIRIT BEAST", 13, 90, GOLD)
	for _, item in blocks(stage, "REALM", 13, 215, SKY) do
		table.insert(letters, item)
	end
	for i, item in letters do
		Kit.tween(item.Frame, 0.5, { Position = UDim2.new(0.5, item.X, 0, item.Y) }, Enum.EasingStyle.Bounce, nil, i * 0.05)
	end
	-- 15 ô sáng dần
	local bar = Kit.panel({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 316), Size = UDim2.fromOffset(330, 18), Alpha = 0.2, Corner = 4, Stroke = { 3, rgb(34, 20, 74), 0 }, Parent = stage })
	local cells = {}
	for i = 0, 14 do
		cells[i + 1] = new("Frame", { Position = UDim2.new(i / 15, 3, 0, 4), Size = UDim2.new(1 / 15, -5, 1, -8), Color = C.Gold, Alpha = 1, Parent = bar })
	end
	Kit.text({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 348), Size = UDim2.fromOffset(700, 26), Text = "Summoning the world...", TextSize = 19, TextColor3 = C.Muted, Parent = stage })

	local clock, filled = 0, 0
	local beat = RunService.RenderStepped:Connect(function(dt)
		clock += dt
		if clock > 1.8 then -- chữ lượn sóng nhẹ sau khi rơi xong
			for i, item in letters do
				item.Frame.Position = UDim2.new(0.5, item.X, 0, item.Y + math.sin(clock * 2.6 - i * 0.45) * 5 * math.min(1, clock - 1.8))
			end
		end
		local want = math.min(#cells - 1, math.floor(clock * 5))
		while filled < want do
			filled += 1
			cells[filled].BackgroundTransparency = 0
		end
	end)
	return function()
		for _, cell in cells do
			cell.BackgroundTransparency = 0
		end
		Kit.tween(stage, 0.5, { Position = UDim2.fromScale(0.5, 0.3) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		Kit.tween(root, 0.5, { GroupTransparency = 1 }, nil, nil, 0.15)
		task.delay(0.7, function()
			beat:Disconnect()
			root:Destroy()
		end)
	end
end

-- Trả về hàm đóng màn hình
function Loading.show(): () -> ()
	if Look.Pixel then
		return pixelShow()
	end
	return require(script.Parent.Dawn).show()
end

return Loading
