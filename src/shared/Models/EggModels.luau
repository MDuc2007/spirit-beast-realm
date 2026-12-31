--[[
	Trứng pet: vỏ tô từng ô theo hoạ tiết của vùng, thêm chi tiết nổi (sừng, tinh thể, nấm, vành sao...).
	paint(u, y, c, r): u = góc quanh trứng (0 ở giữa mặt trước, -8..8), y = hàng (0 ở đáy, 17 ở đỉnh). Trả về mực hoặc nil (vỏ trơn).
]]
local Pen = require(script.Parent.Pen)
local Rig = require(script.Parent.Rig)
local Look = require(script.Parent.Parent.Look)

local EggModels = {}
local PX = 0.2
local TALL = 18
local rgb, V = Color3.fromRGB, Vector3.new
local floor, abs, sin, pi = math.floor, math.abs, math.sin, math.pi
local NEON, METAL = Enum.Material.Neon, Enum.Material.Metal
local FLAT, GLOW, SHINE = { Flat = true }, { Material = Enum.Material.Neon, Flat = true }, { Material = Enum.Material.Metal }
local WHITE, GOLD, LEAF = rgb(255, 255, 255), rgb(255, 210, 90), rgb(110, 196, 90)

-- Bán kính (ô) ở hàng y: phình ở dưới, thon ở trên
local function radius(y: number): number
	local t = (y + 0.5 - 7.4) / (if y < 7.4 then 8 else 11)
	return 7 * math.sqrt(math.max(0, 1 - t * t))
end

-- Hình nhỏ lặp lại quanh trứng: rows từ trên xuống, tâm (u0, y0)
local function stamp(rows: { string }, u: number, y: number, u0: number, y0: number): string?
	local n, w = #rows, #rows[1]
	local du = (u - u0 + 24) % 48 - 24
	local i, c = n - (floor(y) - (y0 - n // 2)), floor(du) + w // 2 + 1
	local row = rows[i]
	local ch = row and c >= 1 and c <= w and row:sub(c, c)
	return if ch and ch ~= "." and ch ~= "" then ch else nil
end
local function stamps(rows, spots)
	return function(u, y)
		for _, s in spots do
			local ink = stamp(rows, u, y, s[1], s[2])
			if ink then
				return ink
			end
		end
		return nil
	end
end

local DAISY = { ".b.", "byb", ".b." }
local CLOVER = { "bb.bb", "bbbbb", ".bbb.", "bbbbb", "bb.bb" }
local SNOWFLAKE = { "b.b.b", ".bbb.", "bbbbb", ".bbb.", "b.b.b" }
local STAR = { "..b..", "..b..", "bbwbb", "..b..", "..b.." }
local EYE = { ".bbbbb.", "bkkwkkb", ".bbbbb.", "..b.b..", ".b..bb." }

-- mực: b = B của trứng, l / d = A sáng / tối, w trắng, y vàng, n = B phát sáng, k đen, g lá
local THEMES = {
	meadow = {
		Paint = function(u, y)
			if y < 2 + (floor(u) % 3 == 0 and 1 or 0) then
				return "g"
			end
			return stamps(DAISY, { { 0, 10 }, { 8, 6 }, { -8, 6 }, { 15, 11 }, { -15, 11 }, { 24, 6 }, { 5, 14 }, { -6, 14 } })(u, y)
		end,
		Extra = function(p)
			p.box(-2, 17, -1, 1, 3, 1, LEAF, FLAT)
			p.box(-1, 18, -1, 3, 1, 1, LEAF, FLAT)
			p.box(1, 19, -1, 2, 1, 1, Pen.light(LEAF), FLAT)
		end,
	},
	clover = {
		Paint = function(u, y)
			return stamps(CLOVER, { { 0, 8 }, { 14, 9 }, { -14, 9 }, { 24, 8 } })(u, y) or (if y == 2 or y == 14 then "b" else nil)
		end,
		Extra = function(p)
			p.box(-3, 17, -1, 2, 2, 2, LEAF, FLAT)
			p.box(1, 17, -1, 2, 2, 2, LEAF, FLAT)
			p.box(-1, 17, -3, 2, 2, 2, Pen.light(LEAF), FLAT)
			p.box(-1, 17, 1, 2, 2, 2, LEAF, FLAT)
		end,
	},
	forest = {
		Paint = function(u, y) -- vỏ cây ở dưới, tán lá ở trên
			local edge = 7 + (floor(u / 3) % 2)
			if y < edge then
				return if floor(u) % 6 == 0 then "k2" else "b"
			end
			return if y == edge or y == edge + 4 then "l" else nil
		end,
		Extra = function(p)
			-- nấm đỏ bên hông
			p.box(4, 4, -8, 2, 2, 2, rgb(250, 236, 214), FLAT)
			p.box(3, 6, -9, 4, 2, 4, rgb(232, 72, 72), FLAT)
			p.box(4, 7, -10, 1, 1, 1, WHITE, FLAT)
			p.box(6, 7, -9, 1, 1, 1, WHITE, FLAT)
			p.box(-1, 17, -1, 2, 3, 1, LEAF, FLAT)
			p.box(1, 18, -1, 2, 2, 1, Pen.light(LEAF), FLAT)
		end,
	},
	moss = {
		Paint = function(u, y) -- rêu chảy từ đỉnh xuống
			local drip = 11 - ({ 0, 0, 4, 4, 1, 1, 6, 6, 2, 2 })[floor(u) % 10 + 1]
			if y >= drip then
				return "b"
			end
			return nil
		end,
		Extra = function(p)
			p.box(-6, 5, -7, 1, 2, 1, rgb(250, 236, 214), FLAT)
			p.box(-7, 7, -8, 3, 1, 3, rgb(255, 190, 90), FLAT)
			p.box(2, 17, -1, 1, 3, 1, LEAF, FLAT)
			p.box(-2, 17, 0, 1, 2, 1, LEAF, FLAT)
			p.box(2, 20, -1, 1, 1, 1, rgb(255, 150, 190), FLAT)
		end,
	},
	spirit = {
		Paint = function(u, y) -- xoắn sáng
			local k = (u / 3 + y * 0.9) % 8
			return if k < 2 then "n" else nil
		end,
		Extra = function(p)
			p.both(2, 16, -1, 1, 3, 1, rgb(166, 124, 78), FLAT)
			p.both(3, 18, -1, 2, 1, 1, rgb(166, 124, 78), FLAT)
			p.both(4, 19, -1, 1, 2, 1, rgb(200, 160, 110), FLAT)
			for _, q in { { -9, 13, -3 }, { 8, 6, -4 }, { 8, 15, 0 } } do
				p.box(q[1], q[2], q[3], 1, 1, 1, rgb(170, 255, 220), GLOW)
			end
		end,
	},
	desert = {
		Paint = function(u, y) -- đụn cát lượn sóng và mặt trời
			local wave = floor(4 + sin(u * 0.42) * 1.6 + 0.5)
			if y == wave or y == wave + 1 then
				return "b"
			elseif y < wave then
				return "d"
			end
			return stamps({ ".y.y.", "ybbby", ".bbb.", "ybbby", ".y.y." }, { { 0, 11 }, { 24, 11 } })(u, y)
		end,
		Extra = function(p)
			p.box(5, 6, -7, 2, 5, 2, rgb(88, 168, 96), FLAT)
			p.box(7, 8, -7, 2, 1, 2, rgb(88, 168, 96), FLAT)
			p.box(8, 9, -7, 1, 2, 2, rgb(120, 200, 110), FLAT)
			p.box(5, 11, -7, 2, 1, 2, rgb(255, 130, 170), FLAT)
		end,
	},
	scarab = {
		Paint = function(u, y) -- mai bọ hung
			if floor(u) == 0 or floor(u) == -1 then
				return "b"
			end
			local a = abs(u + 0.5)
			return if y == 12 or (y == 13 and a > 5) then "b" elseif y > 12 then "d" elseif floor(a) == 5 then "l" else nil
		end,
		Extra = function(p)
			p.both(2, 16, -4, 1, 3, 1, GOLD, SHINE)
			p.both(3, 18, -4, 2, 1, 1, GOLD, SHINE)
			p.box(-1, 13, -7, 2, 2, 2, rgb(120, 244, 255), GLOW)
			for _, y in { 3, 6, 9 } do
				p.both(6, y, -4, 3, 1, 1, GOLD, SHINE)
				p.both(8, y - 1, -4, 1, 1, 1, GOLD, SHINE)
			end
		end,
	},
	pharaoh = {
		Paint = function(u, y)
			if y >= 11 then
				return if y % 2 == 0 then "b" else nil
			end
			return stamps(EYE, { { 0, 6 }, { 24, 6 } })(u, y) or (if y == 1 or y == 10 then "b" elseif abs(u) > 7 and y % 3 == 0 and abs(u) < 17 then "b" else nil)
		end,
		Extra = function(p)
			p.box(-1, 15, -6, 2, 3, 1, GOLD, SHINE)
			p.box(-2, 17, -7, 4, 2, 2, GOLD, SHINE)
			p.both(0, 18, -8, 1, 1, 1, rgb(255, 80, 90), GLOW)
			p.both(6, 2, -5, 2, 8, 3, rgb(62, 84, 170))
			p.both(6, 4, -6, 2, 1, 4, GOLD, SHINE)
			p.both(6, 7, -6, 2, 1, 4, GOLD, SHINE)
		end,
	},
	snow = {
		Paint = function(u, y) -- mũ tuyết, bông tuyết
			local drip = 13 - ({ 0, 1, 2, 1, 0, 3, 1 })[floor(u) % 7 + 1]
			return if y >= drip then "w2" elseif y < 2 then "w2" else stamps(SNOWFLAKE, { { 0, 7 }, { 15, 6 }, { -15, 6 }, { 24, 8 } })(u, y)
		end,
		Extra = function(p)
			p.box(-2, 17, -2, 4, 1, 4, WHITE, FLAT)
			p.both(5, 9, -6, 2, 1, 2, WHITE, FLAT)
			p.both(5, 6, -6, 1, 3, 1, rgb(190, 240, 255), GLOW)
		end,
	},
	tundra = {
		Paint = function(u, y) -- dãy núi tuyết quanh chân trứng
			local ridge = 8 - abs((floor(u) + 4) % 9 - 4) * 1.4
			return if y < ridge - 2 then "b" elseif y < ridge then "w2" else nil
		end,
		Extra = function(p)
			for _, q in { { 2, 2, -2, 3 }, { -4, 2, 0, 4 }, { 0, 2, 1, 2 } } do
				p.box(q[1], 16, q[3], q[2], q[4], q[2], rgb(160, 214, 255), FLAT)
				p.box(q[1], 16 + q[4], q[3], 1, 1, 1, WHITE, GLOW)
			end
		end,
	},
	aurora = {
		Paint = function(u, y) -- dải cực quang uốn lượn
			local k = (y - floor(sin(u * 0.27) * 2 + 0.5)) % 9
			return if k < 1 then "w" elseif k < 3.4 then "n" else nil
		end,
		Extra = function(p)
			for _, q in { { -9, 9, -2 }, { 8, 12, -3 }, { 9, 5, 0 }, { -8, 15, 0 } } do
				p.box(q[1], q[2], q[3], 1, 2, 1, rgb(206, 150, 255), GLOW)
			end
		end,
	},
	volcano = {
		Paint = function(u, y) -- khe nứt dung nham
			local s = floor(u)
			local a = floor(sin(y * 0.9) * 1.6 + sin(y * 0.37) * 1.4)
			local k = (s - a) % 12
			return if k == 0 then "n" elseif (y == 5 or y == 11) and k < 5 then "n" else nil
		end,
		Extra = function(p)
			p.box(-2, 16, -2, 4, 2, 4, rgb(48, 30, 38))
			p.box(-1, 17, -1, 2, 2, 2, rgb(255, 150, 50), GLOW)
			p.box(0, 19, 0, 1, 1, 1, rgb(255, 226, 120), GLOW)
			p.box(3, 14, -6, 1, 3, 1, rgb(255, 130, 40), GLOW)
		end,
	},
	obsidian = {
		Paint = function(u, y) -- mặt cắt đá vỏ chai
			local k = (floor(u / 3) + y // 3) % 3
			return if k == 0 then "l" else nil
		end,
		Extra = function(p)
			for _, q in { { 5, 9, -5, 2, 6 }, { -7, 5, -5, 2, 5 }, { 6, 3, -3, 2, 4 }, { -2, 15, -2, 3, 5 }, { 1, 15, 0, 2, 4 } } do
				p.box(q[1], q[2], q[3], q[4], q[5] - 2, q[4], rgb(70, 54, 96), FLAT)
				p.box(q[1], q[2] + q[5] - 2, q[3], q[4] - 1, 2, q[4] - 1, rgb(255, 180, 90), GLOW)
			end
		end,
	},
	dragon = {
		Paint = function(u, y) -- vảy rồng xếp lớp
			local row = y // 4
			local s = (floor(u) + row % 2 * 2) % 4
			local h = y % 4
			return if h == 0 and s < 2 then "b" elseif h == 1 and s >= 2 then "b" else nil
		end,
		Extra = function(p)
			p.both(3, 14, -2, 3, 2, 3, rgb(110, 40, 40))
			p.both(5, 16, -2, 2, 3, 2, rgb(150, 70, 50))
			p.both(6, 19, -2, 1, 2, 1, rgb(255, 226, 150), FLAT)
			for i = 0, 3 do
				p.box(-1, 16 - i * 3, 3 + (if i > 0 then 2 + (if i > 1 then 1 else 0) else 0), 2, 2, 2, GOLD, FLAT)
			end
			p.box(-1, 7, -8, 2, 3, 1, rgb(255, 170, 60), GLOW)
		end,
	},
	crystal = {
		Paint = function(u, y)
			return stamps(STAR, { { 0, 9 }, { 16, 8 }, { -16, 8 } })(u, y) or (if (floor(u) * 7 + y * 5) % 29 == 0 then "w" elseif y < 3 then "l" else nil)
		end,
		Extra = function(p)
			for _, q in { { 5, 2, -6, 2, 6 }, { -7, 1, -6, 2, 5 }, { -8, 2, -3, 2, 7 }, { 7, 1, -2, 2, 5 }, { -1, 16, -1, 2, 5 } } do
				p.box(q[1], q[2], q[3], q[4], q[5] - 2, q[4], rgb(130, 220, 255), FLAT)
				p.box(q[1], q[2] + q[5] - 2, q[3], 1, 2, 1, rgb(210, 250, 255), GLOW)
			end
		end,
	},
	nebula = {
		Paint = function(u, y) -- mây tinh vân, sao li ti
			local k = sin(u * 0.4 + y * 0.5) + sin(y * 0.7 - u * 0.2)
			return if (floor(u) * 5 + y * 11) % 47 == 0 then "w" elseif k > 1.05 then "n" else nil
		end,
		Extra = function(p)
			-- vành hành tinh nghiêng
			for i = 0, 27 do
				local a = i / 28 * pi * 2
				local x, z = floor(math.cos(a) * 9.5), floor(math.sin(a) * 9.5)
				p.box(x, 8 + floor(math.cos(a) * 3), z, 1, 1, 2, if i % 7 < 5 then rgb(255, 226, 150) else rgb(150, 240, 255), GLOW)
			end
		end,
	},
	celestial = {
		Paint = function(u, y)
			return stamps(STAR, { { 0, 8 }, { 24, 8 } })(u, y) or (if y == 13 or y == 2 then "g2" elseif y == 14 and floor(u) % 4 < 2 then "g2" elseif (y == 5 or y == 11) and floor(u) % 6 == 3 then "g2" else nil)
		end,
		Extra = function(p)
			-- vầng hào quang và đôi cánh nhỏ
			p.both(0, 20, -4, 3, 1, 1, GOLD, GLOW)
			p.both(0, 20, 3, 3, 1, 1, GOLD, GLOW)
			p.both(3, 20, -3, 1, 1, 6, GOLD, GLOW)
			for i, f in { { 6, 3 }, { 8, 5 }, { 10, 6 }, { 12, 4 } } do
				p.both(6 + i // 3, f[1], 0, f[2], 2, 1, if i % 2 == 0 then rgb(226, 236, 255) else WHITE, FLAT)
			end
		end,
	},
	swamp = {
		Paint = function(u, y) -- bùn chảy từ đỉnh, bọt độc
			local drip = 11 + (floor(u) * 5) % 4 - (if floor(u) % 5 == 0 then 3 else 0)
			return if y >= drip then "d" elseif (floor(u) * 3 + y * 7) % 23 == 0 then "n" else nil
		end,
		Extra = function(p)
			for _, q in { { 4, 13, -4, 3 }, { -6, 11, -5, 2 }, { -2, 16, -2, 3 }, { 6, 6, -4, 2 } } do
				p.box(q[1], q[2], q[3], q[4], q[4], q[4], rgb(186, 255, 110), GLOW)
			end
			p.both(5, 0, -6, 2, 2, 3, rgb(84, 112, 64), FLAT)
		end,
	},
	bog = {
		Paint = function(u, y) -- xoáy phép của phù thuỷ
			local k = (floor(u + y * 1.4)) % 8
			return if k == 0 then "n" elseif k == 1 then "l" else nil
		end,
		Extra = function(p) -- đội mũ phù thuỷ
			p.box(-6, 14, -6, 12, 1, 12, rgb(58, 42, 76), FLAT)
			p.box(-4, 15, -4, 8, 2, 8, rgb(70, 50, 92), FLAT)
			p.box(-4, 15, -5, 8, 1, 1, rgb(186, 255, 90), GLOW)
			p.box(-3, 17, -3, 6, 2, 6, rgb(70, 50, 92), FLAT)
			p.box(-1, 19, -1, 4, 2, 3, rgb(82, 60, 106), FLAT)
			p.box(2, 21, 0, 2, 1, 2, rgb(96, 72, 122), FLAT)
		end,
	},
	grave = {
		Paint = function(u, y) -- hốc mắt đầu lâu và vết nứt
			if y >= 8 and y <= 11 and abs(abs(u) - 3) < 1.6 then
				return if y == 9 and abs(abs(u) - 3) < 1 then "n" else "k"
			elseif y == 6 and abs(u) < 1 then
				return "k"
			elseif y >= 3 and y <= 4 and abs(u) < 4 then
				return if floor(u) % 2 == 0 then "k" else nil
			end
			return if (floor(u) * 7 + y * 3) % 31 == 0 then "d" else nil
		end,
		Extra = function(p)
			p.box(-1, 17, -1, 2, 3, 2, rgb(96, 226, 170), GLOW)
			p.both(6, 2, -4, 2, 4, 2, rgb(150, 156, 160), FLAT)
		end,
	},
	sakura = {
		Paint = function(u, y)
			return stamps(CLOVER, { { 0, 9 }, { 13, 6 }, { -13, 6 }, { 24, 10 }, { 9, 13 }, { -9, 13 } })(u, y) or (if (floor(u) * 5 + y * 3) % 19 == 0 then "w2" else nil)
		end,
		Extra = function(p)
			p.box(-4, 16, 0, 9, 1, 1, rgb(112, 74, 66), FLAT)
			p.box(3, 17, 0, 1, 2, 1, rgb(112, 74, 66), FLAT)
			for _, q in { { -5, 16, -1 }, { 0, 17, -1 }, { 3, 19, -1 }, { 5, 15, -2 } } do
				p.box(q[1], q[2], q[3], 2, 2, 2, rgb(255, 130, 176), FLAT)
				p.box(q[1], q[2] + 1, q[3] - 1, 1, 1, 1, rgb(255, 240, 160), GLOW)
			end
		end,
	},
	lantern = {
		Paint = function(u, y) -- nan đèn lồng giấy
			return if y % 4 == 0 then "d" elseif y > 6 and y < 11 and abs(u) < 2 then "n" elseif floor(u) % 8 == 0 then "l" else nil
		end,
		Extra = function(p)
			p.box(-4, 16, -4, 8, 2, 8, rgb(60, 42, 52), FLAT)
			p.box(-1, 18, -1, 2, 2, 2, GOLD, FLAT)
			p.box(-4, -1, -4, 8, 1, 8, rgb(60, 42, 52), FLAT)
			p.both(4, 13, -5, 1, 3, 1, GOLD, FLAT)
		end,
	},
	shrine = {
		Paint = function(u, y) -- mặt nạ cáo
			if y >= 8 and y <= 9 and abs(abs(u) - 3) < 1.6 then
				return "k"
			elseif (y == 11 or y == 12) and abs(u) < 1.1 then
				return "b"
			elseif (y == 5 or y == 6) and abs(abs(u) - 5) < 1.2 then
				return "b"
			end
			return if y == 6 and abs(u) < 1 then "k" elseif abs(u) > 9 and y % 5 == 0 then "b" else nil
		end,
		Extra = function(p)
			p.both(2, 15, -2, 4, 3, 2, WHITE, FLAT)
			p.both(3, 18, -2, 2, 2, 2, rgb(226, 50, 66), FLAT)
			p.both(0, 14, -7, 2, 1, 1, GOLD, SHINE)
		end,
	},
	thunder = {
		Paint = function(u, y) -- tia chớp gấp khúc quanh vỏ
			local k = y % 8
			local at = if k < 4 then k else 8 - k
			return if (floor(u) - at) % 12 == 0 then "n" elseif (floor(u) - at) % 12 == 1 then "l" elseif y < 3 then "d" else nil
		end,
		Extra = function(p)
			p.box(0, 21, -1, 3, 2, 1, rgb(255, 236, 110), GLOW)
			p.box(-1, 19, -1, 3, 2, 1, rgb(255, 236, 110), GLOW)
			p.box(-2, 17, -1, 3, 2, 1, rgb(255, 236, 110), GLOW)
			p.both(5, 1, -6, 2, 4, 2, rgb(96, 106, 130), FLAT)
		end,
	},
	gale = {
		Paint = function(u, y) -- dải gió uốn
			local k = (y + floor(sin(u * 0.35) * 2 + 0.5)) % 6
			return if k == 0 then "w2" elseif k == 1 then "b" else nil
		end,
		Extra = function(p)
			for i = 0, 20 do
				local a = i / 21 * pi * 2
				p.box(floor(math.cos(a) * 9), 5 + floor(i / 4), floor(math.sin(a) * 9), 2, 1, 2, WHITE, FLAT)
			end
			p.both(3, 15, -1, 4, 2, 1, WHITE, FLAT)
			p.both(5, 17, -1, 3, 2, 1, WHITE, FLAT)
		end,
	},
	tempest = {
		Paint = function(u, y) -- mắt bão
			local d = ((u * 0.9) ^ 2 + (y - 8.5) ^ 2) ^ 0.5
			return if d < 1.3 then "w" elseif floor(d) % 3 == 0 and d < 8 then "n" elseif (floor(u) * 7 + y * 5) % 27 == 0 then "l" else nil
		end,
		Extra = function(p)
			p.both(3, 14, -2, 3, 3, 3, rgb(96, 104, 150), FLAT)
			p.both(5, 17, -2, 2, 4, 2, rgb(130, 140, 190), FLAT)
			p.both(5, 21, -2, 1, 2, 1, rgb(255, 236, 110), GLOW)
			p.box(-1, 16, -3, 2, 3, 2, rgb(150, 240, 255), GLOW)
		end,
	},
	sky = {
		Paint = function(u, y) -- mây bồng dưới chân, trời xanh ở trên
			local puff = 5 + floor(sin(u * 0.8) * 1.8 + 0.5)
			return if y < puff then "w2" elseif y == puff then "l2" elseif (floor(u) * 5 + y * 9) % 37 == 0 then "y2" else nil
		end,
		Extra = function(p)
			for _, q in { { 4, 0, -7, 5 }, { -9, 0, -6, 5 }, { -3, -1, -9, 5 }, { 5, 0, 2, 4 }, { -8, 0, 3, 4 } } do
				p.box(q[1], q[2], q[3], q[4], 3, q[4], WHITE, FLAT)
			end
		end,
	},
	dawn = {
		Paint = function(u, y) -- tia nắng toả từ đáy
			return if floor(u + 32) % 8 < 2 + (17 - y) // 7 then "w2" elseif y == 9 then "g2" else nil
		end,
		Extra = function(p)
			p.box(-2, 16, -2, 4, 4, 4, rgb(255, 226, 110), GLOW)
			p.box(-3, 17, -1, 6, 1, 2, rgb(255, 190, 80), GLOW)
			p.both(4, 17, -1, 3, 1, 1, GOLD, GLOW)
			p.box(-1, 21, -1, 1, 2, 1, GOLD, GLOW)
		end,
	},
	seraph = {
		Paint = function(u, y) -- con mắt vàng và viền lông vũ
			return stamps(EYE, { { 0, 9 } })(u, y) or (if y == 14 or y == 3 then "g2" elseif abs(u) > 7 and (floor(u) + y) % 4 == 0 then "l2" else nil)
		end,
		Extra = function(p)
			for i, f in { { 3, 4 }, { 5, 6 }, { 7, 7 }, { 10, 6 }, { 12, 7 }, { 14, 5 } } do
				p.both(6 + i // 4, f[1], 0, f[2], 2, 1, if i % 3 == 0 then GOLD else WHITE, FLAT)
			end
			p.both(0, 20, -3, 2, 1, 1, GOLD, GLOW)
			p.both(0, 20, 2, 2, 1, 1, GOLD, GLOW)
			p.both(2, 20, -2, 1, 1, 4, GOLD, GLOW)
		end,
	},
}

local BLACK = rgb(40, 32, 52)

function EggModels.rig(egg, scale: number?)
	local r = Rig.new(egg.Name, scale)
	local p = Pen.new(r, V(0, 0, 0), nil, PX)
	local A, B = egg.A, egg.B
	local theme = THEMES[egg.Id] or THEMES.meadow
	local ink = {
		b = { B }, l = { Pen.light(A, 0.3) }, d = { Pen.dark(A, 0.28) }, w = { WHITE, NEON }, w2 = { rgb(248, 252, 255) }, y = { rgb(255, 214, 84) }, n = { B, NEON }, k = { BLACK },
		g = { LEAF }, p = { A:Lerp(rgb(255, 130, 230), 0.5), NEON }, y2 = { rgb(255, 226, 120), NEON }, g2 = { GOLD, METAL }, l2 = { Pen.light(B, 0.35) }, d2 = { Pen.dark(B, 0.3) }, k2 = { Pen.dark(B, 0.3) },
	}
	local shade = { Pen.dark(A, 0.2), A, Pen.light(A, 0.16) }
	local R = 8
	local function inside(x: number, y: number, z: number): boolean
		if y < 0 or y >= TALL then
			return false
		end
		local q = radius(y)
		return (x + 0.5) ^ 2 + (z + 0.5) ^ 2 <= q * q + 0.4
	end
	if not Look.Pixel then
		-- vỏ là hai khối bầu dục lồng nhau, hoạ tiết là các đốm dẹt nằm theo mặt vỏ
		r:add({ Size = V(14.4, 16.4, 14.4) * PX, CF = CFrame.new(V(0, 7.8, 0) * PX), Color = A, Shape = "Sphere" })
		r:add({ Size = V(11.8, 15.4, 11.8) * PX, CF = CFrame.new(V(0, 10.4, 0) * PX), Color = A, Shape = "Sphere" })
		for y = 2, 15, 2 do
			local q = math.max(7.25 * math.sqrt(math.max(0, 1 - ((y - 7.8) / 8.2) ^ 2)), 5.95 * math.sqrt(math.max(0, 1 - ((y - 10.4) / 7.7) ^ 2)))
			local up = if y < 9 then (y - 7.8) / 8.2 ^ 2 * q else (y - 10.4) / 7.7 ^ 2 * q * 1.4
			local count = math.max(5, floor(q * 2.6 + 0.5))
			for i = 0, count - 1 do
				local a = (i + (y // 2) % 2 * 0.5) / count * pi * 2
				local x, z = sin(a), -math.cos(a)
				local u = if math.cos(a) > 0.75 then x * q else (if a > pi then a - 2 * pi else a) / pi * 24
				local mark = ink[theme.Paint(u, y) or ""]
				if mark then
					local out = V(x, up, z).Unit
					r:add({ Size = V(2.7, 2.7, 1) * PX, CF = CFrame.lookAt(V(x * q, y + 0.5, z * q) * PX, (V(x * q, y + 0.5, z * q) + out) * PX), Color = mark[1], Material = mark[2], Shape = "Sphere", Flat = true })
				end
			end
		end
		theme.Extra(p)
		return r:build(PX, "egg/" .. egg.Id)
	end
	for y = 0, TALL - 1 do
		local plain = shade[if y < 4 then 1 elseif y > 12 then 3 else 2]
		for z = -R, R - 1 do
			local x = -R
			local runs, from = {}, nil :: { number }?
			while x < R do
				if not inside(x, y, z) then
					x += 1
					continue
				end
				local shell = not (inside(x - 1, y, z) and inside(x + 1, y, z) and inside(x, y - 1, z) and inside(x, y + 1, z) and inside(x, y, z - 1) and inside(x, y, z + 1))
				local mark = nil
				if shell then
					local u = math.atan2(x + 0.5, -(z + 0.5)) / pi * 24
					-- gần mặt trước dùng thẳng toạ độ x để hình vẽ không bị méo
					if z < 0 and abs(x + 0.5) < 4.6 then
						u = x + 0.5
					end
					mark = ink[theme.Paint(u, y) or ""]
				end
				-- ô cùng màu liền nhau vẽ một lần
				if mark then
					p.box(x, y, z, 1, 1, 1, mark[1], { Material = mark[2], Flat = true })
				elseif from and from[2] == x then
					from[2] = x + 1
				else
					from = { x, x + 1 }
					table.insert(runs, from)
				end
				x += 1
			end
			for _, run in runs do
				p.box(run[1], y, z, run[2] - run[1], 1, 1, plain, FLAT)
			end
		end
	end
	theme.Extra(p)
	return r:build(PX, "egg/" .. egg.Id)
end

return EggModels
