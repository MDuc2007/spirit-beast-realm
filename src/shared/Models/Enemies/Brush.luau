--[[
	Bút vẽ quái. Đơn vị là pixel nguyên: x sang phải, y lên trên, z âm là phía trước mặt, gốc ở giữa hai chân.
	pen(khớp?, x, y, z, soi?): bút gắn vào một khớp có trục ở (x, y, z).
	soi = true: mỗi nét vẽ hai bản đối xứng, khớp thêm hậu tố L (x âm) và R (x dương).
	Nét nào cũng có dạng (x, y, z, w, h, d, màu, chất): góc nhỏ nhất rồi tới kích thước.
	chất: Brush.FLAT không tô sáng tối, GLOW phát sáng, METAL kim loại, Brush.clear(t) trong suốt.
]]
local PX = require(script.Parent.Parent.Pen).PX
local SMOOTH = not require(script.Parent.Parent.Parent.Look).Pixel -- bản thường: góc bo bằng trụ tròn thật

local V, CF = Vector3.new, CFrame.new
local WARM, COLD = Color3.fromRGB(255, 246, 214), Color3.fromRGB(32, 18, 74)

local Brush = {
	PX = PX,
	FLAT = { Flat = true },
	GLOW = { Material = Enum.Material.Neon, Flat = true },
	METAL = { Material = Enum.Material.Metal },
	STEEL = { Material = Enum.Material.Metal, Flat = true },
	INK = Color3.fromRGB(28, 20, 40),
	WHITE = Color3.fromRGB(255, 255, 255),
	GOLD = Color3.fromRGB(255, 204, 64),
}
export type Pen = any

function Brush.clear(t: number)
	return { Transparency = t, Flat = true }
end
-- Sáng ngả ấm, tối ngả tím
function Brush.hi(color: Color3, k: number?): Color3
	return color:Lerp(WARM, k or 0.25)
end
function Brush.lo(color: Color3, k: number?): Color3
	return color:Lerp(COLD, k or 0.28)
end

function Brush.new(r)
	return function(joint: string?, jx: number?, jy: number?, jz: number?, mirror: boolean?): Pen
		local pen = {}
		local function put(x, y, z, w, h, d, color, style, shape, side: number, slope: string?)
			style = style or {}
			r:add({
				Size = V(w, h, d) * PX, CF = CF(V((x + w / 2) * side, y + h / 2, z + d / 2) * PX), Color = color, Shape = shape,
				Material = style.Material, Flat = style.Flat, Transparency = style.Transparency, Slope = slope or "any",
				Joint = joint and (if mirror then joint .. (if side < 0 then "L" else "R") else joint),
				Pivot = joint and jx and V(jx * (if mirror then side else 1), jy :: number, jz :: number) * PX,
			})
		end
		function pen.box(x, y, z, w, h, d, color, style)
			put(x, y, z, w, h, d, color, style, nil, 1)
			if mirror then
				put(x, y, z, w, h, d, color, style, nil, -1)
			end
		end
		-- Hai hộp đối xứng qua x = 0 trong cùng một khớp
		function pen.duo(x, y, z, w, h, d, color, style)
			put(x, y, z, w, h, d, color, style, nil, 1)
			put(x, y, z, w, h, d, color, style, nil, -1)
		end
		-- Vẽ lên lớp ngoài cùng ở mặt trước, thay ô đang có (mắt, miệng). duo = true: thêm bản đối xứng
		function pen.decal(x, y, z, w, h, color, style, duo)
			for _, side in (if duo then { 1, -1 } else { 1 }) :: { number } do
				r:add({
					Size = V(w, h, 1) * PX, CF = CF(V((x + w / 2) * side, y + h / 2, z + 0.5) * PX), Color = color, Decal = true,
					Material = style and style.Material, Joint = joint, Pivot = joint and jx and V(jx, jy :: number, jz :: number) * PX,
				})
			end
		end
		function pen.oval(x, y, z, w, h, d, color, style)
			put(x, y, z, w, h, d, color, style, "Sphere", 1)
			if mirror then
				put(x, y, z, w, h, d, color, style, "Sphere", -1)
			end
		end
		-- Trụ tròn thật; along = trục trụ chạy dọc theo ("y" hoặc "z")
		local function rod(x, y, z, w, h, d, color, style, along: string)
			for _, side in (if mirror then { 1, -1 } else { 1 }) :: { number } do
				style = style or {}
				local long = if along == "y" then h else d
				local wide = if along == "y" then math.min(w, d) else math.min(w, h)
				r:add({
					Size = V(long, wide, wide) * PX, Color = color, Shape = "Cylinder", Material = style.Material, Flat = style.Flat, Transparency = style.Transparency,
					CF = CF(V((x + w / 2) * side, y + h / 2, z + d / 2) * PX) * (if along == "y" then CFrame.Angles(0, 0, math.pi / 2) else CFrame.Angles(0, math.pi / 2, 0)),
					Joint = joint and (if mirror then joint .. (if side < 0 then "L" else "R") else joint),
					Pivot = joint and jx and V(jx * (if mirror then side else 1), jy :: number, jz :: number) * PX,
				})
			end
		end
		-- Hộp vát bốn cạnh đứng: thân cây, đầu, thân người
		function pen.drum(x, y, z, w, h, d, color, style, cut)
			local c = cut or 1
			if SMOOTH then
				c = math.min(c * 1.4, w / 2, d / 2)
				if c >= math.min(w, d) * 0.3 and math.abs(w - d) < 2 or style and style.Transparency then
					rod(x, y, z, w, h, d, color, style, "y")
					return
				end
				for _, q in { { x, z }, { x + w - 2 * c, z }, { x, z + d - 2 * c }, { x + w - 2 * c, z + d - 2 * c } } do
					rod(q[1], y, q[2], 2 * c, h, 2 * c, color, style, "y")
				end
			end
			pen.box(x + c, y, z, w - 2 * c, h, d, color, style)
			pen.box(x, y, z + c, w, h, d - 2 * c, color, style)
			if c >= 3 and not SMOOTH then -- vát to thì thêm một nấc cho tròn
				local e = c // 2
				pen.box(x + e, y, z + e, w - 2 * e, h, d - 2 * e, color, style)
			end
		end
		-- Hộp vát bốn cạnh dọc theo z: thân thú, bụng ong, cổ
		function pen.pipe(x, y, z, w, h, d, color, style, cut)
			local c = cut or 1
			if SMOOTH then
				c = math.min(c * 1.4, w / 2, h / 2)
				for _, q in { { x, y }, { x + w - 2 * c, y }, { x, y + h - 2 * c }, { x + w - 2 * c, y + h - 2 * c } } do
					rod(q[1], q[2], z, 2 * c, 2 * c, d, color, style, "z")
				end
			end
			pen.box(x + c, y, z, w - 2 * c, h, d, color, style)
			pen.box(x, y + c, z, w, h - 2 * c, d, color, style)
		end
		local function slab(x, y, z, w, h, d, color, style, slope: string)
			put(x, y, z, w, h, d, color, style, nil, 1, slope)
			if mirror then
				put(x, y, z, w, h, d, color, style, nil, -1, slope)
			end
		end
		-- Tranh nhìn từ trước: rows từ trên xuống, cột từ trái (x) sang phải. ink[ký tự] = { màu, chất? }
		function pen.art(rows: { string }, ink, x: number, y: number, z: number, depth: number?)
			for i, row in rows do
				local c = 1
				while c <= #row do
					local ch, w = row:sub(c, c), 1
					while row:sub(c + w, c + w) == ch do
						w += 1
					end
					if ink[ch] then
						slab(x + c - 1, y + #rows - i, z, w, 1, depth or 1, ink[ch][1], ink[ch][2] or Brush.FLAT, "xy")
					end
					c += w
				end
			end
		end
		-- Tranh nhìn từ bên hông: cột từ trước (z) ra sau, dày thick theo x
		function pen.side(rows: { string }, ink, x: number, y: number, z: number, thick: number?)
			for i, row in rows do
				local c = 1
				while c <= #row do
					local ch, w = row:sub(c, c), 1
					while row:sub(c + w, c + w) == ch do
						w += 1
					end
					if ink[ch] then
						slab(x, y + #rows - i, z + c - 1, thick or 1, 1, w, ink[ch][1], ink[ch][2] or Brush.FLAT, "zy")
					end
					c += w
				end
			end
		end
		return pen
	end
end

return Brush
