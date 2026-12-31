--[[
	Biểu tượng vẽ mượt cho bản giao diện thường (Shared.Look.Pixel = false): hình tròn, thanh bo góc, đa giác bo tròn
	ghép bằng Frame + UICorner + UIGradient, có viền mực đậm phía dưới, sáng trên tối dưới và một vệt bóng trắng.
	Toạ độ trong bản vẽ từ 0 tới 100, đổi hết sang Scale nên cỡ nào cũng nét.

	Icons.draw(khung, id, màu): vẽ vào khung vuông. Vật phẩm dùng id "item/<mã>".
	Thêm biểu tượng: viết một hàm ART[id] = { Color, Draw = function(s, c) ... end }
	  c.c, c.l, c.d = màu chính, sáng, tối (đổi theo màu truyền vào)
	  s.C(x, y, bán kính, màu, o)              hình tròn
	  s.R(x, y, rộng, cao, bo, màu, o)         thanh bo góc, x y là tâm, o.rot = góc xoay
	  s.L(x1, y1, x2, y2, dày, màu, o)         đoạn thẳng hai đầu tròn
	  s.P({ x, y, ... }, bo, màu, o)           đa giác, mỗi góc phình ra thêm "bo"
	  s.A(x, y, bán kính, dày, từ, tới, đoạn, màu, o)  cung tròn, góc theo độ, 0 = phải, 90 = dưới
	  s.at(x, y, xoay, phóng)                  dời hệ trục cho các hình sau; s.at() trả về như cũ
	  o.cut    viền mực nằm ngay dưới hình này (đè lên các hình vẽ trước)
	  o.bare   không viền     o.flat  một màu     o.top, o.low  màu trên, dưới     o.a  độ trong
	  o.y0, o.y1  khoảng chuyển sắc dùng chung cho nhiều hình     o.lip  bề dày cạnh dưới
]]
local Fish = require(game:GetService("ReplicatedStorage").Shared.Config.Fish)

local Icons = {}

local rgb = Color3.fromRGB
local INK, WHITE = rgb(24, 16, 44), rgb(255, 255, 255)
local SHADE = rgb(44, 14, 84)
local EDGE, DROP = 5.4, 1.4 -- bề dày viền, viền dưới dày hơn viền trên
local CENTER = Vector2.new(0.5, 0.5)

type Prim = { X: number, Y: number, W: number, H: number, Bend: number, Rot: number, Top: Color3, Low: Color3, Alpha: number }
type Tones = { c: Color3, l: Color3, d: Color3 }

local function light(color: Color3, k: number): Color3
	return color:Lerp(WHITE, k)
end
-- màu vàng, cam tối dần về nâu cam cho khỏi xỉn, các màu khác tối về tím
local function dark(color: Color3, k: number): Color3
	local hue, sat = color:ToHSV()
	return color:Lerp(if hue > 0.03 and hue < 0.19 and sat > 0.42 then rgb(176, 48, 0) else SHADE, k)
end

-- ===== Lấp ruột đa giác bằng ít dải chữ nhật nhất =====
-- pts: { x1, y1, x2, y2, ... } là đường tâm của nét viền dày r mỗi bên; chỉ phải lấp phần nét viền không che tới
local LAP = 0.9 -- các dải gối lên nhau và lên nét viền chừng này để không hở đường mảnh

local function rowsAt(pts: { number }, y: number): { number }
	local xs = {}
	local n = #pts
	local ax, ay = pts[n - 1], pts[n]
	for i = 1, n, 2 do
		local bx, by = pts[i], pts[i + 1]
		if (ay <= y) ~= (by <= y) then
			table.insert(xs, ax + (y - ay) / (by - ay) * (bx - ax))
		end
		ax, ay = bx, by
	end
	table.sort(xs)
	return xs
end

-- điểm (x, y) có cách mọi cạnh xa hơn gap không
local function deeper(pts: { number }, x: number, y: number, gap: number): boolean
	local n, limit = #pts, gap * gap
	local ax, ay = pts[n - 1], pts[n]
	for i = 1, n, 2 do
		local bx, by = pts[i], pts[i + 1]
		local dx, dy = bx - ax, by - ay
		local k = math.clamp(((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy + 1e-9), 0, 1)
		local ex, ey = x - ax - dx * k, y - ay - dy * k
		if ex * ex + ey * ey <= limit then
			return false
		end
		ax, ay = bx, by
	end
	return true
end

-- dải từ y tới y + h, nil nếu còn chỗ hở
local function band(pts: { number }, y: number, h: number, gap: number): { number }?
	local rows, left, right = {}, {}, {}
	for i = 0, 4 do
		local xs = rowsAt(pts, y + h * i / 4)
		if i > 0 and #xs ~= #rows[1] then
			return nil
		end
		rows[i + 1] = xs
		for k = 1, #xs // 2 do
			left[k] = math.max(left[k] or -1e9, xs[k * 2 - 1])
			right[k] = math.min(right[k] or 1e9, xs[k * 2])
		end
	end
	local out = {}
	for k, a in left do
		local b = right[k]
		for i, xs in rows do
			local at = y + h * (i - 1) / 4
			local l, r = xs[k * 2 - 1], xs[k * 2]
			if b <= a then
				if deeper(pts, (l + r) / 2, at, gap) then
					return nil
				end
			elseif (a > l and (deeper(pts, a, at, gap) or deeper(pts, (a + l) / 2, at, gap))) or (b < r and (deeper(pts, b, at, gap) or deeper(pts, (b + r) / 2, at, gap))) then
				return nil
			end
		end
		if b > a then
			table.insert(out, a)
			table.insert(out, b)
		end
	end
	return out
end

local function fill(pts: { number }, r: number, limit: number): { { number } }
	local top, bottom = 1e9, -1e9
	for i = 2, #pts, 2 do
		top, bottom = math.min(top, pts[i]), math.max(bottom, pts[i])
	end
	local gap = math.max(r * 0.45, r - LAP * 1.6)
	local out = {}
	local y = top + gap * 0.5
	local last = bottom - gap * 0.5
	while y < last and #out < limit do
		local deep = false
		local xs = rowsAt(pts, y)
		for k = 1, #xs - 1, 2 do
			for t = 1, 5 do
				if deeper(pts, xs[k] + (xs[k + 1] - xs[k]) * t / 6, y, gap) then
					deep = true
					break
				end
			end
		end
		if not deep then
			y += 0.7
			continue
		end
		local h = last - y
		local got = band(pts, y, h, gap)
		if not got then
			local lo, hi = 0.7, h
			for _ = 1, 6 do
				local mid = (lo + hi) / 2
				local try = band(pts, y, mid, gap)
				if try then
					lo, got = mid, try
				else
					hi = mid
				end
			end
			h = lo
		end
		local list: { number } = got or rowsAt(pts, y + h / 2)
		for k = 1, #list - 1, 2 do
			table.insert(out, { list[k], list[k + 1], y - LAP, y + h + LAP })
		end
		y += h
	end
	return out
end

-- ===== Bút vẽ: gom danh sách khung, xếp lớp mực rồi tới hình =====
local function painter()
	local under: { Prim }, over: { Prim } = {}, {}
	local ox, oy, turn, zoom = 0, 0, 0, 1
	local s = {} :: any

	local function map(x: number, y: number): (number, number)
		local a = math.rad(turn)
		x, y = x * zoom, y * zoom
		return ox + x * math.cos(a) - y * math.sin(a), oy + x * math.sin(a) + y * math.cos(a)
	end
	function s.at(x: number?, y: number?, rot: number?, scale: number?)
		ox, oy, turn, zoom = x or 0, y or 0, rot or 0, scale or 1
	end

	-- nửa bề cao trên màn hình của một thanh đã xoay
	local function reach(w: number, h: number, bend: number, rot: number): number
		local a = math.rad(rot)
		local b = math.min(bend, w / 2, h / 2)
		return math.abs(math.sin(a)) * (w / 2 - b) + math.abs(math.cos(a)) * (h / 2 - b) + b
	end
	local function ramp(color: Color3, o: any): (Color3, Color3)
		if o.flat then
			return color, color
		end
		return o.top or light(color, 0.17), o.low or dark(color, 0.17)
	end
	-- các hình cùng khối: { x, y, w, h, bo, xoay } trong toạ độ đã dời
	local function put(list: { { number } }, inks: { { number } }, color: Color3, o: any)
		if not o.bare then
			local e = o.edge or EDGE
			for _, q in inks do
				table.insert(if o.cut then over else under, {
					X = q[1], Y = q[2] + DROP, W = q[3] + e * 2, H = q[4] + e * 2, Bend = q[5] + e, Rot = q[6], Top = INK, Low = INK, Alpha = 0,
				})
			end
		end
		local y0, y1 = o.y0 or math.huge, o.y1 or -math.huge
		if not o.y0 then
			for _, q in list do
				local v = reach(q[3], q[4], q[5], q[6])
				y0, y1 = math.min(y0, q[2] - v), math.max(y1, q[2] + v)
			end
		end
		local top, low = ramp(color, o)
		for _, q in list do
			local v = reach(q[3], q[4], q[5], q[6])
			local function tone(y: number): Color3
				return top:Lerp(low, math.clamp((y - y0) / math.max(0.01, y1 - y0), 0, 1))
			end
			table.insert(over, { X = q[1], Y = q[2], W = q[3], H = q[4], Bend = q[5], Rot = q[6], Top = tone(q[2] - v), Low = tone(q[2] + v), Alpha = o.a or 0 })
		end
	end

	function s.R(x: number, y: number, w: number, h: number, bend: number, color: Color3, o: any?)
		o = o or {}
		local rot = turn + (o.rot or 0)
		local px, py = map(x, y)
		w, h, bend = w * zoom, h * zoom, bend * zoom
		local q = { px, py, w, h, bend, rot }
		if o.lip then
			put({ q }, { q }, dark(color, 0.36), { flat = true, cut = o.cut, edge = o.edge, bare = o.bare })
			put({ { px, py - o.lip / 2, w, h - o.lip, bend, rot } }, {}, color, { bare = true, top = o.top, low = o.low, flat = o.flat })
		else
			put({ q }, { q }, color, o)
		end
	end
	function s.C(x: number, y: number, r: number, color: Color3, o: any?)
		s.R(x, y, r * 2, r * 2, r, color, o)
	end
	function s.L(x1: number, y1: number, x2: number, y2: number, thick: number, color: Color3, o: any?)
		local ax, ay = map(x1, y1)
		local bx, by = map(x2, y2)
		local t = thick * zoom
		local q = { (ax + bx) / 2, (ay + by) / 2, math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2) + t, t, t / 2, math.deg(math.atan2(by - ay, bx - ax)) }
		put({ q }, { q }, color, o or {})
	end
	-- đường gấp khúc hai đầu tròn
	function s.W(points: { number }, thick: number, color: Color3, o: any?)
		local list = {}
		local t = thick * zoom
		for i = 1, #points - 3, 2 do
			local ax, ay = map(points[i], points[i + 1])
			local bx, by = map(points[i + 2], points[i + 3])
			table.insert(list, { (ax + bx) / 2, (ay + by) / 2, math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2) + t, t, t / 2, math.deg(math.atan2(by - ay, bx - ax)) })
		end
		put(list, list, color, o or {})
	end
	-- o.thin: hai đầu cung mảnh còn bấy nhiêu phần (0..1)
	function s.A(x: number, y: number, r: number, thick: number, from: number, to: number, count: number, color: Color3, o: any?)
		local list = {}
		local ax, ay = 0, 0
		for i = 0, count do
			local a = math.rad(from + (to - from) * i / count)
			local bx, by = map(x + math.cos(a) * r, y + math.sin(a) * r)
			if i > 0 then
				local t = thick * zoom
				if o and o.thin then
					t *= o.thin + (1 - o.thin) * math.sin(math.pi * (i - 0.5) / count)
				end
				table.insert(list, { (ax + bx) / 2, (ay + by) / 2, math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2) + t, t, t / 2, math.deg(math.atan2(by - ay, bx - ax)) })
			end
			ax, ay = bx, by
		end
		put(list, list, color, o or {})
	end
	-- vệt bóng cong, màu đặc để chỗ nối không lộ
	function s.gloss(x: number, y: number, r: number, thick: number, from: number, to: number, color: Color3?)
		s.A(x, y, r, thick, from, to, 6, color or WHITE, { bare = true, flat = true })
	end
	function s.P(points: { number }, bend: number, color: Color3, o: any?)
		local pts, turned, edges = {}, {}, {}
		local r = bend * zoom
		for i = 1, #points, 2 do
			local px, py = map(points[i], points[i + 1])
			pts[i], pts[i + 1] = px, py
			turned[i], turned[i + 1] = py, px
		end
		local ax, ay = pts[#pts - 1], pts[#pts]
		for i = 1, #pts, 2 do
			local bx, by = pts[i], pts[i + 1]
			local dx, dy = bx - ax, by - ay
			table.insert(edges, { (ax + bx) / 2, (ay + by) / 2, math.sqrt(dx * dx + dy * dy) + r * 2, r * 2, r, math.deg(math.atan2(dy, dx)) })
			ax, ay = bx, by
		end
		-- ruột: một hình tròn (o.core) nếu đủ che, không thì thử dải ngang và dải dọc, lấy cách ít khung hơn
		local core = o and o.core
		local flat = if core then {} else fill(pts, r, 40)
		local tall = if #flat > 1 then fill(turned, r, #flat) else flat
		local list = table.clone(edges)
		if core then
			local cx, cy = map(core[1], core[2])
			local d = core[3] * zoom
			table.insert(list, { cx, cy, d * 2, d * 2, d, 0 })
		elseif #tall < #flat then
			for _, b in tall do
				table.insert(list, { (b[3] + b[4]) / 2, (b[1] + b[2]) / 2, b[4] - b[3], b[2] - b[1], 0, 0 })
			end
		else
			for _, b in flat do
				table.insert(list, { (b[1] + b[2]) / 2, (b[3] + b[4]) / 2, b[2] - b[1], b[4] - b[3], 0, 0 })
			end
		end
		put(list, edges, color, o or {})
	end
	-- sao n cánh
	function s.S(x: number, y: number, n: number, outer: number, inner: number, bend: number, color: Color3, o: any?)
		local points = {}
		for i = 0, n * 2 - 1 do
			local a = math.rad(-90 + i * 180 / n + (if o then o.rot or 0 else 0))
			local r = if i % 2 == 0 then outer else inner
			table.insert(points, x + math.cos(a) * r)
			table.insert(points, y + math.sin(a) * r)
		end
		-- hình tròn ở giữa có đủ che ruột các cánh không
		local half, flat = inner * math.sin(math.pi / n), inner * math.cos(math.pi / n)
		local long = outer - flat
		local need = flat + math.max(0, long * (1 - bend * math.sqrt(1 + (half / long) ^ 2) / half)) + 0.9
		if need <= inner + bend - 0.6 then
			local with: any = table.clone(o or {})
			with.core = { x, y, need }
			o = with
		end
		s.P(points, bend, color, o)
	end
	-- vệt bóng trắng
	function s.shine(x1: number, y1: number, x2: number, y2: number, thick: number, alpha: number?)
		s.L(x1, y1, x2, y2, thick, WHITE, { bare = true, flat = true, a = alpha or 0.15 })
	end
	function s.done(): { Prim }
		local all = table.clone(under)
		table.move(over, 1, #over, #all + 1, all)
		return all
	end
	return s
end

-- ===== Mảnh dùng lại =====
local GOLD, STEEL, WOOD, RED, BLUE, GREEN, CREAM = rgb(255, 190, 40), rgb(206, 220, 242), rgb(168, 98, 58), rgb(255, 58, 78), rgb(48, 150, 255), rgb(70, 206, 92), rgb(255, 240, 214)

-- kiếm dựng đứng, mũi hướng lên, dài khoảng 88, tâm ở gốc toạ độ
local function sword(s: any, blade: Color3, guard: Color3, o: any?)
	o = o or {}
	s.R(0, 27, 9, 22, 3, WOOD, { cut = o.cut })
	s.C(0, 40, 6.5, guard, { cut = o.cut })
	s.P({ -5, 14, -5, -30, 0, -38, 5, -30, 5, 14 }, 4, blade, { cut = o.cut, top = light(blade, 0.5), low = dark(blade, 0.1) })
	s.L(3.6, 10, 3.6, -28, 6, dark(blade, 0.3), { bare = true, flat = true })
	s.shine(-4.5, 6, -4.5, -28, 3, 0.05)
	s.R(0, 16, 36, 10, 5, guard, { cut = true, edge = 4 })
end

local function flask(s: any, c: Tones)
	local glass = rgb(214, 236, 252)
	s.R(50, 13, 20, 14, 4, rgb(196, 128, 76), {})
	s.R(50, 31, 22, 26, 3, glass, { flat = true })
	s.C(50, 61, 32, glass, { low = rgb(160, 196, 232) })
	s.R(50, 22, 32, 9, 4.5, glass, { cut = true, edge = 4 })
	s.R(50, 36, 12, 14, 2, light(c.c, 0.45), { bare = true, flat = true })
	s.C(50, 62, 26, c.c, { bare = true, top = light(c.c, 0.4), low = dark(c.c, 0.28) })
	s.gloss(50, 62, 26, 6, 178, 240)
end

local ART: { [string]: { Color: Color3, Draw: (s: any, c: Tones) -> () } } = {}

-- ===== Nút menu và cửa sổ =====
ART.heroes = { Color = rgb(255, 190, 44), Draw = function(s, c)
	local skin = rgb(255, 212, 172)
	s.P({ 15, 52, 11, 27, 28, 31, 33, 11, 50, 24, 67, 11, 72, 31, 89, 27, 85, 52 }, 4, c.c, { top = c.l, low = c.d })
	s.R(50, 63, 66, 54, 24, skin, { low = rgb(240, 164, 122) })
	s.R(50, 48, 78, 15, 6, RED, { cut = true, edge = 4 })
	s.shine(20, 45, 46, 45, 3.5, 0.45)
	for _, x in { 35, 65 } do
		s.R(x, 67, 11, 17, 5.5, INK, { bare = true, flat = true })
		s.C(x + 1.5, 63, 3, WHITE, { bare = true, flat = true })
	end
	s.A(50, 72, 9, 5, 30, 150, 3, rgb(176, 62, 62), { bare = true, flat = true })
end }

ART.pets = { Color = rgb(255, 146, 60), Draw = function(s, c)
	local pad = rgb(255, 206, 208)
	for _, t in { { 17, 48, -28, 11.5 }, { 37, 25, -8, 13 }, { 63, 25, 8, 13 }, { 83, 48, 28, 11.5 } } do
		s.at(t[1], t[2], t[3])
		s.R(0, 0, t[4] * 2, t[4] * 2.6, t[4], c.c)
		s.R(0, 1.5, t[4] * 1.05, t[4] * 1.5, t[4] * 0.52, pad, { bare = true })
	end
	s.at()
	s.P({ 50, 56, 66, 66, 71, 79, 60, 80, 50, 77, 40, 80, 29, 79, 34, 66 }, 10, c.c)
	s.P({ 50, 65, 61, 74, 50, 74, 39, 74 }, 6, pad, { bare = true })
	s.shine(35, 61, 41, 56, 4, 0.3)
end }

ART.bag = { Color = rgb(214, 126, 62), Draw = function(s, c)
	s.C(50, 19, 14, c.d)
	s.C(50, 19, 6.5, INK, { bare = true, flat = true })
	s.R(14, 66, 14, 34, 7, c.d)
	s.R(86, 66, 14, 34, 7, c.d)
	s.R(50, 56, 66, 74, 22, c.c)
	s.R(50, 74, 44, 28, 8, c.l, { cut = true, edge = 4 })
	s.R(50, 38, 72, 36, 17, light(c.c, 0.12), { cut = true, edge = 4 })
	for _, x in { 32, 68 } do
		s.R(x, 45, 9, 34, 3, dark(c.c, 0.45), { bare = true })
	end
	s.R(50, 57, 17, 17, 5, GOLD, { cut = true, edge = 3.6 })
	s.shine(27, 28, 56, 26, 4.5, 0.35)
end }

ART.shop = { Color = RED, Draw = function(s, c)
	s.R(50, 58, 76, 52, 4, rgb(74, 44, 92), { flat = true })
	s.R(15, 58, 10, 56, 3, WOOD)
	s.R(85, 58, 10, 56, 3, WOOD)
	s.C(36, 58, 10, rgb(86, 220, 255), { cut = true, edge = 3 })
	s.R(63, 58, 19, 19, 5, GOLD, { cut = true, edge = 3 })
	s.R(50, 78, 84, 26, 6, rgb(206, 128, 70), { cut = true, lip = 6 })
	for i = 0, 4 do
		local color = if i % 2 == 0 then c.c else CREAM
		s.R(12 + i * 19, 28, 19, 40, 8, color, { edge = EDGE, y0 = 4, y1 = 50 })
	end
	for i = 0, 4 do
		local color = if i % 2 == 0 then c.c else CREAM
		s.R(12 + i * 19, 16, 19.6, 20, if i == 0 or i == 4 then 5 else 0, color, { bare = true, y0 = 4, y1 = 50 })
	end
	s.shine(14, 12, 86, 12, 3.5, 0.5)
end }

ART.menu = { Color = rgb(150, 90, 255), Draw = function(s)
	for i, color in { RED, GOLD, GREEN, BLUE } do
		local x, y = 28 + (i - 1) % 2 * 44, 27 + (i - 1) // 2 * 44
		s.R(x, y, 34, 34, 10, color, { lip = 5 })
		s.shine(x - 9, y - 10, x + 3, y - 10, 5, 0.25)
	end
end }

ART.gear = { Color = rgb(44, 136, 255), Draw = function(s, c)
	local rim = { 50, 11, 84, 21, 84, 48, 75, 67, 50, 86, 25, 67, 16, 48, 16, 21 }
	s.P(rim, 5, STEEL, { top = WHITE, low = rgb(146, 164, 206) })
	s.P({ 50, 19, 77, 27, 77, 47, 69, 62, 50, 77, 31, 62, 23, 47, 23, 27 }, 4, c.c, { bare = true, top = c.l, low = dark(c.c, 0.35) })
	s.R(50, 47, 13, 46, 4, GOLD, { cut = true, edge = 3.4 })
	s.R(50, 42, 38, 13, 4, GOLD, { cut = true, edge = 3.4 })
	s.R(50, 47, 13, 44, 4, GOLD, { bare = true })
	s.shine(29, 31, 40, 27, 4, 0.3)
end }

ART.castle = { Color = rgb(178, 190, 220), Draw = function(s, c)
	s.L(20, 26, 20, 9, 4, WOOD)
	s.L(80, 26, 80, 9, 4, WOOD)
	s.P({ 21, 9, 34, 13, 21, 18 }, 2.5, RED)
	s.P({ 81, 9, 94, 13, 81, 18 }, 2.5, RED)
	s.R(50, 66, 48, 50, 3, dark(c.c, 0.16))
	for _, x in { 38, 50, 62 } do
		s.R(x, 41, 8, 12, 2, dark(c.c, 0.12), { y0 = 30, y1 = 90 })
	end
	for _, x in { 20, 80 } do
		s.R(x, 64, 28, 54, 4, c.c, { cut = true, edge = 4 })
		s.R(x, 36, 35, 14, 4, c.l, { cut = true, edge = 4 })
		s.R(x, 58, 9, 15, 4.5, rgb(255, 214, 84), { cut = true, edge = 3 })
	end
	s.R(50, 78, 25, 28, 12, rgb(120, 66, 44), { cut = true, edge = 4 })
	s.R(50, 85, 25, 14, 2, rgb(120, 66, 44), { bare = true, top = rgb(112, 60, 48), low = rgb(92, 46, 50) })
	s.shine(11, 34, 20, 34, 3.5, 0.2)
end }

ART.tower = { Color = rgb(92, 150, 255), Draw = function(s, c)
	local wall = rgb(214, 222, 240)
	s.P({ 35, 50, 65, 50, 69, 82, 31, 82 }, 4, wall, { low = rgb(140, 152, 196) })
	s.R(50, 87, 60, 14, 5, rgb(160, 172, 212), { cut = true, lip = 4 })
	s.R(50, 47, 52, 13, 5, wall, { cut = true, edge = 4 })
	s.P({ 50, 11, 76, 38, 24, 38 }, 4.5, c.c, { cut = true, top = c.l, low = dark(c.c, 0.3) })
	s.C(50, 9.5, 6, GOLD, { cut = true, edge = 4 })
	s.R(50, 67, 14, 22, 7, rgb(255, 214, 84), { cut = true, edge = 3.6 })
	s.shine(34, 34, 46, 21, 4.5, 0.35)
end }

ART.demon = { Color = rgb(238, 48, 58), Draw = function(s, c)
	local horn = rgb(255, 226, 160)
	s.P({ 30, 32, 13, 28, 8, 8, 21, 17, 38, 22 }, 4, horn, { low = rgb(214, 150, 88) })
	s.P({ 70, 32, 87, 28, 92, 8, 79, 17, 62, 22 }, 4, horn, { low = rgb(214, 150, 88) })
	s.P({ 50, 26, 72, 30, 79, 50, 70, 74, 50, 84, 30, 74, 21, 50, 28, 30 }, 8, c.c, { cut = true, low = dark(c.c, 0.4) })
	for i = -1, 1, 2 do
		s.C(50 + i * 15, 53, 8, rgb(255, 232, 80), { bare = true })
		s.C(50 + i * 13.5, 54, 3.2, INK, { bare = true, flat = true })
		s.L(50 + i * 26, 41, 50 + i * 7, 49, 8, dark(c.c, 0.5), { bare = true, flat = true })
	end
	s.R(50, 73, 36, 14, 7, rgb(74, 10, 34), { bare = true, flat = true })
	for i = -1, 1, 2 do
		s.R(50 + i * 10.5, 70, 6, 11, 3, WHITE, { bare = true, flat = true })
	end
	s.shine(41, 27, 57, 26, 4, 0.45)
end }

ART.trophy = { Color = GOLD, Draw = function(s, c)
	for _, x in { 23, 77 } do
		s.C(x, 31, 16, c.d)
		s.C(x, 31, 8, INK, { bare = true, flat = true })
	end
	s.R(50, 66, 12, 22, 3, c.d)
	s.R(50, 85, 50, 15, 5, rgb(146, 82, 52), { lip = 4 })
	s.R(50, 74, 32, 9, 4, c.c, { cut = true, edge = 4 })
	s.P({ 27, 15, 73, 15, 71, 38, 60, 52, 50, 57, 40, 52, 29, 38 }, 5, c.c, { cut = true, top = c.l, low = dark(c.c, 0.24) })
	s.R(50, 13, 58, 10, 5, c.l, { cut = true, edge = 4 })
	s.S(50, 35, 5, 9.6, 5.2, 2.6, rgb(255, 250, 220), { bare = true, flat = true })
	s.shine(32, 24, 34, 36, 4, 0.35)
end }

ART.egg = { Color = rgb(255, 244, 220), Draw = function(s, c)
	local o = { y0 = 10, y1 = 94, top = WHITE, low = rgb(214, 178, 168) }
	s.C(50, 59, 34, c.c, o)
	s.C(50, 33, 23, c.c, o)
	s.P({ 24, 44, 33, 26, 67, 26, 76, 44 }, 4, c.c, o)
	local spot = rgb(88, 206, 112)
	for _, p in { { 34, 41, 8 }, { 63, 27, 6.5 }, { 66, 56, 10 }, { 37, 68, 9 }, { 60, 80, 6 } } do
		s.C(p[1], p[2], p[3], spot, { bare = true })
	end
	s.shine(37, 23, 44, 17, 5, 0)
end }

ART.gacha = { Color = rgb(255, 192, 40), Draw = function(s, c)
	s.S(50, 52, 5, 38.5, 20, 6.8, c.c, { top = light(c.c, 0.4), low = dark(c.c, 0.2) })
	s.S(50, 53.5, 5, 20.5, 11, 4, light(c.c, 0.55), { bare = true, top = light(c.c, 0.8), low = light(c.c, 0.3) })
	s.shine(47, 23, 41, 36, 4, 0.2)
end }

ART.raid = { Color = rgb(226, 48, 92), Draw = function(s, c)
	local horn = rgb(255, 226, 170)
	s.P({ 66, 28, 78, 6, 82, 32 }, 4.5, horn, { low = rgb(214, 150, 98) })
	s.P({ 78, 38, 94, 26, 90, 50 }, 4.5, horn, { low = rgb(214, 150, 98) })
	s.R(48, 80, 66, 20, 9, dark(c.c, 0.3))
	s.R(46, 70, 60, 14, 4, rgb(92, 14, 44), { flat = true, edge = 4 })
	for i = 0, 3 do
		s.R(17 + i * 13, 67, 10, 10, 2, WHITE, { bare = true, flat = true, rot = 45 })
	end
	s.P({ 46, 27, 66, 24, 84, 40, 84, 70, 70, 82, 62, 64, 14, 60, 12, 48, 32, 42 }, 6, c.c, { cut = true, low = dark(c.c, 0.32) })
	s.L(45, 34, 64, 42, 7, dark(c.c, 0.5), { bare = true, flat = true })
	s.C(56, 48.5, 7, rgb(255, 232, 80), { bare = true })
	s.R(56, 48.5, 4, 11, 2, INK, { bare = true, flat = true })
	s.L(43, 35, 62, 43, 6, dark(c.c, 0.5), { bare = true, flat = true })
	s.C(18, 51, 2.6, dark(c.c, 0.6), { bare = true, flat = true })
	s.shine(50, 28, 64, 27, 4, 0.4)
end }

ART.modes = { Color = STEEL, Draw = function(s, c)
	s.at(47, 47, 45, 1.13)
	sword(s, c.c, GOLD)
	s.at(53, 47, -45, 1.13)
	sword(s, c.c, GOLD, { cut = true })
end }

ART.quests = { Color = rgb(255, 230, 170), Draw = function(s, c)
	local roll = rgb(206, 138, 84)
	s.R(50, 50, 58, 66, 4, c.c, { top = light(c.c, 0.4), low = dark(c.c, 0.1) })
	s.R(50, 16, 80, 17, 8.5, roll, { cut = true, edge = 4.5 })
	s.R(50, 84, 80, 17, 8.5, roll, { cut = true, edge = 4.5 })
	for i = 0, 2 do
		s.L(32, 35 + i * 11, if i == 2 then 48 else 67, 35 + i * 11, 5, rgb(182, 128, 86), { bare = true, flat = true })
	end
	s.C(66, 62, 11, RED, { cut = true, edge = 3.6 })
	s.C(66, 62, 5, light(RED, 0.45), { bare = true, flat = true })
	s.shine(20, 13, 62, 13, 4, 0.45)
end }

ART.map = { Color = rgb(84, 204, 98), Draw = function(s, c)
	s.P({ 10, 28, 32, 20, 32, 80, 10, 88 }, 3.5, c.c)
	s.P({ 68, 20, 90, 28, 90, 88, 68, 80 }, 3.5, dark(c.c, 0.14))
	s.P({ 35, 20, 65, 28, 65, 88, 35, 80 }, 3.5, rgb(255, 226, 158))
	s.W({ 8, 52, 20, 46, 33, 58 }, 9, rgb(80, 184, 255), { bare = true })
	s.W({ 67, 74, 80, 68, 92, 76 }, 9, rgb(80, 184, 255), { bare = true })
	s.W({ 41, 74, 48, 70, 56, 74 }, 4, rgb(190, 134, 84), { bare = true, flat = true })
	s.C(57, 31, 20, RED, { cut = true })
	s.P({ 42.5, 41, 71.5, 41, 57, 63 }, 4.5, RED, { cut = true, y0 = 8, y1 = 68 })
	s.C(57, 31, 20, RED, { bare = true, y0 = 8, y1 = 68 })
	s.C(57, 31, 8, WHITE, { bare = true, flat = true })
end }

ART.trade = { Color = rgb(60, 212, 104), Draw = function(s, c)
	local arrow = { 32, 0, 6, -23, 6, -9, -32, -9, -32, 9, 6, 9, 6, 23 }
	s.at(54, 30, 0, 1)
	s.P(arrow, 4.5, c.c)
	s.shine(-30, -7, 4, -7, 4, 0.35)
	s.at(46, 70, 180, 1)
	s.P(arrow, 4.5, rgb(255, 150, 44), { cut = true })
	s.shine(-30, 7, 4, 7, 4, 0.35)
	s.at()
end }

ART.stats = { Color = rgb(240, 90, 200), Draw = function(s)
	for i, b in { { GREEN, 36 }, { GOLD, 58 }, { rgb(255, 74, 120), 82 } } :: { any } do
		local x, h = 20 + (i - 1) * 30, b[2]
		s.R(x, 92 - h / 2, 24, h, 7, b[1], { lip = 5 })
		s.shine(x - 6, 92 - h + 9, x - 6, 92 - h + 20, 4.5, 0.25)
	end
end }

ART.events = { Color = rgb(255, 204, 32), Draw = function(s, c)
	s.P({ 60, 10, 24, 52, 45, 54, 36, 88, 76, 42, 54, 40 }, 5.5, c.c, { top = light(c.c, 0.5), low = dark(c.c, 0.22) })
	s.shine(55, 19, 36, 42, 4.5, 0.15)
end }

ART.gifts = { Color = RED, Draw = function(s, c)
	local bow = rgb(255, 214, 60)
	for i = -1, 1, 2 do
		s.R(50 + i * 17, 20, 34, 21, 10, bow, { rot = i * -24 })
		s.R(50 + i * 18, 20, 16, 7, 3.5, dark(bow, 0.5), { bare = true, flat = true, rot = i * -24 })
	end
	s.R(50, 69, 70, 48, 7, c.c, { lip = 5 })
	s.R(50, 67, 16, 46, 0, bow, { bare = true })
	s.R(50, 41, 82, 20, 6, light(c.c, 0.1), { cut = true, edge = 4.5 })
	s.R(50, 41, 18, 20, 0, bow, { bare = true })
	s.C(50, 26, 9, light(bow, 0.2), { cut = true, edge = 3.6 })
	s.shine(17, 37, 34, 37, 4, 0.3)
end }

-- trăng khuyết: đĩa sáng, phần tối là một đĩa nhỏ tiếp xúc bên trong
local function crescent(s: any, x: number, y: number, r: number, color: Color3, night: Color3)
	s.C(x, y, r, color, { top = light(color, 0.45), low = dark(color, 0.26) })
	s.C(x + r * 0.21, y - r * 0.14, r * 0.745, night, { bare = true, top = light(night, 0.08), low = dark(night, 0.3) })
	s.gloss(x, y, r * 0.84, r * 0.1, 160, 225)
end

ART.afk = { Color = rgb(255, 214, 92), Draw = function(s, c)
	crescent(s, 46, 52, 40, c.c, rgb(48, 52, 122))
	local z = rgb(130, 220, 255)
	s.W({ 45, 40, 63, 40, 46, 60, 65, 60 }, 8, z, { cut = true, edge = 3.6 })
	s.W({ 72, 14, 88, 14, 73, 31, 89, 31 }, 7, z, { cut = true, edge = 4.5 })
end }

ART.settings = { Color = rgb(158, 176, 216), Draw = function(s, c)
	local o = { y0 = 8, y1 = 92 }
	for i = 0, 3 do
		s.R(50, 50, 20, 84, 6, c.c, { rot = i * 45, y0 = 8, y1 = 92 })
	end
	s.C(50, 50, 31, c.c, o)
	s.C(50, 50, 22, dark(c.c, 0.34), { bare = true, top = dark(c.c, 0.5), low = dark(c.c, 0.2) })
	s.C(50, 50, 16, INK, { bare = true, flat = true })
	s.gloss(50, 50, 27, 4.5, 198, 262)
end }

-- ===== Tiền tệ, chỉ số =====
ART.coin = { Color = rgb(255, 184, 24), Draw = function(s, c)
	s.C(50, 51.5, 42, dark(c.c, 0.4), { flat = true })
	s.C(50, 48, 41, c.c, { bare = true, top = light(c.c, 0.45), low = dark(c.c, 0.06) })
	s.C(50, 48, 32, dark(c.c, 0.2), { bare = true, top = dark(c.c, 0.32), low = c.c })
	s.C(50, 50, 30, c.c, { bare = true, top = c.c, low = light(c.c, 0.18) })
	local mark = dark(c.c, 0.42)
	for _, t in { { 33, 45, 5.5 }, { 43, 34, 6 }, { 57, 34, 6 }, { 67, 45, 5.5 } } do
		s.C(t[1], t[2], t[3], mark, { bare = true, flat = true })
	end
	s.P({ 50, 52, 58, 61, 50, 61, 42, 61 }, 6.5, mark, { bare = true, flat = true })
	s.gloss(50, 48, 36.5, 5.5, 200, 262)
end }

ART.gem = { Color = rgb(40, 168, 255), Draw = function(s, c)
	s.P({ 27, 20, 73, 20, 90, 41, 50, 85, 10, 41 }, 5, c.c, { top = c.c, low = dark(c.c, 0.45) })
	s.P({ 28, 19, 72, 19, 86, 37, 14, 37 }, 3.5, light(c.c, 0.45), { bare = true, top = light(c.c, 0.65), low = light(c.c, 0.3) })
	s.P({ 34, 44, 66, 44, 50, 80 }, 2, light(c.c, 0.24), { bare = true, top = light(c.c, 0.4), low = c.c })
	s.shine(24, 26, 19, 33, 4, 0)
end }

ART.heart = { Color = rgb(255, 50, 84), Draw = function(s, c)
	local o = { y0 = 12, y1 = 90, top = light(c.c, 0.22), low = dark(c.c, 0.26) }
	s.C(30, 36, 23, c.c, o)
	s.C(70, 36, 23, c.c, o)
	s.P({ 17.5, 49, 50, 81, 82.5, 49, 50, 34 }, 5.5, c.c, o)
	s.gloss(30, 36, 14, 7, 180, 265)
end }

ART.bounty = { Color = rgb(255, 50, 74), Draw = function(s, c)
	s.C(47, 53, 40, c.c)
	s.C(47, 53, 31, CREAM, { bare = true })
	s.C(47, 53, 22, c.c, { bare = true })
	s.C(47, 53, 13, CREAM, { bare = true })
	s.C(47, 53, 6.5, c.c, { bare = true })
	s.gloss(47, 53, 35.5, 4.5, 195, 252)
	s.L(48, 52, 80, 20, 6, WOOD, { cut = true, edge = 4 })
	s.P({ 74, 17, 84, 8, 85, 15, 92, 16, 83, 26, 75, 25 }, 3, GOLD, { cut = true, edge = 4 })
end }

ART.auto = { Color = rgb(150, 178, 226), Draw = function(s, c)
	s.L(50, 26, 50, 13, 6, c.d)
	s.C(50, 11, 7.5, RED)
	s.R(11, 57, 14, 28, 6, c.d)
	s.R(89, 57, 14, 28, 6, c.d)
	s.R(50, 57, 72, 64, 19, c.c, { lip = 6 })
	s.R(50, 53, 54, 34, 13, rgb(34, 36, 82), { cut = true, edge = 3 })
	for _, x in { 38, 62 } do
		s.R(x, 51, 11, 17, 5.5, rgb(80, 255, 216), { bare = true })
	end
	s.R(50, 78, 24, 5, 2.5, dark(c.c, 0.5), { bare = true, flat = true })
	s.shine(27, 30, 46, 29, 4.5, 0.2)
end }

ART.sprint = { Color = rgb(40, 172, 255), Draw = function(s, c)
	for i, w in { { 22, 28 }, { 8, 26 }, { 14, 24 } } do
		s.L(w[1], 28 + i * 14, w[1] + w[2] - 8, 28 + i * 14, 7, rgb(170, 240, 255), { edge = 4.5 })
	end
	s.P({ 38, 24, 56, 22, 62, 42, 86, 54, 90, 70, 36, 70 }, 6, c.c, { cut = true })
	s.R(63, 79, 68, 14, 7, WHITE, { cut = true, edge = 4.5, low = rgb(196, 206, 236) })
	s.P({ 40, 26, 54, 25, 56, 32, 40, 32 }, 3, dark(c.c, 0.4), { bare = true, flat = true })
	for i = 0, 2 do
		s.L(57 + i * 8, 44 + i * 5, 66 + i * 8, 39 + i * 5, 4.5, WHITE, { bare = true, flat = true })
	end
	s.W({ 42, 62, 56, 60, 70, 65 }, 5.5, WHITE, { bare = true, flat = true, a = 0.1 })
end }

ART.attack = { Color = STEEL, Draw = function(s, c)
	s.at(49, 51, 45, 1.22)
	s.R(0, 27, 11, 22, 3, WOOD)
	s.C(0, 40, 7.5, GOLD)
	s.P({ -7.5, 14, -7.5, -27, 0, -40, 7.5, -27, 7.5, 14 }, 4, c.c, { top = WHITE, low = dark(c.c, 0.12) })
	s.L(5, 10, 5, -25, 8, dark(c.c, 0.28), { bare = true, flat = true })
	s.shine(-6, 6, -6, -25, 3.5, 0)
	s.R(0, 15, 42, 11, 5.5, GOLD, { cut = true, edge = 4 })
	s.at()
end }

ART.pvp = { Color = rgb(246, 246, 255), Draw = function(s, c)
	s.P({ 82, 34, 94, 28, 90, 42 }, 4, dark(RED, 0.15))
	s.P({ 82, 40, 93, 48, 84, 52 }, 4, dark(RED, 0.25))
	s.C(48, 43, 36, RED, { y0 = 6, y1 = 46 })
	s.R(48, 77, 40, 26, 7, c.c, { low = rgb(178, 178, 214) })
	s.R(48, 55, 70, 40, 19, c.c, { low = rgb(206, 206, 234), edge = 5 })
	s.R(48, 75, 38, 18, 6, c.c, { bare = true, top = rgb(214, 214, 240), low = rgb(186, 186, 220) })
	s.R(48, 38, 76, 14, 6, dark(RED, 0.06), { cut = true, edge = 3.6 })
	for _, x in { 33, 63 } do
		s.C(x, 58, 10.5, INK, { bare = true, flat = true })
		s.C(x, 58.5, 5, RED, { bare = true, flat = true })
	end
	s.P({ 48, 67, 51, 71, 45, 71 }, 1.8, INK, { bare = true, flat = true })
	for i = -1, 1 do
		s.L(48 + i * 9, 80, 48 + i * 9, 87, 3.4, INK, { bare = true, flat = true })
	end
	s.shine(28, 20, 40, 13, 4.5, 0.35)
end }

ART.lock = { Color = rgb(255, 186, 40), Draw = function(s, c)
	s.C(50, 33, 25, STEEL)
	s.R(50, 42, 50, 18, 0, STEEL, { bare = true, top = rgb(192, 202, 228), low = rgb(140, 152, 192) })
	s.C(50, 33, 13.5, INK, { bare = true, flat = true })
	s.R(50, 42, 27, 18, 0, INK, { bare = true, flat = true })
	s.gloss(50, 33, 19.5, 4, 195, 255)
	s.R(50, 67, 70, 50, 13, c.c, { cut = true, lip = 6 })
	s.C(50, 60, 8, rgb(84, 40, 40), { bare = true, flat = true })
	s.R(50, 70, 8, 17, 4, rgb(84, 40, 40), { bare = true, flat = true })
	s.shine(26, 50, 41, 50, 5, 0.2)
end }

local function ask(s: any, x: number, y: number, k: number, color: Color3, low: Color3)
	s.at(x, y, 0, k)
	s.W({ -11, -9, -8, -17, 0, -20, 8, -17, 11, -9, 7, -1, 0, 4, 0, 8 }, 8.4, color, { cut = true, edge = 4 / k, low = low })
	s.C(0, 23, 5.8, color, { cut = true, edge = 4 / k, low = low })
	s.at()
end
ART.mystery = { Color = rgb(152, 96, 255), Draw = function(s, c)
	s.R(50, 51, 84, 84, 20, c.c, { lip = 8 })
	s.R(50, 47, 66, 60, 13, c.c, { bare = true, top = dark(c.c, 0.2), low = c.c })
	ask(s, 50, 46, 1.3, WHITE, rgb(226, 206, 255))
	s.shine(20, 16, 46, 16, 4.5, 0.4)
end }

-- ===== Hệ nguyên tố =====
ART.Neutral = { Color = rgb(206, 216, 238), Draw = function(s, c)
	s.C(50, 50, 40, c.c, { top = WHITE, low = dark(c.c, 0.3) })
	s.C(54, 55, 29, c.c, { bare = true, top = c.c, low = dark(c.c, 0.14) })
	s.C(35, 33, 9, WHITE, { bare = true, flat = true })
	s.C(49, 26, 4, WHITE, { bare = true, flat = true })
end }

local function flame(s: any, c1: Color3)
	s.P({ 52, 9, 62, 24, 74, 34, 82, 54, 76, 76, 60, 88, 40, 88, 24, 76, 18, 56, 26, 38, 34, 46, 44, 30 }, 5, c1, { top = light(c1, 0.12), low = dark(c1, 0.2) })
end
ART.Fire = { Color = rgb(255, 86, 34), Draw = function(s, c)
	flame(s, c.c)
	s.P({ 52, 40, 66, 58, 64, 76, 50, 84, 36, 76, 34, 62, 43, 58 }, 4, rgb(255, 186, 40), { bare = true, top = rgb(255, 210, 70), low = rgb(255, 158, 30) })
	s.R(50, 72, 16, 16, 5, rgb(255, 250, 200), { bare = true, flat = true, rot = 45 })
end }

ART.Nature = { Color = rgb(74, 206, 72), Draw = function(s, c)
	s.L(12, 88, 34, 66, 8, rgb(140, 96, 54))
	s.P({ 83, 17, 84, 40, 73, 61, 53, 73, 34, 68, 29, 50, 38, 31, 59, 19 }, 9, c.c, { top = light(c.c, 0.32), low = dark(c.c, 0.3) })
	local vein = rgb(214, 255, 176)
	s.L(30, 70, 76, 24, 4.5, vein, { bare = true, flat = true })
	s.L(47, 53, 47, 36, 4, vein, { bare = true, flat = true })
	s.L(47, 53, 65, 53, 4, vein, { bare = true, flat = true })
	s.L(60, 40, 60, 27, 3.5, vein, { bare = true, flat = true })
	s.L(60, 40, 74, 40, 3.5, vein, { bare = true, flat = true })
end }

ART.Earth = { Color = rgb(214, 144, 70), Draw = function(s, c)
	s.P({ 66, 58, 82, 60, 90, 74, 86, 84, 60, 84 }, 5, dark(c.c, 0.2))
	s.P({ 34, 16, 58, 13, 76, 36, 80, 62, 70, 83, 22, 83, 12, 64, 18, 38 }, 5, c.c, { cut = true, low = dark(c.c, 0.36) })
	s.P({ 36, 19, 56, 17, 46, 40, 24, 42 }, 3, light(c.c, 0.45), { bare = true, top = light(c.c, 0.62), low = light(c.c, 0.3) })
	s.W({ 28, 54, 36, 62, 32, 74 }, 4, dark(c.c, 0.5), { bare = true, flat = true })
end }

ART.Wind = { Color = rgb(64, 232, 168), Draw = function(s, c)
	-- x1..x2 là đoạn thẳng, r là bán kính vòng cuộn, side = -1 cuộn lên, 1 cuộn xuống
	for _, q in { { 9, 48, 36, 12, -1 }, { 18, 75, 57, 12.5, -1 }, { 9, 46, 76, 8, 1 } } do
		local points = { q[1], q[3], q[2], q[3] }
		for i = 1, 6 do
			local a = math.rad(q[5] * (-90 + i * 38))
			table.insert(points, q[2] + math.cos(a) * q[4])
			table.insert(points, q[3] + q[5] * q[4] + math.sin(a) * q[4])
		end
		s.W(points, 10, c.c, { cut = true, edge = 5, y0 = 8, y1 = 94, top = light(c.c, 0.45), low = dark(c.c, 0.08) })
	end
	s.shine(12, 33.5, 44, 33.5, 3, 0.2)
end }

ART.Ice = { Color = rgb(84, 196, 255), Draw = function(s, c)
	local o = { y0 = 6, y1 = 94, top = light(c.c, 0.6), low = c.c }
	for i = 0, 5 do
		s.at(50, 50, i * 60)
		if i < 3 then
			s.L(0, -38, 0, 38, 10, c.c, o)
		end
		s.W({ -13, -35, 0, -23, 13, -35 }, 8, c.c, o)
	end
	s.at()
	s.C(50, 50, 11, WHITE, { bare = true, top = WHITE, low = light(c.c, 0.55) })
end }

local function sparkle(s: any, x: number, y: number, r: number, bend: number, color: Color3, o: any)
	s.S(x, y, 4, r, r * 0.33, bend, color, o)
end
ART.Light = { Color = rgb(255, 212, 56), Draw = function(s, c)
	for _, p in { { 82, 18, 10 }, { 18, 82, 9 } } do
		s.L(p[1], p[2] - p[3], p[1], p[2] + p[3], 6.5, c.l, { edge = 4.5, flat = true })
		s.L(p[1] - p[3], p[2], p[1] + p[3], p[2], 6.5, c.l, { edge = 4.5, flat = true })
	end
	sparkle(s, 50, 50, 41, 4.5, c.c, { cut = true, top = light(c.c, 0.4), low = dark(c.c, 0.1) })
	sparkle(s, 50, 50, 22, 3, rgb(255, 252, 220), { bare = true, flat = true })
end }

ART.Dark = { Color = rgb(150, 66, 246), Draw = function(s, c)
	crescent(s, 48, 52, 40, c.c, rgb(46, 18, 88))
	sparkle(s, 64, 38, 20, 3.5, rgb(250, 206, 255), { cut = true, edge = 4.5, flat = true })
	s.C(47, 60, 5, rgb(236, 176, 255), { bare = true, flat = true })
end }

-- ===== Dạng chiêu =====
ART.wave = { Color = BLUE, Draw = function(s, c)
	for i, w in { { 14, 30, 40 }, { 6, 50, 38 }, { 14, 70, 40 } } do
		s.L(w[1], w[2], w[3], w[2], if i == 2 then 8 else 7, light(c.c, 0.4), { edge = 4.5 })
	end
	s.A(38, 50, 39, 26, -72, 72, 10, c.c, { cut = true, thin = 0.3, top = c.l, low = dark(c.c, 0.2) })
	s.A(41, 50, 42, 7, -50, 50, 8, WHITE, { bare = true, flat = true, thin = 0.4 })
end }

ART.nova = { Color = rgb(255, 170, 50), Draw = function(s, c)
	s.S(50, 50, 8, 38.5, 23, 6, c.c, { top = light(c.c, 0.2), low = dark(c.c, 0.22) })
	for i = 0, 1 do
		s.R(50, 50, 38, 38, 4, light(c.c, 0.45), { bare = true, rot = 22.5 + i * 45, y0 = 22, y1 = 78, top = light(c.c, 0.62), low = light(c.c, 0.26) })
	end
	s.C(50, 50, 13, WHITE, { bare = true, flat = true })
end }

local function comet(s: any, x: number, y: number, k: number, c: Tones)
	s.at(x, y, 28, k)
	s.C(0, 4, 13, c.c, { cut = true })
	s.P({ -8, -1, 0, -38, 8, -1 }, 4.4, light(c.c, 0.3), { cut = true, top = light(c.c, 0.75), low = c.c })
	s.C(0, 4, 13, c.c, { bare = true, top = c.c, low = dark(c.c, 0.2) })
	s.C(-1, 5, 7, light(c.c, 0.75), { bare = true, flat = true })
	s.at()
end
ART.rain = { Color = rgb(255, 104, 66), Draw = function(s, c)
	s.R(50, 87, 82, 11, 5.5, dark(c.c, 0.3))
	comet(s, 24, 46, 0.9, c)
	comet(s, 74, 42, 0.9, c)
	comet(s, 47, 62, 1.15, c)
end }

ART.beam = { Color = rgb(110, 235, 190), Draw = function(s, c)
	s.P({ 26, 38, 90, 24, 90, 76, 26, 62 }, 5, c.c, { top = c.l, low = dark(c.c, 0.24) })
	s.P({ 30, 46, 92, 41, 92, 59, 30, 54 }, 3, WHITE, { bare = true, flat = true })
	s.C(26, 50, 21, c.c, { cut = true, top = light(c.c, 0.45), low = dark(c.c, 0.2) })
	s.C(26, 50, 11.5, WHITE, { bare = true, flat = true })
end }

ART.buff = { Color = rgb(255, 76, 60), Draw = function(s, c)
	s.P({ 50, 11, 84, 43, 65, 43, 65, 62, 35, 62, 35, 43, 16, 43 }, 5.5, c.c, { top = light(c.c, 0.35), low = dark(c.c, 0.1) })
	s.R(50, 76, 40, 9, 4, c.c, { low = dark(c.c, 0.2) })
	s.R(50, 90, 40, 7, 3.5, dark(c.c, 0.2))
	s.W({ 28, 38, 50, 18, 72, 38 }, 4, WHITE, { bare = true, flat = true, a = 0.25 })
end }

ART.heal = { Color = rgb(80, 220, 110), Draw = function(s, c)
	local function plus(x: number, y: number, r: number, w: number, o: any)
		s.P({ x - w, y - r, x + w, y - r, x + w, y - w, x + r, y - w, x + r, y + w, x + w, y + w, x + w, y + r, x - w, y + r, x - w, y + w, x - r, y + w, x - r, y - w, x - w, y - w }, 5, c.c, o)
	end
	plus(47, 53, 33, 9, { top = light(c.c, 0.35), low = dark(c.c, 0.16) })
	s.R(47, 53, 9, 58, 4, WHITE, { bare = true, flat = true, a = 0.12 })
	s.R(47, 53, 58, 9, 4, WHITE, { bare = true, flat = true, a = 0.12 })
	s.R(84, 18, 8, 24, 3, light(c.c, 0.55), { edge = 4.5, flat = true })
	s.R(84, 18, 24, 8, 3, light(c.c, 0.55), { edge = 4.5, flat = true })
	s.R(84, 18, 8, 24, 3, light(c.c, 0.55), { bare = true, flat = true })
end }

ART.dash = { Color = rgb(60, 206, 255), Draw = function(s, c)
	for _, w in { { 14, 28, 34 }, { 6, 50, 34 }, { 14, 72, 34 } } do
		s.L(w[1], w[2], w[3], w[2], 9, light(c.c, 0.55), { edge = 4.8 })
	end
	s.P({ 48, 14, 90, 50, 48, 86, 48, 66, 34, 66, 34, 34, 48, 34 }, 5, c.c, { cut = true, top = light(c.c, 0.4), low = dark(c.c, 0.2) })
	s.W({ 53, 25, 81, 49 }, 5, WHITE, { bare = true, flat = true, a = 0.1 })
end }

ART.leap = { Color = rgb(255, 120, 60), Draw = function(s, c)
	s.P({ 8, 88, 16, 62, 30, 78, 34, 88 }, 4, dark(c.c, 0.22))
	s.P({ 92, 88, 84, 62, 70, 78, 66, 88 }, 4, dark(c.c, 0.22))
	s.R(50, 88, 84, 10, 5, dark(c.c, 0.32), { cut = true, edge = 4 })
	s.P({ 37, 12, 63, 12, 63, 38, 80, 38, 50, 74, 20, 38, 37, 38 }, 5.5, c.c, { cut = true, top = light(c.c, 0.5), low = dark(c.c, 0.06) })
	s.L(41, 16, 41, 36, 5, WHITE, { bare = true, flat = true, a = 0.15 })
end }

ART.vortex = { Color = rgb(150, 100, 255), Draw = function(s, c)
	s.C(50, 50, 40, dark(c.c, 0.4), { top = dark(c.c, 0.2), low = dark(c.c, 0.55) })
	local points = {}
	for i = 0, 24 do
		local a, r = math.rad(-60 + i * 25), 38 - i * 1.32
		table.insert(points, 50 + math.cos(a) * r)
		table.insert(points, 50 + math.sin(a) * r)
	end
	s.W(points, 9, c.c, { bare = true, top = light(c.c, 0.5), low = c.c })
	s.C(50, 50, 8, WHITE, { bare = true, flat = true })
end }

ART.zone = { Color = rgb(120, 230, 120), Draw = function(s, c)
	s.C(50, 50, 41, c.c)
	s.C(50, 50, 33, dark(c.c, 0.62), { bare = true, top = dark(c.c, 0.72), low = dark(c.c, 0.5) })
	local mark = light(c.c, 0.45)
	s.C(50, 50, 22, mark, { bare = true, flat = true })
	s.C(50, 50, 17, dark(c.c, 0.62), { bare = true, flat = true })
	for i = 0, 3 do
		s.at(50, 50, i * 90)
		s.R(0, -29, 13, 13, 2.5, WHITE, { cut = true, edge = 3, rot = 45, low = mark })
	end
	s.at()
	s.R(50, 50, 17, 17, 3, WHITE, { bare = true, rot = 45, low = mark })
	s.gloss(50, 50, 37, 4.5, 200, 262)
end }

ART.volley = { Color = rgb(170, 140, 255), Draw = function(s, c)
	for i, p in { { 57, 22, 0.86 }, { 78, 48, 1 }, { 48, 74, 0.86 } } do
		s.at(p[1], p[2], 76, p[3])
		s.C(0, 0, 15, c.c, { cut = i > 1 })
		s.P({ -9, 3, 0, 42, 9, 3 }, 4.6, light(c.c, 0.3), { cut = i > 1, top = light(c.c, 0.2), low = light(c.c, 0.7) })
		s.C(0, 0, 15, c.c, { bare = true })
		s.C(0, -1, 8, light(c.c, 0.8), { bare = true, flat = true })
	end
	s.at()
end }

ART.chain = { Color = rgb(255, 214, 80), Draw = function(s, c)
	s.W({ 18, 24, 48, 32, 36, 52, 72, 48, 58, 68, 84, 78 }, 10, c.c, { top = light(c.c, 0.4), low = dark(c.c, 0.1) })
	s.W({ 18, 24, 48, 32, 36, 52, 72, 48, 58, 68, 84, 78 }, 4, WHITE, { bare = true, flat = true })
	for _, p in { { 16, 22 }, { 84, 78 } } do
		s.C(p[1], p[2], 13, c.c, { cut = true })
		s.C(p[1], p[2], 6.5, WHITE, { bare = true, flat = true })
	end
end }

ART.orbit = { Color = rgb(255, 150, 200), Draw = function(s, c)
	s.C(50, 50, 35, light(c.c, 0.4))
	s.C(50, 50, 28, dark(c.c, 0.72), { bare = true, top = dark(c.c, 0.82), low = dark(c.c, 0.6) })
	s.C(50, 50, 15, c.c, { cut = true, edge = 4, top = WHITE, low = light(c.c, 0.35) })
	for i = 0, 2 do
		local a = math.rad(-90 + i * 120)
		local x, y = 50 + math.cos(a) * 32, 52 + math.sin(a) * 32
		s.C(x, y, 13, c.c, { cut = true, edge = 4.5, low = dark(c.c, 0.3) })
		s.C(x - 4, y - 4.5, 3.6, WHITE, { bare = true, flat = true, a = 0.05 })
	end
end }

-- quạt cánh hoa: năm cánh xoè từ một gốc
ART.cone = { Color = rgb(255, 120, 180), Draw = function(s, c)
	for i, a in { -62, 62, -31, 31, 0 } do
		s.at(50, 84, a)
		s.P({ 0, 4, 13, -34, 0, -70, -13, -34 }, 5, if i % 2 == 0 then light(c.c, 0.12) else c.c, { cut = i > 1, top = light(c.c, 0.42), low = dark(c.c, 0.2) })
	end
	s.at()
	s.C(50, 84, 8, WHITE, { cut = true })
end }
-- đất nứt: khe zic-zac rực sáng, ngọn lửa phụt lên
ART.fissure = { Color = rgb(255, 120, 40), Draw = function(s, c)
	s.P({ 24, 60, 36, 20, 47, 60 }, 5, c.c, { top = light(c.c, 0.5) })
	s.P({ 52, 62, 68, 8, 82, 62 }, 5, c.c, { cut = true, top = light(c.c, 0.5) })
	s.W({ 8, 80, 30, 68, 48, 84, 70, 68, 92, 80 }, 12, dark(c.c, 0.45), { cut = true })
	s.W({ 10, 80, 30, 69, 48, 83, 70, 69, 90, 80 }, 5, light(c.c, 0.7), { bare = true, flat = true })
end }
-- hai phi luân lồng nhau
ART.boomerang = { Color = rgb(255, 190, 70), Draw = function(s, c)
	for i, p in { { 35, 38, 26 }, { 64, 63, 28 } } do
		s.C(p[1], p[2], p[3], c.c, { cut = i > 1, top = light(c.c, 0.35), low = dark(c.c, 0.2) })
		s.C(p[1], p[2], p[3] * 0.56, dark(c.c, 0.7), { bare = true, flat = true })
		s.C(p[1], p[2], p[3] * 0.2, WHITE, { bare = true, flat = true })
	end
end }
-- ba nhát chém song song
ART.flurry = { Color = rgb(176, 110, 255), Draw = function(s, c)
	for i, y in { 24, 50, 76 } do
		local x = 50 + (i - 2) * 6
		s.P({ x - 40, y + 13, x + 6, y - 9, x + 40, y - 14, x + 10, y + 6 }, 4, c.c, { cut = i > 1, top = light(c.c, 0.6), low = c.c })
	end
end }
-- bông hoa gai trên cuống
ART.turret = { Color = rgb(120, 220, 80), Draw = function(s, c)
	s.W({ 50, 92, 50, 52 }, 9, dark(c.c, 0.4), {})
	s.P({ 50, 88, 74, 70, 84, 82, 64, 92 }, 4, dark(c.c, 0.2), { cut = true })
	for i = 0, 5 do
		s.at(50, 40, i * 60)
		s.P({ -9, -10, 0, -36, 9, -10 }, 4, c.c, { cut = i > 0, top = light(c.c, 0.4) })
	end
	s.at()
	s.C(50, 40, 14, rgb(255, 210, 80), { cut = true })
end }

ART.guard = { Color = rgb(255, 200, 80), Draw = function(s, c)
	s.P({ 50, 11, 84, 21, 84, 48, 75, 67, 50, 86, 25, 67, 16, 48, 16, 21 }, 5, c.c, { top = c.l, low = dark(c.c, 0.35) })
	s.P({ 50, 19, 50, 77, 31, 62, 23, 47, 23, 27 }, 4, light(c.c, 0.4), { bare = true, top = light(c.c, 0.6), low = light(c.c, 0.14) })
	sparkle(s, 50, 46, 21, 3, WHITE, { bare = true, flat = true })
end }

ART.portal = { Color = rgb(176, 170, 214), Draw = function(s, c)
	s.C(50, 43, 38, c.c, { y0 = 5, y1 = 92 })
	s.R(50, 65, 76, 46, 3, c.c, { y0 = 5, y1 = 92 })
	s.C(50, 43, 27, rgb(112, 58, 240), { cut = true, edge = 3.6, y0 = 14, y1 = 88 })
	s.R(50, 66, 54, 44, 0, rgb(112, 58, 240), { bare = true, y0 = 14, y1 = 88 })
	s.R(50, 90, 90, 12, 5, c.c, { cut = true, edge = 4 })
	local deep = rgb(96, 44, 220)
	for i, q in { { 50, 50, 22, rgb(72, 176, 255) }, { 53, 47.5, 17.5, deep }, { 49.5, 50.5, 13.5, rgb(120, 232, 255) }, { 47.5, 52.5, 9.5, deep }, { 50, 50, 6, WHITE } } :: { any } do
		s.C(q[1], q[2], q[3], q[4], { bare = true, flat = i ~= 1 })
	end
	s.gloss(50, 43, 32.5, 4.5, 200, 262)
end }

-- đầu ngựa đeo cương
ART.mount = { Color = rgb(206, 146, 92), Draw = function(s, c)
	s.P({ 34, 90, 30, 58, 40, 30, 58, 16, 66, 22, 72, 34, 88, 52, 84, 66, 70, 66, 62, 60, 68, 90 }, 5, c.c, { top = light(c.c, 0.3), low = dark(c.c, 0.25) })
	s.P({ 26, 90, 20, 56, 32, 26, 52, 12, 44, 34, 36, 58, 38, 90 }, 4, rgb(112, 68, 48), { cut = true })
	s.P({ 52, 20, 56, 4, 66, 20 }, 4, c.c, { cut = true })
	s.C(64, 38, 4.5, rgb(40, 28, 36), { bare = true, flat = true })
	s.W({ 70, 64, 66, 48, 76, 40 }, 6, rgb(226, 74, 74), { cut = true, edge = 3 })
end }

-- ===== Vật phẩm =====
ART["item/hppotion"] = { Color = rgb(255, 64, 92), Draw = function(s, c)
	flask(s, c)
	s.R(50, 63, 10, 30, 3, WHITE, { bare = true, flat = true })
	s.R(50, 63, 30, 10, 3, WHITE, { bare = true, flat = true })
end }
ART["item/coin"] = { Color = rgb(255, 186, 40), Draw = function(s, c)
	flask(s, c)
	s.C(50, 63, 15, rgb(255, 246, 190), { bare = true })
	s.C(50, 63, 10.5, rgb(240, 150, 30), { bare = true, flat = true })
	s.R(50, 63, 6, 13, 3, rgb(255, 246, 190), { bare = true, flat = true })
end }
ART["item/xp"] = { Color = rgb(64, 156, 255), Draw = function(s, c)
	flask(s, c)
	s.S(50, 64, 5, 14.5, 7.6, 3.2, WHITE, { bare = true, flat = true })
end }
ART["item/damage"] = { Color = rgb(255, 104, 48), Draw = function(s, c)
	flask(s, c)
	s.at(50, 62, 45, 0.42)
	s.P({ -5, 14, -5, -30, 0, -38, 5, -30, 5, 14 }, 4, WHITE, { bare = true, flat = true })
	s.R(0, 18, 36, 11, 5, WHITE, { bare = true, flat = true })
	s.L(0, 24, 0, 38, 10, WHITE, { bare = true, flat = true })
	s.at()
end }
ART["item/luck"] = { Color = rgb(60, 204, 96), Draw = function(s, c)
	flask(s, c)
	s.L(50, 63, 57, 80, 4.5, WHITE, { bare = true, flat = true })
	for i = 0, 3 do
		local a = math.rad(45 + i * 90)
		s.C(50 + math.cos(a) * 9, 61 + math.sin(a) * 9, 8, WHITE, { bare = true, flat = true })
	end
end }
ART["item/petfood"] = { Color = rgb(222, 96, 56), Draw = function(s, c)
	local bone = rgb(255, 246, 226)
	s.C(12, 75, 9, bone)
	s.C(24, 87, 9, bone)
	s.L(20, 79, 42, 57, 13, bone, { flat = true })
	s.C(12, 75, 9, bone, { bare = true, flat = true })
	s.C(24, 87, 9, bone, { bare = true, low = rgb(226, 200, 190) })
	local o = { cut = true, y0 = 8, y1 = 76, top = light(c.c, 0.32), low = dark(c.c, 0.42) }
	s.C(62, 37, 29, c.c, o)
	s.C(47, 53, 19, c.c, o)
	s.C(62, 37, 29, c.c, { bare = true, y0 = 8, y1 = 76, top = o.top, low = o.low })
	s.gloss(62, 37, 20, 6.5, 190, 268, light(c.c, 0.8))
	s.C(47, 57, 7, rgb(255, 214, 170), { bare = true, low = rgb(236, 160, 120) })
end }
ART["item/stone"] = { Color = rgb(56, 196, 255), Draw = function(s, c)
	s.P({ 50, 10, 78, 28, 78, 66, 50, 88, 22, 66, 22, 28 }, 5.5, c.c, { top = c.c, low = dark(c.c, 0.4) })
	s.P({ 50, 12, 74, 28, 50, 42, 26, 28 }, 3.5, light(c.c, 0.6), { bare = true, top = light(c.c, 0.8), low = light(c.c, 0.4) })
	s.P({ 23, 34, 46, 48, 46, 82, 23, 65 }, 2.5, light(c.c, 0.25), { bare = true, top = light(c.c, 0.38), low = c.c })
	s.shine(62, 48, 62, 64, 4.5, 0.55)
	s.shine(37, 23, 47, 17, 4, 0)
end }
ART["item/core"] = { Color = rgb(255, 62, 112), Draw = function(s, c)
	local shell = rgb(84, 48, 130)
	for i = 0, 3 do
		s.R(50, 50, 12, 90, 5, shell, { rot = i * 45, y0 = 6, y1 = 94 })
	end
	s.C(50, 50, 34, shell, { y0 = 6, y1 = 94 })
	s.C(50, 50, 26, c.c, { cut = true, edge = 3, top = light(c.c, 0.4), low = dark(c.c, 0.3) })
	s.C(50, 51, 14, rgb(255, 214, 190), { bare = true, top = rgb(255, 246, 224), low = light(c.c, 0.3) })
	s.gloss(50, 50, 20.5, 5.5, 190, 258)
end }

local function ticket(s: any, c: Tones)
	s.at(50, 50, -18)
	s.R(-26, 0, 32, 52, 7, c.c, { y0 = 22, y1 = 78 })
	s.R(26, 0, 32, 52, 7, c.c, { y0 = 22, y1 = 78 })
	s.R(0, 0, 40, 40, 2, c.c, { y0 = 22, y1 = 78 })
	s.R(-26, 0, 32, 52, 7, c.c, { bare = true, y0 = 22, y1 = 78 })
	s.R(26, 0, 32, 52, 7, c.c, { bare = true, y0 = 22, y1 = 78 })
	for _, x in { -34, 34 } do
		s.R(x, 0, 5, 34, 2.5, light(c.c, 0.5), { bare = true, flat = true })
	end
end
ART["item/gearticket"] = { Color = rgb(150, 100, 255), Draw = function(s, c)
	ticket(s, c)
	s.P({ 0, -16, 14, -11, 14, 2, 0, 16, -14, 2, -14, -11 }, 3, WHITE, { bare = true, low = rgb(220, 206, 255), top = WHITE })
	s.at()
end }
ART["item/heroticket"] = { Color = rgb(255, 166, 36), Draw = function(s, c)
	ticket(s, c)
	s.S(0, 1, 5, 17.5, 9.2, 3.6, WHITE, { bare = true, top = WHITE, low = rgb(255, 240, 190) })
	s.at()
end }

-- ===== Dấu nhỏ nằm giữa dòng chữ (Glyphs.luau) và biểu tượng nút =====
ART.cross = { Color = WHITE, Draw = function(s, c)
	s.L(25, 25, 75, 75, 17, c.c, { edge = 7 })
	s.L(75, 25, 25, 75, 17, c.c, { edge = 7 })
	s.L(25, 25, 75, 75, 17, c.c, { bare = true })
end }

ART.check = { Color = rgb(74, 214, 96), Draw = function(s, c)
	s.C(50, 50, 41, c.c, { low = dark(c.c, 0.3) })
	s.W({ 30, 52, 44, 66, 71, 36 }, 13, WHITE, { bare = true, flat = true })
end }

ART.unchecked = { Color = rgb(120, 116, 160), Draw = function(s, c)
	s.C(50, 50, 41, c.c)
	s.C(50, 50, 29, dark(c.c, 0.55), { bare = true, flat = true })
end }

ART.unlock = { Color = rgb(255, 186, 40), Draw = function(s, c)
	s.A(66, 30, 19, 11, 180, 360, 8, STEEL)
	s.L(47, 30, 47, 46, 11, STEEL, { bare = true })
	s.R(46, 67, 68, 50, 13, c.c, { cut = true, lip = 6 })
	s.C(46, 60, 8, rgb(84, 40, 40), { bare = true, flat = true })
	s.R(46, 70, 8, 17, 4, rgb(84, 40, 40), { bare = true, flat = true })
end }

ART.crown = { Color = GOLD, Draw = function(s, c)
	s.P({ 16, 74, 12, 32, 32, 48, 50, 22, 68, 48, 88, 32, 84, 74 }, 5, c.c, { top = light(c.c, 0.4), low = dark(c.c, 0.2) })
	for _, p in { { 12, 28 }, { 50, 18 }, { 88, 28 } } do
		s.C(p[1], p[2], 7, RED)
	end
	s.R(50, 76, 76, 13, 5, dark(c.c, 0.12), { cut = true, edge = 4 })
end }

ART.bolt = { Color = rgb(255, 214, 50), Draw = function(s, c)
	s.P({ 60, 10, 24, 54, 46, 54, 38, 90, 78, 42, 54, 42 }, 4.5, c.c, { top = light(c.c, 0.45), low = dark(c.c, 0.2) })
end }

ART.target = { Color = RED, Draw = function(s, c)
	s.C(50, 50, 41, c.c)
	s.C(50, 50, 29, WHITE, { bare = true, flat = true })
	s.C(50, 50, 17, c.c, { bare = true })
	s.C(50, 50, 6, WHITE, { bare = true, flat = true })
end }

ART.star = { Color = rgb(255, 204, 40), Draw = function(s, c)
	s.S(50, 53, 5, 38, 18, 6, c.c, { top = light(c.c, 0.4), low = dark(c.c, 0.18) })
end }

ART.starout = { Color = rgb(74, 66, 116), Draw = function(s, c)
	s.S(50, 53, 5, 38, 18, 6, c.c, { flat = true })
end }

ART.clock = { Color = rgb(90, 180, 255), Draw = function(s, c)
	s.C(50, 51, 41, c.c)
	s.C(50, 51, 30, WHITE, { bare = true, low = rgb(214, 226, 250) })
	s.W({ 50, 32, 50, 52, 64, 60 }, 8, INK, { bare = true, flat = true })
end }

ART.pin = { Color = RED, Draw = function(s, c)
	s.P({ 27, 52, 50, 88, 73, 52, 50, 44 }, 5, c.c, { flat = true, top = c.c, low = dark(c.c, 0.2) })
	s.C(50, 38, 30, c.c, { bare = true, top = light(c.c, 0.3), low = c.c })
	s.A(50, 38, 32, 5, 150, 390, 12, INK, { bare = true, flat = true })
	s.C(50, 38, 11.5, WHITE, { bare = true, flat = true })
end }

ART.friends = { Color = rgb(90, 190, 255), Draw = function(s, c)
	s.C(70, 34, 15, dark(c.c, 0.2))
	s.R(72, 71, 36, 38, 15, dark(c.c, 0.2))
	s.C(40, 34, 18, c.c, { cut = true })
	s.R(40, 73, 50, 42, 18, c.c, { cut = true })
end }

ART.drop = { Color = rgb(236, 40, 62), Draw = function(s, c)
	s.P({ 50, 14, 26, 56, 74, 56 }, 5, c.c, { flat = true })
	s.C(50, 60, 29, c.c, { bare = true, top = c.c, low = dark(c.c, 0.3) })
	s.A(50, 60, 31, 5, -20, 200, 10, INK, { bare = true, flat = true })
	s.gloss(50, 60, 20, 6, 120, 190)
end }

ART.helmet = { Color = rgb(150, 170, 210), Draw = function(s, c)
	s.L(50, 12, 50, 24, 12, RED)
	s.C(50, 50, 35, c.c)
	s.R(50, 66, 70, 36, 9, c.c, { low = dark(c.c, 0.3) })
	s.R(50, 58, 54, 15, 5, INK, { bare = true, flat = true })
	s.R(50, 74, 9, 22, 3, INK, { bare = true, flat = true })
	s.shine(27, 34, 38, 24, 5, 0.15)
end }

ART.boots = { Color = rgb(176, 104, 58), Draw = function(s, c)
	s.P({ 32, 14, 62, 14, 62, 50, 86, 62, 86, 78, 32, 78 }, 5, c.c)
	s.R(59, 84, 66, 11, 4, dark(c.c, 0.55), { cut = true, edge = 4 })
	s.R(47, 20, 40, 14, 5, rgb(240, 216, 170), { cut = true, edge = 4 })
end }

ART.ring = { Color = GOLD, Draw = function(s, c)
	s.C(50, 62, 30, c.c)
	s.C(50, 62, 17.5, INK, { bare = true, flat = true })
	s.P({ 34, 18, 66, 18, 74, 30, 50, 48, 26, 30 }, 3, rgb(70, 220, 255), { cut = true, top = WHITE })
end }

ART.necklace = { Color = GOLD, Draw = function(s, c)
	s.A(50, 24, 36, 8, 10, 170, 12, c.c)
	s.C(50, 72, 17, rgb(190, 90, 255), { cut = true, top = rgb(236, 190, 255) })
	s.C(44, 66, 4.5, WHITE, { bare = true, flat = true })
end }

ART.wings = { Color = rgb(236, 244, 255), Draw = function(s, c)
	for _, k in { -1, 1 } do
		for i = 0, 2 do
			s.L(50 + k * 10, 48 + i * 11, 50 + k * (40 - i * 8), 24 + i * 17, 15 - i, c.c, { low = rgb(150, 190, 250) })
		end
	end
	s.R(50, 54, 12, 44, 6, GOLD, { cut = true, edge = 4 })
end }

ART.recycle = { Color = rgb(150, 232, 120), Draw = function(s, c)
	for i = 0, 1 do
		s.at(50, 50, i * 180)
		s.A(0, 0, 29, 12, 195, 325, 8, c.c)
		s.P({ 38, -24, 34, 4, 12, -14 }, 4, c.c, { cut = true, edge = 4 })
	end
	s.at()
end }

ART.trash = { Color = rgb(196, 206, 230), Draw = function(s, c)
	s.P({ 26, 34, 74, 34, 68, 86, 32, 86 }, 5, c.c)
	for i = -1, 1 do
		s.L(50 + i * 12, 46, 50 + i * 10, 76, 5, dark(c.c, 0.45), { bare = true, flat = true })
	end
	s.R(50, 26, 66, 11, 5, c.c, { cut = true, edge = 4 })
	s.R(50, 16, 22, 9, 4, c.c)
end }

ART.horn = { Color = rgb(255, 146, 52), Draw = function(s, c)
	s.L(38, 66, 44, 84, 11, dark(c.c, 0.3))
	s.P({ 18, 42, 36, 40, 70, 18, 70, 82, 36, 62, 18, 60 }, 5, c.c)
	s.L(76, 22, 76, 78, 9, CREAM, { cut = true, edge = 4 })
	s.L(88, 40, 92, 50, 6, GOLD)
end }

ART.sound = { Color = rgb(120, 200, 255), Draw = function(s, c)
	s.P({ 14, 40, 30, 40, 52, 20, 52, 80, 30, 60, 14, 60 }, 5, c.c)
	s.A(54, 50, 17, 7, -48, 48, 6, WHITE)
	s.A(54, 50, 33, 7, -48, 48, 8, WHITE)
end }

ART.note = { Color = rgb(255, 110, 180), Draw = function(s, c)
	s.L(40, 72, 40, 22, 9, c.c)
	s.L(76, 62, 76, 16, 9, c.c)
	s.L(40, 24, 76, 16, 13, c.c, { bare = true })
	s.C(30, 74, 13, c.c)
	s.C(66, 65, 13, c.c)
end }

ART.shake = { Color = rgb(150, 160, 200), Draw = function(s, c)
	s.R(50, 50, 40, 68, 9, c.c)
	s.R(50, 46, 28, 44, 3, rgb(90, 220, 255), { bare = true })
	for _, k in { -1, 1 } do
		s.L(50 + k * 34, 36, 50 + k * 34, 64, 7, WHITE)
	end
end }

ART.dot = { Color = rgb(74, 214, 96), Draw = function(s, c)
	s.C(50, 50, 28, c.c)
end }

ART.up = { Color = rgb(96, 230, 120), Draw = function(s, c)
	s.P({ 50, 16, 80, 48, 61, 48, 61, 82, 39, 82, 39, 48, 20, 48 }, 5, c.c)
end }

ART.down = { Color = rgb(255, 104, 104), Draw = function(s, c)
	s.P({ 50, 84, 80, 52, 61, 52, 61, 18, 39, 18, 39, 52, 20, 52 }, 5, c.c)
end }

ART.arrow = { Color = WHITE, Draw = function(s, c)
	s.P({ 84, 50, 52, 80, 52, 61, 18, 61, 18, 39, 52, 39, 52, 20 }, 4, c.c)
end }

ART.medal = { Color = GOLD, Draw = function(s, c)
	s.P({ 28, 10, 46, 10, 56, 44, 40, 48 }, 3, rgb(70, 130, 255))
	s.P({ 72, 10, 54, 10, 44, 44, 60, 48 }, 3, RED, { cut = true, edge = 4 })
	s.C(50, 65, 25, c.c, { cut = true, top = light(c.c, 0.4) })
	s.S(50, 66, 5, 13, 6, 2, WHITE, { bare = true, flat = true })
end }

ART.warn = { Color = rgb(255, 196, 40), Draw = function(s, c)
	s.P({ 50, 20, 84, 78, 16, 78 }, 9, c.c)
	s.L(50, 40, 50, 56, 9, INK, { bare = true, flat = true })
	s.C(50, 72, 5.5, INK, { bare = true, flat = true })
end }

ART.chest = { Color = rgb(186, 112, 56), Draw = function(s, c)
	s.R(50, 40, 78, 40, 16, c.c, { top = light(c.c, 0.3) })
	s.R(50, 66, 78, 38, 6, c.c, { cut = true, low = dark(c.c, 0.35) })
	s.R(50, 51, 82, 9, 3, GOLD, { cut = true, edge = 3 })
	s.R(50, 56, 17, 21, 5, GOLD, { cut = true, edge = 4, top = light(GOLD, 0.5) })
end }

ART.bow = { Color = rgb(190, 116, 60), Draw = function(s, c)
	s.L(30, 16, 30, 84, 4, WHITE, { edge = 4 })
	s.A(22, 50, 38, 11, -66, 66, 9, c.c)
	s.L(14, 50, 80, 50, 6, CREAM, { cut = true, edge = 4 })
	s.P({ 92, 50, 76, 40, 76, 60 }, 3, STEEL, { cut = true, edge = 4 })
end }

ART.trident = { Color = rgb(255, 196, 60), Draw = function(s, c)
	s.L(50, 40, 50, 88, 10, c.c)
	s.A(50, 30, 25, 9, 0, 180, 8, c.c)
	for _, x in { 25, 50, 75 } do
		s.P({ x, 8, x + 6, 24, x - 6, 24 }, 3.5, c.c)
		s.L(x, 24, x, if x == 50 then 50 else 32, 9, c.c, { bare = true })
	end
end }

ART.skull = { Color = rgb(240, 240, 252), Draw = function(s, c)
	s.R(50, 74, 38, 28, 7, c.c)
	s.C(50, 44, 35, c.c, { low = rgb(206, 206, 234) })
	s.R(50, 72, 34, 16, 4, c.c, { bare = true, flat = true })
	for _, x in { 36, 64 } do
		s.C(x, 48, 10, INK, { bare = true, flat = true })
	end
	s.P({ 50, 60, 54, 66, 46, 66 }, 2, INK, { bare = true, flat = true })
	for i = -1, 1 do
		s.L(50 + i * 9, 78, 50 + i * 9, 84, 3.4, INK, { bare = true, flat = true })
	end
end }

ART.axe = { Color = STEEL, Draw = function(s, c)
	s.at(50, 50, 30)
	s.R(0, 6, 11, 78, 5, WOOD)
	s.P({ 4, -34, 32, -38, 36, -14, 32, 8, 4, 2 }, 4, c.c, { cut = true, top = WHITE })
	s.P({ -4, -30, -18, -24, -18, -8, -4, -2 }, 4, dark(c.c, 0.2), { cut = true })
	s.at()
end }

ART.talk = { Color = rgb(255, 204, 40), Draw = function(s, c)
	s.P({ 30, 64, 46, 64, 28, 88 }, 5, c.c)
	s.R(50, 43, 80, 58, 20, c.c, { top = light(c.c, 0.35) })
	s.L(50, 24, 50, 44, 11, INK, { bare = true, flat = true })
	s.C(50, 60, 6.5, INK, { bare = true, flat = true })
end }

-- thời tiết riêng của ba đảo
local function cloud(s, color: Color3)
	s.C(30, 42, 17, color, { y0 = 12, y1 = 58 })
	s.C(70, 42, 16, color, { y0 = 12, y1 = 58 })
	s.C(50, 32, 21, color, { y0 = 12, y1 = 58 })
	s.R(50, 48, 72, 18, 9, color, { bare = true, y0 = 12, y1 = 58 })
end

ART.sandstorm = { Color = rgb(255, 184, 72), Draw = function(s, c)
	-- phễu cát: các vòng hẹp dần xuống dưới, lệch qua lại
	for i, bar in { { 50, 20, 76, 17 }, { 54, 39, 58, 15 }, { 47, 56, 42, 14 }, { 53, 71, 27, 13 }, { 49, 85, 14, 11 } } do
		s.R(bar[1], bar[2], bar[3], bar[4], bar[4] / 2, if i % 2 == 1 then c.c else light(c.c, 0.3), { rot = if i % 2 == 1 then -4 else 4 })
	end
	s.C(16, 52, 5, light(c.c, 0.35))
	s.C(86, 66, 4.5, light(c.c, 0.35))
	s.C(24, 76, 4, light(c.c, 0.35))
	s.shine(26, 16, 44, 14, 4, 0.2)
end }

ART.blizzard = { Color = rgb(120, 200, 255), Draw = function(s, c)
	cloud(s, WHITE)
	-- bông tuyết sáu cánh và hai vệt gió
	for i = 0, 2 do
		local a = math.rad(i * 60 + 30)
		s.L(50 + math.cos(a) * 17, 74 + math.sin(a) * 17, 50 - math.cos(a) * 17, 74 - math.sin(a) * 17, 7, c.c)
	end
	s.C(50, 74, 5, WHITE, { bare = true, flat = true })
	s.L(12, 70, 26, 66, 6, c.l)
	s.L(75, 80, 89, 76, 6, c.l)
end }

ART.voidstorm = { Color = rgb(176, 96, 255), Draw = function(s, c)
	cloud(s, c.c)
	s.P({ 56, 48, 34, 72, 48, 72, 40, 92, 68, 64, 53, 64, 62, 48 }, 3, GOLD, { cut = true, top = rgb(255, 248, 190) })
	s.L(24, 66, 19, 79, 6, c.l)
	s.L(82, 64, 77, 77, 6, c.l)
end }

ART.thunderstorm = { Color = rgb(116, 138, 206), Draw = function(s, c)
	cloud(s, c.c)
	s.P({ 60, 44, 32, 72, 48, 72, 38, 96, 72, 62, 55, 62, 68, 44 }, 3, GOLD, { cut = true, top = rgb(255, 248, 190) })
	s.L(24, 64, 17, 80, 6, rgb(150, 226, 255))
	s.L(84, 62, 77, 78, 6, rgb(150, 226, 255))
end }

ART.merchant = { Color = rgb(232, 80, 96), Draw = function(s, c)
	s.R(50, 62, 74, 24, 5, WOOD)
	for i = 0, 3 do
		s.R(23 + i * 18, 34, 18, 34, 7, if i % 2 == 0 then c.c else WHITE)
	end
	s.R(50, 22, 80, 11, 5, dark(c.c, 0.2), { cut = true, edge = 4 })
	for _, x in { 28, 72 } do
		s.C(x, 80, 13, rgb(120, 72, 44), { cut = true })
		s.C(x, 80, 5, GOLD, { bare = true, flat = true })
	end
end }

-- Quặng: tảng đá có tinh thể mọc ra, màu tinh thể theo loại
local function ore(s, c)
	s.P({ 14, 76, 22, 50, 40, 38, 66, 40, 84, 56, 88, 78, 62, 88, 32, 88 }, 5, rgb(112, 108, 132))
	s.P({ 38, 60, 32, 26, 44, 12, 54, 28, 52, 60 }, 3, c.c, { cut = true, top = light(c.c, 0.6) })
	s.P({ 58, 66, 58, 40, 70, 28, 78, 42, 72, 68 }, 3, c.c, { cut = true, top = light(c.c, 0.5) })
	s.P({ 22, 72, 24, 56, 32, 54, 36, 70 }, 2.5, c.c, { cut = true, top = light(c.c, 0.5) })
	s.shine(42, 22, 41, 44, 4, 0.1)
end
ART["item/ironore"] = { Color = rgb(226, 150, 108), Draw = ore }
ART["item/moonore"] = { Color = rgb(116, 146, 255), Draw = ore }
ART["item/starore"] = { Color = rgb(255, 190, 56), Draw = ore }

-- Quặng của từng vùng: tảng đá lộ các cục kim loại tròn. Đá của mỗi vùng một màu.
local function lump(stone: Color3)
	return function(s, c)
		s.P({ 10, 70, 18, 42, 38, 22, 64, 20, 86, 40, 92, 68, 72, 88, 28, 88 }, 6, stone)
		s.P({ 18, 44, 38, 24, 62, 22, 70, 36, 40, 46 }, 3, light(stone, 0.22), { bare = true, flat = true })
		s.C(38, 42, 12, c.c, { cut = true, edge = 4, top = c.l })
		s.C(66, 52, 14, c.c, { cut = true, edge = 4, top = c.l })
		s.C(36, 70, 10, c.c, { cut = true, edge = 4, top = c.l })
		s.C(34, 38, 3.4, WHITE, { bare = true, flat = true })
		s.C(61, 47, 4, WHITE, { bare = true, flat = true })
		s.C(33, 67, 2.8, WHITE, { bare = true, flat = true })
	end
end
-- Đá quý: mỗi vùng một kiểu cắt
local JEWEL: { [string]: { { number } } } = { -- viền, mặt trên, vệt sáng (x1, y1, x2, y2)
	meadow = { { 50, 8, 76, 26, 84, 56, 66, 88, 34, 88, 16, 56, 24, 26 }, { 50, 22, 66, 34, 70, 54, 60, 72, 40, 72, 30, 54, 34, 34 }, { 28, 36, 26, 54 } },
	forest = { { 50, 6, 82, 38, 78, 66, 50, 94, 22, 66, 18, 38 }, { 50, 22, 68, 42, 66, 60, 50, 76, 34, 60, 32, 42 }, { 28, 40, 40, 24 } },
	desert = { { 28, 14, 72, 14, 94, 42, 50, 92, 6, 42 }, { 36, 26, 64, 26, 74, 42, 50, 70, 26, 42 }, { 19, 38, 31, 23 } },
	snow = { { 50, 6, 72, 20, 72, 78, 50, 94, 28, 78, 28, 20 }, { 50, 20, 61, 28, 61, 70, 50, 80, 39, 70, 39, 28 }, { 35, 30, 35, 58 } },
	volcano = { { 30, 10, 70, 10, 90, 30, 90, 70, 70, 90, 30, 90, 10, 70, 10, 30 }, { 38, 26, 62, 26, 74, 38, 74, 62, 62, 74, 38, 74, 26, 62, 26, 38 }, { 18, 34, 33, 19 } },
	crystal = { { 50, 4, 64, 34, 96, 50, 64, 66, 50, 96, 36, 66, 4, 50, 36, 34 }, { 50, 26, 58, 42, 74, 50, 58, 58, 50, 74, 42, 58, 26, 50, 42, 42 }, { 42, 34, 47, 22 } },
	swamp = { { 34, 6, 66, 6, 86, 32, 68, 94, 32, 94, 14, 32 }, { 40, 20, 60, 20, 71, 36, 59, 78, 41, 78, 29, 36 }, { 24, 36, 38, 14 } },
	sakura = { { 50, 6, 66, 28, 94, 36, 77, 60, 78, 90, 50, 80, 22, 90, 23, 60, 6, 36, 34, 28 }, { 50, 28, 59, 41, 74, 45, 65, 57, 66, 73, 50, 67, 34, 73, 35, 57, 26, 45, 41, 41 }, { 40, 32, 48, 18 } },
	thunder = { { 50, 4, 90, 27, 90, 73, 50, 96, 10, 73, 10, 27 }, { 58, 22, 32, 54, 48, 54, 42, 80, 70, 44, 54, 44, 66, 22 }, { 20, 34, 38, 22 } },
	sky = { { 50, 4, 68, 30, 82, 60, 72, 84, 50, 94, 28, 84, 18, 60, 32, 30 }, { 50, 26, 60, 42, 68, 60, 62, 74, 50, 80, 38, 74, 32, 60, 40, 42 }, { 28, 58, 37, 36 } },
}
local function jewel(zone: string)
	local cut = JEWEL[zone]
	return function(s, c)
		s.P(cut[1], 4, c.c, { top = light(c.c, 0.3), low = dark(c.c, 0.36) })
		s.P(cut[2], 3, light(c.c, 0.3), { bare = true, top = light(c.c, 0.68), low = c.c })
		local g = cut[3]
		s.L(g[1], g[2], g[3], g[4], 6, WHITE, { bare = true, flat = true })
	end
end
for zone, item in {
	meadow = { rgb(150, 138, 122), rgb(236, 132, 76), rgb(255, 186, 48) },
	forest = { rgb(112, 118, 104), rgb(86, 214, 130), rgb(176, 236, 76) },
	desert = { rgb(190, 146, 96), rgb(255, 214, 84), rgb(255, 74, 96) },
	snow = { rgb(120, 142, 178), rgb(170, 230, 255), rgb(72, 122, 255) },
	volcano = { rgb(82, 68, 84), rgb(255, 112, 40), rgb(226, 36, 72) },
	crystal = { rgb(88, 74, 138), rgb(200, 136, 255), rgb(122, 246, 255) },
	swamp = { rgb(78, 86, 72), rgb(126, 220, 168), rgb(44, 214, 116) },
	sakura = { rgb(128, 98, 112), rgb(255, 160, 200), rgb(255, 64, 122) },
	thunder = { rgb(86, 94, 122), rgb(104, 176, 255), rgb(255, 204, 50) },
	sky = { rgb(206, 214, 234), rgb(255, 226, 140), rgb(150, 224, 255) },
} do
	ART["item/ore_" .. zone] = { Color = item[2], Draw = lump(item[1]) }
	ART["item/gem_" .. zone] = { Color = item[3], Draw = jewel(zone) }
end

-- Chế đồ: đe và búa
ART.craft = { Color = rgb(255, 150, 50), Draw = function(s, c)
	s.P({ 8, 50, 26, 46, 84, 46, 90, 58, 70, 64, 66, 76, 80, 90, 24, 90, 38, 76, 36, 64, 20, 62 }, 4, rgb(112, 120, 160), { top = rgb(186, 196, 226), low = rgb(84, 90, 128) })
	s.at(56, 30, 38)
	s.R(2, 10, 10, 46, 4, WOOD)
	s.R(0, -14, 44, 22, 5, c.c, { cut = true, top = c.l })
	s.at()
	s.L(22, 34, 14, 26, 5, GOLD, { edge = 3 })
	s.L(33, 28, 30, 16, 5, GOLD, { edge = 3 })
end }

-- ===== Hái lượm: cuốc chim, cần câu, gỗ, đá, cá =====
ART.pickaxe = { Color = STEEL, Draw = function(s, c)
	s.at(50, 50, 38)
	s.R(0, 10, 11, 76, 5, WOOD)
	s.P({ -46, -8, -30, -26, -8, -36, 8, -36, 30, -26, 46, -8, 24, -18, 8, -20, -8, -20, -24, -18 }, 4, c.c, { cut = true, top = WHITE })
	s.R(0, -28, 18, 20, 4, GOLD, { cut = true, edge = 4 })
	s.at()
end }
ART.rod = { Color = rgb(44, 150, 230), Draw = function(s, c)
	s.L(14, 88, 78, 14, 9, WOOD)
	s.L(12, 90, 28, 72, 14, c.c, { cut = true })
	s.C(42, 66, 10, STEEL, { cut = true, edge = 4 })
	s.L(80, 14, 84, 56, 3, WHITE, { edge = 3.4, flat = true })
	s.C(84, 66, 12, rgb(255, 250, 240), { cut = true })
	s.P({ 72, 66, 96, 66, 94, 73, 84, 78, 74, 73 }, 3, RED, { bare = true, flat = true })
end }
-- Hai khúc gỗ chồng nhau, mặt cắt có vân
local function logs(bark: Color3, ember: Color3?)
	return function(s, c)
		for _, q in { { 36, 34, 1 }, { 44, 64, 1 } } do
			local x, y = q[1], q[2]
			s.R(x + 18, y, 66, 30, 14, bark, { cut = true, top = light(bark, 0.22), low = dark(bark, 0.3) })
			if ember then
				s.L(x + 14, y - 2, x + 26, y + 5, 4, ember, { bare = true, flat = true })
				s.L(x + 26, y + 5, x + 38, y - 3, 4, ember, { bare = true, flat = true })
			else
				s.L(x + 12, y - 6, x + 32, y - 6, 4, light(bark, 0.4), { bare = true, flat = true })
			end
			s.C(x - 8, y, 16, c.l, { cut = true, edge = 4 })
			s.C(x - 8, y, 9.5, c.c, { bare = true, flat = true })
			s.C(x - 8, y, 4.5, c.l, { bare = true, flat = true })
		end
	end
end
ART["item/oakwood"] = { Color = rgb(222, 164, 100), Draw = logs(rgb(150, 92, 54)) }
ART["item/frostwood"] = { Color = rgb(200, 226, 246), Draw = logs(rgb(112, 132, 174)) }
ART["item/emberwood"] = { Color = rgb(232, 120, 92), Draw = logs(rgb(92, 50, 66), rgb(255, 176, 60)) }
ART["item/spiritwood"] = { Color = rgb(244, 164, 198), Draw = logs(rgb(98, 72, 84), rgb(255, 206, 226)) }
ART["item/stormwood"] = { Color = rgb(140, 178, 240), Draw = logs(rgb(74, 84, 122), rgb(255, 236, 110)) }
local function stones(kind: string)
	return function(s, c)
		s.P({ 40, 56, 48, 22, 72, 14, 92, 38, 90, 74, 62, 84 }, 5, c.d, { top = c.c })
		s.P({ 54, 28, 70, 20, 82, 34, 66, 42 }, 3, c.l, { bare = true, flat = true })
		s.P({ 6, 80, 12, 50, 34, 38, 58, 50, 64, 80, 44, 90, 16, 90 }, 5, c.c, { cut = true, top = c.l })
		s.P({ 18, 54, 34, 45, 48, 54, 32, 62 }, 3, light(c.c, 0.55), { bare = true, flat = true })
		if kind == "granite" then
			for _, q in { { 24, 74 }, { 40, 72 }, { 50, 64 }, { 34, 82 }, { 78, 54 }, { 74, 68 } } do
				s.C(q[1], q[2], 3.2, dark(c.c, 0.5), { bare = true, flat = true })
			end
		elseif kind == "hauntstone" or kind == "skystone" then
			local vein = if kind == "hauntstone" then rgb(186, 255, 130) else rgb(255, 214, 96)
			s.L(20, 76, 32, 66, 4, vein, { bare = true, flat = true })
			s.L(32, 66, 42, 76, 4, vein, { bare = true, flat = true })
			s.L(42, 76, 54, 68, 4, vein, { bare = true, flat = true })
			s.C(78, 56, 4.5, vein, { bare = true, flat = true })
		elseif kind == "obsidian" then
			s.L(22, 80, 34, 66, 4, rgb(255, 120, 214), { bare = true, flat = true })
			s.L(34, 66, 50, 72, 4, rgb(255, 120, 214), { bare = true, flat = true })
			s.L(72, 72, 80, 50, 4, rgb(190, 130, 255), { bare = true, flat = true })
		end
	end
end
ART["item/roughstone"] = { Color = rgb(160, 164, 176), Draw = stones("roughstone") }
ART["item/granite"] = { Color = rgb(214, 150, 134), Draw = stones("granite") }
ART["item/hauntstone"] = { Color = rgb(104, 138, 122), Draw = stones("hauntstone") }
ART["item/skystone"] = { Color = rgb(196, 214, 246), Draw = stones("skystone") }
ART["item/obsidian"] = { Color = rgb(78, 62, 116), Draw = stones("obsidian") }
-- Cá quay mặt sang trái, bốn dáng, hai màu mỗi loài (Config/Fish)
local function eye(s: any, x: number, y: number, r: number)
	s.C(x, y, r, WHITE, { bare = true, flat = true })
	s.C(x - r * 0.2, y, r * 0.56, INK, { bare = true, flat = true })
end
local FISH: { [string]: (s: any, a: Color3, b: Color3) -> () } = {
	slim = function(s, a, b)
		s.P({ 70, 50, 94, 28, 88, 50, 94, 72 }, 4, b)
		s.P({ 40, 36, 58, 20, 66, 38 }, 4, b)
		s.P({ 6, 52, 20, 38, 44, 32, 66, 38, 80, 50, 66, 62, 44, 68, 20, 64 }, 6, a, { cut = true, top = light(a, 0.3), low = dark(a, 0.2) })
		s.P({ 14, 58, 40, 60, 66, 57, 44, 66, 22, 63 }, 2, b, { bare = true, flat = true })
		s.L(42, 44, 62, 46, 5, light(a, 0.55), { bare = true, flat = true })
		eye(s, 23, 48, 6)
	end,
	round = function(s, a, b)
		s.P({ 72, 52, 95, 30, 90, 52, 95, 74 }, 5, b)
		s.P({ 34, 26, 52, 10, 68, 28 }, 4, b)
		s.C(43, 52, 33, a, { cut = true, top = light(a, 0.3), low = dark(a, 0.22) })
		s.C(40, 67, 15, b, { bare = true, flat = true })
		s.P({ 48, 46, 66, 40, 64, 60 }, 4, b, { cut = true, edge = 4 })
		eye(s, 26, 44, 7.5)
	end,
	fancy = function(s, a, b)
		s.P({ 60, 50, 86, 16, 95, 22, 88, 48 }, 5, b, { top = light(b, 0.3) })
		s.P({ 60, 50, 88, 52, 95, 78, 86, 84 }, 5, b, { top = light(b, 0.3) })
		s.P({ 26, 38, 42, 11, 56, 12, 58, 38 }, 5, b)
		s.P({ 34, 62, 44, 88, 54, 86, 54, 60 }, 5, b)
		s.P({ 7, 50, 22, 34, 44, 30, 64, 40, 70, 50, 62, 62, 42, 69, 22, 65 }, 7, a, { cut = true, top = light(a, 0.32), low = dark(a, 0.2) })
		s.L(44, 40, 44, 60, 6, b, { bare = true, flat = true })
		s.L(56, 43, 56, 57, 5, b, { bare = true, flat = true })
		eye(s, 25, 47, 6.5)
	end,
	long = function(s, a, b)
		s.P({ 80, 70, 97, 54, 95, 72, 98, 92 }, 4, b)
		s.P({ 28, 24, 44, 8, 52, 26 }, 4, b)
		s.P({ 52, 36, 72, 24, 72, 46 }, 4, b)
		s.P({ 4, 40, 14, 26, 34, 20, 54, 30, 70, 50, 86, 64, 84, 78, 64, 72, 46, 56, 30, 50, 12, 50 }, 7, a, { cut = true, top = light(a, 0.3), low = dark(a, 0.2) })
		s.L(34, 42, 50, 50, 5, b, { bare = true, flat = true })
		s.L(56, 56, 72, 67, 5, b, { bare = true, flat = true })
		eye(s, 20, 34, 6)
	end,
}
for _, def in Fish.List do
	ART["item/" .. def.Id] = { Color = def.A, Draw = function(s, _)
		FISH[def.Shape](s, def.A, def.B)
	end }
end

-- ===== Dựng khung =====
local cache: { [string]: { Prim } } = {}

function Icons.has(id: string): boolean
	return ART[id] ~= nil
end

local function plan(id: string, tint: Color3?): { Prim }
	local art = ART[id] or ART.mystery
	local key = id .. (if tint then tint:ToHex() else "")
	local list = cache[key]
	if not list then
		local main = tint or art.Color
		local s = painter()
		art.Draw(s, { c = main, l = light(main, 0.4), d = dark(main, 0.26) })
		list = s.done()
		cache[key] = list
	end
	return list
end

-- Vẽ thêm vào root (khung vuông). Nơi gọi tự dọn hình cũ trước khi vẽ hình mới.
function Icons.draw(root: GuiObject, id: string, tint: Color3?)
	for i, q in plan(id, tint) do
		local frame = Instance.new("Frame")
		frame.Name = "I"
		frame.BorderSizePixel = 0
		frame.AnchorPoint = CENTER
		frame.Position = UDim2.fromScale(q.X / 100, q.Y / 100)
		frame.Size = UDim2.fromScale(q.W / 100, q.H / 100)
		frame.Rotation = q.Rot
		frame.ZIndex = i
		frame.BackgroundTransparency = q.Alpha
		if q.Bend > 0 then
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(math.min(0.5, q.Bend / math.min(q.W, q.H)), 0)
			corner.Parent = frame
		end
		if q.Top == q.Low then
			frame.BackgroundColor3 = q.Top
		else
			frame.BackgroundColor3 = WHITE
			local shade = Instance.new("UIGradient")
			shade.Color = ColorSequence.new(q.Top, q.Low)
			shade.Rotation = 90 - q.Rot
			shade.Parent = frame
		end
		frame.Parent = root
	end
end

-- Danh sách mã, dùng cho bảng xem thử
function Icons.list(): { string }
	local out = {}
	for id in ART do
		table.insert(out, id)
	end
	table.sort(out)
	return out
end

return Icons
