-- Vật phẩm dạng tranh pixel nổi khối, dùng trong túi đồ, cửa hàng và lúc rơi ra ngoài thế giới.
local Fish = require(script.Parent.Parent.Config.Fish)
local Items = require(script.Parent.Parent.Config.Items)
local Pen = require(script.Parent.Pen)
local Rig = require(script.Parent.Rig)

local rgb = Color3.fromRGB
local NEON, METAL = Enum.Material.Neon, Enum.Material.Metal
local PX = 0.15
local ItemModels = {}

-- Chữ dùng trong tranh: c màu chính, l sáng, k rất sáng, d tối, e rất tối, w trắng phát sáng, n phát sáng cùng màu,
-- g vàng kim, G vàng tối, R r đá, L l lá... Mỗi loại đá quý một kiểu cắt riêng.
local GEMS = {
	-- hổ phách lục giác, có con ong nhỏ bên trong
	gem_meadow = {
		".....kkkkk.....", "...kkllllllk...", "..kllllllllcc..", ".klllcccccclcd.", ".kllccccccccdd.", "kllccceyecccddd", "kllccVeeeVccddd", "llcccceyeccccdd", "llcccceyecccddd", "lccccceeecccddd", ".cccccccccccdd.", ".cddcccccccddd.", "..dddddddddde..", "...edddddddd...", ".....eeeee.....",
	},
	-- trái tim gỗ sống, mọc lá
	gem_forest = {
		".....VV........", "......vVV......", "..kkk..v.lll...", ".kwlll..lllcc..", "kwllllllllcccd.", "kllllllllccccd.", "lllllnnnlccccdd", "lllllnwnccccddd", ".llllnnncccddd.", ".cllcccccccddd.", "..cccccccdddd..", "...ccccccddd...", "....ccccddd....", ".....cdddd.....", "......ddd......", ".......e.......",
	},
	-- hồng ngọc cắt vuông, khung vàng Ai Cập
	gem_desert = {
		"...gggggggggg..", "..gGkkkkkkkkGg.", ".gGkllllllllcGg", ".gkwllllllllcdg", ".gkllccccccccdg", ".gkllcnnnnccddg", ".gkllcnwwnccddg", ".gkllcnwwnccddg", ".gkllcnnnnccddg", ".gllccccccccddg", ".glcccccccccddg", ".gcccccccccdddg", ".gGcddddddddeGg", "..gGeeeeeeeeGg.", "...gggggggggg..",
	},
	-- lam ngọc: giọt băng dài
	gem_snow = {
		".......k.......", "......kkl......", ".....kkllc.....", ".....kllcc.....", "....kwllccc....", "....kwllccd....", "...kkllccccd...", "...kwllccccd...", "..kkllllccccd..", "..kwlllccccdd..", ".kklllnncccddd.", ".kllllnncccddd.", ".llllccccccddd.", "..llccccccddd..", "...cccccdddd...", ".....dddde.....",
	},
	-- ngọc rồng: mắt có đồng tử dọc
	gem_volcano = {
		"......gggg.....", "....gglllcgg...", "..ggklllccccgg.", ".gkkllneencccdg", ".gkllnneennccdg", "gkllnnweennncdg", "gkllnnweennncdg", "gllcnnweennncdg", "gllcnnneennncdg", "glccnnneennccdg", ".glccnneencccdg", ".gcccnneenccddg", "..ggcccnnccdgg.", "....ggcccdgg...", "......gggg.....",
	},
	-- kim cương hư không: kim cương trong vòng sao
	gem_crystal = {
		".......p.......", "p.............p", "...kkkkkkkkkk..", "..kwlllkllllcc.", ".kwlllkklllcccd", "kwllllklllcccdd", "lllllkllllccccd", ".cccccwccccddd.", "..ccccwcccddd..", "...cccwccddd...", "p...ccwcddd...p", ".....cwddd.....", "......cdd......", ".......d.......", ".......p.......",
	},
	-- ngọc lục bảo bị nguyền: hình quan tài, đầu lâu sáng bên trong
	gem_swamp = {
		".....kkkkkk....", "....kkllllcc...", "...kkllllllcc..", "..kwlllllllccd.", ".kwllnnnnnllccd", ".kllnnwnwnnlccd", ".kllnwewewnlccd", "..kllnnwnnnccd.", "..kllnnnnncccd.", "...lllnwnwccd..", "...llllcccccd..", "...llcccccccd..", "....lcccccdd...", "....ccccccdd...", ".....dddddd....", "......eeee.....",
	},
	-- hồng ngọc hoa: năm cánh
	gem_sakura = {
		"......kkk......", ".....klllc.....", ".....kllcc.....", ".kkk.kllcc.lll.", "kwllkkllccllccc", "klllllnnnllcccd", "kllllnnwnncccdd", ".cllnnwwwnnccd.", "..ccnnnwnnncc..", "..kllnnnnnccd..", ".kwlllcnccccdd.", ".klllcc.dcccdd.", ".kllcc...dccdd.", "..ccc.....ddd..",
	},
	-- hoàng ngọc bão: tia chớp nhốt trong lục giác
	gem_thunder = {
		"....gggggggg...", "...gkkkkllllg..", "..gkwllllwwccg.", ".gkwllllwwccccg", ".gkllllwwncccdg", "gkllllwwncccccd", "gklllwwwwwwnccd", "gllllnnnwwnccdd", "gllcccnwwnccddd", ".glcccwwncccddg", ".gcccwwncccddgg", "..gccwncccddg..", "...gcccccddg...", "....gggggggg...",
	},
	-- mắt mèo thiên thần: giọt sáng giữa đôi cánh
	gem_sky = {
		".......p.......", "......ppp......", "p.....kkl.....p", "pp...kkllc...pp", "ppp..kwllc..ppp", ".pppkwlllccppp.", ".ppkkwnnnlccpp.", "..pkwnnwnnlcp..", "..pkwnwwwnlcp..", "...klnnwnnlc...", "...kllnnnlcc...", "....lllllcc....", ".....lcccd.....", "......ccd......", ".......g.......",
	},
	-- đá nâng cấp: khắc mũi tên lên
	stone = {
		".....kkkkkk....", "...kkllllllcc..", "..kllllllllccd.", ".kwllllnlllcccd", ".kllllnnnlcccdd", "kllllnnwnnccccd", "klllnnwwwnncccd", "klllccnwnccccdd", "lllcccnwncccddd", "llccccnwncccddd", ".lccccnnnccddd.", ".cccccccccdddd.", "..ccddddddddd..", "...eddddddde...", ".....eeeee.....",
	},
	-- lõi boss: tinh cầu nứt trong vuốt
	core = {
		"..e....d....e..", "..ed..ddd..de..", "...ddkkkkkdd...", "..ddklllllcdd..", "..dkwllnnlccd..", ".ddklnnwwnccdd.", "ddkllnwwwwncddd", "edkllnwwwnnccde", "ddllcnnwwwncddd", ".dlcccnnwnccdd.", "..dcccccnnccd..", "..ddcccccccdd..", "...ddddddddd...", "..de..ddd..ed..", "..e....d....e..",
	},
}

local FLASKS = { -- c l k d: nước thuốc; b B: nút bần; G: thuỷ tinh; w: chỗ sáng; x: hình nổi
	-- bình tròn, hình trái tim
	hppotion = {
		"......bBBb.....", "......bBBb.....", ".....GGGGGG....", "......GwwG.....", "......GwwG.....", ".....GGwwGG....", "...GGwwwwwwGG..", "..GkkllllllllG.", "..GklxxlcxxccG.", ".GkllxxxxxxccdG", ".GkllxxxxxxccdG", ".GkllcxxxxcccdG", ".GllcccxxccccdG", "..GccccccccddG.", "..GdcccccdddG..", "...GGGGGGGGG...",
	},
	-- bình vuông, đồng xu
	coin = {
		".....bBBBb.....", ".....bBBBb.....", "....ggggggg....", ".....GwwwG.....", "..GGGGwwwGGGG..", "..GwwwwwwwwwG..", "..GkkkllllllG..", "..GkllxxxcccG..", "..GklxcccxccG..", "..GklxcxcxccG..", "..GklxcxcxcdG..", "..GllxcccxcdG..", "..GlccxxxcddG..", "..GcccccccddG..", "..GddddddddeG..", "..GGGGGGGGGGG..",
	},
	-- bình cao cổ dài, ngôi sao
	xp = {
		"......bBBb.....", "......bBBb.....", ".....GGGGGG....", "......GwwG.....", "......GwwG.....", "......GwkG.....", ".....GGkkGG....", "....GkkllllG...", "...GkllxlllcG..", "...GkllxxlccG..", "..GklxxxxxxcdG.", "..GkllxxxxccdG.", "..GkllxxxxccdG.", "..GllxxccxxcdG.", "...GcccccccdG..", "....GGGGGGGG...",
	},
	-- bình nón, hai lưỡi kiếm
	damage = {
		"......bBBb.....", "......bBBb.....", ".....GGGGGG....", "......GwwG.....", "......GwwG.....", ".....GwwwwG....", ".....GkkkkG....", "....GkllllcG...", "....GkxllxcG...", "...GkllxxlccG..", "...GkllxxcccG..", "..GkllxccxccdG.", "..GkllccccccdG.", ".GllcccccccccdG", ".GccccccccdddeG", ".GGGGGGGGGGGGG.",
	},
	-- bình cỏ bốn lá
	luck = {
		"......bBBb.....", "......bBBb.....", ".....ggggggg...", "......GwwG.....", "....GGGwwGGG...", "...GwwwwwwwwG..", "..GkkkkllllllG.", ".GkllxxlxxlccdG", ".GkllxxxxxlccdG", ".GkllcxxxccccdG", ".GkllxxxxxcccdG", ".GlllxxlxxcccdG", ".GllccccxccccdG", "..GcccccccxddG.", "...GddddddddG..", "....GGGGGGGG...",
	},
}
local MEAT = {
	".......ddddd....", ".....ddmmmmmdd..", "....dmllmmmmmmd.", "...dmlwllmmmmmmd", "...dmlllmmmsmmmd", "..dmlllmmmmmmmmd", "..dmmlmmsmmmmmdd", "..dmmmmmmmmsmmd.", "..dmmsmmmmmmmdd.", "..ddmmmmmsmmdd..", "...ddmmmmmddd...", "..bbdddddddd....", ".bbbb...........", "BBbb............", "BBBb............", ".BB.............",
}
local TICKETS = {
	gearticket = {
		"kkkkkkkkkkkkkkkk", "kllllllllllllllc", "klccccccccccccdc", "klc...........d.", ".lccccxxxxccccd.", ".lcccxxxxxxcccd.", ".lccccxxxxccccd.", ".lcccccxxcccccd.", ".lccccccxxccccd.", "klccccxxxxxxccdc", "klcccxxxxxxxxcdc", "klccccccccccccdc", "kldddddddddddddc", "cccccccccccccccc",
	},
	heroticket = {
		"kkkkkkkkkkkkkkkk", "kllllllllllllllc", "klcccccxxcccccdc", "klcccccxxcccccdc", ".lccccxxxxccccd.", ".lxxxxxxxxxxxxd.", ".lcxxxxxxxxxxcd.", ".lccxxxxxxxxccd.", ".lccxxxxxxxxccd.", "klccxxxccxxxccdc", "klcxxxccccxxxcdc", "klcxxccccccxxcdc", "kldddddddddddddc", "cccccccccccccccc",
	},
}
TICKETS.gearticket[4] = "klccccccccccccdc"

-- ===== Quặng: tảng đá riêng từng vùng, dựng khối thật để xoay nhìn góc nào cũng đẹp =====
-- Tảng đá: các lớp chồng nhau, mép so le
local function rock(p, base: Color3, w: number, h: number, d: number)
	local lo, hi = Pen.dark(base, 0.3), Pen.light(base, 0.16)
	p.box(-w // 2, 0, -d // 2 + 1, w, 2, d - 2, lo)
	p.box(-w // 2 + 1, 0, -d // 2, w - 2, 3, d, lo)
	p.box(-w // 2 + 1, 2, -d // 2 + 1, w - 2, h - 3, d - 2, base)
	p.box(-w // 2 + 2, h - 1, -d // 2 + 2, w - 5, 1, d - 4, hi)
	p.box(-w // 2 + 2, 3, -d // 2, 3, 2, 1, hi, { Flat = true })
	p.box(w // 2 - 4, 2, -d // 2, 2, 1, 1, Pen.dark(base, 0.45), { Flat = true })
end
-- Tinh thể đứng: chân tối, thân, mũi sáng
local function shard(p, x: number, y: number, z: number, w: number, h: number, c: Color3, neon: boolean?)
	local flat = { Flat = true }
	local tall = math.ceil(h * 0.7)
	p.box(x, y, z, w, tall, w, c, flat)
	p.box(x, y, z, 1, tall, 1, Pen.light(c, 0.5), if neon then { Material = NEON, Flat = true } else flat)
	p.box(x + w - 1, y, z + w - 1, 1, tall, 1, Pen.dark(c, 0.3), flat)
	if w > 1 then
		p.box(x + (w - 1) // 2, y + tall, z + (w - 1) // 2, w - 1, h - tall, w - 1, Pen.light(c, 0.35), if neon then { Material = NEON, Flat = true } else flat)
	else
		p.box(x, y + tall, z, 1, h - tall, 1, Pen.light(c, 0.5), if neon then { Material = NEON, Flat = true } else flat)
	end
end

local ORES = {}
local FLATNEON = { Material = NEON, Flat = true }
local SHINE = { Material = METAL }

function ORES.ore_meadow(p, c) -- đồng: cục tròn lộ ra khỏi đá nâu, lốm đốm gỉ xanh
	rock(p, rgb(150, 116, 92), 14, 7, 11)
	for _, n in { { -5, 5, -4, 5 }, { 1, 4, -6, 4 }, { 0, 6, 0, 5 }, { -6, 2, -6, 3 } } do
		local x, y, z, s = n[1], n[2], n[3], n[4]
		p.box(x, y + 1, z, s, s - 2, s, c, SHINE)
		p.box(x + 1, y, z + 1, s - 2, s, s - 2, Pen.light(c, 0.2), SHINE)
		p.box(x + 1, y + s - 2, z - 1, 1, 1, 1, rgb(255, 236, 210), FLATNEON)
	end
	p.box(4, 3, -5, 2, 2, 1, rgb(96, 210, 170), { Flat = true })
	p.box(-2, 3, -6, 1, 1, 1, rgb(96, 210, 170), { Flat = true })
end
function ORES.ore_forest(p, c) -- ngọc bích: cột tròn nhẵn, rêu phủ
	rock(p, rgb(104, 116, 104), 14, 6, 11)
	for _, n in { { -5, -3, 3, 9 }, { -1, -1, 4, 13 }, { 3, -4, 3, 7 }, { 2, 2, 3, 10 }, { -4, 1, 3, 7 } } do
		local x, z, w, h = n[1], n[2], n[3], n[4]
		p.box(x, 3, z, w, h - 3, w, c)
		p.box(x, h, z, w, 1, w, Pen.light(c, 0.45), { Flat = true })
		p.box(x, 4, z - 1, 1, h - 5, 1, Pen.light(c, 0.5), FLATNEON)
	end
	p.box(-7, 5, -4, 3, 1, 5, rgb(104, 186, 84), { Flat = true })
	p.box(3, 5, -5, 4, 1, 2, rgb(150, 222, 104), { Flat = true })
end
function ORES.ore_desert(p, c) -- vàng nắng: khối lập phương xếp lệch
	rock(p, rgb(206, 170, 118), 14, 5, 11)
	for _, n in { { -5, 4, -3, 5 }, { 0, 4, -4, 4 }, { -2, 8, -2, 4 }, { 1, 7, 0, 5 }, { -4, 4, 2, 3 } } do
		p.box(n[1], n[2], n[3], n[4], n[4], n[4], c, SHINE)
		p.box(n[1], n[2] + n[4] - 1, n[3] - 1, n[4], 1, 1, Pen.light(c, 0.55), { Flat = true })
		p.box(n[1], n[2], n[3] - 1, 1, n[4], 1, Pen.light(c, 0.3), { Flat = true })
	end
	p.box(-1, 11, -4, 1, 1, 1, rgb(255, 255, 230), FLATNEON)
	p.box(3, 11, -1, 1, 1, 1, rgb(255, 255, 230), FLATNEON)
end
function ORES.ore_snow(p, c) -- thép băng: chùm gai băng toả ra
	rock(p, rgb(132, 152, 190), 14, 5, 11)
	p.box(-6, 4, -4, 11, 1, 8, rgb(244, 250, 255), { Flat = true })
	for _, n in { { -1, -1, 3, 14 }, { -4, -2, 3, 9 }, { 3, -2, 3, 10 }, { -3, 2, 2, 7 }, { 2, 2, 2, 8 }, { -6, 0, 2, 5 }, { 6, 0, 1, 6 }, { 0, -5, 2, 6 } } do
		shard(p, n[1], 3, n[2], n[3], n[4] - 1, c, true)
	end
end
function ORES.ore_volcano(p, c) -- magma: đá đen nứt toác, lõi cháy
	rock(p, rgb(62, 46, 58), 14, 9, 11)
	p.box(-3, 8, -3, 7, 3, 6, rgb(48, 34, 46))
	for _, n in { { -1, 2, -7, 1, 7, 1 }, { -4, 5, -6, 4, 1, 1 }, { 0, 4, -6, 5, 1, 1 }, { -5, 2, -6, 1, 4, 1 }, { 4, 5, -6, 1, 3, 1 }, { -3, 8, -5, 6, 1, 2 }, { -1, 11, -2, 3, 1, 3 } } do
		p.box(n[1], n[2], n[3], n[4], n[5], n[6], c, FLATNEON)
	end
	p.box(-2, 5, -7, 3, 2, 1, rgb(255, 226, 120), FLATNEON)
	p.box(0, 12, -1, 1, 2, 1, rgb(255, 226, 120), FLATNEON)
	p.both(6, 3, -2, 1, 2, 3, c, FLATNEON)
end
function ORES.ore_crystal(p, c) -- astral: hốc đá mở, tinh thể tím bên trong, sao bay quanh
	local shell = rgb(92, 78, 132)
	p.box(-7, 0, -3, 14, 3, 7, shell)
	p.box(-6, 0, -5, 12, 2, 2, Pen.dark(shell, 0.2))
	p.both(5, 2, -3, 3, 8, 7, shell)
	p.box(-6, 2, 2, 12, 11, 3, shell)
	p.both(4, 9, -2, 3, 3, 6, Pen.light(shell, 0.12))
	p.box(-5, 3, 1, 10, 9, 1, Pen.dark(c, 0.4), { Flat = true })
	for _, n in { { -1, -1, 3, 9 }, { -4, 0, 2, 6 }, { 3, 0, 2, 7 }, { -3, -3, 2, 4 }, { 2, -3, 2, 4 } } do
		shard(p, n[1], 3, n[2], n[3], n[4], c, true)
	end
	for _, q in { { -8, 12, -2 }, { 7, 13, -1 }, { 0, 15, 0 } } do
		p.box(q[1], q[2], q[3], 1, 1, 1, rgb(255, 255, 255), FLATNEON)
	end
end
function ORES.ore_swamp(p, c) -- thép mộ: thanh kiếm gãy và cục thép xanh cắm trong bùn
	rock(p, rgb(74, 80, 70), 14, 6, 11)
	p.box(-6, 5, -4, 11, 1, 8, rgb(96, 128, 74), { Flat = true })
	for _, n in { { -5, 4, -4, 5, 5 }, { 1, 5, -2, 5, 4 }, { -2, 5, 1, 4, 6 } } do
		p.box(n[1], n[2], n[3], n[4], n[5], 4, c, SHINE)
		p.box(n[1] + 1, n[2] + n[5] - 1, n[3] - 1, n[4] - 2, 1, 4, Pen.light(c, 0.45), SHINE)
	end
	p.box(3, 9, -3, 2, 6, 1, rgb(196, 206, 210), SHINE)
	p.box(4, 14, -3, 1, 2, 1, rgb(236, 244, 244), SHINE)
	p.box(-4, 9, -4, 1, 1, 1, rgb(190, 255, 130), FLATNEON)
	p.box(0, 11, 1, 1, 1, 1, rgb(190, 255, 130), FLATNEON)
	p.box(-7, 3, -5, 1, 2, 1, rgb(190, 255, 130), FLATNEON)
end
function ORES.ore_sakura(p, c) -- thép cánh hoa: các lá kim loại hồng xoè như hoa
	rock(p, rgb(118, 92, 108), 14, 5, 11)
	for i = 0, 4 do
		local a = i / 5 * math.pi * 2 + 0.3
		local x, z = math.floor(math.cos(a) * 4), math.floor(math.sin(a) * 4)
		p.box(x - 1, 4, z - 1, 3, 4, 3, Pen.dark(c, 0.2), SHINE)
		p.box(x - 2 + math.sign(x), 7, z - 2 + math.sign(z), 4, 2, 4, c, SHINE)
		p.box(x - 1 + math.sign(x) * 2, 9, z - 1 + math.sign(z) * 2, 2, 1, 2, Pen.light(c, 0.5), SHINE)
	end
	p.box(-2, 5, -2, 4, 6, 4, Pen.light(c, 0.2), SHINE)
	p.box(-1, 11, -1, 2, 1, 2, rgb(255, 226, 120), FLATNEON)
	p.box(-7, 5, 2, 2, 1, 1, Pen.light(c, 0.5), { Flat = true })
	p.box(5, 5, -5, 1, 1, 2, Pen.light(c, 0.5), { Flat = true })
end
function ORES.ore_thunder(p, c) -- quặng sấm: trụ sáu cạnh, tia điện nhảy giữa các đỉnh
	rock(p, rgb(86, 92, 116), 14, 5, 11)
	for _, n in { { -6, -2, 4, 9 }, { -1, -4, 4, 6 }, { 2, -1, 4, 12 }, { -3, 1, 4, 7 } } do
		p.box(n[1], 3, n[2], n[3], n[4], n[3], Pen.dark(c, 0.2), SHINE)
		p.box(n[1], 3 + n[4], n[2], n[3], 1, n[3], Pen.light(c, 0.35), SHINE)
		p.box(n[1], 4, n[2] - 1, 1, n[4] - 1, 1, c, FLATNEON)
	end
	for _, q in { { -3, 13, 0 }, { -2, 14, 0 }, { -1, 13, 0 }, { 0, 14, 0 }, { 1, 15, 0 }, { 2, 16, 0 } } do
		p.box(q[1], q[2], q[3], 1, 1, 1, rgb(255, 240, 130), FLATNEON)
	end
end
function ORES.ore_sky(p, c) -- quặng hào quang: khối vàng trắng nổi trên mây, có vòng sáng
	for _, n in { { -7, 0, -4, 8, 4, 8 }, { 0, 0, -5, 7, 5, 8 }, { -4, 2, -3, 8, 4, 8 } } do
		p.box(n[1], n[2], n[3], n[4], n[5], n[6], rgb(240, 246, 255))
	end
	p.box(-3, 6, -3, 6, 5, 6, c, SHINE)
	p.box(-2, 5, -2, 4, 8, 4, Pen.light(c, 0.35), SHINE)
	p.box(-3, 10, -4, 2, 1, 1, rgb(255, 255, 255), FLATNEON)
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		p.box(math.floor(math.cos(a) * 6), 14 + math.floor(math.cos(a) * 1.2), math.floor(math.sin(a) * 6), 1, 1, 2, rgb(255, 226, 120), FLATNEON)
	end
end
function ORES.ironore(p, c) -- sắt: thỏi thép trên đá
	rock(p, rgb(120, 116, 136), 14, 6, 11)
	for _, n in { { -6, 5, -3, 7, 3, 5 }, { 0, 4, -5, 6, 3, 4 }, { -3, 8, -1, 7, 3, 4 } } do
		p.box(n[1], n[2], n[3], n[4], n[5], n[6], c, SHINE)
		p.box(n[1] + 1, n[2] + n[5] - 1, n[3], n[4] - 2, 1, n[6], Pen.light(c, 0.4), SHINE)
	end
	p.box(-2, 10, -2, 1, 1, 1, rgb(255, 255, 255), FLATNEON)
end
function ORES.moonore(p, c) -- trăng khuyết mọc trên đá
	rock(p, rgb(84, 84, 120), 14, 5, 11)
	local moon = { "...lll...", "..llc....", ".llc.....", ".lcc.....", ".lcc.....", ".lccc...l", ".cccccccl", "..cccccd.", "...cddd.." }
	p.relief(moon, { l = { Pen.light(c, 0.6), NEON }, c = { c, NEON }, d = { Pen.dark(c, 0.3) } }, -4, 4, 0, 2)
	shard(p, 4, 3, -3, 2, 5, c, true)
	shard(p, -6, 3, -2, 2, 4, c, true)
	p.box(3, 10, 0, 1, 1, 1, rgb(255, 255, 255), FLATNEON)
end
function ORES.starore(p, c) -- ngôi sao vàng găm trên đá
	rock(p, rgb(120, 92, 110), 14, 5, 11)
	local star = { ".....l.....", ".....l.....", "....lll....", "....lwl....", "lllllwwcccc", ".lllwwwccc.", "..llwwccc..", "...lcccc...", "..llc.ccc..", "..lc...cd..", ".l.......d." }
	p.relief(star, { l = { Pen.light(c, 0.5), NEON }, c = { c, NEON }, d = { Pen.dark(c, 0.3) }, w = { rgb(255, 255, 230), NEON } }, -5, 3, 0, 2)
end

-- ===== Gỗ, đá, cá =====
local function logs(p, c, bark, ember)
	for _, n in { { -6, 0, -5 }, { 1, 0, -5 }, { -3, 5, -5 } } do
		local x, y = n[1], n[2]
		p.box(x, y + 1, -4, 6, 4, 11, bark)
		p.box(x + 1, y, -4, 4, 6, 11, Pen.light(bark, 0.12))
		p.box(x + 1, y + 1, -5, 4, 4, 1, c, { Flat = true })
		p.box(x + 2, y + 2, -6, 2, 2, 1, Pen.light(c, 0.4), { Flat = true })
		if ember then
			p.box(x + 2, y + 5, -2, 1, 1, 7, rgb(255, 176, 60), FLATNEON)
		end
	end
end
function ORES.oakwood(p, c)
	logs(p, Pen.light(c, 0.3), rgb(150, 92, 54), false)
end
function ORES.frostwood(p, c)
	logs(p, Pen.light(c, 0.3), rgb(112, 132, 174), false)
end
function ORES.emberwood(p, c)
	logs(p, c, rgb(92, 50, 66), true)
end
function ORES.spiritwood(p, c)
	logs(p, c, rgb(98, 72, 84), false)
	p.box(-2, 11, -3, 2, 1, 2, rgb(255, 190, 216), { Flat = true })
	p.box(2, 11, 1, 2, 1, 1, rgb(255, 220, 234), { Flat = true })
	p.box(-6, 6, 0, 1, 1, 2, rgb(170, 255, 200), FLATNEON)
end
function ORES.stormwood(p, c)
	logs(p, c, rgb(74, 84, 122), true)
end
local function boulders(p, c, dot: Color3?, neon: boolean?)
	rock(p, c, 14, 8, 11)
	p.box(-3, 7, -2, 7, 5, 6, Pen.light(c, 0.1))
	p.box(-2, 12, -1, 4, 1, 4, Pen.light(c, 0.35))
	if dot then
		for _, n in { { -4, 4 }, { 0, 5 }, { 3, 3 }, { -2, 2 } } do
			p.box(n[1], n[2], -6, 1, if neon then 3 else 1, 1, dot, if neon then FLATNEON else { Flat = true })
		end
	end
end
ORES.roughstone = boulders
function ORES.granite(p, c)
	boulders(p, c, Pen.dark(c, 0.5), false)
end
function ORES.obsidian(p, c)
	boulders(p, c, rgb(255, 120, 214), true)
end
function ORES.hauntstone(p, c)
	boulders(p, c, rgb(176, 255, 130), true)
end
function ORES.skystone(p, c)
	boulders(p, c, rgb(255, 224, 120), true)
end
local FISH = {
	slim = { "............", ".....bb...b.", "..aaaaaa.bb.", ".alllllaabb.", "aewaaaaaabb.", "aeaaaaaaabb.", ".abbbbba.bb.", "..aaaaa...b." },
	round = { "....bbb.....", "...aaaaa..b.", "..alllaaabb.", ".aewaabaabb.", ".aeaabbaabb.", ".abbbabaabb.", "..abbaaa.bb.", "...aaaa...b." },
	fancy = { "...bbbb..bb.", "...bbbb.bbb.", "..aaaaabbb..", ".alllbabbb..", "aewaabaabb..", "aeaaabaabbb.", ".aaaaa..bbb.", "...bbb...bb." },
	long = { "...bb.......", ".aaaaa.b....", "aewllaabb...", "aeaaaaaaa...", ".bb.aaaaaa..", "......aabaab", ".......aaabb", "..........bb" },
}

function ItemModels.rig(id: string, scale: number?)
	local item = Items.ById[id]
	local r = Rig.new(item.Name, scale)
	local pen = Pen.new(r, Vector3.zero, nil, PX)
	local c = item.Color
	local WHITE = rgb(255, 255, 255)
	local ink = {
		c = { c }, l = { Pen.light(c, 0.32) }, k = { Pen.light(c, 0.66) }, d = { Pen.dark(c, 0.26) }, e = { Pen.dark(c, 0.55) },
		w = { WHITE, NEON }, n = { Pen.light(c, 0.24), NEON }, g = { rgb(255, 206, 86), METAL, 1 }, G = { rgb(196, 138, 44), METAL, 1 },
		p = { Pen.light(c, 0.5), NEON }, v = { rgb(70, 150, 74) }, V = { if id == "gem_meadow" then WHITE else rgb(150, 222, 104) }, y = { rgb(255, 240, 150) },
	}
	if ORES[id] then
		ORES[id](pen, c)
	elseif item.Fish then
		local def = Fish.ById[id]
		pen.relief(FISH[def.Shape], { a = { def.A }, l = { Pen.light(def.A, 0.4) }, b = { def.B }, e = { rgb(30, 22, 48) }, w = { WHITE, NEON } }, -6, 2, 0, 3)
	elseif GEMS[id] then
		pen.relief(GEMS[id], ink, -7, 0, 0, 3)
	elseif FLASKS[id] then
		ink.b, ink.B, ink.G = { rgb(150, 98, 58) }, { rgb(196, 140, 88) }, { rgb(206, 226, 244) }
		ink.w, ink.x = { rgb(236, 246, 255) }, { rgb(255, 252, 240), nil, 1 }
		pen.relief(FLASKS[id], ink, -7, 0, 0, 3)
	elseif TICKETS[id] then
		pen.sprite(TICKETS[id], { c = { c, nil, 2 }, l = ink.l, k = { Pen.light(c, 0.66), nil, 2 }, d = ink.d, x = { rgb(255, 252, 236), nil, 3 } }, -8, 0, 0)
	else -- petfood
		pen.relief(MEAT, {
			m = { rgb(214, 104, 66) }, l = { rgb(246, 162, 104) }, d = { rgb(150, 62, 48) }, s = { rgb(255, 226, 150) }, w = { rgb(255, 232, 210), NEON }, b = { rgb(226, 212, 190) }, B = { rgb(255, 248, 232) },
		}, -8, 0, 0, 3)
	end
	return r:build(PX, "item/" .. id)
end

return ItemModels
