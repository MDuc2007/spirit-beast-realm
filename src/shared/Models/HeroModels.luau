--[[
	Hình nhân vật dạng pixel 3D. Mỗi nhân vật có một bộ hàm vẽ theo từng phần cơ thể (bảng Outfits).
	Cùng bộ hàm đó dùng cho hai nơi:
	  HeroModels.dress: gắn lên avatar R15 thật ở máy chủ, mỗi phần cơ thể một mảnh
	  HeroModels.rig:   mô hình trưng bày trong UI và người đứng yên trong thế giới
	Toạ độ là pixel (0,2 stud), mặt hướng -Z. Gốc của từng phần:
	  Head tâm đầu (đầu chiếm x -4..4, y -3..4, z -4..4)   Torso tâm thân trên (x -5..5, y -4..4)
	  Waist tâm hông (y -1..1), chân dài xuống tới y = -11
	  UpperArm, LowerArm, Hand: x = 0 là mép sát thân, x = 5 là mép ngoài (y -3..3, -2..3, -1..1)
	  UpperLeg, LowerLeg, Foot: x = 0 là giữa hai chân, x = 5 là mép ngoài (y -2..3, -2..3, 0..2)
	Tay chân thật dày 5 pixel, nên lớp áo sát người là z -3..3, lớp ngoài z -4..4.
]]
local Config = script.Parent.Parent.Config
local Gear = require(Config.Gear)
local Heroes = require(Config.Heroes)
local GearModels = require(script.Parent.GearModels)
local Pen = require(script.Parent.Pen)
local Rig = require(script.Parent.Rig)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local PX = Pen.PX
local GLOW, METAL = { Material = Enum.Material.Neon }, { Material = Enum.Material.Metal }
local WHITE, INK = rgb(255, 255, 255), rgb(38, 26, 48)
local GOLD, STEEL, BONE = rgb(255, 200, 72), rgb(176, 190, 214), rgb(240, 226, 196)

local HEAD = 1.15 -- đầu to hơn thân một chút cho ra dáng hoạt hình

local Look = require(script.Parent.Parent.Look)

local HeroModels = {}

-- Sáng ngả ấm, tối ngả tím xanh
local function hi(c: Color3, k: number?): Color3
	return c:Lerp(rgb(255, 246, 220), k or 0.25)
end
local function lo(c: Color3, k: number?): Color3
	return c:Lerp(rgb(36, 22, 74), k or 0.28)
end

-- ===== Bút vẽ =====
-- side -1 lật trái phải quanh x = 0. alias: đổi tên khớp vải (mô hình trưng bày gộp vải vào thân hoặc đầu)
local function brush(r, origin: Vector3, side: number, base: string?, alias: ((string) -> string)?)
	local p: any = { Side = side }
	local joint, pivot = base, nil
	-- Các hộp vẽ sau lời gọi này thuộc nhóm vải tên name, xoay quanh (x, y, z). Gọi on() để trở về thân
	function p.on(name: string?, x: number?, y: number?, z: number?)
		joint = if name then (if alias then alias(name) else name) else base
		pivot = if name and joint ~= base then (V((x or 0) * side, y or 0, z or 0) + origin) * PX else nil
	end
	-- Góc nhỏ nhất (x, y, z), kích thước (w, h, d)
	function p.box(x: number, y: number, z: number, w: number, h: number, d: number, color: Color3, look)
		if side < 0 then
			x = -x - w
		end
		r:add({
			Size = V(w, h, d) * PX, CF = CF((V(x + w / 2, y + h / 2, z + d / 2) + origin) * PX), Color = color,
			Material = look and look.Material, Flat = not (look and look.Shade), Joint = joint, Pivot = pivot, Slope = "any",
		})
	end
	function p.both(x, y, z, w, h, d, color, look)
		p.box(x, y, z, w, h, d, color, look)
		p.box(-x - w, y, z, w, h, d, color, look)
	end
	-- Bút lật sang bên s, cùng gốc
	function p.mirror(s: number)
		return brush(r, origin, s, base, alias)
	end
	-- Hai nhóm vải đối xứng, tên thêm đuôi L / R
	function p.twin(name: string, x: number, y: number, z: number, draw)
		for _, s in { -1, 1 } do
			local q = p.mirror(s)
			q.on(name .. (if s < 0 then "L" else "R"), x, y, z)
			draw(q)
		end
	end
	-- Chóp nhọn: n hộp nhỏ dần, hộp sau dời (dx, dy, dz) so với hộp trước; hộp cuối tô màu tip
	function p.spike(x, y, z, w, h, d, dx, dy, dz, n: number, color, tip, look)
		for i = 0, n - 1 do
			p.box(x + dx * i + (if dx < 0 then i else 0), y + dy * i, z + dz * i, math.max(1, w - i), h, math.max(1, d - i), if i == n - 1 then tip else color, look)
		end
	end
	-- Đĩa tròn nằm ngang, tâm (x, y, z)
	function p.disc(x: number, y: number, z: number, radius: number, h: number, color: Color3, look)
		r:add({
			Size = V(h, radius * 2, radius * 2) * PX, CF = CF((V(x * side, y + h / 2, z) + origin) * PX) * A(0, 0, math.rad(90)), Color = color,
			Shape = "Cylinder", Material = look and look.Material, Flat = true, Joint = joint, Pivot = pivot,
		})
	end
	return p
end

-- ===== Mặt =====
-- Vẽ trên lưới mịn gấp đôi (0,1 stud): 16 ô ngang, 14 ô dọc, hàng 0 là cằm. Cột của mẫu mắt đi từ phía mũi ra tai.
-- K mi, D tròng tối, I tròng, L tròng sáng, W lòng trắng, S bóng da
local EYES = {
	round = { ".KKKK", "KWDDK", ".WDDW", ".WIIW", ".WLLW", "..LL." },
	bright = { ".KKKK", "KDDDK", "WDDDW", "WIIIW", "WILIW", ".LLL." },
	sharp = { "...KK", "KKKKK", "WDDDK", "WIIIW", ".LLL." },
	lazy = { "KKKKK", "SSSSK", "KDDDK", "WIIIW", ".LLL." },
	mad = { "...KK", "KKKKK", "WWWWK", "WDIWW", "WWWWW", ".WWW." },
	glow = { "..KLL", "KLLLL", "LLWLL", "KLLK." },
	shut = { "K...K", ".KKK." },
}
-- { hàng đáy của mắt, đốm sáng: cột tính từ trái ảnh, hàng, rộng, cao }
local EYE_ROW = { round = 3, bright = 3, sharp = 4, lazy = 4, mad = 3, glow = 6, shut = 4 }
local BROWS = {
	soft = { "KKK..", "...KK" }, flat = { "KKKKK" }, stern = { "...KK", ".KKK.", "KK..." }, thick = { "..KKK", "KKKKK", "KKK.." }, high = { ".KKK.", "K...K" },
}
local MOUTHS = { -- { x, y, mẫu }: R môi, T răng, K viền
	smile = { 5, 1, { "K....K", ".KKKK." } }, grin = { 5, 0, { "KKKKKK", "KTTTTK", ".RRRR." } }, open = { 6, 0, { "KKKK", "RRRR", ".PP." } }, line = { 6, 1, { "KKKK" } },
	smirk = { 6, 1, { "....K", "KKKK." } }, small = { 7, 1, { "RR" } }, fang = { 5, 0, { "KKKKKK", ".RRRT.", "..RR.." } }, mad = { 4, 0, { "K......K", "KTKTTKTK", ".TTKTTT.", "..KKKK.." } }, frown = { 6, 1, { ".KK.", "K..K" } },
}

local faces = {} -- [mã nhân vật] = danh sách { x, y, w, h, màu, phát sáng }, dùng lại cho mọi bản sao

local function faceOf(h)
	if faces[h.Id] then
		return faces[h.Id]
	end
	local L, skin = h.Look, h.Skin
	local iris, lash = L.Eye, lo(L.Lash or L.HairColor or INK, 0.72)
	local ink = {
		K = lash, D = iris:Lerp(rgb(24, 12, 60), 0.62), I = iris, L = iris:Lerp(WHITE, 0.42), W = L.Sclera or rgb(228, 232, 246), S = skin:Lerp(rgb(150, 70, 90), 0.3),
		R = rgb(166, 52, 66), P = rgb(246, 134, 140), T = WHITE,
	}
	local grid = {} -- [hàng][cột]
	for y = 0, 13 do
		grid[y] = {}
	end
	local function stamp(rows, x0: number, y0: number, flip: boolean?, only)
		for i, row in rows do
			for c = 1, #row do
				local color = (only or ink)[row:sub(c, c)]
				local x = if flip then x0 - c + 1 else x0 + c - 1
				local line = grid[y0 + #rows - i]
				if color and line and x >= 0 and x < 16 then
					line[x] = color
				end
			end
		end
	end
	local blush = skin:Lerp(rgb(255, 92, 110), L.Blush or 0.42)
	for _, x in { 0, 13 } do
		stamp({ "BBB" }, x, 2, false, { B = blush })
	end
	local style = L.Eyes or "round"
	local rows, bottom = EYES[style], EYE_ROW[style]
	stamp(rows, 10, bottom)
	stamp(if L.Wink then EYES.shut else rows, 5, if L.Wink then bottom + 1 else bottom, true)
	-- đốm sáng cùng một phía ở hai mắt
	if style ~= "glow" and style ~= "shut" then
		local top = bottom + #rows - 1
		for _, x in (if L.Wink then { 11 } else { 2, 11 }) :: { number } do
			if style == "mad" then
				grid[bottom + 2][x - 1] = WHITE
			else
				grid[top - (if style == "lazy" or style == "sharp" then 2 else 1)][x] = WHITE
				if style ~= "lazy" and style ~= "sharp" then
					grid[top - 2][x] = WHITE
				end
			end
		end
	end
	local brow = { K = lo(L.HairColor or INK, 0.35) }
	stamp(BROWS[L.Brow or "flat"], 10, 10, false, brow)
	stamp(BROWS[L.Brow or "flat"], 5, 10, true, brow)
	if not L.Veiled then
		local m = MOUTHS[L.Mouth or "smile"]
		stamp(m[3], m[1], m[2])
	end
	for _, mark in L.Marks or {} do -- sẹo, hình vẽ mặt: { x, y, w, h, màu }
		for y = mark[2], mark[2] + mark[4] - 1 do
			for x = mark[1], mark[1] + mark[3] - 1 do
				grid[y][x] = mark[5]
			end
		end
	end
	-- gộp các ô cùng màu thành tấm
	local list = {}
	for y = 0, 13 do
		for x = 0, 15 do
			local color = grid[y][x]
			if color then
				local w, t = 1, 1
				while grid[y][x + w] == color do
					w += 1
				end
				local function full(row): boolean
					for i = x, x + w - 1 do
						if not grid[row] or grid[row][i] ~= color then
							return false
						end
					end
					return true
				end
				while full(y + t) do
					t += 1
				end
				for j = y, y + t - 1 do
					for i = x, x + w - 1 do
						grid[j][i] = nil
					end
				end
				table.insert(list, { x, y, w, t, color, style == "glow" and color == ink.L })
			end
		end
	end
	faces[h.Id] = list
	return list
end

-- Mặt của bản thường: mắt, miệng, má là hình bầu dục và nét cong, không ghép ô.
-- Mỗi nét { tâm x, tâm y, rộng, cao, màu, phát sáng?, xoay độ?, tròn?, lớp }, cùng hệ lưới 16 x 14 với bản pixel
local softs = {}
local function softFace(h)
	if softs[h.Id] then
		return softs[h.Id]
	end
	local L, skin = h.Look, h.Skin
	local iris, lash = L.Eye, lo(L.Lash or L.HairColor or INK, 0.72)
	local sclera, dark, brow = L.Sclera or rgb(246, 248, 255), iris:Lerp(rgb(24, 12, 60), 0.68), lo(L.HairColor or INK, 0.35)
	local out = {}
	local function oval(x, y, w, h2, color, layer, turn: number?, neon: boolean?)
		table.insert(out, { x, y, w, h2, color, neon == true, turn or 0, true, layer })
	end
	local function bar(x, y, w, h2, color, layer, turn: number?)
		table.insert(out, { x, y, w, h2, color, false, turn or 0, false, layer })
	end
	-- nét cong ba đoạn: bend > 0 cong lên ở hai đầu (cười)
	local function curve(x, y, w, thick, bend: number, color, layer)
		bar(x, y, w * 0.42, thick, color, layer)
		for _, s in { -1, 1 } do
			bar(x + s * w * 0.33, y + bend * 0.32, w * 0.36, thick, color, layer, s * bend * 24)
		end
	end
	local blush = skin:Lerp(rgb(255, 92, 110), (L.Blush or 0.42) * 0.8)
	oval(1.7, 2.6, 3, 1.7, blush, 1)
	oval(14.3, 2.6, 3, 1.7, blush, 1)
	local style = L.Eyes or "round"
	for _, s in { -1, 1 } do
		local x, y = 8 + s * 4.4, 5.9
		local slant = if style == "sharp" or style == "mad" then 14 elseif style == "lazy" then -6 else 4
		if style == "shut" or L.Wink and s < 0 then
			curve(x, 5.6, 4.6, 0.8, -1, lash, 6)
		elseif style == "glow" then
			oval(x, 7, 5, 2.8, iris:Lerp(WHITE, 0.3), 2, s * 16, true)
			oval(x, 7, 2.4, 1.4, WHITE, 4, s * 16, true)
		else
			local tall = if style == "sharp" or style == "lazy" then 4.6 elseif style == "mad" then 5 else 5.8
			oval(x, y, 4.9, tall, sclera, 1)
			if style == "mad" then
				oval(x, y, 1.9, 2.1, dark, 3)
			else
				oval(x - s * 0.2, y - 0.1, 3.9, tall - 0.5, iris, 2)
				oval(x - s * 0.2, y - tall * 0.24, 2.9, tall * 0.4, iris:Lerp(WHITE, 0.45), 3)
				oval(x - s * 0.2, y + 0.5, 2.1, tall * 0.5, dark, 4)
				oval(x - 0.9, y + tall * 0.24, 1.4, 1.6, WHITE, 6)
				oval(x + 0.8, y - tall * 0.2, 0.8, 0.8, WHITE, 6)
			end
			bar(x - s * 0.5, y + tall / 2 - 0.15, 3.6, 0.95, lash, 5, s * slant)
			bar(x + s * 1.9, y + tall / 2 - 0.65 + (if slant > 8 then 0.9 else 0), 2, 0.95, lash, 5, s * (slant - 34))
		end
		local tilt = ({ soft = -12, flat = 0, stern = 20, thick = 8, high = -6 } :: any)[L.Brow or "flat"] or 0
		bar(x, if L.Brow == "high" then 10.9 else 10.3, 4.4, if L.Brow == "thick" then 1.5 else 0.85, brow, 6, s * tilt)
	end
	if not L.Veiled then
		local lip, red = lash, rgb(166, 52, 66)
		local m = L.Mouth or "smile"
		if m == "smile" then
			curve(8, 1.5, 4.6, 0.7, 1, lip, 3)
		elseif m == "frown" then
			curve(8, 1.8, 3.6, 0.7, -1, lip, 3)
		elseif m == "line" or m == "small" then
			bar(8, 1.6, if m == "small" then 1.8 else 3.6, 0.7, if m == "small" then red else lip, 3)
		elseif m == "smirk" then
			bar(8, 1.7, 3.8, 0.7, lip, 3, 12)
		else -- miệng mở: grin, open, fang, mad
			local w = if m == "mad" then 7 elseif m == "open" then 3.8 else 5.6
			oval(8, 1.6, w, 3, lip, 2)
			oval(8, 1.1, w * 0.7, 1.7, rgb(236, 104, 116), 3)
			if m ~= "open" then
				bar(8, 2.4, w * 0.72, 0.75, WHITE, 4)
			end
		end
	end
	for _, mark in L.Marks or {} do
		bar(mark[1] + mark[3] / 2, mark[2] + mark[4] / 2, mark[3], mark[4], mark[5], 5)
	end
	softs[h.Id] = out
	return out
end

-- Dán mặt lên đầu đã dựng xong
local function putFace(r, h)
	local s, joint = r.Scale, r.Joints.Head
	local soft = not Look.Pixel
	for _, q in (if soft then softFace(h) else faceOf(h)) :: { any } do
		local part = Instance.new("Part")
		part.Name = "Face"
		part.Size = V(q[3] * 0.5, q[4] * 0.5, if soft then 0.3 else 0.5) * PX * s
		if soft and q[8] then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end
		part.Color = q[5]
		part.Material = if q[6] then Enum.Material.Neon else Enum.Material.SmoothPlastic
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Massless = true
		part.CastShadow = false
		local cf = if soft
			then CF(V(-4 + q[1] * 0.5, -3 + q[2] * 0.5, -4.02 - q[9] * 0.045) * PX * s) * A(0, 0, math.rad(q[7]))
			else CF(V(-4 + (q[1] + q[3] / 2) * 0.5, -3 + (q[2] + q[4] / 2) * 0.5, -4.12) * PX * s)
		part.CFrame = r.Root.CFrame * cf
		local weld = Instance.new("Weld")
		weld.Part0 = r.Root
		weld.Part1 = part
		weld.C0 = cf
		weld.Parent = part
		part.Parent = r.Model
		if joint then
			table.insert(joint.Welds, { Weld = weld, Local = joint.Pivot:Inverse() * cf })
		end
	end
end

-- ===== Trang phục từng nhân vật =====
local Outfits: any = {}

-- Tóc mái: mỗi lọn { x, rộng, đáy } rủ từ y = top xuống, nằm ở lớp z
local function bangs(p, top: number, z: number, list, c: Color3)
	for _, q in list do
		p.box(q[1], q[3], z, q[2], top - q[3], 1, c)
	end
end
-- Vỏ tóc: đỉnh, gáy (dài xuống y = nape), hai bên thái dương
local function skull(p, c: Color3, nape: number)
	p.box(-5, 3, -4, 10, 3, 8, c)
	p.box(-4, 6, -3, 8, 1, 6, c)
	p.box(-5, nape, 2, 10, 5 - nape, 3, c)
	p.both(4, 0, -3, 1, 3, 5, c)
end
-- Tóc xoã: mỗi lọn { x, rộng, đáy, dày thêm ra sau, màu? }, so le dài ngắn cho khỏi thành tấm phẳng
local function strands(p, top: number, z: number, d: number, list, c: Color3)
	for _, q in list do
		p.box(q[1], q[3], z, q[2], top - q[3], d + q[4], q[5] or c)
	end
end
-- Giày ủng có mũi và đế
local function boot(p, c: Color3, toe: Color3?)
	p.box(1, 1, -5, 5, 1, 8, toe or c)
	p.box(1, 0, -5, 5, 1, 8, lo(c, 0.55))
end

Outfits.novice = {
	Head = function(p, h)
		local c, tip = h.Look.HairColor, h.Look.HairTip
		skull(p, c, -2)
		-- mái ba tầng, lọn giữa rủ xuống sống mũi
		p.box(-5, 3, -5, 10, 3, 1, c)
		bangs(p, 4, -5, { { -5, 1, -1 }, { -4, 1, 1 }, { 2, 2, 2 }, { 4, 1, -2 } }, c)
		bangs(p, 5, -6, { { -4, 2, 2 }, { -2, 2, 1 }, { 0, 2, 3 }, { 2, 2, 3 } }, c)
		p.box(-2, 0, -6, 1, 1, 1, tip)
		p.box(-4, 1, -6, 1, 1, 1, tip)
		p.box(3, 2, -6, 1, 1, 1, tip)
		p.box(-3, 5, -6, 4, 1, 1, tip)
		-- tóc dựng, ngả ra sau
		p.spike(-6, 4, -2, 3, 2, 4, -1, 2, 1, 3, c, tip)
		p.spike(-3, 6, -4, 4, 2, 4, 0, 2, 1, 3, c, tip)
		p.spike(2, 5, -3, 4, 2, 4, 1, 2, 1, 3, c, tip)
		p.spike(-2, 6, 1, 4, 2, 4, 0, 1, 2, 3, c, tip)
		p.spike(-5, 2, 3, 3, 2, 3, -1, 1, 1, 2, c, tip)
		p.spike(2, 1, 3, 3, 3, 3, 1, 1, 1, 2, c, tip)
		p.box(5, 1, -1, 1, 3, 4, c)
		strands(p, 1, 3, 2, { { -4, 2, -4, 0 }, { -2, 3, -3, 1 }, { 1, 1, -4, 0, lo(c) }, { 2, 2, -3, 0 } }, c)
	end,
	Torso = function(p, h)
		local L = h.Look
		local c, red = L.Main, L.Scarf
		p.box(-5, -4, -3, 10, 8, 6, L.Sub)
		p.box(-1, -4, -3, 2, 5, 1, lo(L.Sub, 0.14))
		-- áo khoác ngắn hở ngực
		p.both(2, -2, -4, 3, 6, 2, c)
		p.both(2, -3, -4, 3, 1, 2, L.Trim)
		p.both(2, -2, -4, 1, 4, 1, hi(c, 0.35))
		p.box(3, -1, -5, 2, 2, 1, lo(c))
		p.box(-5, -2, 2, 10, 6, 2, c)
		p.box(-5, -3, 2, 10, 1, 2, L.Trim)
		p.box(-1, -2, 4, 2, 5, 1, L.Trim)
		p.box(-3, 0, 4, 6, 2, 1, L.Trim)
		-- khăn quàng, đuôi bay sau lưng
		p.box(-4, 2, -5, 8, 2, 3, red)
		p.both(3, 2, -4, 2, 3, 8, red)
		p.box(-4, 3, 2, 8, 3, 3, red)
		p.box(-4, 2, -5, 5, 1, 1, lo(red))
		p.box(1, 1, -6, 3, 3, 2, hi(red, 0.18))
		p.box(2, -1, -6, 2, 2, 1, red)
		p.on("Scarf", -3, 4, 4)
		p.box(-5, -2, 5, 3, 7, 1, red)
		p.box(-2, 0, 5, 2, 4, 1, lo(red))
		p.on("Scarf2", -3, -2, 5)
		p.box(-5, -6, 5, 3, 4, 1, lo(red, 0.14))
		p.box(-5, -7, 5, 1, 1, 1, lo(red, 0.14))
		p.box(-3, -7, 5, 1, 1, 1, lo(red, 0.14))
		p.on()
	end,
	Waist = function(p, h)
		local L = h.Look
		p.box(-5, -1, -4, 10, 2, 8, L.Leather)
		p.box(-1, -1, -5, 2, 2, 1, GOLD, METAL)
		p.box(2, -3, -5, 3, 3, 2, hi(L.Leather, 0.2))
		p.box(2, -1, -5, 3, 1, 2, lo(L.Leather))
		p.twin("Tail", 3, -1, 3, function(q)
			q.box(0, -5, 4, 5, 5, 1, L.Main)
			q.box(1, -6, 4, 5, 1, 1, L.Trim)
		end)
	end,
	UpperArm = function(p, h, side)
		local L = h.Look
		p.box(0, -1, -3, 6, 4, 6, L.Main)
		p.box(0, -2, -3, 6, 1, 6, L.Trim)
		if side < 0 then -- giáp vai một bên
			p.box(0, 1, -4, 7, 2, 8, STEEL, METAL)
			p.box(0, 3, -3, 6, 2, 6, hi(STEEL, 0.4), METAL)
			p.box(1, 0, -4, 7, 1, 8, GOLD, METAL)
			p.box(6, 3, -1, 1, 1, 2, GOLD, METAL)
		end
	end,
	LowerArm = function(p, h)
		local L = h.Look
		p.box(0, -2, -3, 5, 2, 6, L.Leather)
		p.box(0, 0, -3, 6, 1, 6, hi(L.Leather, 0.24))
		p.box(4, -2, -2, 2, 2, 4, lo(L.Leather))
	end,
	Hand = function(p, h)
		p.box(0, 0, -3, 5, 1, 6, h.Look.Leather)
		p.box(0, -1, -3, 5, 1, 6, h.Skin)
	end,
	UpperLeg = function(p, h, side)
		p.box(1, -2, -3, 4, 5, 6, h.Look.Cloth)
		if side < 0 then
			p.box(1, -3, -4, 4, 3, 2, STEEL, METAL)
			p.box(2, -2, -5, 2, 1, 1, GOLD, METAL)
		end
	end,
	LowerLeg = function(p, h)
		local c = h.Look.Leather
		p.box(1, -2, -3, 5, 4, 6, c)
		p.box(1, 2, -4, 5, 1, 8, hi(c, 0.28))
		p.box(1, -1, -4, 5, 1, 1, lo(c))
		p.box(1, 1, -4, 5, 1, 1, lo(c))
	end,
	Foot = function(p, h)
		boot(p, h.Look.Leather)
	end,
}

Outfits.archer = {
	Head = function(p, h)
		local L = h.Look
		local c, tip, felt = L.HairColor, L.HairTip, L.Main
		-- tóc rối thò dưới mũ, bím nhỏ một bên
		p.box(-5, -1, 2, 10, 6, 3, c)
		p.both(4, 0, -3, 1, 4, 5, c)
		p.box(-5, 3, -5, 10, 2, 1, c)
		bangs(p, 4, -5, { { -5, 1, -2 }, { -4, 2, 1 }, { 3, 2, 0 }, { 1, 1, 2 } }, c)
		bangs(p, 5, -6, { { -3, 2, 2 }, { -1, 2, 1 }, { 1, 1, 3 }, { 2, 2, 2 } }, c)
		p.box(-1, 0, -6, 1, 1, 1, tip)
		p.box(4, -1, -5, 1, 1, 1, tip)
		-- gáy bù xù, lọn vểnh
		strands(p, 3, 4, 2, { { -5, 2, -3, 0 }, { -3, 2, -4, 1 }, { -1, 1, -2, 0, tip }, { 0, 3, -5, 1 }, { 3, 2, -3, 0 } }, c)
		p.box(-3, -5, 5, 2, 1, 2, tip)
		p.box(0, -6, 5, 2, 1, 2, tip)
		p.spike(4, -1, 1, 3, 2, 3, 1, -1, 0, 2, c, tip)
		p.spike(-7, 0, 1, 3, 2, 3, 0, -1, 0, 2, c, tip)
		p.box(-6, -4, -3, 2, 5, 2, c)
		p.box(-6, -5, -3, 2, 1, 2, L.Plume)
		p.box(-6, -7, -3, 2, 2, 2, tip)
		-- mũ dạ nhọn mũi, vành hất hai bên
		local dim = lo(felt, 0.35)
		p.box(-6, 5, -5, 12, 1, 10, dim)
		p.box(-4, 5, -7, 8, 1, 2, dim)
		p.box(-2, 5, -9, 4, 1, 2, dim)
		p.both(6, 6, -4, 1, 1, 9, dim)
		p.box(-5, 6, 4, 10, 1, 2, dim)
		p.box(-5, 6, -5, 10, 1, 9, L.Leather)
		p.box(-5, 7, -4, 10, 2, 8, felt)
		p.box(-4, 9, -2, 8, 1, 6, hi(felt, 0.16))
		p.box(-3, 10, 1, 6, 1, 4, hi(felt, 0.28))
		p.box(-1, 6, -6, 2, 1, 1, GOLD, METAL)
		-- lông chim dài
		local red = L.Plume
		p.box(5, 6, -3, 1, 3, 2, red)
		p.box(5, 8, -2, 2, 3, 3, red)
		p.box(6, 10, 0, 1, 3, 4, hi(red, 0.2))
		p.box(6, 11, 4, 1, 2, 3, hi(red, 0.2))
		p.box(6, 11, 6, 1, 1, 3, WHITE)
	end,
	Torso = function(p, h, _, wings)
		local L = h.Look
		local c, tan = L.Main, L.Leather
		p.box(-5, -4, -3, 10, 8, 6, c)
		p.box(-2, 0, -3, 4, 4, 1, L.Sub)
		p.box(-1, 1, -4, 1, 1, 1, tan)
		p.box(0, 2, -4, 1, 1, 1, tan)
		p.box(0, 0, -4, 1, 1, 1, tan)
		-- vạt áo da hai bên, viền sáng
		p.both(2, -4, -4, 3, 6, 1, lo(c, 0.2))
		p.both(2, -4, -4, 1, 6, 1, L.Trim)
		-- mũ trùm hạ xuống vai
		p.both(3, 2, -4, 2, 2, 8, lo(c, 0.35))
		p.box(-5, 2, 2, 10, 3, 3, lo(c, 0.35))
		p.box(-3, -1, 4, 6, 4, 1, lo(c, 0.35))
		-- dây đeo ống tên chéo ngực
		p.box(3, 1, -5, 2, 2, 1, tan)
		p.box(1, -1, -5, 2, 2, 1, tan)
		p.box(-1, -3, -5, 2, 2, 1, tan)
		p.box(0, -2, -6, 2, 2, 1, GOLD, METAL)
		if not wings then
			p.box(-2, -5, 5, 4, 4, 3, tan)
			p.box(-4, -1, 5, 4, 4, 3, tan)
			p.box(-6, 3, 5, 4, 2, 3, hi(tan, 0.24))
			p.box(-2, -5, 5, 4, 1, 3, GOLD, METAL)
			for i, x in { -8, -6, -5 } do
				p.box(x, 5, 5 + i % 2, 1, 3, 1, BONE)
				p.box(x, 7 + i % 2, 5 + i % 2, 1, 2, 2, if i == 2 then WHITE else L.Plume)
			end
		end
	end,
	Waist = function(p, h)
		local L = h.Look
		p.box(-5, -1, -4, 10, 2, 8, lo(L.Leather))
		p.box(-2, -1, -5, 3, 2, 1, GOLD, METAL)
		p.box(-5, -4, -5, 3, 4, 2, hi(L.Leather, 0.16))
		p.box(-5, -1, -6, 3, 1, 1, L.Leather)
		p.twin("Tail", 3, -1, 3, function(q)
			q.box(0, -5, 4, 5, 5, 1, lo(L.Main, 0.2))
			q.box(0, -5, 5, 1, 5, 1, L.Trim)
			q.box(1, -7, 4, 3, 2, 1, L.Trim)
		end)
	end,
	UpperArm = function(p, h, side)
		local L = h.Look
		p.box(0, -3, -3, 6, 5, 6, L.Sub)
		p.box(0, -3, -3, 6, 1, 6, lo(L.Sub, 0.2))
		p.box(0, 2, -4, 6, 2, 8, L.Main)
		p.box(1, 1, -4, 6, 1, 8, if side > 0 then L.Trim else L.Leather)
	end,
	LowerArm = function(p, h, side)
		local L = h.Look
		p.box(0, -2, -3, 6, 4, 6, L.Leather)
		p.box(0, 1, -3, 6, 1, 6, L.Trim)
		if side < 0 then -- tay cầm cung có miếng che
			p.box(5, -2, -2, 2, 5, 4, hi(L.Leather, 0.24))
			p.box(6, -1, -1, 1, 3, 2, GOLD, METAL)
		end
	end,
	Hand = function(p, h)
		p.box(0, -1, -3, 5, 2, 6, h.Skin)
		p.box(0, 0, -3, 5, 1, 6, h.Look.Leather)
	end,
	UpperLeg = function(p, h)
		local L = h.Look
		p.box(0, -1, -4, 6, 4, 8, L.Main)
		p.box(2, -2, -4, 4, 1, 8, L.Trim)
		p.box(1, -3, -3, 4, 1, 6, lo(L.Leather, 0.4))
	end,
	LowerLeg = function(p, h)
		local c = h.Look.Leather
		p.box(1, -2, -3, 5, 5, 6, c)
		p.box(1, 1, -4, 5, 2, 8, hi(c, 0.24))
		p.box(1, -1, -4, 5, 1, 1, h.Look.Trim)
	end,
	Foot = function(p, h)
		boot(p, h.Look.Leather)
	end,
}

Outfits.wizard = {
	Head = function(p, h)
		local L = h.Look
		local c, tip, felt = L.HairColor, L.HairTip, L.HatColor
		-- tóc ngang vai cụp vào, hai lọn dài trước tai
		p.box(-5, -1, 2, 10, 5, 3, c)
		strands(p, 3, 3, 2, { { -6, 3, -5, 0 }, { -3, 2, -6, 1 }, { -1, 1, -4, 0, tip }, { 0, 3, -6, 1 }, { 3, 3, -5, 0 } }, c)
		p.both(4, -6, 2, 2, 2, 3, tip)
		p.both(4, -2, -3, 1, 6, 5, c)
		p.both(4, -5, -5, 2, 8, 3, c)
		p.both(4, -6, -5, 2, 1, 3, tip)
		p.box(-4, 2, -5, 8, 3, 1, c)
		bangs(p, 4, -6, { { -4, 2, 1 }, { -2, 2, 2 }, { 0, 1, 1 }, { 1, 2, 2 }, { 3, 1, 1 } }, c)
		p.box(-3, 3, -6, 5, 1, 1, tip)
		-- mũ phù thuỷ vành rộng, chóp gập sang bên, treo ngôi sao
		p.box(-8, 4, -5, 16, 1, 10, felt)
		p.box(-5, 4, -8, 10, 1, 16, felt)
		p.box(-7, 4, -7, 14, 1, 14, felt)
		p.both(8, 5, -3, 1, 1, 6, hi(felt, 0.2))
		p.box(-5, 5, -5, 10, 2, 10, L.Trim, METAL)
		p.box(-4, 7, -4, 8, 2, 8, felt)
		p.box(-3, 9, -3, 7, 1, 6, hi(felt, 0.12))
		p.box(-1, 10, -2, 6, 2, 4, hi(felt, 0.12))
		p.box(4, 9, -1, 4, 2, 3, hi(felt, 0.24))
		p.box(7, 7, -1, 2, 2, 2, hi(felt, 0.24))
		p.box(7, 4, -1, 2, 3, 2, L.Star, GLOW)
		p.box(6, 5, -1, 4, 1, 2, L.Star, GLOW)
		-- sao lớn trước mũ, vầng trăng sau mũ
		p.box(-1, 5, -6, 2, 4, 1, L.Star)
		p.box(-2, 6, -6, 4, 2, 1, L.Star)
		p.box(-1, 6, -7, 2, 2, 1, L.Gem, GLOW)
		p.box(-3, 9, -4, 1, 1, 1, L.Star)
		p.box(-2, 7, 4, 1, 3, 1, L.Star)
		p.box(-1, 6, 5, 3, 1, 1, L.Star)
		p.box(-1, 9, 3, 2, 1, 1, L.Star)
	end,
	Torso = function(p, h, _, wings)
		local L = h.Look
		local c, night = L.Main, L.Sub
		p.box(-5, -4, -3, 10, 8, 6, c)
		p.box(-2, -4, -4, 4, 6, 1, night)
		p.both(2, -4, -4, 1, 6, 1, L.Trim)
		p.box(0, -1, -5, 1, 1, 1, L.Star)
		p.box(-1, -3, -5, 1, 1, 1, L.Star)
		-- áo choàng vai, cài sao
		p.box(-5, 1, -4, 10, 3, 8, night)
		p.box(-5, 1, -4, 10, 1, 8, L.Trim)
		p.box(-2, 1, -5, 4, 2, 1, L.Star)
		p.box(-1, 1, -6, 2, 2, 1, L.Gem, GLOW)
		p.both(3, 4, -4, 2, 1, 7, night)
		p.box(-5, 4, 2, 10, 2, 2, night)
		if not wings then
			p.on("Cape", 0, 3, 4)
			p.box(-5, -4, 4, 10, 7, 1, c)
			p.box(-3, -1, 5, 1, 1, 1, L.Star)
			p.box(2, 1, 5, 1, 1, 1, L.Star)
			p.on("Cape2", 0, -4, 5)
			p.box(-6, -11, 5, 12, 7, 1, night)
			p.box(-7, -12, 5, 14, 1, 1, L.Trim)
			-- trăng khuyết và sao
			p.box(-3, -9, 6, 2, 4, 1, L.Star)
			p.box(-2, -10, 6, 4, 1, 1, L.Star)
			p.box(-2, -5, 6, 4, 1, 1, L.Star)
			p.box(3, -7, 6, 1, 1, 1, WHITE)
			p.box(-5, -5, 6, 1, 1, 1, WHITE)
			p.on()
		end
	end,
	Waist = function(p, h)
		local L = h.Look
		p.box(-5, -1, -4, 10, 2, 8, L.Trim, METAL)
		-- sách phép đeo hông
		p.box(3, -5, -8, 3, 5, 3, WHITE)
		p.box(3, -5, -9, 4, 5, 1, L.Book)
		p.box(3, -5, -6, 4, 5, 1, L.Book)
		p.box(4, -4, -10, 2, 3, 1, L.Star)
		p.box(6, -5, -9, 1, 5, 4, lo(L.Book))
		p.on("Front", 0, -1, -5)
		p.box(-2, -8, -6, 4, 7, 1, L.Sub)
		p.box(-2, -9, -6, 4, 1, 1, L.Trim)
		p.box(-1, -4, -7, 1, 1, 1, L.Star)
		p.box(0, -6, -7, 1, 1, 1, L.Star)
		p.on()
	end,
	UpperArm = function(p, h)
		local L = h.Look
		p.box(0, -3, -3, 6, 4, 6, L.Main)
		p.box(0, 1, -4, 6, 3, 8, L.Sub)
		p.box(0, 1, -4, 7, 1, 8, L.Trim)
	end,
	LowerArm = function(p, h)
		local L = h.Look
		p.box(0, 1, -3, 6, 2, 6, L.Main)
		p.box(0, -1, -4, 7, 2, 9, L.Main)
		p.box(0, -2, -4, 7, 1, 10, L.Trim)
	end,
	Hand = function(p, h)
		p.box(0, -1, -3, 5, 2, 6, h.Skin)
	end,
	UpperLeg = function(p, h)
		p.box(0, -2, -4, 6, 5, 8, h.Look.Main)
	end,
	LowerLeg = function(p, h)
		local L = h.Look
		p.box(0, -1, -5, 7, 4, 10, L.Main)
		p.box(0, -2, -5, 7, 1, 10, L.Trim)
		p.box(5, 1, -6, 1, 1, 1, L.Star)
		p.box(3, 0, -6, 1, 1, 1, L.Star)
		p.box(1, -3, -3, 4, 1, 6, L.Sub)
	end,
	Foot = function(p, h)
		local L = h.Look
		p.box(1, 0, -6, 4, 2, 9, L.Sub)
		p.box(1, 1, -8, 3, 2, 3, L.Trim)
	end,
}


Outfits.ronin = {
	Head = function(p, h)
		local L = h.Look
		local c, tip, straw = L.HairColor, L.HairTip, L.Straw
		p.box(-5, -1, 2, 10, 5, 3, c)
		strands(p, 2, 4, 1, { { -5, 2, -3, 0 }, { 3, 2, -3, 0 }, { -3, 1, -2, 1 }, { 2, 1, -2, 1 } }, c)
		p.both(4, -3, -4, 1, 7, 6, c)
		p.box(-5, 2, -5, 10, 2, 1, c)
		bangs(p, 4, -5, { { -5, 1, -4 }, { 4, 1, -3 }, { -4, 1, 0 } }, c)
		bangs(p, 4, -6, { { -3, 2, 1 }, { -1, 1, -1 }, { 0, 1, 2 }, { 1, 2, 1 }, { 3, 1, 2 } }, c)
		p.box(-1, 2, -7, 1, 2, 1, tip)
		-- nón kasa rộng vành, quai đỏ
		p.box(-8, 4, -4, 16, 1, 8, lo(straw, 0.2))
		p.box(-4, 4, -8, 8, 1, 16, lo(straw, 0.2))
		p.box(-6, 4, -6, 12, 1, 12, lo(straw, 0.2))
		p.box(-6, 5, -4, 12, 1, 8, straw)
		p.box(-4, 5, -6, 8, 1, 12, straw)
		p.box(-4, 6, -4, 8, 1, 8, hi(straw, 0.2))
		p.box(-2, 7, -2, 4, 1, 4, straw)
		p.box(-1, 8, -1, 2, 1, 2, L.Cord)
		p.both(5, -2, -1, 1, 6, 1, L.Cord)
		-- tóc đuôi ngựa dài
		p.box(-1, 0, 5, 3, 2, 2, L.Cord)
		p.on("Hair", 0, 1, 6)
		p.box(-2, -5, 6, 4, 6, 3, c)
		p.box(0, -4, 9, 2, 4, 1, tip)
		p.on("Hair2", 0, -5, 7)
		p.box(-1, -11, 6, 3, 6, 3, c)
		p.box(0, -13, 7, 2, 2, 2, tip)
		p.on()
		-- cọng cỏ ngậm ở miệng
		p.box(1, -3, -6, 1, 1, 2, L.Straw)
		p.box(2, -3, -7, 3, 1, 1, L.Straw)
		p.box(4, -2, -7, 2, 1, 1, h.A)
	end,
	Torso = function(p, h)
		local L = h.Look
		local c, dim = L.Main, L.Sub
		p.box(-5, -4, -3, 10, 8, 6, dim)
		-- ngực quấn băng, cổ áo chéo
		p.box(-3, -4, -3, 6, 6, 1, L.Wrap)
		p.box(-3, -2, -3, 6, 1, 1, lo(L.Wrap, 0.18))
		p.box(-3, 0, -3, 6, 1, 1, lo(L.Wrap, 0.18))
		p.box(-2, 2, -3, 4, 2, 1, h.Skin)
		p.both(2, 1, -4, 1, 3, 1, L.Wrap)
		-- haori hở, viền sáng
		p.both(3, -4, -4, 2, 8, 2, c)
		p.both(2, -4, -4, 1, 5, 1, h.A)
		p.box(-5, -4, 2, 10, 8, 2, c)
		p.both(3, 4, -3, 2, 1, 6, c)
		p.box(-4, 4, 2, 8, 1, 2, h.A)
		-- gia huy cơn gió sau lưng
		p.box(-2, 1, 4, 4, 1, 1, h.A)
		p.box(2, -1, 4, 1, 2, 1, h.A)
		p.box(-2, -2, 4, 4, 1, 1, h.A)
		p.box(-3, -1, 4, 1, 1, 1, h.A)
		p.box(-1, 0, 4, 1, 1, 1, h.A)
	end,
	Waist = function(p, h)
		local L = h.Look
		local rope = L.Rope
		-- dây thừng shimenawa treo giấy trắng
		p.box(-6, -1, -5, 12, 2, 10, rope)
		for i, x in { -6, -3, 0, 3 } do
			p.box(x + 1, 0, -6, 2, 1, 1, rope)
			p.box(x, -1, -6, 2, 1, 1, lo(rope, 0.3))
		end
		p.box(-1, -2, -7, 3, 3, 1, hi(rope, 0.3))
		p.both(3, -3, -6, 1, 2, 1, WHITE)
		p.both(4, -5, -6, 1, 3, 1, WHITE)
		-- vỏ kiếm ngang thắt lưng
		p.box(-11, -1, 5, 9, 2, 2, L.Sheath)
		p.box(-2, 0, 5, 9, 2, 2, L.Sheath)
		p.box(-13, -1, 5, 2, 2, 2, GOLD, METAL)
		p.box(-2, -1, 5, 1, 3, 2, L.Cord)
		-- tà haori rách
		p.twin("Tail", 3, -1, 3, function(q)
			q.box(0, -6, 4, 6, 5, 1, L.Main)
			q.box(4, -8, 4, 2, 2, 1, L.Main)
			q.box(1, -7, 4, 2, 1, 1, L.Main)
			q.box(5, -5, 5, 1, 4, 1, h.A)
		end)
	end,
	UpperArm = function(p, h, side)
		local L = h.Look
		p.box(0, 0, -4, 7, 4, 8, L.Main)
		p.box(0, -1, -4, 4, 1, 8, lo(L.Main, 0.2))
		p.box(5, -2, -4, 2, 2, 5, lo(L.Main, 0.2))
		p.box(6, 1, -1, 2, 2, 2, h.A)
	end,
	LowerArm = function(p, h)
		local w = h.Look.Wrap
		p.box(0, -2, -3, 5, 4, 6, w)
		p.box(0, -1, -3, 5, 1, 6, lo(w, 0.18))
		p.box(0, 1, -3, 5, 1, 6, lo(w, 0.18))
	end,
	Hand = function(p, h)
		p.box(0, -1, -3, 5, 2, 6, h.Skin)
	end,
	UpperLeg = function(p, h)
		local c = h.Look.Cloth
		p.box(0, -2, -4, 6, 5, 8, c)
		p.box(2, -2, -5, 1, 5, 1, hi(c, 0.16))
		p.box(4, -2, -5, 1, 5, 1, hi(c, 0.16))
	end,
	LowerLeg = function(p, h)
		local L = h.Look
		p.box(0, 0, -4, 6, 3, 8, L.Cloth)
		p.box(2, 0, -5, 1, 3, 1, hi(L.Cloth, 0.16))
		p.box(4, 0, -5, 1, 3, 1, hi(L.Cloth, 0.16))
		p.box(0, -1, -4, 6, 1, 8, lo(L.Cloth, 0.3))
		p.box(1, -3, -3, 4, 2, 6, L.Wrap)
	end,
	Foot = function(p, h)
		p.box(1, 1, -4, 4, 1, 7, WHITE)
		p.box(1, 0, -5, 5, 1, 8, h.Look.Rope)
		p.box(2, 1, -4, 1, 1, 1, h.Look.Cord)
	end,
}

Outfits.thief = {
	Head = function(p, h)
		local L = h.Look
		local c, cloth, red = L.HairColor, L.Main, L.Scarf
		p.box(-4, 2, -5, 8, 2, 1, c)
		bangs(p, 4, -5, { { -4, 1, 0 }, { -3, 2, 1 }, { 2, 2, 1 } }, c)
		p.box(0, 1, -6, 2, 2, 1, c)
		-- mũ trùm chóp nhọn đổ ra sau
		p.box(-5, 4, -5, 10, 1, 9, cloth)
		p.box(-4, 5, -4, 8, 2, 8, hi(cloth, 0.16))
		p.both(4, -2, -5, 1, 6, 8, cloth)
		p.both(4, -3, -4, 1, 1, 6, lo(cloth, 0.2))
		p.box(-4, -1, 3, 8, 6, 2, cloth)
		p.box(-3, -3, 3, 6, 2, 2, lo(cloth, 0.2))
		p.both(4, -2, -6, 1, 6, 1, L.Trim)
		p.box(-3, 4, 5, 6, 3, 2, hi(cloth, 0.16))
		p.on("Hair", 0, 5, 6)
		p.box(-2, 3, 7, 4, 3, 2, cloth)
		p.box(-1, 0, 8, 2, 3, 2, lo(cloth, 0.2))
		p.box(-1, -1, 8, 2, 1, 2, GOLD, METAL)
		p.on()
		-- kính đi cát gài trên trán
		p.box(-5, 5, -5, 10, 1, 9, L.Leather)
		p.both(1, 4, -6, 3, 3, 1, GOLD, METAL)
		p.both(2, 5, -7, 2, 1, 1, L.Lens, GLOW)
		p.both(1, 4, -7, 1, 1, 1, lo(L.Lens, 0.3))
		-- khăn che nửa mặt
		p.box(-4, -3, -5, 8, 2, 1, lo(red, 0.3))
		p.box(-4, -2, -5, 8, 1, 1, lo(red, 0.14))
	end,
	Torso = function(p, h)
		local L = h.Look
		local red, hide = L.Scarf, L.Leather
		p.box(-5, -4, -3, 10, 8, 6, L.Sub)
		p.box(-1, 0, -3, 2, 4, 1, h.Skin)
		-- áo da cộc tay nhiều túi
		p.both(2, -4, -4, 3, 8, 1, hide)
		p.both(2, -4, -4, 1, 8, 1, hi(hide, 0.24))
		p.box(-5, -4, 2, 10, 8, 2, hide)
		p.box(-5, -4, 3, 10, 1, 1, hi(hide, 0.24))
		p.box(2, -1, -5, 3, 2, 1, hi(hide, 0.24))
		p.box(-5, -2, -5, 3, 3, 1, hi(hide, 0.24))
		p.box(-5, 0, -5, 3, 1, 1, lo(hide))
		-- dây đeo ba phi đao
		for i = 0, 2 do
			p.box(2 - i * 3, 2 - i * 2, -5, 2, 1, 1, lo(hide))
			p.box(2 - i * 3, 0 - i * 2, -6, 1, 3, 1, STEEL, METAL)
		end
		-- khăn đỏ, hai đuôi dài
		p.box(-4, 2, -5, 8, 2, 2, red)
		p.both(3, 2, -4, 2, 3, 8, red)
		p.box(-4, 2, 2, 8, 3, 3, red)
		p.on("Scarf", -2, 4, 4)
		p.box(-5, -3, 5, 3, 7, 1, red)
		p.on("Scarf2", -4, -3, 5)
		p.box(-5, -9, 5, 3, 6, 1, lo(red, 0.14))
		p.box(-4, -10, 5, 2, 1, 1, GOLD)
		p.on("ScarfB", 2, 4, 4)
		p.box(1, -2, 5, 3, 6, 1, lo(red, 0.18))
		p.on("ScarfB2", 2, -2, 5)
		p.box(1, -6, 5, 3, 4, 1, red)
		p.box(1, -7, 5, 2, 1, 1, GOLD)
		p.on()
	end,
	Waist = function(p, h)
		local L = h.Look
		-- đai vải, túi tiền, hai bao dao bắt chéo sau hông
		p.box(-5, -1, -4, 10, 2, 8, L.Sash)
		p.box(-5, 0, -5, 10, 1, 1, L.Sash)
		p.box(-1, -1, -5, 2, 2, 1, GOLD, METAL)
		p.both(3, -4, -6, 3, 3, 2, L.Leather)
		p.both(3, -2, -6, 3, 1, 2, hi(L.Leather, 0.24))
		p.on("Front", -1, -1, -5)
		p.box(-3, -7, -6, 2, 6, 1, L.Sash)
		p.box(-3, -8, -6, 2, 1, 1, GOLD)
		p.on()
		p.both(1, -3, 4, 3, 2, 2, lo(L.Leather))
		p.both(4, -2, 4, 3, 2, 2, lo(L.Leather))
		p.both(7, -1, 4, 1, 3, 2, GOLD, METAL)
		p.both(8, 0, 4, 3, 1, 1, L.Scarf)
	end,
	UpperArm = function(p, h, side)
		local L = h.Look
		p.box(0, 2, -4, 6, 2, 8, L.Leather)
		p.box(1, 1, -4, 6, 1, 8, L.Trim)
		p.box(0, -2, -3, 5, 1, 6, GOLD, METAL)
	end,
	LowerArm = function(p, h, side)
		local L = h.Look
		p.box(0, -2, -3, 5, 4, 6, L.Sub)
		p.box(0, -1, -3, 5, 1, 6, lo(L.Sub, 0.2))
		p.box(4, -2, -3, 2, 4, 6, L.Leather)
		p.box(5, -1, -2, 2, 1, 4, GOLD, METAL)
	end,
	Hand = function(p, h)
		p.box(0, -1, -3, 5, 1, 6, h.Skin)
		p.box(0, 0, -3, 5, 1, 6, h.Look.Leather)
	end,
	UpperLeg = function(p, h, side)
		local L = h.Look
		-- quần thụng
		p.box(0, -2, -4, 6, 5, 8, L.Sub)
		p.box(2, -1, -5, 1, 4, 1, lo(L.Sub, 0.18))
		if side > 0 then
			p.box(1, 0, -5, 5, 1, 9, L.Leather)
			p.box(6, -2, -2, 1, 3, 4, L.Leather)
		end
	end,
	LowerLeg = function(p, h)
		local L = h.Look
		p.box(0, 1, -4, 6, 2, 8, L.Sub)
		p.box(1, -2, -3, 5, 3, 6, L.Leather)
		p.box(1, 0, -4, 5, 1, 7, L.Trim)
	end,
	Foot = function(p, h)
		local c = h.Look.Leather
		boot(p, c)
		p.box(2, 1, -7, 3, 2, 2, GOLD, METAL) -- mũi giày hất lên
	end,
}

Outfits.druid = {
	Head = function(p, h)
		local L = h.Look
		local c, tip, leaf = L.HairColor, L.HairTip, L.Main
		skull(p, c, -4)
		p.box(-5, 3, -5, 10, 2, 1, c)
		bangs(p, 5, -6, { { -4, 3, 2 }, { -1, 1, 3 }, { 0, 2, 2 }, { 2, 2, 3 } }, c)
		bangs(p, 4, -5, { { -4, 2, 1 }, { 3, 1, 1 } }, c)
		p.box(-3, 1, -6, 1, 1, 1, tip)
		p.box(1, 1, -6, 1, 1, 1, tip)
		-- hai lọn dài trước ngực, buộc hoa
		p.both(4, -4, -5, 2, 8, 3, c)
		p.both(4, -5, -5, 2, 1, 3, L.Petal)
		p.both(4, -8, -5, 2, 3, 2, tip)
		-- tai nhọn
		p.both(5, 0, -1, 2, 2, 2, h.Skin)
		p.both(7, 1, 0, 2, 1, 1, h.Skin)
		-- tóc xoã sau lưng
		p.on("Hair", 0, 1, 4)
		strands(p, 3, 3, 2, { { -5, 2, -6, 0 }, { -3, 2, -8, 1 }, { 1, 2, -8, 1 }, { 3, 2, -6, 0 } }, c)
		p.box(-3, -9, 4, 2, 1, 2, tip)
		p.box(1, -9, 4, 2, 1, 2, tip)
		-- bím tóc giữa lưng cài hoa
		for i = 0, 3 do
			p.box(-1, 1 - i * 3, 5, 2, 2, 2, if i % 2 == 0 then tip else hi(c, 0.3))
			p.box(-1, 3 - i * 3, 5, 2, 1, 1, L.Bark)
		end
		p.box(-2, -11, 6, 4, 2, 1, L.Petal)
		p.box(-1, -12, 6, 2, 4, 1, L.Petal)
		p.box(-1, -10, 7, 1, 1, 1, GOLD)
		p.on()
		-- gạc hươu trổ lá
		local horn = L.Horn
		p.both(2, 6, -1, 2, 3, 2, lo(horn, 0.2))
		p.both(3, 8, -1, 4, 2, 2, horn)
		p.both(6, 9, -1, 2, 4, 2, hi(horn, 0.2))
		p.both(3, 10, -1, 1, 3, 1, hi(horn, 0.2))
		p.both(8, 9, 0, 2, 1, 1, horn)
		p.both(9, 10, 0, 1, 2, 1, hi(horn, 0.35))
		p.both(5, 7, -1, 2, 1, 2, leaf)
		p.both(7, 12, -2, 2, 2, 2, tip)
		-- vòng hoa
		p.box(-5, 5, -6, 10, 1, 1, leaf)
		p.both(5, 4, -5, 1, 2, 8, leaf)
		p.box(-4, 4, -7, 2, 2, 1, L.Petal)
		p.box(2, 4, -7, 3, 2, 1, WHITE)
		p.box(-1, 5, -7, 2, 2, 1, h.A)
		p.box(3, 5, -8, 1, 1, 1, GOLD)
	end,
	Torso = function(p, h, _, wings)
		local L = h.Look
		local leaf, deep = L.Main, lo(L.Main, 0.35)
		p.box(-5, -4, -3, 10, 8, 6, L.Sub)
		p.both(2, -4, -3, 1, 6, 1, L.Bark)
		p.box(-2, -3, -4, 4, 1, 1, L.Bark)
		p.box(-2, -1, -4, 4, 1, 1, L.Bark)
		-- khăn lá phủ vai
		p.box(-5, 2, -4, 10, 2, 8, deep)
		p.box(-5, 1, -5, 3, 3, 1, leaf)
		p.box(2, 1, -5, 3, 3, 1, leaf)
		p.both(3, 0, -5, 1, 1, 1, L.HairTip)
		p.box(-2, 2, -5, 4, 2, 1, L.HairTip)
		p.box(-1, 0, -5, 2, 3, 1, L.Bark)
		p.box(-1, 0, -6, 2, 2, 1, h.A, GLOW)
		if not wings then
			-- áo choàng ghép lá
			p.on("Cape", 0, 3, 4)
			p.box(-5, -4, 4, 10, 7, 1, deep)
			p.box(-4, -1, 5, 3, 3, 1, leaf)
			p.box(1, -3, 5, 3, 3, 1, leaf)
			p.on("Cape2", 0, -4, 5)
			p.box(-6, -10, 5, 12, 6, 1, deep)
			p.box(-6, -7, 6, 3, 3, 1, leaf)
			p.box(3, -7, 6, 3, 3, 1, leaf)
			p.box(-3, -10, 6, 3, 3, 1, leaf)
			p.box(1, -10, 6, 3, 3, 1, leaf)
			p.box(-6, -12, 5, 2, 2, 1, L.HairTip)
			p.box(-2, -12, 5, 3, 2, 1, L.HairTip)
			p.box(4, -12, 5, 2, 2, 1, L.HairTip)
			p.on()
		end
	end,
	Waist = function(p, h)
		local L = h.Look
		p.box(-5, -1, -4, 10, 2, 8, L.Bark)
		p.box(-5, 0, -5, 10, 1, 1, L.HairTip)
		p.box(1, -1, -5, 3, 3, 1, L.Petal)
		p.box(2, 0, -6, 1, 1, 1, GOLD)
		p.on("Front", 0, -1, -5)
		p.box(-2, -6, -6, 3, 5, 1, L.Main)
		p.box(-1, -8, -6, 1, 7, 1, L.HairTip)
		p.on()
	end,
	UpperArm = function(p, h)
		local L = h.Look
		p.box(0, 2, -4, 7, 2, 8, L.Main)
		p.box(1, 0, -4, 6, 2, 3, L.Main)
		p.box(3, 0, 0, 4, 2, 4, lo(L.Main, 0.2))
		p.box(6, -1, -3, 1, 1, 2, L.HairTip)
		p.box(1, 4, -3, 5, 1, 6, L.HairTip)
	end,
	LowerArm = function(p, h, side)
		local L = h.Look
		-- dây leo quấn tay
		p.box(0, 1, -3, 5, 1, 6, L.Main)
		p.box(0, -1, -3, 5, 1, 6, L.Main)
		p.box(1, 0, -4, 1, 2, 1, L.HairTip)
		p.box(5, -1, 0, 1, 2, 2, L.HairTip)
		p.box(3, -1, -4, 2, 2, 1, L.Petal)
	end,
	Hand = function(p, h)
		p.box(0, -1, -3, 5, 2, 6, h.Skin)
	end,
	UpperLeg = function(p, h)
		local L = h.Look
		-- váy cánh lá
		p.box(0, 0, -4, 6, 3, 8, L.Main)
		p.box(0, -2, -5, 2, 4, 10, lo(L.Main, 0.2))
		p.box(3, -2, -5, 3, 4, 10, L.Main)
		p.box(4, -3, -5, 1, 1, 10, L.HairTip)
		p.box(6, -1, -3, 1, 3, 3, L.HairTip)
		p.box(0, -3, -3, 5, 2, 6, L.Sub)
	end,
	LowerLeg = function(p, h)
		local L = h.Look
		p.box(0, 1, -3, 5, 1, 6, L.Main)
		p.box(0, -1, -3, 5, 1, 6, L.Main)
		p.box(2, 0, -4, 2, 2, 1, L.HairTip)
		p.box(0, -2, -4, 6, 1, 7, L.Bark)
	end,
	Foot = function(p, h)
		p.box(1, 1, -4, 4, 1, 7, h.Skin)
		p.box(1, 0, -5, 5, 1, 8, h.Look.Bark)
		p.box(1, 1, -3, 5, 1, 2, h.Look.Main)
	end,
}

Outfits.icemage = {
	Head = function(p, h)
		local L = h.Look
		local c, tip, ice = L.HairColor, L.HairTip, h.A
		skull(p, c, -4)
		p.box(-4, 6, -3, 8, 1, 6, tip)
		-- mái bằng, hai lọn thẳng dài
		p.box(-5, 3, -5, 10, 2, 1, c)
		p.box(-4, 2, -6, 8, 3, 1, c)
		p.box(-3, 3, -6, 6, 1, 1, tip)
		p.box(-4, 1, -6, 2, 1, 1, c)
		p.box(1, 1, -6, 1, 1, 1, c)
		p.both(4, -6, -5, 2, 10, 3, c)
		p.both(4, -7, -5, 2, 1, 3, L.Main)
		p.on("Hair", 0, 1, 4)
		strands(p, 3, 3, 3, { { -5, 2, -6, 0 }, { -3, 2, -8, 1 }, { -1, 2, -9, 2, tip }, { 1, 2, -8, 1 }, { 3, 2, -6, 0 } }, c)
		p.box(-1, -11, 4, 2, 2, 3, L.Main)
		p.both(1, -10, 4, 2, 2, 3, L.Crystal)
		p.on()
		-- vương miện băng nhọn, chùm lông ở tai
		p.box(-5, 5, -6, 10, 1, 2, L.Main, METAL)
		p.box(-1, 5, -7, 2, 6, 2, ice, GLOW)
		p.both(2, 6, -6, 2, 3, 2, L.Crystal)
		p.both(2, 9, -6, 1, 1, 1, WHITE)
		p.both(4, 5, -5, 2, 5, 2, L.Crystal)
		p.both(5, 10, -5, 1, 2, 1, WHITE)
		p.both(5, -2, -2, 2, 4, 4, WHITE)
	end,
	Torso = function(p, h, _, wings)
		local L = h.Look
		local c, fur = L.Main, L.Fur
		p.box(-5, -4, -3, 10, 8, 6, c)
		p.box(-2, -4, -4, 4, 6, 1, L.Sub)
		p.both(2, -4, -4, 1, 6, 1, fur)
		p.box(-1, -3, -5, 2, 3, 1, h.A)
		-- cổ lông dày
		p.box(-5, 1, -5, 10, 3, 10, fur)
		p.box(-3, 1, -6, 6, 2, 1, fur)
		p.box(-5, 1, -5, 3, 1, 10, lo(fur, 0.14))
		p.box(2, 1, -5, 3, 1, 10, lo(fur, 0.14))
		p.box(-1, 0, -6, 2, 2, 1, h.A, GLOW)
		p.box(-5, 4, 2, 10, 1, 4, fur)
		if not wings then
			p.on("Cape", 0, 2, 5)
			p.box(-5, -4, 5, 10, 6, 1, L.Sub)
			p.on("Cape2", 0, -4, 5)
			p.box(-6, -11, 5, 12, 7, 1, c)
			p.box(-6, -13, 5, 12, 2, 2, fur)
			p.box(0, -9, 6, 1, 5, 1, WHITE)
			p.box(-2, -7, 6, 5, 1, 1, WHITE)
			p.both(3, -10, 6, 1, 1, 1, h.A)
			p.on()
		end
	end,
	Waist = function(p, h)
		local L = h.Look
		p.box(-5, -1, -4, 10, 2, 8, L.Sub)
		p.box(-5, 0, -5, 10, 1, 1, STEEL, METAL)
		p.box(-1, -1, -6, 2, 2, 1, h.A, GLOW)
		p.on("Front", 0, -1, -5)
		p.box(-2, -8, -6, 4, 7, 1, L.Sub)
		p.box(-2, -9, -6, 4, 1, 1, WHITE)
		p.box(0, -7, -7, 1, 3, 1, h.A)
		p.box(-1, -6, -7, 3, 1, 1, h.A)
		p.on()
	end,
	UpperArm = function(p, h, side)
		local L = h.Look
		p.box(0, -3, -3, 6, 5, 6, L.Main)
		p.box(0, 1, -4, 6, 3, 8, L.Fur)
		if side < 0 then -- tinh thể băng mọc trên vai
			p.box(2, 3, -3, 3, 5, 3, L.Crystal)
			p.box(3, 8, -2, 1, 2, 1, WHITE)
			p.box(4, 3, 0, 3, 3, 3, h.A, GLOW)
			p.box(6, 2, -2, 2, 5, 2, L.Crystal)
			p.box(0, 4, 1, 2, 3, 2, L.Crystal)
		else
			p.box(5, 0, -2, 2, 2, 4, L.Fur)
		end
	end,
	LowerArm = function(p, h)
		local L = h.Look
		p.box(0, 0, -3, 6, 3, 6, L.Main)
		p.box(0, 1, -4, 6, 1, 7, STEEL, METAL)
		p.box(0, -2, -4, 7, 2, 9, L.Fur)
	end,
	Hand = function(p, h)
		p.box(0, -1, -3, 5, 2, 6, h.Look.Sub)
	end,
	UpperLeg = function(p, h)
		local L = h.Look
		p.box(0, -2, -4, 6, 5, 8, L.Main)
		p.box(1, -2, -5, 1, 5, 1, L.Fur)
	end,
	LowerLeg = function(p, h)
		local L = h.Look
		p.box(0, 0, -5, 7, 3, 10, L.Main)
		p.box(0, -2, -5, 7, 2, 10, L.Fur)
		p.box(4, 1, -6, 1, 1, 1, h.A)
		p.box(1, -3, -3, 4, 1, 6, L.Sub)
	end,
	Foot = function(p, h)
		local L = h.Look
		p.box(1, 0, -5, 4, 2, 8, L.Sub)
		p.box(1, 1, -6, 4, 1, 3, STEEL, METAL)
	end,
}


Outfits.berserker = {
	Head = function(p, h)
		local L = h.Look
		local c, tip = L.HairColor, L.HairTip
		skull(p, c, -4)
		p.box(-5, 3, -5, 10, 3, 1, c)
		bangs(p, 4, -5, { { -5, 1, -2 }, { -4, 1, 1 }, { 3, 1, 2 }, { 4, 1, -2 } }, c)
		bangs(p, 5, -6, { { -3, 2, 2 }, { 0, 2, 1 }, { 2, 1, 3 } }, c)
		p.box(0, 0, -6, 1, 1, 1, tip)
		-- tóc dựng như lửa, bờm dài sau gáy
		p.spike(-4, 6, -5, 4, 2, 4, 0, 2, 1, 3, c, tip)
		p.spike(0, 6, -4, 5, 2, 5, 0, 2, 1, 4, c, tip)
		p.spike(-5, 5, -1, 4, 2, 4, -1, 2, 1, 3, c, tip)
		p.spike(-2, 6, 1, 4, 2, 4, 0, 2, 2, 3, c, tip)
		p.spike(3, 4, 1, 4, 2, 4, 1, 1, 2, 3, c, tip)
		p.spike(-6, 1, 2, 4, 2, 4, -1, 1, 1, 3, c, tip)
		p.spike(3, 0, 2, 4, 2, 4, 1, 1, 1, 3, c, tip)
		p.on("Hair", 0, 1, 5)
		strands(p, 2, 4, 2, { { -5, 2, -4, 0 }, { -3, 2, -7, 1 }, { -1, 2, -6, 2 }, { 1, 2, -8, 1 }, { 3, 2, -5, 0 } }, c)
		p.box(-3, -9, 5, 2, 2, 2, tip)
		p.box(1, -10, 5, 2, 2, 2, tip)
		p.box(-1, -7, 5, 2, 1, 2, tip)
		p.on()
		-- sừng quặp
		p.both(5, 2, -3, 3, 3, 3, lo(L.Horn, 0.4))
		p.both(8, 3, -3, 2, 3, 3, L.Horn)
		p.both(9, 6, -4, 2, 3, 2, L.Horn)
		p.both(8, 9, -5, 2, 2, 2, hi(L.Horn, 0.5))
	end,
	Torso = function(p, h)
		local L = h.Look
		local skin, fur = h.Skin, L.Fur
		local shade = lo(skin, 0.22)
		-- ngực trần, cơ bụng, sẹo
		p.box(-5, -4, -3, 10, 8, 6, skin)
		p.box(-4, 0, -4, 4, 3, 1, skin)
		p.box(1, 0, -4, 3, 3, 1, skin)
		p.box(-4, -1, -3, 8, 1, 1, shade)
		p.box(0, -4, -3, 1, 3, 1, shade)
		p.both(2, -3, -3, 1, 1, 1, shade)
		p.box(-3, 1, -5, 1, 2, 1, rgb(196, 78, 74))
		p.box(-2, 0, -5, 1, 2, 1, rgb(196, 78, 74))
		-- đai da chéo ngực
		p.box(3, 1, -5, 2, 2, 1, L.Leather)
		p.box(1, -1, -5, 2, 2, 1, L.Leather)
		p.box(-1, -3, -4, 2, 2, 1, L.Leather)
		p.box(-3, -4, -4, 2, 1, 1, L.Leather)
		p.box(1, 0, -6, 1, 1, 1, L.Iron, METAL)
		-- áo lông thú phủ vai và lưng
		p.box(-5, -2, 2, 10, 6, 3, fur)
		p.both(3, 3, -4, 2, 2, 8, fur)
		p.box(-5, 3, 1, 10, 3, 4, hi(fur, 0.2))
		p.box(-4, -4, 3, 2, 2, 2, fur)
		p.box(-1, -5, 3, 3, 3, 2, fur)
		p.box(3, -4, 3, 2, 2, 2, fur)
		p.box(-3, -1, 5, 2, 3, 1, hi(fur, 0.2))
		p.box(1, -2, 5, 2, 3, 1, hi(fur, 0.2))
	end,
	Waist = function(p, h)
		local L = h.Look
		p.box(-5, -1, -4, 10, 2, 8, L.Leather)
		p.box(-5, 0, -5, 10, 1, 1, L.Iron, METAL)
		-- khoá đai đầu lâu
		p.box(-2, -1, -6, 4, 3, 2, BONE)
		p.both(1, 0, -7, 1, 1, 1, INK)
		p.box(-1, -2, -6, 2, 1, 1, BONE)
		p.on("Front", 0, -1, -5)
		p.box(-2, -5, -5, 4, 4, 1, L.Fur)
		p.box(-2, -7, -5, 2, 2, 1, hi(L.Fur, 0.2))
		p.box(1, -6, -5, 1, 1, 1, hi(L.Fur, 0.2))
		p.twin("Tail", 2, -1, 4, function(q)
			q.box(0, -5, 4, 5, 5, 1, L.Fur)
			q.box(1, -7, 4, 2, 2, 1, hi(L.Fur, 0.2))
			q.box(4, -6, 4, 1, 1, 1, hi(L.Fur, 0.2))
		end)
	end,
	UpperArm = function(p, h, side)
		local L = h.Look
		if side < 0 then -- sọ thú trùm vai
			p.box(0, 1, -4, 6, 3, 8, L.Fur)
			p.box(1, 3, -5, 6, 4, 7, BONE)
			p.box(2, 2, -7, 4, 3, 2, BONE)
			p.box(2, 5, -6, 1, 1, 1, L.Eye, GLOW)
			p.box(5, 5, -6, 1, 1, 1, L.Eye, GLOW)
			p.box(2, 1, -7, 1, 1, 1, WHITE)
			p.box(5, 1, -7, 1, 1, 1, WHITE)
			p.box(7, 6, -2, 2, 3, 2, L.Horn)
			p.box(1, 0, -3, 5, 1, 7, hi(L.Fur, 0.2))
		else -- giáp sắt gai
			p.box(0, 1, -4, 7, 3, 8, L.Iron, METAL)
			p.box(1, 4, -3, 5, 1, 6, hi(L.Iron, 0.24), METAL)
			p.box(1, 0, -4, 7, 1, 8, h.A)
			p.box(2, 5, -2, 2, 2, 2, BONE)
			p.box(5, 4, 0, 2, 3, 2, BONE)
			p.box(7, 2, -2, 2, 2, 2, BONE)
		end
	end,
	LowerArm = function(p, h, side)
		local L = h.Look
		p.box(0, -2, -4, 6, 4, 8, L.Leather)
		p.box(0, 1, -4, 7, 1, 8, L.Iron, METAL)
		p.box(1, -1, -5, 4, 2, 1, L.Iron, METAL)
		p.box(6, -1, -2, 1, 2, 1, BONE)
		p.box(6, -1, 1, 1, 2, 1, BONE)
	end,
	Hand = function(p, h)
		p.box(0, -1, -3, 5, 2, 6, h.Look.Wrap)
		p.box(1, -1, -4, 4, 1, 1, h.Skin)
	end,
	UpperLeg = function(p, h)
		local c = h.Look.Main
		p.box(0, -2, -4, 6, 5, 8, c)
		p.box(1, -3, -4, 2, 1, 8, c)
		p.box(4, -3, -4, 2, 1, 6, c)
		p.box(3, 0, -5, 2, 2, 1, lo(c))
	end,
	LowerLeg = function(p, h)
		local L = h.Look
		p.box(1, -2, -3, 5, 4, 6, L.Leather)
		p.box(0, 1, -4, 6, 2, 8, L.Fur)
		p.box(1, 0, -4, 2, 1, 8, hi(L.Fur, 0.2))
		p.box(4, 0, -4, 2, 1, 8, hi(L.Fur, 0.2))
	end,
	Foot = function(p, h)
		boot(p, h.Look.Leather)
		p.box(1, 1, -6, 1, 1, 1, BONE)
		p.box(3, 1, -6, 1, 1, 1, BONE)
		p.box(5, 1, -6, 1, 1, 1, BONE)
	end,
}

Outfits.blossom = {
	Head = function(p, h)
		local L = h.Look
		local c, tip, bow = L.HairColor, L.HairTip, L.Obi
		skull(p, c, -2)
		p.box(-5, 3, -5, 10, 3, 1, c)
		bangs(p, 5, -6, { { -4, 2, 2 }, { -2, 1, 3 }, { -1, 2, 1 }, { 1, 1, 3 }, { 2, 2, 2 } }, c)
		p.box(-3, 4, -6, 6, 1, 1, tip)
		p.both(4, -4, -5, 1, 9, 2, c)
		p.both(4, -5, -5, 1, 1, 2, tip)
		-- gáy chải ngược lên hai bên, có vệt sáng
		p.both(1, -1, 5, 3, 5, 1, c)
		p.box(-1, -2, 5, 2, 6, 1, lo(c))
		p.both(2, -2, 5, 2, 1, 1, tip)
		p.box(-3, -3, 3, 6, 1, 2, lo(c))
		-- hai chùm tóc lớn uốn ra ngoài
		p.twin("Hair", 5, 4, 0, function(q)
			q.box(5, 2, -2, 1, 4, 4, bow)
			q.box(6, 1, -3, 4, 5, 5, c)
			q.box(7, 6, -2, 2, 1, 3, tip)
		end)
		for _, s in { "L", "R" } do
			local q = p.mirror(if s == "L" then -1 else 1)
			q.on("Hair" .. s .. "2", 8, 1, 0)
			q.box(7, -5, -2, 4, 6, 4, c)
			q.box(10, -4, -1, 1, 4, 2, tip)
			q.box(8, -9, -1, 3, 4, 3, hi(c, 0.24))
			q.box(9, -11, 0, 2, 2, 2, tip)
		end
		-- trâm hoa anh đào
		p.box(2, 5, -7, 5, 2, 1, L.Petal)
		p.box(3, 3, -7, 3, 5, 1, L.Petal)
		p.box(3, 5, -7, 3, 1, 1, c)
		p.box(4, 4, -7, 1, 3, 1, c)
		p.box(4, 5, -8, 1, 1, 1, GOLD, GLOW)
		p.box(6, 1, -6, 1, 3, 1, L.Petal)
		p.box(6, 0, -6, 1, 1, 1, bow)
	end,
	Torso = function(p, h, _, wings)
		local L = h.Look
		local c, obi = L.Main, L.Obi
		p.box(-5, -4, -3, 10, 8, 6, c)
		-- cổ áo chéo nhiều lớp
		p.box(-1, 2, -3, 2, 2, 1, h.Skin)
		p.both(1, 1, -4, 1, 3, 1, L.Sub)
		p.both(2, 0, -4, 1, 4, 1, obi)
		p.box(-1, 0, -4, 2, 1, 1, L.Sub)
		p.box(-5, 3, 2, 10, 1, 2, L.Sub)
		-- đai obi cao, dây vàng, nơ lớn sau lưng
		p.box(-5, -4, -4, 10, 4, 8, obi)
		p.box(-5, -2, -5, 10, 1, 1, L.Trim)
		p.box(-1, -3, -6, 3, 3, 1, L.Petal)
		p.box(0, -2, -7, 1, 1, 1, L.Trim)
		p.box(4, -4, -5, 1, 2, 1, L.Trim)
		if not wings then
			p.twin("Bow", 1, -1, 5, function(q)
				q.box(1, -3, 5, 6, 6, 2, obi)
				q.box(6, -4, 5, 2, 8, 2, hi(obi, 0.2))
				q.box(2, -1, 6, 4, 2, 2, lo(obi))
			end)
			p.box(-1, -2, 4, 2, 3, 5, L.Trim)
			p.on("Scarf", 0, -2, 5)
			p.both(1, -9, 5, 3, 7, 1, obi)
			p.both(1, -10, 5, 3, 1, 1, L.Trim)
			p.on()
		end
	end,
	Waist = function(p, h)
		local L = h.Look
		p.box(-5, -1, -4, 10, 2, 8, L.Obi)
		p.box(-5, -1, -5, 10, 1, 10, L.Main)
		p.on("Front", 0, -1, -5)
		p.box(-2, -5, -6, 4, 4, 1, L.Sub)
		p.box(-1, -4, -7, 2, 1, 1, L.HairColor)
		p.box(-2, -6, -6, 4, 1, 1, L.Obi)
		p.on()
	end,
	UpperArm = function(p, h)
		local L = h.Look
		p.box(0, -3, -3, 6, 7, 6, L.Main)
		p.box(1, 1, -4, 3, 1, 1, L.Petal)
		p.box(2, 0, -4, 1, 3, 1, L.Petal)
		p.box(6, 1, -1, 1, 1, 3, L.Petal)
		p.box(6, 0, 0, 1, 3, 1, L.Petal)
	end,
	LowerArm = function(p, h)
		local L = h.Look
		-- tay áo rủ dài
		p.box(0, -1, -4, 7, 4, 9, L.Main)
		p.box(1, -6, 1, 5, 5, 4, hi(L.Main, 0.1))
		p.box(1, -8, 1, 5, 2, 4, L.HairColor)
		p.box(0, -2, -4, 7, 1, 5, L.Obi)
		p.box(6, -5, 2, 1, 1, 2, L.Petal)
		p.box(6, -7, 3, 1, 1, 1, L.Petal)
	end,
	Hand = function(p, h)
		p.box(0, -1, -3, 5, 2, 6, h.Skin)
	end,
	UpperLeg = function(p, h)
		local L = h.Look
		p.box(0, 0, -5, 6, 3, 10, L.Main)
		p.box(0, -2, -5, 7, 2, 10, L.HairColor)
		p.box(0, -3, -5, 7, 1, 10, L.Sub)
		p.box(3, 0, -6, 3, 1, 1, L.Petal)
		p.box(4, -1, -6, 1, 3, 1, L.Petal)
	end,
	LowerLeg = function(p, h)
		local L = h.Look
		p.box(1, 2, -3, 4, 1, 6, L.HairColor)
		p.box(2, 1, -4, 2, 2, 1, L.Obi)
	end,
	Foot = function(p, h)
		local L = h.Look
		p.box(1, 1, -4, 4, 1, 7, WHITE)
		p.box(1, 0, -5, 4, 1, 8, L.Obi)
		p.box(2, 1, -4, 1, 1, 1, L.Obi)
		p.box(4, 1, -3, 1, 1, 1, L.Obi)
	end,
}

Outfits.dragoon = {
	Head = function(p, h)
		local L = h.Look
		local c, trim, dim = L.Main, L.Trim, L.Scale
		-- mũ đầu rồng: hàm trên nhô ra trước, mặt lộ trong miệng rồng
		p.box(-5, 3, -5, 10, 3, 10, c)
		p.box(-4, 6, -4, 8, 1, 8, hi(c, 0.16))
		p.both(4, -3, -5, 1, 7, 9, c)
		p.box(-5, -3, 3, 10, 7, 2, c)
		p.box(-4, 3, -8, 8, 2, 4, hi(c, 0.1))
		p.box(-3, 5, -7, 6, 1, 4, c)
		p.both(1, 5, -8, 1, 1, 1, dim)
		p.both(3, 2, -8, 1, 1, 1, WHITE)
		p.both(1, 2, -8, 1, 1, 1, WHITE)
		p.both(4, 2, -6, 1, 1, 1, WHITE)
		p.both(3, 6, -6, 2, 1, 2, L.Fire, GLOW)
		p.both(3, 7, -6, 2, 1, 3, dim)
		-- sừng dài vuốt ra sau
		p.both(4, 5, -2, 2, 3, 4, trim)
		p.both(5, 7, 1, 2, 2, 4, trim)
		p.both(6, 9, 3, 2, 2, 3, hi(trim, 0.3))
		p.both(6, 11, 5, 1, 1, 2, hi(trim, 0.6))
		-- vây má
		p.both(5, 0, -2, 1, 3, 4, dim)
		p.both(6, 1, 0, 1, 2, 4, L.Fire)
		-- bờm lửa
		p.box(-1, 7, -4, 2, 2, 4, L.Fire)
		p.on("Hair", 0, 6, 4)
		p.box(-1, 7, 0, 2, 3, 5, L.Plume)
		p.box(-1, 2, 5, 2, 6, 3, L.Plume)
		p.box(-1, -3, 6, 2, 5, 2, L.Fire)
		p.on()
		p.both(4, -3, -6, 1, 4, 1, trim)
		p.box(-4, 2, -5, 8, 1, 1, L.HairColor)
		p.both(3, 1, -5, 1, 1, 1, L.HairColor)
	end,
	Torso = function(p, h, _, wings)
		local L = h.Look
		local c, trim, dim = L.Main, L.Trim, L.Scale
		p.box(-5, -4, -3, 10, 8, 6, dim)
		-- ngực giáp, bụng xếp vảy
		p.box(-5, 0, -5, 10, 4, 9, c)
		p.box(-5, 3, -5, 10, 1, 9, hi(c, 0.16))
		p.box(-5, 0, -5, 10, 1, 1, trim, METAL)
		p.both(1, 1, -6, 3, 2, 1, hi(c, 0.16))
		p.box(-1, 0, -6, 2, 3, 1, trim, METAL)
		p.box(-1, 1, -7, 2, 2, 1, L.Fire, GLOW)
		p.box(-3, -2, -4, 6, 2, 1, BONE)
		p.box(-3, -4, -4, 6, 1, 1, BONE)
		p.box(-2, -3, -4, 4, 1, 1, lo(BONE, 0.2))
		p.both(3, -3, -4, 2, 2, 1, c)
		-- gáy giáp
		p.box(-4, 4, 2, 8, 2, 2, trim, METAL)
		p.both(4, 4, -3, 1, 1, 6, trim, METAL)
		for i = 0, 2 do
			p.box(-1, 2 - i * 3, 4, 2, 2, 2, trim)
		end
		if not wings then
			-- áo choàng rách hai mảnh, chừa chỗ cho đuôi
			p.on("Cape", 0, 3, 4)
			p.both(2, -4, 4, 4, 7, 1, L.Cape)
			p.both(3, -10, 5, 4, 6, 1, L.Cape)
			p.both(5, -13, 5, 2, 3, 1, L.Cape)
			p.both(3, -11, 5, 1, 1, 1, L.Fire)
			p.on()
		end
	end,
	Waist = function(p, h)
		local L = h.Look
		p.box(-5, -1, -4, 10, 2, 8, L.Trim, METAL)
		p.box(-1, -1, -5, 2, 2, 1, L.Fire, GLOW)
		p.on("Front", 0, -1, -5)
		p.box(-2, -5, -6, 4, 4, 1, L.Main)
		p.box(-1, -7, -6, 2, 2, 1, L.Main)
		p.box(-1, -4, -7, 2, 2, 1, L.Trim)
		-- đuôi rồng
		p.on("Tail", 0, -1, 3)
		p.box(-2, -5, 3, 4, 4, 5, L.Main)
		p.box(-1, -1, 5, 2, 1, 2, L.Trim)
		p.on("Tail2", 0, -4, 7)
		p.box(-2, -8, 7, 3, 4, 5, lo(L.Main, 0.12))
		p.box(-1, -4, 9, 1, 1, 2, L.Trim)
		p.on("Tail3", 0, -7, 11)
		p.box(-1, -9, 11, 2, 3, 5, L.Main)
		p.box(-3, -9, 15, 6, 2, 2, L.Fire)
		p.box(-1, -8, 16, 2, 2, 3, L.Fire)
		p.on()
	end,
	UpperArm = function(p, h)
		local L = h.Look
		-- giáp vai chồng vảy có gai
		p.box(0, -2, -3, 6, 3, 6, L.Scale)
		p.box(0, 0, -4, 7, 2, 8, L.Trim, METAL)
		p.box(0, 1, -5, 8, 3, 10, L.Main)
		p.box(1, 4, -4, 6, 1, 8, hi(L.Main, 0.16))
		p.box(3, 5, -3, 2, 2, 2, L.Trim)
		p.box(5, 5, 0, 2, 3, 2, L.Trim)
		p.box(8, 2, -2, 1, 2, 4, L.Trim)
		p.box(8, 4, 0, 2, 2, 2, hi(L.Trim, 0.3))
	end,
	LowerArm = function(p, h)
		local L = h.Look
		p.box(0, -2, -4, 6, 4, 8, L.Main)
		p.box(0, 1, -4, 7, 1, 8, L.Trim, METAL)
		p.box(5, -2, 1, 2, 3, 2, L.Trim)
		p.box(1, -1, -5, 3, 2, 1, hi(L.Main, 0.16))
	end,
	Hand = function(p, h)
		local L = h.Look
		p.box(0, -1, -3, 5, 2, 6, L.Scale)
		p.box(1, -2, -4, 1, 2, 2, L.Trim)
		p.box(3, -2, -4, 1, 2, 2, L.Trim)
	end,
	UpperLeg = function(p, h)
		local L = h.Look
		p.box(2, -1, -5, 5, 4, 10, L.Main)
		p.box(2, -2, -5, 5, 1, 10, L.Trim, METAL)
		p.box(1, -2, -3, 4, 4, 6, L.Scale)
		p.box(1, -3, -4, 4, 2, 3, L.Trim, METAL)
	end,
	LowerLeg = function(p, h)
		local L = h.Look
		p.box(1, -2, -4, 5, 5, 7, L.Main)
		p.box(2, 1, -5, 3, 3, 1, hi(L.Main, 0.16))
		p.box(3, 3, -6, 1, 2, 2, L.Trim)
		p.box(1, -2, -4, 5, 1, 7, L.Trim, METAL)
	end,
	Foot = function(p, h)
		local L = h.Look
		p.box(1, 0, -5, 5, 2, 8, L.Scale)
		for _, x in { 1, 3, 5 } do
			p.box(x, 0, -7, 1, 1, 2, L.Trim)
		end
	end,
}


Outfits.saint = {
	Head = function(p, h)
		local L = h.Look
		local c, tip, veil = L.HairColor, L.HairTip, L.Main
		p.box(-5, 3, -4, 10, 3, 8, c)
		p.both(4, 0, -3, 1, 4, 5, c)
		-- mái rẽ ngôi, tóc gợn dài trước vai
		p.box(-5, 3, -5, 10, 2, 1, c)
		bangs(p, 5, -6, { { -4, 2, 1 }, { -2, 1, 3 }, { 1, 1, 3 }, { 2, 2, 1 } }, c)
		p.both(1, 3, -6, 2, 1, 1, tip)
		p.both(4, -3, -5, 2, 7, 3, c)
		p.both(5, -6, -5, 2, 4, 3, tip)
		p.both(4, -9, -5, 2, 3, 2, c)
		-- khăn voan
		p.box(-6, 5, -4, 12, 2, 10, veil)
		p.box(-4, 7, -3, 8, 1, 7, veil)
		p.both(5, 0, -3, 1, 5, 8, veil)
		p.box(-6, 5, -5, 12, 1, 1, L.Trim, METAL)
		p.on("Hair", 0, 0, 4)
		strands(p, 0, 3, 2, { { -5, 2, -10, 0 }, { -3, 2, -12, 0, tip }, { -1, 2, -13, 0 }, { 1, 2, -12, 0, tip }, { 3, 2, -10, 0 } }, c)
		p.on("Veil", 0, 5, 5)
		p.box(-5, 0, 5, 10, 5, 1, veil)
		p.box(-6, -7, 5, 12, 7, 1, veil)
		p.both(5, -7, 6, 1, 8, 1, L.Trim)
		p.box(-6, -8, 5, 12, 1, 1, L.Trim)
		p.box(-1, -6, 6, 2, 8, 1, L.Trim)
		p.box(-3, -2, 6, 6, 2, 1, L.Trim)
		p.box(-1, -2, 7, 2, 2, 1, L.Gem)
		p.on()
		-- mão nhỏ và vòng sáng có tia
		p.box(-1, 5, -7, 2, 3, 1, L.Gem, GLOW)
		p.both(1, 5, -6, 2, 2, 1, L.Trim, METAL)
		p.box(-3, 9, -5, 6, 1, 1, h.A, GLOW)
		p.box(-3, 9, 4, 6, 1, 1, h.A, GLOW)
		p.both(4, 9, -3, 1, 1, 6, h.A, GLOW)
		p.both(3, 9, -4, 1, 1, 1, h.A, GLOW)
		p.both(3, 9, 3, 1, 1, 1, h.A, GLOW)
		p.box(-1, 9, -7, 2, 1, 2, h.A, GLOW)
		p.both(5, 9, -1, 2, 1, 2, h.A, GLOW)
	end,
	Torso = function(p, h, _, wings)
		local L = h.Look
		local c, trim = L.Main, L.Trim
		p.box(-5, -4, -3, 10, 8, 6, c)
		p.box(-1, -4, -4, 2, 7, 1, L.Shade)
		-- khăn choàng xanh thêu vàng
		p.both(1, -4, -5, 2, 8, 2, L.Stole)
		p.both(3, -4, -5, 1, 8, 1, trim)
		p.box(-3, 3, 2, 6, 2, 3, L.Stole)
		p.both(3, 4, -4, 1, 1, 8, L.Stole)
		p.both(4, 2, -4, 1, 2, 8, trim, METAL)
		-- trâm ngực
		p.box(-1, -1, -6, 2, 4, 1, trim, METAL)
		p.box(-2, 0, -6, 4, 2, 1, trim, METAL)
		p.box(-1, 0, -7, 2, 2, 1, L.Gem, GLOW)
		if not wings then
			p.on("Cape", 0, 3, 4)
			p.box(-5, -4, 3, 10, 7, 1, L.Stole)
			p.on("Cape2", 0, -4, 5)
			p.box(-6, -13, 5, 12, 10, 1, L.Stole)
			p.box(-7, -14, 5, 14, 1, 1, trim)
			p.both(4, -12, 6, 1, 3, 1, trim)
			p.both(3, -11, 6, 3, 1, 1, trim)
			p.on()
		end
	end,
	Waist = function(p, h)
		local L = h.Look
		p.box(-5, -1, -4, 10, 2, 8, L.Trim, METAL)
		p.box(-1, -1, -6, 2, 2, 2, L.Gem, GLOW)
		p.on("Front", 0, -1, -5)
		p.both(1, -8, -7, 2, 8, 1, L.Stole)
		p.both(1, -9, -7, 2, 1, 1, L.Trim)
		p.both(1, -5, -8, 2, 1, 1, L.Trim)
		p.box(-1, -8, -6, 2, 7, 1, L.Main)
		p.on()
	end,
	UpperArm = function(p, h)
		local L = h.Look
		p.box(0, 0, -4, 6, 4, 8, L.Main)
		p.box(0, -1, -4, 6, 1, 8, L.Trim, METAL)
		p.box(0, -3, -3, 5, 2, 6, L.Shade)
		p.box(6, 1, -1, 1, 2, 2, L.Gem, GLOW)
	end,
	LowerArm = function(p, h)
		local L = h.Look
		p.box(0, 1, -3, 6, 2, 6, L.Main)
		p.box(0, -1, -4, 7, 2, 9, L.Main)
		p.box(1, -4, 2, 5, 3, 4, L.Main)
		p.box(0, -2, -4, 7, 1, 7, L.Trim)
		p.box(1, -5, 2, 5, 1, 4, L.Trim)
		p.box(6, 0, -1, 1, 1, 3, L.Stole)
	end,
	Hand = function(p, h)
		p.box(0, -1, -3, 5, 2, 6, h.Skin)
	end,
	UpperLeg = function(p, h)
		p.box(0, -2, -4, 6, 5, 8, h.Look.Main)
	end,
	LowerLeg = function(p, h)
		local L = h.Look
		p.box(0, 0, -5, 7, 3, 10, L.Main)
		p.box(0, -2, -5, 8, 2, 10, L.Stole)
		p.box(0, -3, -5, 8, 1, 10, L.Trim)
		p.box(5, -1, -6, 1, 3, 1, L.Trim)
		p.box(4, 0, -6, 3, 1, 1, L.Trim)
	end,
	Foot = function(p, h)
		local L = h.Look
		p.box(1, 0, -6, 4, 2, 9, L.Shade)
		p.box(1, 1, -6, 4, 1, 1, L.Trim)
	end,
}

Outfits.assassin = {
	Head = function(p, h)
		local L = h.Look
		local c, cloth = L.HairColor, L.Main
		-- mũ trùm hai chóp nhọn, tóc bạc phủ một mắt
		p.box(-5, 4, -5, 10, 2, 10, cloth)
		p.box(-4, 6, -4, 8, 1, 7, L.Sub)
		p.both(4, -4, -5, 1, 8, 9, cloth)
		p.box(-5, 0, 3, 10, 5, 2, cloth)
		p.box(-4, -4, 3, 8, 4, 2, cloth)
		p.box(-1, -3, 5, 2, 9, 1, L.Sub)
		p.both(3, 1, 5, 1, 4, 1, L.Sub)
		p.box(-5, 3, -6, 10, 2, 1, L.Sub)
		p.box(-1, 2, -6, 2, 1, 1, L.Sub)
		p.both(4, -2, -6, 1, 5, 1, L.Sub)
		p.both(3, 6, -3, 2, 3, 3, cloth)
		p.both(4, 9, -2, 1, 2, 2, L.Sub)
		p.box(-3, 5, 5, 6, 3, 2, cloth)
		p.box(-2, 7, 6, 4, 2, 3, L.Sub)
		p.box(1, -1, -7, 2, 5, 1, c)
		p.box(3, -3, -7, 2, 7, 1, c)
		p.box(3, -5, -7, 1, 2, 1, L.HairTip)
		p.box(0, 2, -7, 1, 2, 1, L.HairTip)
		-- mặt nạ thép
		p.box(-4, -3, -5, 8, 3, 1, L.Sub)
		p.box(-3, -3, -6, 6, 1, 1, L.Steel, METAL)
		p.box(-1, -2, -6, 2, 1, 1, L.Steel, METAL)
		-- nẹp trán
		p.box(-3, 4, -7, 4, 2, 1, L.Steel, METAL)
		p.box(-2, 4, -8, 1, 1, 1, h.A, GLOW)
	end,
	Torso = function(p, h)
		local L = h.Look
		local c, silk = L.Main, L.Scarf
		p.box(-5, -4, -3, 10, 8, 6, c)
		-- giáp ngực ôm sát, đường nẹp sáng
		p.both(1, -1, -4, 4, 4, 1, L.Sub)
		p.both(1, -2, -4, 2, 1, 1, L.Sub)
		p.box(0, -4, -4, 1, 6, 1, h.A, GLOW)
		p.both(3, -4, -4, 1, 2, 1, L.Steel)
		p.box(-5, -4, 2, 10, 7, 1, L.Sub)
		p.box(-2, -2, 3, 4, 3, 1, L.Steel, METAL)
		-- khăn dày quanh cổ, hai đuôi rất dài
		p.box(-5, 2, -5, 10, 3, 10, silk)
		p.box(-5, 2, -5, 10, 1, 10, lo(silk, 0.3))
		p.box(-4, 3, -6, 5, 2, 1, hi(silk, 0.16))
		p.box(-2, 1, 5, 4, 4, 1, hi(silk, 0.16))
		p.twin("Scarf", 2, 3, 5, function(q)
			q.box(1, -3, 6, 4, 6, 1, silk)
		end)
		for _, s in { "L", "R" } do
			local q = p.mirror(if s == "L" then -1 else 1)
			q.on("Scarf" .. s .. "2", 4, -3, 6)
			q.box(3, -8, 6, 5, 5, 1, lo(silk, 0.2))
			q.on("Scarf" .. s .. "3", 7, -8, 6)
			q.box(6, -12, 6, 4, 4, 1, silk)
			q.box(6, -13, 6, 1, 1, 1, h.A)
			q.box(8, -13, 6, 2, 1, 1, h.A)
		end
	end,
	Waist = function(p, h)
		local L = h.Look
		p.box(-5, -1, -4, 10, 2, 8, L.Sub)
		p.box(-5, 0, -5, 10, 1, 1, L.Steel, METAL)
		p.both(1, -1, -5, 1, 2, 1, h.A)
		p.box(-5, -4, -5, 3, 4, 2, L.Sub)
		p.box(-5, -1, -6, 3, 1, 1, L.Steel)
		-- vạt áo ninja xẻ dài
		p.on("Front", 0, -1, -5)
		p.box(-2, -6, -5, 3, 5, 1, L.Main)
		p.box(-2, -8, -5, 2, 2, 1, L.Scarf)
		p.twin("Tail", 3, -1, 3, function(q)
			q.box(1, -6, 4, 4, 5, 1, L.Sub)
			q.box(2, -9, 4, 3, 3, 1, L.Sub)
			q.box(4, -10, 4, 1, 2, 1, h.A)
		end)
	end,
	UpperArm = function(p, h, side)
		local L = h.Look
		p.box(0, 1, -4, 6, 3, 8, L.Sub)
		p.box(1, 0, -4, 6, 1, 8, h.A)
		p.box(1, 4, -3, 5, 1, 6, L.Steel, METAL)
		p.box(6, 3, -1, 2, 2, 2, L.Steel, METAL)
		p.box(7, 5, -1, 1, 3, 2, L.Steel, METAL)
	end,
	LowerArm = function(p, h)
		local L = h.Look
		p.box(0, -2, -3, 5, 4, 6, L.Sub)
		p.box(1, -1, -4, 5, 3, 7, L.Steel, METAL)
		p.box(1, 0, -5, 4, 1, 1, h.A, GLOW)
		-- lưỡi dao khuỷu tay
		p.box(5, 1, 1, 1, 2, 3, L.Steel, METAL)
		p.box(5, 2, 4, 1, 3, 2, hi(L.Steel, 0.4), METAL)
	end,
	Hand = function(p, h)
		local L = h.Look
		p.box(0, -1, -3, 5, 2, 6, L.Main)
		for _, x in { 0, 2, 4 } do -- vuốt
			p.box(x, -3, -4, 1, 3, 1, hi(L.Steel, 0.4), METAL)
		end
	end,
	UpperLeg = function(p, h, side)
		local L = h.Look
		p.box(1, -2, -3, 4, 5, 6, L.Main)
		if side > 0 then
			p.box(1, 0, -4, 5, 1, 7, L.Scarf)
			p.box(5, -2, -2, 1, 3, 1, L.Steel, METAL)
			p.box(5, -2, 0, 1, 3, 1, L.Steel, METAL)
		else
			p.box(1, -1, -4, 5, 2, 7, L.Sub)
		end
	end,
	LowerLeg = function(p, h)
		local L = h.Look
		p.box(1, -2, -3, 4, 5, 6, L.Sub)
		p.box(1, 0, -4, 4, 3, 1, L.Steel, METAL)
		p.box(2, 3, -5, 2, 1, 2, L.Steel, METAL)
		p.box(1, -1, -4, 5, 1, 7, L.Scarf)
	end,
	Foot = function(p, h)
		local L = h.Look
		p.box(1, 0, -4, 5, 2, 7, L.Main)
		p.box(1, 0, -6, 2, 1, 2, L.Sub)
		p.box(4, 0, -6, 2, 1, 2, L.Sub)
	end,
}

Outfits.voidking = {
	Head = function(p, h)
		local L = h.Look
		local c, tip, iron, void = L.HairColor, L.HairTip, L.Iron, h.A
		skull(p, c, -4)
		p.box(-5, 3, -5, 10, 2, 1, c)
		bangs(p, 4, -5, { { -5, 1, -4 }, { -4, 1, 0 }, { 3, 1, 1 }, { 4, 1, -5 } }, c)
		bangs(p, 5, -6, { { -3, 2, 1 }, { -1, 1, -1 }, { 0, 1, 2 }, { 1, 2, 2 } }, c)
		p.box(-1, -2, -6, 1, 1, 1, tip)
		p.spike(4, -2, 1, 3, 3, 4, 1, -2, 1, 2, c, tip)
		p.spike(-7, -2, 1, 3, 3, 4, 0, -2, 1, 2, c, tip)
		p.on("Hair", 0, 1, 4)
		strands(p, 3, 4, 1, { { -5, 2, -3, 0 }, { -3, 2, -4, 1 }, { -1, 2, -3, 0, tip }, { 1, 2, -4, 1 }, { 3, 2, -3, 0 } }, c)
		p.on()
		-- vương miện gai pha lê
		p.box(-5, 5, -6, 10, 2, 1, iron, METAL)
		p.both(5, 5, -6, 1, 2, 11, iron, METAL)
		p.box(-5, 5, 5, 10, 2, 1, iron, METAL)
		p.box(-1, 6, -7, 2, 5, 2, void, GLOW)
		p.both(1, 7, -6, 1, 2, 1, iron, METAL)
		p.both(3, 7, -6, 2, 3, 2, L.Shard)
		p.both(5, 7, -1, 1, 3, 2, L.Shard)
		p.box(-1, 7, 4, 2, 3, 2, L.Shard)
		-- sừng khổng lồ cong vào trong
		p.both(6, 2, -2, 3, 3, 3, L.Horn)
		p.both(8, 4, -2, 3, 3, 3, L.Horn)
		p.both(9, 7, -2, 2, 3, 2, hi(L.Horn, 0.16))
		p.both(8, 10, -2, 2, 2, 2, void)
	end,
	Torso = function(p, h, _, wings)
		local L = h.Look
		local c, iron, void = L.Main, L.Iron, h.A
		p.box(-5, -4, -3, 10, 8, 6, c)
		-- giáp ngực, lõi hư không và khe nứt sáng
		p.both(1, 0, -5, 4, 4, 2, iron, METAL)
		p.both(2, -3, -4, 3, 3, 1, iron, METAL)
		p.both(2, 3, -6, 3, 1, 1, L.Gold, METAL)
		p.box(-2, -1, -6, 4, 4, 1, L.Gold, METAL)
		p.box(-1, 0, -7, 2, 2, 1, void, GLOW)
		p.box(0, -4, -4, 1, 3, 1, void, GLOW)
		p.both(1, -3, -4, 1, 1, 1, void, GLOW)
		p.box(-5, -4, 2, 10, 8, 2, iron, METAL)
		-- cổ áo dựng cao
		p.both(6, 3, 1, 1, 4, 6, L.Cape)
		p.both(6, 7, 3, 1, 2, 4, L.Cape)
		p.box(-6, 3, 7, 12, 5, 1, L.Cape)
		p.box(-5, 3, 6, 10, 5, 1, L.Lining)
		p.both(4, 8, 7, 3, 3, 1, L.Cape)
		p.box(-1, 8, 7, 2, 2, 1, L.Cape)
		p.both(5, 11, 7, 1, 1, 1, void)
		p.box(-2, 3, 8, 4, 4, 1, L.Gold, METAL)
		p.box(-1, 4, 9, 2, 2, 1, void, GLOW)
		if not wings then
			p.on("Cape", 0, 3, 6)
			p.box(-5, -4, 6, 10, 7, 1, L.Cape)
			p.both(3, -4, 7, 1, 6, 1, L.Lining)
			p.on("Cape2", 0, -4, 6)
			p.box(-6, -9, 6, 12, 5, 1, L.Cape)
			p.both(3, -8, 7, 1, 4, 1, L.Lining)
			p.box(-7, -13, 6, 3, 4, 1, L.Cape)
			p.box(-1, -14, 6, 3, 5, 1, L.Cape)
			p.box(4, -12, 6, 3, 3, 1, L.Cape)
			p.box(-7, -14, 6, 1, 1, 1, void)
			p.box(0, -15, 6, 1, 1, 1, void)
			p.box(6, -13, 6, 1, 1, 1, void)
			p.on()
		end
	end,
	Waist = function(p, h)
		local L = h.Look
		p.box(-5, -1, -4, 10, 2, 8, L.Gold, METAL)
		p.box(-2, -1, -6, 4, 2, 2, L.Iron, METAL)
		p.box(-1, -1, -7, 2, 2, 1, h.A, GLOW)
		p.on("Front", 0, -1, -5)
		p.box(-2, -6, -6, 4, 5, 1, L.Cape)
		p.box(-2, -8, -6, 1, 2, 1, L.Cape)
		p.box(0, -9, -6, 2, 3, 1, L.Cape)
		p.box(-1, -5, -7, 2, 3, 1, L.Gold, METAL)
		p.on()
	end,
	UpperArm = function(p, h)
		local L = h.Look
		-- giáp vai ba gai
		p.box(0, -2, -3, 6, 3, 6, L.Main)
		p.box(0, 0, -5, 8, 2, 10, L.Gold, METAL)
		p.box(0, 1, -5, 8, 3, 10, L.Iron, METAL)
		p.box(1, 4, -4, 6, 1, 8, hi(L.Iron, 0.16), METAL)
		p.box(2, 5, -3, 2, 2, 2, L.Iron, METAL)
		p.box(4, 5, 0, 3, 3, 3, L.Iron, METAL)
		p.box(5, 8, 1, 2, 3, 2, h.A, GLOW)
	end,
	LowerArm = function(p, h)
		local L = h.Look
		p.box(0, -2, -4, 6, 4, 8, L.Iron, METAL)
		p.box(0, 1, -4, 7, 1, 8, L.Gold, METAL)
		p.box(1, -1, -5, 3, 1, 1, h.A, GLOW)
	end,
	Hand = function(p, h)
		local L = h.Look
		p.box(0, -1, -3, 5, 2, 6, L.Main)
		p.box(0, -2, -4, 1, 2, 2, L.Iron, METAL)
		p.box(3, -2, -4, 1, 2, 2, L.Iron, METAL)
	end,
	UpperLeg = function(p, h)
		local L = h.Look
		p.box(1, -2, -3, 4, 4, 6, L.Main)
		p.box(2, 0, -5, 5, 3, 10, L.Iron, METAL)
		p.box(2, -1, -5, 5, 1, 10, L.Gold, METAL)
	end,
	LowerLeg = function(p, h)
		local L = h.Look
		p.box(1, -2, -4, 5, 5, 7, L.Iron, METAL)
		p.box(1, 2, -5, 4, 2, 2, L.Gold, METAL)
		p.box(2, 3, -6, 2, 2, 2, L.Shard)
		p.box(3, -2, -5, 1, 4, 1, h.A, GLOW)
	end,
	Foot = function(p, h)
		local L = h.Look
		p.box(1, 0, -5, 5, 2, 8, L.Iron, METAL)
		p.box(2, 0, -7, 3, 1, 2, L.Gold, METAL)
	end,
}

Outfits.emperor = {
	Head = function(p, h)
		local L = h.Look
		local c, tip, gold, red = L.HairColor, L.HairTip, L.Gold, L.Cape
		skull(p, c, -4)
		-- tóc rẽ ngôi, lộ ấn giữa trán, tóc mai dài
		p.both(1, 4, -5, 4, 1, 1, c)
		p.both(2, 3, -5, 3, 1, 1, c)
		p.both(3, 2, -5, 2, 1, 1, c)
		p.both(4, -7, -5, 2, 11, 3, c)
		p.both(4, -9, -5, 1, 2, 2, tip)
		p.both(4, -3, -6, 2, 1, 4, gold)
		p.on("Hair", 0, 1, 4)
		strands(p, 3, 4, 1, { { -5, 2, -5, 0 }, { -3, 2, -7, 1, tip }, { -1, 2, -8, 0 }, { 1, 2, -7, 1, tip }, { 3, 2, -5, 0 } }, c)
		p.box(-2, -3, 5, 4, 1, 1, gold, METAL)
		p.on()
		-- mũ miện: đai vàng, tấm bản phẳng, chuỗi ngọc rủ hai đầu
		p.box(-5, 5, -6, 10, 2, 11, gold, METAL)
		p.box(-1, 5, -7, 2, 3, 1, L.Jade, GLOW)
		p.box(-2, 7, -3, 4, 2, 6, red)
		p.box(-3, 9, -8, 6, 1, 16, gold, METAL)
		p.box(-3, 10, -7, 6, 1, 14, red)
		for _, x in { -3, -1, 1 } do
			p.box(x + (if x > 0 then 1 else 0), 6, -8, 1, 3, 1, if x == -1 then L.Jade else GOLD)
		end
		p.box(-3, 5, 7, 6, 4, 1, GOLD)
		-- trâm phượng hai bên
		p.both(5, 6, -2, 3, 2, 3, gold, METAL)
		p.both(7, 8, -2, 2, 2, 3, gold, METAL)
		p.both(8, 10, -1, 1, 2, 2, L.Jade)
		p.both(6, 0, -2, 1, 6, 1, red)
	end,
	Torso = function(p, h, _, wings)
		local L = h.Look
		local c, gold, red = L.Main, L.Gold, L.Cape
		p.box(-5, -4, -3, 10, 8, 6, c)
		-- cổ áo chéo đỏ, bổ tử vàng ở bụng
		p.both(1, 1, -4, 2, 3, 1, red)
		p.both(3, 2, -4, 1, 2, 1, gold)
		p.box(-1, 0, -4, 2, 1, 1, red)
		p.box(-2, -4, -4, 4, 3, 1, gold, METAL)
		p.both(3, -3, -4, 2, 1, 1, gold)
		p.both(4, -2, -4, 1, 1, 1, gold)
		p.box(-1, -3, -5, 2, 1, 1, red)
		p.both(4, 3, -4, 1, 2, 8, gold, METAL)
		p.box(-1, 2, -5, 2, 2, 1, L.Jade, GLOW)
		p.box(-5, -4, 2, 10, 8, 1, red)
		-- vòng hào quang mặt trời sau lưng
		p.on("Disc", 0, 7, 8)
		local sun = L.Sun
		p.both(0, 14, 7, 4, 2, 2, gold)
		p.both(0, -2, 7, 4, 2, 2, gold)
		p.both(7, 3, 7, 2, 8, 2, gold)
		p.both(4, 13, 7, 2, 2, 2, gold)
		p.both(6, 11, 7, 2, 2, 2, gold)
		p.both(4, -1, 7, 2, 2, 2, gold)
		p.both(6, 1, 7, 2, 2, 2, gold)
		p.both(0, 13, 7, 3, 1, 1, sun, GLOW)
		p.both(0, 0, 7, 3, 1, 1, sun, GLOW)
		p.both(6, 4, 7, 1, 6, 1, sun, GLOW)
		-- tám tia
		p.box(-1, 16, 7, 2, 2, 1, gold)
		p.box(-1, -4, 7, 2, 2, 1, gold)
		p.both(9, 6, 7, 2, 2, 1, gold)
		p.both(8, 13, 7, 2, 2, 1, gold)
		p.both(8, -1, 7, 2, 2, 1, gold)
		p.on()
		if not wings then
			p.on("Cape", 0, 3, 3)
			p.box(-5, -4, 4, 10, 7, 1, red)
			p.on("Cape2", 0, -4, 5)
			p.box(-6, -13, 6, 12, 10, 1, red)
			p.box(-7, -14, 6, 14, 1, 2, gold)
			p.both(5, -13, 7, 1, 10, 1, gold)
			-- mây vàng thêu
			p.box(-2, -8, 7, 4, 3, 1, gold)
			p.both(2, -9, 7, 2, 2, 1, gold)
			p.box(-1, -10, 7, 2, 2, 1, gold)
			p.box(-1, -7, 8, 2, 1, 1, red)
			p.on()
		end
		-- ba thanh kiếm lơ lửng: hai bên và trên đỉnh
		for i, x in { -12, 0, 12 } do
			local y = if i == 2 then 11 else 6
			p.on("Sword" .. i, x, y + 5, 10)
			p.box(x - 1, y + 2, 10, 2, 7, 1, L.Blade, METAL)
			p.box(x, y + 9, 10, 1, 2, 1, L.Blade, METAL)
			p.box(x, y + 2, 10, 1, 8, 1, sun, GLOW)
			p.box(x - 2, y + 1, 10, 4, 1, 1, gold, METAL)
			p.box(x - 1, y - 2, 10, 2, 3, 1, red)
			p.box(x - 1, y - 3, 10, 2, 1, 1, L.Jade)
		end
		p.on()
	end,
	Waist = function(p, h)
		local L = h.Look
		p.box(-5, -1, -4, 10, 2, 8, L.Cape)
		p.box(-5, 0, -5, 10, 1, 10, L.Gold, METAL)
		p.box(-2, -1, -7, 4, 2, 3, L.Jade)
		-- vạt trước đỏ thêu mây
		p.on("Front", 0, -1, -5)
		p.box(-2, -8, -7, 4, 7, 1, L.Cape)
		p.box(-3, -9, -7, 6, 1, 1, L.Gold)
		p.box(-1, -6, -8, 2, 3, 1, L.Gold)
		p.box(-2, -5, -8, 4, 1, 1, L.Gold)
		p.on()
	end,
	UpperArm = function(p, h)
		local L = h.Look
		-- giáp vai cong vút như mái điện
		p.box(0, -2, -3, 6, 4, 6, L.Main)
		p.box(0, 0, -5, 7, 2, 10, L.Cape)
		p.box(0, 2, -5, 8, 2, 10, L.Gold, METAL)
		p.box(6, 3, -5, 4, 2, 10, L.Gold, METAL)
		p.box(9, 5, -4, 3, 2, 8, L.Gold, METAL)
		p.box(11, 7, -3, 1, 3, 6, L.Sun, GLOW)
		p.box(2, 4, -3, 4, 1, 6, L.Cape)
		p.box(3, 3, -6, 2, 2, 1, L.Jade)
	end,
	LowerArm = function(p, h)
		local L = h.Look
		-- tay áo rộng, lót đỏ
		p.box(0, 0, -4, 7, 3, 8, L.Main)
		p.box(0, -2, -5, 8, 2, 11, L.Main)
		p.box(1, -6, 2, 6, 4, 4, L.Main)
		p.box(1, -7, 2, 6, 1, 4, L.Gold)
		p.box(0, -2, -5, 8, 1, 7, L.Gold)
		p.box(1, -3, -4, 6, 1, 6, L.Cape)
		p.box(7, -4, 3, 1, 3, 2, L.Cape)
	end,
	Hand = function(p, h)
		p.box(0, -1, -3, 5, 2, 6, h.Skin)
	end,
	UpperLeg = function(p, h)
		local L = h.Look
		p.box(0, -2, -5, 6, 5, 10, L.Main)
		p.box(3, -2, -6, 1, 5, 1, L.Gold)
	end,
	LowerLeg = function(p, h)
		local L = h.Look
		p.box(0, 0, -6, 7, 3, 12, L.Main)
		p.box(0, -2, -6, 8, 2, 12, L.Cape)
		p.box(0, -3, -6, 8, 1, 12, L.Gold)
		p.box(4, 0, -7, 3, 1, 1, L.Gold)
		p.box(5, 1, -7, 2, 1, 1, L.Gold)
	end,
	Foot = function(p, h)
		local L = h.Look
		p.box(1, 0, -7, 4, 2, 10, L.Cape)
		p.box(1, 1, -8, 4, 2, 2, L.Gold)
	end,
}

-- ===== Gắn lên avatar và mô hình trưng bày =====
-- At: gốc bút trong mô hình trưng bày. Off: gốc bút so với tâm phần cơ thể thật. Size: cỡ gốc của trục đo. Grow: phóng nhẹ để các mảnh chồng nhau không nhấp nháy
local BODY = {
	{ Part = "Head", Draw = "Head", At = V(0, 23, 0), Off = V(0, 0.45, 0), Size = 1.2, Axis = "Y", Grow = 1.03 * HEAD, Joint = "Head" },
	{ Part = "UpperTorso", Draw = "Torso", At = V(0, 16, 0), Off = V(0, 0, 0), Size = 2, Grow = 1.03, Joint = "Torso" },
	{ Part = "LowerTorso", Draw = "Waist", At = V(0, 11, 0), Off = V(0, 0, 0), Size = 2, Grow = 1.045, Joint = "Torso" },
	{ Part = "UpperArm", Draw = "UpperArm", At = V(5, 17, 0), Off = V(-2.5, 0, 0), Size = 1, Grow = 1.03, Joint = "Arm", Pair = true },
	{ Part = "LowerArm", Draw = "LowerArm", At = V(5, 13, 0), Off = V(-2.5, -0.5, 0), Size = 1, Grow = 1.045, Joint = "Arm", Pair = true },
	{ Part = "Hand", Draw = "Hand", At = V(5, 10, 0), Off = V(-2.5, -0.25, 0), Size = 1, Grow = 1.06, Joint = "Arm", Pair = true },
	{ Part = "UpperLeg", Draw = "UpperLeg", At = V(0, 8, 0), Off = V(-2.5, -0.5, 0), Size = 1, Grow = 1.03, Joint = "Leg", Pair = true },
	{ Part = "LowerLeg", Draw = "LowerLeg", At = V(0, 4, 0), Off = V(-2.5, -0.5, 0), Size = 1, Grow = 1.045, Joint = "Leg", Pair = true },
	{ Part = "Foot", Draw = "Foot", At = V(0, 0, 0), Off = V(-2.5, -0.77, 0), Size = 1, Grow = 1.06, Joint = "Leg", Pair = true },
}

local function drawHead(p, h)
	p.box(-4, -3, -4, 8, 7, 8, h.Skin)
	Outfits[h.Id].Head(p, h)
end

-- Cánh trang bị thay cho áo choàng và cánh riêng của nhân vật
local function drawWings(r, origin: Vector3, h, wings, joint: string?)
	if wings then
		GearModels.addWings(Pen.new(r, origin, joint), -5, 5, wings.A, wings.C, wings.Id, wings.B)
	elseif h.Look.Wings then
		GearModels.addWings(Pen.new(r, origin, joint), -5, 5, h.Look.Wings, h.A, h.Look.WingKind)
	end
end

-- Gắn trang phục lên avatar thật (server). Trả về Model chứa trang phục.
function HeroModels.dress(character: Model, heroId: string, backSet: string?, weaponId: string?)
	local old = character:FindFirstChild("Costume")
	if old then
		old:Destroy()
	end
	local head = character:FindFirstChild("Head") :: any
	if not head or not (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")) then
		return nil
	end
	local costume = Instance.new("Model")
	costume.Name = "Costume"
	costume:SetAttribute("Hero", heroId)
	local hero = Heroes.ById[heroId]
	local outfit = Outfits[heroId]
	local wings = if backSet then Gear.SetById[backSet] else nil
	local cloths = 0

	-- Đầu pixel thay cho đầu gốc
	head.Transparency = 1
	for _, child in head:GetChildren() do
		if child:IsA("Decal") then
			child.Transparency = 1
		end
	end
	for _, body in BODY do
		for _, side in (if body.Pair then { -1, 1 } else { 1 }) :: { number } do
			local name = (if body.Pair then (if side < 0 then "Left" else "Right") else "") .. body.Part
			local part = (character:FindFirstChild(name) or body.Part == "UpperTorso" and character:FindFirstChild("Torso")) :: any
			if not part or not outfit[body.Draw] then
				continue
			end
			local size = math.clamp((if body.Axis == "Y" then part.Size.Y else part.Size.X) / body.Size, 0.6, 1.7)
			local r = Rig.new("Piece", size * body.Grow)
			local p = brush(r, Vector3.zero, side)
			if body.Part == "Head" then
				drawHead(p, hero)
			else
				outfit[body.Draw](p, hero, side, wings)
				if body.Part == "UpperTorso" then
					drawWings(r, Vector3.zero, hero, wings)
				end
			end
			r:build(PX, `dress/{body.Draw}/{side}/{heroId}/{if body.Part == "UpperTorso" then backSet or "" else ""}`, nil, true)
			if body.Part == "Head" then
				putFace(r, hero)
			end
			-- trục của từng món vải: Motion ở máy người chơi tìm theo hai thuộc tính này để đung đưa
			for joint, item in r.Joints do
				if item.Hinge then
					item.Hinge:SetAttribute("Cloth", joint)
					item.Hinge:SetAttribute("Rest", item.Pivot)
					cloths += 1
				end
			end
			r.Model:PivotTo(part.CFrame * CF(body.Off.X * side * PX * size, body.Off.Y * PX * size, 0))
			r.Root.Anchored = false
			r.Root.Massless = true
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = part
			weld.Part1 = r.Root
			weld.Parent = r.Root
			r.Model.Parent = costume
		end
	end
	costume:SetAttribute("Cloths", cloths)
	-- song đao, song quạt: tay trái cầm thêm một chiếc
	local hand = character:FindFirstChild("LeftHand") :: any
	if weaponId and hand and GearModels.OffHand[hero.Style] then
		local w = GearModels.weapon(weaponId, 0.9, hero.Style)
		w.Model:PivotTo(hand.CFrame * CF(0, -0.1, -0.2) * A(math.rad(-90), 0, 0))
		w.Root.Anchored = false
		w.Root.Massless = true
		w.Root.Name = "OffHand"
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = hand
		weld.Part1 = w.Root
		weld.Parent = w.Root
		w.Model.Name = "OffHand"
		w.Model.Parent = costume
	end
	costume.Parent = character
	return costume
end

-- Khớp vải của mô hình trưng bày: tóc theo đầu, khăn và tà áo theo thân; áo choàng, cánh, kiếm bay giữ khớp riêng
local KEEP = { Cape = "Cape", Sword = "Swords", Wing = "Wing" }
local function flatten(base: string)
	return function(name: string): string
		for key, to in KEEP do
			if string.sub(name, 1, #key) == key then
				return if key == "Wing" then name else to
			end
		end
		return base
	end
end

-- Mô hình trưng bày (chân ở y = 0, mặt hướng -Z)
function HeroModels.rig(heroId: string, weaponId: string?, wingSet: string?)
	local h = Heroes.ById[heroId]
	local r = Rig.new(h.Name)
	local outfit = Outfits[heroId]
	local wings = if wingSet then Gear.SetById[wingSet] else nil
	-- thân người trơn, cùng cỡ với avatar R15
	local bare = Pen.new(r, Vector3.zero, "Torso")
	local FLAT = { Flat = true }
	bare.box(-5, 10, -2, 10, 10, 4, h.Shirt, FLAT)
	bare.both(5, 9, -2, 5, 11, 4, h.Shirt, { Flat = true, Joint = "Arm", Side = true, Pivot = V(7.5, 19, 0) })
	bare.both(0, 0, -2, 5, 10, 4, h.Pants, { Flat = true, Joint = "Leg", Side = true, Pivot = V(2.5, 10, 0) })
	for _, body in BODY do
		for _, side in (if body.Pair then { -1, 1 } else { 1 }) :: { number } do
			local joint = body.Joint .. (if body.Pair then (if side < 0 then "L" else "R") else "")
			if body.Part ~= "Head" and outfit[body.Draw] then
				outfit[body.Draw](brush(r, V(body.At.X * side, body.At.Y, body.At.Z), side, joint, flatten(joint)), h, side, wings)
			end
		end
	end
	drawWings(r, V(0, 16, 0), h, wings, "Torso")
	r:build(PX, `hero/{heroId}/{wingSet or ""}`)
	-- đầu dựng ở cỡ riêng rồi ghép vào cùng một gốc
	local top = Rig.new("Head", HEAD)
	drawHead(brush(top, Vector3.zero, 1, "Head", flatten("Head")), h)
	top.Pivots.Head = V(0, -3, 0) * PX
	top:build(PX, "hero/head/" .. heroId)
	putFace(top, h)
	local at = CF(0, (20 + 3 * HEAD) * PX, 0)
	for _, item in top.Joints.Head.Welds do
		local part = item.Weld.Part1
		item.Weld.Part0, item.Weld.C0 = r.Root, at * item.Weld.C0
		part.CFrame = r.Root.CFrame * item.Weld.C0
		part.Parent = r.Model
	end
	top.Model:Destroy()
	r.Joints.Head = { Pivot = CF(0, 20 * PX, 0), Welds = top.Joints.Head.Welds }
	if weaponId then
		r.Focus = { Center = V(0, 3, 0), Size = 7.8 } -- canh khung hình theo thân người, không theo mũi kiếm
		for _, side in (if GearModels.OffHand[h.Style] then { 1, -1 } else { 1 }) :: { number } do
			local w = GearModels.weapon(weaponId, 0.85, h.Style)
			-- cung dựng đứng, xoay chéo để thấy rõ dáng; vũ khí khác chĩa ra trước
			w.Model:PivotTo(r.Root.CFrame * CF(1.5 * side, 2, -0.5) * (if h.Style == "archer" then A(0, math.rad(-62), 0) * A(math.rad(8), 0, 0) else A(math.rad(-62), 0, 0)))
			for _, part in w.Model:GetChildren() do
				if part ~= w.Root then
					part.Parent = r.Model
				end
			end
			w.Model:Destroy()
		end
	end
	return r
end

-- Riêng cái đầu, để vẽ chân dung nhỏ (bản đồ nhỏ)
function HeroModels.face(heroId: string)
	local r = HeroModels.rig(heroId)
	local keep: { [Instance]: boolean } = { [r.Root] = true }
	for _, item in r.Joints.Head.Welds do
		keep[item.Weld.Part1] = true
	end
	for _, part in r.Model:GetDescendants() do
		if part:IsA("BasePart") and not keep[part] then
			part:Destroy()
		end
	end
	r.Focus = { Center = V(0, (20 + 4.5 * HEAD) * PX, 0), Size = 11 * HEAD * PX }
	return r
end

return HeroModels
