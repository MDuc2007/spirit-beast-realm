--[[
	Lò vẽ vũ khí: mỗi vũ khí = dáng (kiếm, rìu, cung...) x hoạ tiết (băng, dung nham, hư không...).
	Vẽ trên giấy kẻ ô 2 chiều rồi dựng thành khối có độ dày theo từng loại mực, nên lưỡi mỏng, sống dày, chuôi nổi.
	Tay cầm ở gốc toạ độ, lưỡi hướng +Y. Một ô = Forge.PX stud.
]]
local Pen = require(script.Parent.Pen)

local Forge = {}
Forge.PX = 0.125

local NEON, METAL = Enum.Material.Neon, Enum.Material.Metal
local WHITE = Color3.new(1, 1, 1)
local rgb = Color3.fromRGB
local floor, abs, max, min, sin, cos, pi = math.floor, math.abs, math.max, math.min, math.sin, math.cos, math.pi

-- M: hoạ tiết; Shape: dáng lưỡi; Guard: mượn chuôi chắn của hoạ tiết khác; Gem: màu ngọc. Dark: thân lưỡi dùng màu tối của chuôi, màu chính chỉ còn ở vết nứt và mép
local LOOK = {
	wood = { M = "plain", Matte = true, Gem = rgb(232, 196, 120) },
	iron = { M = "plain", Gem = rgb(96, 176, 255) },
	copperfang = { M = "fang", Shape = "leaf", Gem = rgb(120, 236, 190) },
	axe = { M = "plain", Gem = rgb(226, 84, 60) },
	amberblade = { M = "royal", Shape = "broad", Gem = rgb(255, 120, 40) },
	royaljelly = { M = "royal", Shape = "leaf", Gem = rgb(120, 230, 255), Drip = true },
	thorn = { M = "thorn", Gem = rgb(255, 96, 150) },
	jadekatana = { M = "gale", Guard = "royal", Gem = rgb(255, 214, 110) },
	katana = { M = "gale", Shape = "slim", Gem = rgb(200, 255, 236) },
	corsair = { M = "sea", Shape = "broad", Gem = rgb(255, 206, 80) },
	colossusmaul = { M = "stone", Gem = rgb(110, 255, 196) },
	warden = { M = "thorn", Shape = "leaf", Gem = rgb(190, 255, 120) },
	heartscythe = { M = "thorn", Shape = "broad", Gem = rgb(255, 170, 70) },
	scimitar = { M = "sun", Shape = "broad", Gem = rgb(255, 96, 60) },
	elderbranch = { M = "thorn", Shape = "twin", Gem = rgb(140, 255, 120), Dark = true },
	sungold = { M = "sun", Guard = "royal", Shape = "slim", Gem = rgb(255, 250, 200) },
	dunefang = { M = "fang", Shape = "hook", Gem = rgb(255, 206, 90) },
	hammer = { M = "sun", Gem = rgb(90, 236, 255) },
	skysaber = { M = "star", Shape = "slim", Gem = rgb(255, 226, 120) },
	mirage = { M = "star", Guard = "gale", Shape = "wave", Gem = rgb(150, 236, 255) },
	rubyfang = { M = "royal", Guard = "sun", Shape = "split", Gem = rgb(255, 60, 90) },
	sunkhopesh = { M = "sun", Shape = "hook", Gem = rgb(96, 240, 255) },
	frost = { M = "ice", Gem = rgb(190, 246, 255) },
	froststeel = { M = "ice", Gem = rgb(120, 220, 255) },
	glacial = { M = "ice", Guard = "fang", Shape = "broad", Gem = rgb(150, 236, 255) },
	scythe = { M = "ice", Gem = rgb(200, 240, 255) },
	tidebreaker = { M = "sea", Gem = rgb(170, 255, 246) },
	stormfang = { M = "fang", Guard = "ice", Shape = "wave", Gem = rgb(150, 220, 255), Dark = true },
	sapphire = { M = "royal", Guard = "star", Shape = "slim", Gem = rgb(80, 130, 255) },
	queenicicle = { M = "ice", Guard = "star", Shape = "slim", Gem = rgb(230, 250, 255) },
	magma = { M = "magma", Guard = "magma", Shape = "broad", Gem = rgb(255, 214, 90), Dark = true },
	magmite = { M = "magma", Gem = rgb(255, 170, 60), Dark = true },
	obsidian = { M = "ice", Gem = rgb(255, 130, 60) },
	demon = { M = "demon", Shape = "moon", Gem = rgb(255, 220, 90), Dark = true },
	sunpiercer = { M = "sun", Guard = "star", Shape = "slim", Gem = rgb(255, 255, 236) },
	garnet = { M = "demon", Shape = "wave", Gem = rgb(255, 60, 90) },
	dragonfang = { M = "magma", Guard = "demon", Shape = "leaf", Gem = rgb(255, 226, 110), Dark = true },
	starfall = { M = "star", Shape = "hook", Gem = rgb(255, 246, 190) },
	void = { M = "void", Shape = "twin", Gem = rgb(214, 140, 255), Dark = true },
	astral = { M = "star", Guard = "void", Gem = rgb(130, 236, 255) },
	nebula = { M = "star", Guard = "star", Shape = "leaf", Gem = rgb(130, 200, 255) },
	galaxy = { M = "void", Guard = "star", Shape = "twin", Gem = rgb(120, 246, 255) },
	voiddiamond = { M = "void", Shape = "twin", Gem = rgb(140, 250, 255) },
	eclipse = { M = "void", Shape = "moon", Gem = rgb(255, 190, 90), Dark = true },
	worldender = { M = "demon", Shape = "split", Gem = rgb(255, 120, 220), Dark = true },
	heavensedge = { M = "star", Guard = "royal", Shape = "twin", Gem = rgb(120, 190, 255) },
	bogcleaver = { M = "thorn", Gem = rgb(190, 255, 110) },
	gravesteel = { M = "stone", Guard = "ice", Shape = "broad", Gem = rgb(110, 255, 190) },
	plaguescythe = { M = "demon", Guard = "thorn", Shape = "hook", Gem = rgb(190, 110, 255) },
	gravewarden = { M = "stone", Gem = rgb(120, 255, 190) },
	emeraldcurse = { M = "fang", Guard = "void", Shape = "wave", Gem = rgb(90, 255, 150), Dark = true },
	moonshadow = { M = "void", Guard = "star", Shape = "slim", Gem = rgb(230, 236, 255), Dark = true },
	witchsickle = { M = "thorn", Guard = "demon", Shape = "moon", Gem = rgb(190, 255, 90), Dark = true },
	sakurablade = { M = "petal", Shape = "slim", Gem = rgb(255, 150, 196) },
	petalsteel = { M = "petal", Guard = "royal", Shape = "broad", Gem = rgb(255, 90, 140) },
	lanternscythe = { M = "sun", Guard = "petal", Shape = "hook", Gem = rgb(255, 220, 110) },
	skyrender = { M = "star", Guard = "bolt", Shape = "split", Gem = rgb(150, 236, 255) },
	onikanabo = { M = "demon", Gem = rgb(255, 214, 84) },
	blossomruby = { M = "royal", Guard = "petal", Shape = "leaf", Gem = rgb(255, 50, 110) },
	shogunoath = { M = "petal", Guard = "demon", Shape = "wave", Gem = rgb(255, 190, 214), Dark = true },
	voltaxe = { M = "bolt", Gem = rgb(120, 220, 255) },
	voltaic = { M = "bolt", Guard = "gale", Shape = "slim", Gem = rgb(255, 240, 120) },
	tempesthammer = { M = "bolt", Gem = rgb(150, 236, 255) },
	comet = { M = "star", Guard = "ice", Shape = "leaf", Gem = rgb(255, 206, 130) },
	djinnfang = { M = "sea", Guard = "sun", Shape = "hook", Gem = rgb(255, 214, 120) },
	stormtopaz = { M = "bolt", Guard = "royal", Shape = "split", Gem = rgb(255, 190, 50) },
	roctalon = { M = "fang", Guard = "bolt", Shape = "twin", Gem = rgb(255, 236, 110), Dark = true },
	halosword = { M = "sun", Guard = "star", Shape = "leaf", Gem = rgb(255, 230, 140) },
	starward = { M = "star", Guard = "royal", Shape = "wave", Gem = rgb(255, 236, 170) },
	halosteel = { M = "royal", Guard = "sun", Shape = "broad", Gem = rgb(120, 200, 255) },
	dawnkatana = { M = "sun", Guard = "gale", Shape = "slim", Gem = rgb(255, 170, 90) },
	templarvow = { M = "royal", Gem = rgb(120, 190, 255) },
	seraphopal = { M = "star", Guard = "sun", Shape = "leaf", Gem = rgb(170, 246, 255) },
	archonedge = { M = "star", Guard = "sun", Shape = "twin", Gem = rgb(255, 224, 110) },
}

-- ===== Giấy kẻ ô =====
local function round(x: number): number
	return floor(x + 0.5)
end

local function canvas()
	local c = { Cells = {} :: { [number]: string } }
	local cells = c.Cells
	local function key(x: number, y: number): number
		return (x + 128) + (y + 128) * 256
	end
	function c.set(x: number, y: number, ink: string)
		cells[key(round(x), round(y))] = ink
	end
	function c.clear(x: number, y: number)
		cells[key(x, y)] = nil :: any
	end
	function c.get(x: number, y: number): string?
		return cells[key(x, y)]
	end
	function c.rect(x: number, y: number, w: number, h: number, ink: string)
		for i = x, x + w - 1 do
			for j = y, y + h - 1 do
				c.set(i, j, ink)
			end
		end
	end
	function c.disc(x: number, y: number, r: number, ink: string, hole: number?)
		for i = floor(-r), math.ceil(r) do
			for j = floor(-r), math.ceil(r) do
				local d = (i * i + j * j) ^ 0.5
				if d <= r + 0.2 and d > (hole or -1) then
					c.set(x + i, y + j, ink)
				end
			end
		end
	end
	-- Gai thuôn từ (x0, y0) tới (x1, y1), gốc rộng w
	function c.spike(x0: number, y0: number, x1: number, y1: number, w: number, ink: string, tip: string?)
		local dx, dy = x1 - x0, y1 - y0
		local len = max(1, (dx * dx + dy * dy) ^ 0.5)
		local nx, ny = -dy / len, dx / len
		for i = 0, len * 2 do
			local k = i / (len * 2)
			local half = (w - 1) / 2 * (1 - k)
			for s = -half, half + 0.01, 0.5 do
				c.set(x0 + dx * k + nx * s, y0 + dy * k + ny * s, if tip and k > 0.68 then tip else ink)
			end
		end
	end
	return c
end

local function mirror(fn: (number) -> ())
	fn(-1)
	fn(1)
end

-- ===== Hoạ tiết: chuôi chắn, núm chuôi, răng ở mép, đường khắc giữa lưỡi =====
local MOTIF = {}

MOTIF.plain = {
	Guard = function(c, y, w)
		c.rect(-w, y, w * 2 + 1, 2, "b")
		mirror(function(s)
			c.rect(s * w - 1, y - 1, 3, 4, "e")
		end)
		c.rect(-2, y - 1, 5, 4, "s")
		c.rect(-1, y, 3, 2, "n")
	end,
	Pommel = function(c, y)
		c.rect(-2, y, 5, 2, "b")
		c.rect(-1, y - 1, 3, 1, "e")
	end,
	Core = function(k)
		return if k < 0.72 then "c" else nil
	end,
}

MOTIF.fang = {
	Guard = function(c, y, w)
		mirror(function(s)
			c.spike(0, y, s * (w + 1), y + 5, 5, "b", "s")
			c.spike(0, y, s * (w - 2), y - 3, 3, "e")
		end)
		c.disc(0, y + 1, 2, "s")
		c.disc(0, y + 1, 1, "n")
	end,
	Pommel = function(c, y)
		c.spike(0, y + 1, 0, y - 4, 4, "b", "s")
	end,
	-- răng cưa phía sống
	Tooth = function(y, side)
		return if side < 0 then 0 else 2 - (y % 6) // 2
	end,
	Core = function(k, y)
		return if k < 0.8 and y % 6 < 4 then "n" else nil
	end,
}

MOTIF.royal = {
	Guard = function(c, y, w)
		mirror(function(s)
			for i = 1, w + 1 do
				local up = floor((i / (w + 1)) ^ 2 * 5)
				c.rect(s * i, y - 1 + up, 1, if i > w - 1 then 4 else 3, if i > w - 1 then "s" else "b")
			end
			c.set(s * (w + 1), y + 8, "n")
			c.rect(s * floor(w * 0.5), y - 2, 1, 1, "s")
		end)
		c.rect(-3, y - 2, 7, 6, "b")
		c.rect(-2, y - 1, 5, 4, "s")
		c.disc(0, y + 1, 1.5, "n")
	end,
	Pommel = function(c, y)
		c.disc(0, y, 2.3, "b")
		c.disc(0, y, 1, "n")
	end,
	Core = function(k, y)
		if k > 0.86 then
			return nil
		end
		return if y % 7 == 0 then "o" elseif y % 7 == 1 or y % 7 == 6 then "s" else "g"
	end,
	Side = function(y)
		return if y % 7 == 0 then "g" else nil
	end,
}

MOTIF.thorn = {
	Guard = function(c, y, w)
		mirror(function(s)
			for i = 0, w do
				local up = round(sin(i / w * pi * 1.2) * 2)
				c.rect(s * i, y + up, 1, 2, if i % 3 == 0 then "e" else "b")
			end
			c.spike(s * (w - 1), y + 1, s * (w + 3), y + 5, 4, "v", "V")
			c.spike(s * 3, y + 2, s * 5, y + 6, 2, "e")
			c.spike(s * (w - 2), y, s * (w + 1), y - 3, 3, "v")
		end)
		c.disc(0, y + 1, 2, "b")
		c.disc(0, y + 1, 1, "n")
	end,
	Pommel = function(c, y)
		c.rect(-1, y - 1, 3, 3, "b")
		c.spike(1, y, 4, y - 3, 3, "v", "V")
	end,
	Tooth = function(y, side)
		return if (y + (if side < 0 then 4 else 0)) % 8 == 0 then 2 elseif (y + (if side < 0 then 4 else 0)) % 8 == 1 then 1 else 0
	end,
	-- dây leo quấn quanh lưỡi
	Inlay = function(dx, y, half)
		local at = round(sin(y * 0.52) * (half - 0.5))
		return if dx == at then "v" elseif dx == at + 1 and y % 6 == 0 then "V" else nil
	end,
}

MOTIF.gale = {
	Guard = function(c, y, w)
		c.disc(0, y + 0.5, max(3.4, w * 0.62), "b")
		c.disc(0, y + 0.5, max(2.2, w * 0.36), "e")
		c.rect(-1, y, 3, 2, "s")
	end,
	Pommel = function(c, y)
		c.rect(-2, y, 4, 2, "b")
		-- tua rua
		c.rect(2, y - 1, 1, 2, "G")
		c.rect(2, y - 7, 2, 6, "G")
		c.rect(2, y - 3, 2, 1, "n")
	end,
	-- vân sóng dọc mép
	Inlay = function(dx, y, half)
		return if dx == -half + 2 + round(sin(y * 0.9) * 0.9) then "H" else nil
	end,
}

MOTIF.sun = {
	Guard = function(c, y, w)
		mirror(function(s)
			c.spike(0, y + 1, s * (w + 1), y + 1, 4, "b", "s")
			c.spike(0, y + 1, s * (w - 1), y + 6, 3, "b", "s")
			c.spike(0, y + 1, s * (w - 2), y - 3, 3, "e", "b")
		end)
		c.disc(0, y + 1, 3.4, "b")
		c.disc(0, y + 1, 2.2, "s")
		c.disc(0, y + 1, 1, "n")
	end,
	Pommel = function(c, y)
		c.disc(0, y, 2, "b")
		c.set(0, y, "n")
	end,
	Core = function(k, y)
		return if k > 0.84 then nil elseif y % 5 == 0 then "g" elseif y % 5 < 3 then "o" else nil
	end,
}

MOTIF.ice = {
	Guard = function(c, y, w)
		mirror(function(s)
			c.spike(0, y, s * (w + 1), y + 6, 5, "a", "l")
			c.spike(0, y, s * (w + 2), y + 1, 4, "b", "l")
			c.spike(0, y, s * (w - 2), y - 4, 4, "b", "a")
		end)
		c.disc(0, y + 1, 2.3, "e")
		c.disc(0, y + 1, 1.2, "n")
	end,
	Pommel = function(c, y)
		c.spike(0, y + 1, 0, y - 5, 5, "b", "l")
	end,
	-- mảng tinh thể xô lệch
	Tooth = function(y, side)
		local k = (y + (if side < 0 then 0 else 5)) % 11
		return if k < 2 then 0 elseif k < 6 then 2 else 1
	end,
	Inlay = function(dx, y, _half)
		local k = (y - dx * 2) % 11
		return if k < 2 then "H" elseif k > 8 and dx > 0 then "d" else nil
	end,
	Tip = 1.5,
}

MOTIF.magma = {
	Guard = function(c, y, w)
		mirror(function(s)
			for i = 0, w do
				local up = floor((i / w) ^ 1.6 * 6)
				c.rect(s * i, y - 1 + up, 1, max(2, 5 - i // 3), if i > w - 2 then "n" else "e")
			end
			c.spike(s * 2, y - 1, s * (w - 1), y - 5, 4, "e", "o")
		end)
		c.disc(0, y + 1, 3, "b")
		c.disc(0, y + 1, 1.6, "n")
	end,
	Pommel = function(c, y)
		c.disc(0, y, 2.3, "e")
		c.rect(-1, y, 3, 1, "n")
	end,
	Tooth = function(y, side)
		return ({ 0, 1, 1, 2, 1, 0, 0, 1 })[(y * (if side < 0 then 1 else 3)) % 8 + 1]
	end,
	-- khe nứt cháy
	Inlay = function(dx, y, _half)
		local at = round(sin(y * 0.8) * 1.3 + sin(y * 0.37) * 1.2)
		return if dx == at then "n" elseif (y % 7 == 2 and dx > at and dx < at + 4) or (y % 7 == 5 and dx < at and dx > at - 4) then "o" else nil
	end,
}

MOTIF.void = {
	Guard = function(c, y, w)
		-- trăng khuyết ôm chân lưỡi
		c.disc(0, y + 3, w - 1, "e")
		c.disc(0, y + 3, w - 2.4, "b")
		for i = -w, w do
			for j = y + 3, y + 3 + w do
				if (i * i + (j - y - 5) ^ 2) ^ 0.5 < w - 2.2 or j > y + 7 then
					c.clear(i, j)
				end
			end
		end
		mirror(function(s)
			c.spike(s * (w - 2), y + 5, s * (w - 1), y + 10, 3, "b", "n")
		end)
		c.rect(-1, y, 3, 5, "b")
		c.disc(0, y + 1, 1.6, "n")
	end,
	Pommel = function(c, y)
		c.spike(0, y + 1, 0, y - 5, 4, "e", "n")
	end,
	Tooth = function(y, side)
		return if (y + (if side < 0 then 6 else 0)) % 12 < 2 then -2 else 0
	end,
	Core = function(k, y)
		return if k > 0.9 then nil elseif y % 12 == 6 then "H" else "n"
	end,
	Float = true,
}

MOTIF.star = {
	Guard = function(c, y, w)
		mirror(function(s)
			for i = 2, w + 2 do
				local up = round(sin((i - 2) / w * pi * 0.6) * 4)
				c.rect(s * i, y + up, 1, if i < w then 2 else 1, if i > w then "n" else "b")
			end
			for i = 3, w - 1 do
				c.set(s * i, y - 1 - (w - i) // 3, "s")
			end
		end)
		-- sao bốn cánh
		c.spike(0, y + 1, 0, y + 7, 3, "s", "h")
		c.spike(0, y + 1, 0, y - 4, 3, "s")
		mirror(function(s)
			c.spike(0, y + 1, s * 5, y + 1, 3, "s", "h")
		end)
		c.disc(0, y + 1, 1.2, "n")
	end,
	Pommel = function(c, y)
		c.disc(0, y, 2.6, "b", 1.2)
		c.set(0, y, "n")
	end,
	Core = function(k, y)
		return if k > 0.9 then nil elseif y % 9 == 4 then "H" elseif y % 9 == 3 or y % 9 == 5 then "n" else "o"
	end,
	Side = function(y)
		return if y % 9 == 4 then "H" else nil
	end,
	Fade = true, Float = true,
}

MOTIF.petal = {
	Guard = function(c, y, w)
		-- hoa anh đào năm cánh ôm chân lưỡi
		mirror(function(s)
			c.disc(s * (w - 1), y + 3, 2.2, "s")
			c.disc(s * (w - 2), y - 1, 2, "s")
			c.spike(0, y + 1, s * (w - 1), y + 3, 3, "b")
			c.set(s * w, y + 5, "b")
		end)
		c.disc(0, y + 1, 2.8, "b")
		c.disc(0, y + 1, 1.8, "o")
		c.set(0, y + 1, "h")
	end,
	Pommel = function(c, y)
		c.disc(0, y, 1.6, "b")
		-- dải lụa buộc chuôi
		c.rect(2, y - 6, 1, 6, "G")
		c.rect(3, y - 8, 1, 5, "n")
	end,
	-- cánh hoa rơi dọc thân
	Inlay = function(dx, y, half)
		local at = round(sin(y * 0.36) * (half - 1))
		return if y % 7 < 2 and (dx == at or (y % 7 == 0 and dx == at + 1)) then "n" else nil
	end,
}

MOTIF.bolt = {
	Guard = function(c, y, w)
		mirror(function(s)
			c.spike(0, y, s * (w - 1), y + 2, 4, "b", "s")
			c.spike(s * (w - 2), y + 1, s * (w + 2), y + 8, 3, "b", "n")
			c.spike(s * 3, y, s * 5, y - 4, 3, "e")
		end)
		c.disc(0, y + 1, 2.4, "s")
		c.disc(0, y + 1, 1.2, "n")
	end,
	Pommel = function(c, y)
		c.spike(0, y + 1, 2, y - 3, 3, "b", "s")
		c.spike(2, y - 3, -1, y - 6, 2, "n")
	end,
	Tooth = function(y, side)
		return if (y + (if side < 0 then 5 else 0)) % 10 < 2 then 1 else 0
	end,
	-- tia chớp gấp khúc chạy giữa lưỡi
	Inlay = function(dx, y, half)
		local k = y % 8
		local at = (if k < 4 then k else 8 - k) - 2
		return if half >= 2 and dx == math.clamp(at, -half + 1, half - 1) then "n" else nil
	end,
	Float = true,
}

MOTIF.demon = {
	Guard = function(c, y, w)
		mirror(function(s)
			for i = 1, w + 2 do
				local up = floor((i / (w + 2)) ^ 1.5 * 7)
				local scallop = if i % 4 == 0 then 3 elseif i % 4 == 2 then 0 else 1
				c.rect(s * i, y + up - scallop, 1, 3 + scallop, if scallop == 3 then "s" else "b")
			end
			c.spike(s * (w + 1), y + 7, s * (w + 1), y + 12, 3, "s", "l")
		end)
		-- con mắt
		c.disc(0, y + 1, 3, "e")
		c.rect(-2, y, 5, 3, "n")
		c.rect(0, y, 1, 3, "e")
	end,
	Pommel = function(c, y)
		c.disc(0, y, 1.6, "e")
		mirror(function(s)
			c.spike(s, y, s * 3, y - 3, 2, "s")
		end)
	end,
	Tooth = function(y, _side)
		return if y % 9 < 5 then (y % 9) // 2 else 0
	end,
	Core = function(k, y)
		return if k > 0.82 then nil elseif y % 9 < 6 then "n" else "c"
	end,
}

MOTIF.sea = {
	Guard = function(c, y, w)
		mirror(function(s)
			-- sóng cuộn
			c.disc(s * (w - 1), y + 3, 3.2, "b", 1.4)
			c.clear(s * (w - 1), y + 3)
			c.spike(0, y, s * (w - 1), y, 4, "b")
			c.set(s * (w - 1), y + 3, "n")
		end)
		c.disc(0, y + 1, 2.4, "s")
		c.disc(0, y + 1, 1.2, "n")
	end,
	Pommel = function(c, y)
		-- mỏ neo
		c.rect(0, y - 4, 1, 5, "b")
		c.rect(-2, y - 4, 5, 1, "b")
		c.set(-3, y - 3, "s")
		c.set(3, y - 3, "s")
		c.disc(0, y + 1, 1.4, "s")
	end,
	Tooth = function(y, side)
		return if side > 0 then round(max(0, sin(y * 0.62)) * 2) else 0
	end,
	Inlay = function(dx, y, half)
		return if dx == round(sin(y * 0.62 + 1) * (half - 2)) then "H" else nil
	end,
}

MOTIF.stone = {
	Guard = function(c, y, w)
		c.rect(-w, y - 1, w * 2 + 1, 4, "a")
		c.rect(-w, y - 1, w * 2 + 1, 1, "d")
		mirror(function(s)
			c.rect(s * w - 1, y - 2, 3, 7, "b")
			c.set(s * floor(w / 2), y + 1, "s")
		end)
		c.rect(-2, y - 2, 5, 6, "b")
		c.disc(0, y + 1, 1.4, "n")
	end,
	Pommel = function(c, y)
		c.rect(-2, y - 1, 5, 4, "a")
		c.rect(-1, y, 3, 1, "n")
	end,
	Tooth = function(y, side)
		return if (y + (if side > 0 then 5 else 0)) % 10 < 6 then 1 else 0
	end,
	Inlay = function(_dx, y, _half)
		return if y % 10 == 6 then "d" else nil
	end,
	Core = function(k, y)
		return if k < 0.8 and y % 10 < 5 and y % 10 > 1 then "n" else nil
	end,
}

-- Biến tấu dáng lưỡi: trả về nửa bề rộng và độ cong mới
local function shaped(kind: string?, half: (number) -> number, bend: ((number) -> number)?)
	local lean = bend or function(_k)
		return 0
	end
	if kind == "leaf" then
		return function(k)
			return half(k) * (0.78 + sin(min(1, k * 1.25) * pi) ^ 2 * 0.5)
		end, lean
	elseif kind == "slim" then
		return function(k)
			return half(k) * 0.74
		end, lean
	elseif kind == "broad" then
		return function(k)
			return half(min(1, k * 0.93)) * (1.06 + k * 0.42)
		end, lean
	elseif kind == "wave" then
		return half, function(k)
			return lean(k) + sin(k * pi * 5) * 1.5 * (1 - k * 0.4)
		end
	elseif kind == "hook" then
		return function(k)
			return half(k) * (if k < 0.34 then 0.7 else 1.12)
		end, function(k)
			return if k < 0.3 then 0 else sin((k - 0.3) / 0.7 * pi * 0.86) * 5.4
		end
	end
	return half, lean
end

--[[
	Lưỡi thẳng hoặc cong từ y0 tới y1. half(k): nửa bề rộng; bend(k): độ lệch tâm; k = 0 ở chân, 1 ở mũi.
	Nửa trái sáng, nửa phải tối cho ra mặt vát; mép ngoài cùng là đường mài.
]]
local function blade(c, m, y0: number, y1: number, half: (number) -> number, bend: ((number) -> number)?, single: boolean?)
	local kind = m.Shape
	half, bend = shaped(kind, half, bend)
	for y = y0, y1 do
		local k = (y - y0) / (y1 - y0)
		local mid = if bend then round(bend(k)) else 0
		local h = half(k)
		local tooth = m.Tooth
		local solid = h > 1.6 and k > 0.06 and k < 0.9
		local left = round(h) + (if tooth and solid and not single then tooth(y - y0, -1) else 0)
		local right = round(h) + (if tooth and solid then tooth(y - y0, 1) else 0)
		left, right = max(0, left), max(0, right)
		for dx = -left, right do
			local ink
			if dx == -left then
				ink = "l"
			elseif dx == right then
				ink = if single then "d" else "h"
			elseif dx <= -1 then
				ink = "a"
			else
				ink = "d"
			end
			if m.Fade and dx ~= -left and dx ~= right and k > 0.55 then
				ink = "f"
			end
			if abs(dx) < min(left, right) or (dx == 0 and h >= 1) then
				local mark = (m.Inlay and h >= 2 and m.Inlay(dx, y - y0, floor(h))) or (m.Side and abs(dx) == 1 and h >= 2.4 and m.Side(y - y0)) or nil
				if dx == 0 and m.Core and h >= 1.8 then
					mark = m.Core(k, y - y0) or mark
				end
				ink = mark or ink
			end
			c.set(mid + dx, y, ink)
		end
		-- hai lưỡi song song kẹp luồng sáng, hoặc mũi chẻ đôi
		if kind == "twin" and k > 0.1 and k < 0.8 and h > 1.8 then
			c.set(mid, y, if (y - y0) % 7 == 0 then "a" else "o")
			c.clear(mid - 1, y)
			c.clear(mid + 1, y)
			c.set(mid - left - 1, y, "l")
			c.set(mid + right + 1, y, "h")
		elseif kind == "split" and k > 0.8 then
			for dx = -left, right do
				c.clear(mid + dx, y)
			end
			local gap = round((k - 0.8) / 0.2 * 2)
			for dx = gap, max(gap, round(h)) + 1 do
				c.set(mid - dx - 1, y, if dx > h then "l" else "a")
				c.set(mid + dx + 1, y, if dx > h then "h" else "d")
			end
		end
	end
end

-- Mảnh vỡ bay quanh lưỡi (hoạ tiết hư không, sao)
local function floats(c, m, list)
	if m.Float then
		for _, f in list do
			for dy = -f[3], f[3] do
				local w = (f[3] - abs(dy)) // 2
				c.rect(f[1] - w, f[2] + dy, w * 2 + 1, 1, if dy > 0 then "n" else "o")
			end
		end
	end
end

local function grip(c, y0: number, y1: number, wide: number?)
	local w = wide or 3
	for y = y0, y1 do
		c.rect(-(w // 2), y, w, 1, if (y - y0) % 4 == 3 then "u" else "g_")
	end
end

-- Cán dài: khoen kim loại cách đều
local function pole(c, x: number, y0: number, y1: number)
	for y = y0, y1 do
		local k = (y - y0) % 14
		c.rect(x - 1, y, 2, 1, if k == 0 or k == 2 then "s" elseif k == 1 then "o" elseif k % 5 == 4 then "P" else "p")
	end
end

local FORMS = {}

function FORMS.sword(c, m)
	local tip = m.Tip or 1
	m.Pommel(c, -8)
	grip(c, -6, 3)
	blade(c, m, 6, 35, function(k)
		return if k > 0.8 then 3.4 * ((1 - k) / 0.2) ^ (0.9 * tip) else 3.4 - k * 0.5
	end)
	m.Guard(c, 5, 7)
	floats(c, m, { { -8, 20, 3 }, { 8, 26, 3 } })
	return 0.9, 4.2
end

function FORMS.greatsword(c, m)
	local tip = m.Tip or 1
	m.Pommel(c, -11)
	grip(c, -9, 5)
	blade(c, m, 10, 47, function(k)
		if k > 0.78 then
			return 5.4 * ((1 - k) / 0.22) ^ (0.75 * tip)
		end
		return if k < 0.12 then 3 + k * 10 else 4.6 + math.sin(k * 3.4) * 0.9
	end)
	m.Guard(c, 8, 9)
	floats(c, m, { { -11, 26, 4 }, { 11, 33, 4 }, { -10, 40, 3 } })
	return 1.2, 5.7
end

function FORMS.katana(c, m)
	m.Pommel(c, -9)
	grip(c, -7, 5)
	blade(c, m, 8, 41, function(k)
		return if k > 0.86 then 2.6 * ((1 - k) / 0.14) ^ 0.8 else 2.1 + sin(k * 3) * 0.6
	end, function(k)
		return k * k * 7
	end, true)
	m.Guard(c, 6, 5)
	floats(c, m, { { -5, 26, 3 }, { 11, 28, 3 } })
	return 0.9, 5
end

-- Lưỡi rìu một bên: thắt ở cán, xoè ra mép
local function bit(c, m, side: number, y: number, reach: number, tall: number, neck: number)
	for x = 2, reach + 3 do
		local k = (x - 2) / reach
		local up = neck + (tall - neck) * k ^ 1.5
		for dy = -round(up), round(up) do
			local rim = reach + 3 - (dy / tall) ^ 2 * 3.4
			if x <= rim then
				local from = rim - x
				local jag = if m.Tooth and from < 1 then m.Tooth(dy + 40, side) else 0
				local ink = if from < 1 then "h" elseif from < 2.4 then "l" elseif dy > up * 0.35 then "a" elseif dy < -up * 0.45 then "d" else (if m.Inlay then m.Inlay(floor(x - reach / 2), dy + 40, 4) else nil) or "a"
				c.set(side * x, y + dy, ink)
				for j = 1, jag do
					c.set(side * (x + j), y + dy, "h")
				end
			end
		end
	end
	-- hàng đinh ở cổ rìu
	c.set(side * 4, y + 1, "o")
	c.set(side * 4, y - 1, "o")
end

function FORMS.axe(c, m, id)
	pole(c, 0, -9, 32)
	m.Pommel(c, -11)
	local single = id == "axe" or id == "froststeel"
	local moon = m.Shape == "moon"
	bit(c, m, -1, 22, if moon then 14 else 12, if moon then 14 else 11, 3)
	if single then
		c.spike(2, 23, 9, 25, 7, "b", "s")
		c.rect(1, 20, 3, 7, "b")
	else
		bit(c, m, 1, 22, if moon then 14 else 12, if moon then 14 else 11, 3)
	end
	c.rect(-2, 18, 4, 11, "b")
	c.rect(-1, 20, 2, 7, "e")
	c.disc(-0.5, 23, 1.6, "n")
	c.spike(-0.5, 32, -0.5, 38, 4, "a", "h")
	mirror(function(s)
		c.spike(s * 2 - 0.5, 29, s * 4 - 0.5, 33, 3, "s")
	end)
	if m.Shape == "split" then
		-- lưỡi rìu nứt vỡ, sáng ở khe
		for i = 0, 11 do
			local y = 22 + round(sin(i * 1.7) * 1.6)
			mirror(function(s)
				c.set(s * (4 + i), y, "o")
				c.set(s * (4 + i), y - 1 + i % 2, "n")
			end)
		end
	end
	return 1.8, 4.2
end

function FORMS.scythe(c, m)
	pole(c, 0, -18, 32)
	c.spike(-0.5, -17, -0.5, -23, 4, "b", "s")
	-- lưỡi hái: hai cung tròn lệch tâm, dày ở gốc, nhọn dần ra mũi
	local kind = m.Shape
	local span = if kind == "hook" then 25 else 29
	local drop = if kind == "hook" then 22 elseif kind == "moon" then 18 else 14
	local fat = if kind == "broad" then 13 elseif kind == "moon" then 14 else 11
	local function crescent(lift: number, reach: number, body: number, fall: number)
		for x = 0, reach do
			local k = x / reach
			local top = lift + sin(k * pi * 0.6) * 6 - k * k * fall
			local thick = body * (1 - k) ^ 0.62 * (0.62 + sin(min(1, k * 1.8) * pi) * 0.42)
			local low = top - max(0.6, thick)
			for y = round(low), round(top) do
				local from, over = y - low, top - y
				local ink = if from < 1 then "h" elseif from < 2.1 then "l" elseif over < 1 then "e" else (if m.Inlay then m.Inlay(round(y - (top + low) / 2), x, 2) else nil) or (if over < 2.4 then "d" else "a")
				c.set(-x, y, ink)
			end
			if m.Tooth and x > 3 and k < 0.75 then -- gai trên sống
				for j = 1, max(0, m.Tooth(x, 1)) do
					c.set(-x, round(top) + j, "e")
				end
			end
			if m.Core and x > 4 and k < 0.66 then
				local ink = m.Core(k, x)
				if ink then
					c.set(-x, round((top + low) / 2 + 0.6), ink)
				end
			end
		end
	end
	crescent(34, span, fat, drop)
	if kind == "twin" then
		crescent(22, 17, 7, 11)
	end
	c.spike(1, 33, 8, 37, 5, "b", "s")
	c.spike(1, 31, 6, 28, 4, "e", "b")
	c.rect(-2, 27, 4, 10, "b")
	c.disc(-0.5, 32, 2, "n")
	mirror(function(s)
		c.spike(s - 0.5, 26, s * 3.4 - 0.5, 22, 3, "s")
	end)
	if kind == "moon" then
		-- lưỡi phụ phía sau cho ra hình trăng khuyết
		for i = 0, 12 do
			c.rect(2 + i, 36 - round((i / 12) ^ 2 * 3) + i // 4, 1, max(1, 6 - i // 2), if i > 9 then "h" elseif i % 5 == 4 then "o" else "a")
		end
	end
	floats(c, m, { { -9, 46, 3 }, { -19, 42, 2 } })
	return 2.4, 4.2
end

function FORMS.spear(c, m)
	local tip = m.Tip or 1
	pole(c, 0, -30, 26)
	c.spike(-0.5, -29, -0.5, -35, 4, "b", "s")
	blade(c, m, 27, 46, function(k)
		return if k < 0.3 then 2 + k * 9 else 4.7 * ((1 - k) / 0.7) ^ (0.85 * tip)
	end)
	m.Guard(c, 25, 6)
	-- dải lụa buộc cổ giáo
	for i = 0, 11 do
		c.rect(2 + round(sin(i * 0.6) * 1.2) + i // 4, 21 - i, 2, 1, if i % 4 < 2 then "G" else "q")
	end
	c.rect(-2, 21, 4, 2, "s")
	floats(c, m, { { -9, 38, 3 }, { 9, 38, 3 } })
	return 3, 5.8
end

function FORMS.dagger(c, m)
	c.disc(0, -7, 2.4, "b", 1)
	grip(c, -4, 3)
	blade(c, m, 5, 25, function(k)
		return if k > 0.6 then 2.9 * ((1 - k) / 0.4) ^ 0.9 else 2.4 + k * 0.9
	end, function(k)
		return k * k * 2.4
	end)
	m.Guard(c, 4, 3)
	return 0.8, 3
end

-- Đầu trượng: mỗi hoạ tiết một kiểu giữ viên ngọc
local STAFF = {
	plain = function(c, y)
		c.disc(0, y, 6, "b", 4.2)
		c.disc(0, y, 5, "s", 4.2)
	end,
	fang = function(c, y)
		mirror(function(s)
			for i = 0, 11 do
				c.rect(s * round(2 + sin(i / 11 * pi) * 5) - 1, y - 7 + i, 2, 1, if i > 8 then "l" else "b")
			end
			c.spike(s * 6, y, s * 10, y + 3, 3, "s", "l")
		end)
	end,
	royal = function(c, y)
		c.disc(0, y, 6.4, "b", 4.6)
		for i = 0, 7 do
			local a = i / 8 * pi * 2
			c.spike(cos(a) * 6, y + sin(a) * 6, cos(a) * 9.4, y + sin(a) * 9.4, 3, "s", "h")
		end
	end,
	thorn = function(c, y)
		-- cành cây xoắn ôm ngọc
		mirror(function(s)
			for i = 0, 15 do
				local x = s * (1 + sin(i / 15 * pi * 0.86) * 6)
				c.rect(round(x) - 1, y - 8 + i, 2, 1, if i % 4 == 0 then "e" else "b")
			end
			c.spike(s * 6, y + 1, s * 10, y + 5, 4, "v", "V")
			c.spike(s * 5, y - 4, s * 9, y - 5, 4, "v", "V")
			c.spike(s * 2, y + 7, s * 4, y + 11, 3, "v", "V")
		end)
	end,
	gale = function(c, y)
		for i = 0, 30 do
			local a, r = i / 30 * pi * 2.6 + 2.2, 3.4 + i * 0.14
			c.rect(round(cos(a) * r), y + round(sin(a) * r), 2, 1, if i > 22 then "l" else "b")
		end
	end,
	sun = function(c, y)
		c.disc(0, y, 5.6, "b", 3.8)
		for i = 0, 11 do
			local a = i / 12 * pi * 2
			local r = if i % 2 == 1 then 10 else 8
			c.spike(cos(a) * 5, y + sin(a) * 5, cos(a) * r, y + sin(a) * r, if i % 2 == 1 then 3 else 2, "b", "s")
		end
	end,
	ice = function(c, y)
		for _, s in { { -7, 6, 5 }, { 7, 8, 5 }, { -9, 0, 4 }, { 9, 1, 4 }, { -3, 12, 5 }, { 4, 13, 4 } } do
			c.spike(s[1] * 0.35, y - 5, s[1], y + s[2], s[3], "a", "l")
		end
		c.rect(-4, y - 6, 9, 2, "b")
	end,
	magma = function(c, y)
		-- móng rồng
		mirror(function(s)
			for i = 0, 13 do
				c.rect(s * round(2 + sin(i / 13 * pi * 0.9) * 5) - 1, y - 7 + i, 3 - i // 6, 1, if i > 10 then "n" else "e")
			end
		end)
		c.spike(0, y - 7, 0, y - 3, 6, "e", "o")
	end,
	void = function(c, y)
		c.disc(0, y, 8, "e")
		c.disc(0, y, 7, "b")
		for i = -9, 9 do
			for j = -9, 9 do
				if (i * i + (j - 2.4) ^ 2) ^ 0.5 < 6.6 then
					c.clear(i, y + j)
				end
			end
		end
		c.spike(-8, y + 2, -7, y + 8, 3, "b", "n")
		c.spike(8, y + 2, 7, y + 8, 3, "b", "n")
	end,
	star = function(c, y)
		c.disc(0, y, 7, "b", 5.8)
		for i = 0, 3 do
			local a = i / 4 * pi * 2
			c.spike(cos(a) * 5, y + sin(a) * 5, cos(a) * 11, y + sin(a) * 11, 4, "s", "h")
		end
	end,
	demon = function(c, y)
		mirror(function(s)
			for i = 0, 14 do
				local up = floor((i / 14) ^ 0.7 * 11)
				c.rect(s * (2 + floor(sin(i / 14 * pi) * 6)), y - 6 + up, 2, 2, if i > 11 then "s" else "b")
			end
			c.spike(s * 6, y, s * 10, y - 3, 3, "s", "l")
		end)
	end,
	sea = function(c, y)
		-- đinh ba
		c.rect(-7, y - 5, 15, 2, "b")
		mirror(function(s)
			c.rect(s * 7 - (if s < 0 then 0 else 1), y - 4, 2, 9, "b")
			c.spike(s * 7, y + 4, s * 7, y + 10, 5, "a", "l")
		end)
	end,
	petal = function(c, y)
		-- năm cánh hoa quanh ngọc
		for i = 0, 4 do
			local a = i / 5 * pi * 2 + pi / 2
			c.disc(cos(a) * 7, y + sin(a) * 7, 3.4, "a")
			c.disc(cos(a) * 8, y + sin(a) * 8, 1.8, "l")
			c.set(cos(a) * 10.6, y + sin(a) * 10.6, "b")
		end
		c.disc(0, y, 5, "s", 3.8)
	end,
	bolt = function(c, y)
		-- hai tia chớp dựng hai bên, vòng đồng ở giữa
		c.disc(0, y, 5.8, "b", 4.4)
		mirror(function(s)
			c.spike(s * 5, y - 5, s * 9, y + 2, 4, "b", "s")
			c.spike(s * 9, y + 2, s * 6, y + 4, 3, "s")
			c.spike(s * 6, y + 4, s * 9, y + 12, 3, "n")
		end)
		c.spike(0, y + 5, 0, y + 11, 3, "s", "h")
	end,
	stone = function(c, y)
		c.rect(-6, y - 6, 13, 3, "a")
		mirror(function(s)
			c.rect(if s < 0 then -7 else 5, y - 6, 3, 12, "a")
			c.rect(if s < 0 then -7 else 5, y + 4, 3, 2, "b")
			c.set(s * 6, y, "n")
		end)
	end,
}

function FORMS.staff(c, m, _id, pen, ink, motif)
	pole(c, 0, -20, 23)
	c.spike(-0.5, -19, -0.5, -25, 4, "b", "s")
	c.rect(-3, 20, 6, 2, "s")
	c.rect(-2, 22, 4, 3, "b")
	local y = 33
	STAFF[motif](c, y)
	-- viên ngọc tròn trịa ở giữa
	local n, o = ink.n[1], ink.o[1]
	pen.box(-2, y - 3, -2, 5, 7, 5, n, { Material = NEON })
	pen.box(-3, y - 2, -2, 7, 5, 5, n, { Material = NEON })
	pen.box(-2, y - 2, -3, 5, 5, 7, o, { Material = NEON })
	pen.box(-2, y + 1, -4, 2, 2, 1, WHITE, { Material = NEON })
	return 2.6, 4.6
end

function FORMS.fan(c, m)
	c.rect(-1, -7, 3, 9, "g_")
	c.rect(-1, -4, 3, 1, "u")
	m.Pommel(c, -8)
	for x = -20, 20 do
		for y = 1, 22 do
			local r = (x * x + y * y) ^ 0.5
			local a = math.atan2(x, y)
			local rib = (a / 1.22 + 1) / 2 * 8
			local scallop = 18.4 + (if m.Tooth then 1.6 else 0.8) * abs(cos(rib * pi))
			if abs(a) <= 1.22 and r >= 3 and r <= scallop then
				local line = r > 6 and abs(rib - round(rib)) * r * 0.305 < 0.52
				local ink = if r > scallop - 1.2 then "h" elseif r > 15.4 then "l" elseif line then "b" elseif r > 12 and r < 13.1 then "o" elseif r < 6 then "e" elseif round(rib - 0.5) % 2 == 0 then "a" else "d"
				c.set(x, y, ink)
			end
		end
	end
	c.disc(0, 2, 2.2, "b")
	c.disc(0, 2, 1, "n")
	return 1, 2.6
end

-- Hoạ tiết 5 x 5 khắc ở hai mặt đầu búa
local RUNE = {
	stone = { "n.n.n", "nnnnn", "..n..", ".nnn.", "n...n" }, sun = { "..n..", ".nnn.", "nn.nn", ".nnn.", "..n.." }, sea = { ".nnn.", "n....", "nnnn.", "...nn", "nnnn." },
	magma = { "n...n", ".n.n.", "..n..", ".nn..", "n..nn" }, ice = { "..n..", "n.n.n", ".nnn.", "n.n.n", "..n.." },
}

function FORMS.hammer(c, _m, _id, pen, ink, motif)
	pole(c, 0, -7, 20)
	c.spike(-0.5, -6, -0.5, -12, 4, "b", "s")
	local A, B, L, D, S = ink.a, ink.b, ink.l, ink.d, ink.s
	local function box(x, y, z, w, h, d, k)
		pen.box(x, y, z, w, h, d, k[1], { Material = k[2] })
	end
	-- thân búa vát cạnh
	box(-9, 21, -5, 18, 12, 11, A)
	box(-9, 22, -6, 18, 10, 13, A)
	box(-9, 32, -4, 18, 2, 9, L)
	box(-9, 20, -4, 18, 1, 9, D)
	-- đai giữa
	box(-3, 19, -7, 6, 16, 15, B)
	box(-2, 35, -3, 4, 2, 7, S)
	for _, s in { -1, 1 } do
		local x = if s < 0 then -13 else 9
		box(x, 20, -7, 4, 14, 15, B)
		box(x + (if s < 0 then 0 else 1), 19, -5, 3, 16, 11, B)
		local f = if s < 0 then -15 else 13
		box(f, 22, -5, 2, 10, 11, S)
		box(if s < 0 then -16 else 15, 24, -3, 1, 6, 7, L)
	end
	if motif == "ice" or motif == "magma" then
		-- gai nhọn mọc trên lưng búa
		for _, g in { { -8, 5, 4 }, { -6, 3, 2 }, { 5, 6, 4 }, { 7, 3, 2 } } do
			box(g[1], 33, -1, 3, g[2], 3, D)
			box(g[1] + 1, 33 + g[2], 0, 1, g[3], 1, ink.n)
		end
	elseif motif == "sea" then
		for _, s in { -8, 5 } do
			box(s, 34, -1, 3, 3, 3, ink.o)
			box(s + 1, 37, 0, 2, 2, 1, L)
		end
	elseif motif == "sun" then
		box(-1, 36, 0, 2, 5, 1, S)
		box(-3, 37, 0, 6, 2, 1, S)
	else
		for _, s in { -8, 6 } do
			box(s, 34, -4, 2, 1, 2, B)
			box(s, 34, 3, 2, 1, 2, B)
		end
	end
	for _, z in { -8, 8 } do
		for i, row in RUNE[motif] or RUNE.stone do
			for j = 1, 5 do
				if row:sub(j, j) == "n" then
					pen.box(j - 4, 30 - i, z, 1, 1, 1, ink.n[1], { Material = NEON, Flat = true })
				end
			end
		end
	end
	return 1.9, 4.2
end

-- Cung vẽ trong mặt phẳng YZ: giơ tay ra trước thì bụng cung (-Z) quay về phía mục tiêu
function FORMS.bow(c, m)
	grip(c, -4, 4)
	-- cánh cung: ra trước, thắt lại rồi hất ngược ở đầu
	mirror(function(s)
		for i = 5, 30 do
			local k = (i - 5) / 25
			local x = -4 * sin(min(1, k * 2.4) * pi * 0.5) + k ^ 1.7 * 12 - (if k > 0.84 then (k - 0.84) * 34 else 0)
			local thick = if k < 0.24 then 6 elseif k < 0.6 then 5 elseif k < 0.84 then 4 else 3
			for t = 0, thick - 1 do
				c.set(round(x) - 1 + t - thick // 2, s * i, if k > 0.86 then "h" elseif t == 0 then "l" elseif t == thick - 1 then "d" elseif k < 0.2 then "b" else "a")
			end
			if m.Tooth and k > 0.25 and k < 0.8 then
				for j = 1, max(0, m.Tooth(i, 1)) do
					c.set(round(x) - 1 - thick // 2 - j, s * i, "h")
				end
			end
			if m.Core and k > 0.24 and k < 0.84 then
				local ink = m.Core(k, i)
				if ink then
					c.set(round(x) - 1, s * i, ink)
				end
			end
		end
		c.spike(-2, s * 6, -7, s * 10, 4, "b", "s")
		c.rect(-3, s * 7 - 1, 5, 2, "s")
	end)
	c.disc(-2, 0, 2.2, "b")
	c.disc(-3, 0, 1, "n")
	return 1, 2.4
end

-- độ dày (ô) của từng loại mực
local function inks(def, look)
	local matte = look.Matte
	local metal = if matte then nil else METAL
	local A, B = def.A, def.B
	local gem = look.Gem or Pen.light(A, 0.2)
	local core = if look.Dark then B:Lerp(rgb(20, 12, 36), 0.25) else A
	local bright = if look.Dark then A else A:Lerp(WHITE, 0.72)
	return {
		h = { bright, if look.Dark then NEON else metal, 1 }, -- đường mài
		l = { if look.Dark then A:Lerp(B, 0.25) else A:Lerp(WHITE, 0.42), metal, 1 },
		H = { A:Lerp(WHITE, 0.8), metal, 3 }, -- vân sáng trên thân
		a = { if look.Dark then core:Lerp(A, 0.14) else A, metal, 3 },
		d = { if look.Dark then core else A:Lerp(rgb(40, 24, 84), 0.3), metal, 3 },
		c = { A:Lerp(rgb(40, 24, 84), 0.5), metal, 3 },
		f = { A:Lerp(gem, 0.55), metal, 3 },
		b = { B, metal, 5 }, e = { B:Lerp(rgb(24, 14, 44), 0.45), metal, 5 }, s = { B:Lerp(rgb(255, 240, 210), 0.38), metal, 5 }, g = { B:Lerp(rgb(255, 240, 210), 0.3), metal, 3 },
		n = { gem, NEON, 5 }, o = { gem:Lerp(A, 0.35), NEON, 3 },
		p = { B:Lerp(rgb(30, 18, 44), 0.2), nil, 2 }, P = { B:Lerp(WHITE, 0.12), nil, 2 },
		["g_"] = { rgb(70, 48, 56), nil, 3 }, u = { rgb(168, 120, 84), nil, 3 },
		v = { rgb(70, 150, 74), nil, 3 }, V = { rgb(150, 222, 104), nil, 1 },
		G = { gem:Lerp(rgb(60, 30, 80), 0.2), nil, 1 }, q = { gem:Lerp(rgb(60, 30, 80), 0.45), nil, 1 },
	}
end

-- Vẽ vũ khí vào rig. Trả về hai mốc vệt sáng (stud): chân lưỡi, mũi lưỡi
function Forge.draw(r, def, form: string): (number, number)
	local look = LOOK[def.Id] or { M = "plain" }
	local m = table.clone(MOTIF[look.M])
	m.Shape = look.Shape
	if look.Guard then
		m.Guard = MOTIF[look.Guard].Guard
	end
	local c = canvas()
	local pen = Pen.new(r, Vector3.zero, nil, Forge.PX)
	local ink = inks(def, look)
	local from, to = FORMS[form](c, m, def.Id, pen, ink, look.M)
	if look.Drip and (form == "sword" or form == "greatsword" or form == "katana" or form == "dagger") then -- thạch nhỏ giọt quanh chuôi
		for i, x in { -6, -3, 4, 7 } do
			c.rect(x, 5 - i % 2 * 2, 2, 5 + i % 3, "o")
		end
	end
	-- gộp từng hàng cùng mực thành thanh ngang; Voxel gộp tiếp theo chiều dọc
	local keys = {}
	for key in c.Cells do
		table.insert(keys, key)
	end
	table.sort(keys)
	local i = 1
	while i <= #keys do
		local start = keys[i]
		local kind = c.Cells[start]
		local n = 1
		while keys[i + n] == start + n and c.Cells[start + n] == kind and (start + n) % 256 ~= 0 do
			n += 1
		end
		local x, y = start % 256 - 128, start // 256 - 128
		local tone = ink[kind]
		local depth = tone[3]
		local z = -(depth // 2)
		if form == "bow" then
			pen.box(z, y, x, depth, 1, n, tone[1], { Material = tone[2], Flat = true, Slope = "zy" })
		else
			pen.box(x, y, z, n, 1, depth, tone[1], { Material = tone[2], Flat = true, Slope = "xy" })
		end
		i += n
	end
	if form == "bow" then
		pen.box(0, -30, 5, 1, 61, 1, Color3.fromRGB(236, 244, 255), { Material = NEON, Flat = true })
	end
	return from, to
end

return Forge
