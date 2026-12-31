-- Bút vẽ theo đơn vị pixel: toạ độ nguyên, gốc đặt tuỳ ý. Dùng cho nhân vật, vũ khí và vật phẩm.
local Pen = {}
Pen.PX = 0.2 -- cạnh một pixel (stud)

local V, CF = Vector3.new, CFrame.new
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.fromRGB(24, 18, 40)

function Pen.light(color: Color3, k: number?): Color3
	return color:Lerp(WHITE, k or 0.3)
end
function Pen.dark(color: Color3, k: number?): Color3
	return color:Lerp(BLACK, k or 0.35)
end

-- r: Rig. origin: gốc toạ độ tính bằng pixel. joint: nhóm khớp mặc định. px: cạnh pixel riêng (vũ khí, vật phẩm vẽ mịn hơn)
function Pen.new(r, origin: Vector3, joint: string?, px: number?)
	local P = px or Pen.PX
	local pen = {}

	-- Hộp: góc nhỏ nhất (x, y, z) và kích thước (w, h, d). opts: Material, Flat, Joint, Pivot
	function pen.box(x: number, y: number, z: number, w: number, h: number, d: number, color: Color3, opts)
		opts = opts or {}
		r:add({
			Size = V(w, h, d) * P, CF = CF((V(x + w / 2, y + h / 2, z + d / 2) + origin) * P), Color = color,
			Material = opts.Material, Flat = opts.Flat, Joint = opts.Joint or joint, Pivot = opts.Pivot and (opts.Pivot + origin) * P, Slope = opts.Slope,
		})
	end
	-- Hai hộp đối xứng trái phải. Joint thêm hậu tố L/R khi opts.Side = true
	function pen.both(x: number, y: number, z: number, w: number, h: number, d: number, color: Color3, opts)
		opts = opts or {}
		for _, side in { -1, 1 } do
			local o = table.clone(opts)
			if opts.Side then
				o.Joint = opts.Joint .. (if side < 0 then "L" else "R")
				o.Pivot = opts.Pivot and V(opts.Pivot.X * side, opts.Pivot.Y, opts.Pivot.Z)
			end
			pen.box(if side > 0 then x else -x - w, y, z, w, h, d, color, o)
		end
	end
	-- Đĩa tròn nằm ngang, tâm (0, y, 0)
	function pen.disc(y: number, radius: number, h: number, color: Color3, opts)
		opts = opts or {}
		r:add({
			Size = V(h, radius * 2, radius * 2) * P, CF = CF((V(0, y + h / 2, 0) + origin) * P) * CFrame.Angles(0, 0, math.rad(90)), Color = color,
			Shape = "Cylinder", Material = opts.Material, Flat = opts.Flat, Joint = opts.Joint or joint,
		})
	end
	--[[
		Tranh pixel: rows từ trên xuống. palette[ký tự] = { Màu, Material?, độ dày? }
		x, y: ô góc dưới bên trái. shift(cột) lùi về sau theo cột. flip lật trái phải quanh x = 0.
	]]
	function pen.sprite(rows: { string }, palette, x: number, y: number, z: number, opts)
		opts = opts or {}
		local n = #rows
		for i, row in rows do
			local c = 1
			while c <= #row do
				local ch = row:sub(c, c)
				local ink = palette[ch]
				local w = 1
				while ink and row:sub(c + w, c + w) == ch and not opts.Shift do
					w += 1
				end
				if ink then
					local depth = ink[3] or opts.Depth or 1
					local left = x + c - 1
					if opts.Flip then
						left = -left - w
					end
					pen.box(left, y + n - i, z - (depth - 1) // 2 + (if opts.Shift then opts.Shift(c - 1) else 0), w, 1, depth, ink[1], { Material = ink[2], Flat = true, Joint = opts.Joint, Pivot = opts.Pivot, Slope = "xy" })
				end
				c += w
			end
		end
	end
	-- Tranh pixel phồng: càng vào giữa càng dày, nên viên ngọc, mặt dây trông như khối thật. bulge: số bậc phồng
	function pen.relief(rows: { string }, palette, x: number, y: number, z: number, bulge: number, opts)
		opts = opts or {}
		local n = #rows
		local dist = {}
		local function solid(i: number, c: number): boolean
			local row = rows[i]
			return row ~= nil and c >= 1 and c <= #row and palette[row:sub(c, c)] ~= nil
		end
		for i, row in rows do
			dist[i] = {}
			for c = 1, #row do
				local d = 0
				while d <= bulge and solid(i, c) and solid(i - d, c) and solid(i + d, c) and solid(i, c - d) and solid(i, c + d) do
					d += 1
				end
				dist[i][c] = d
			end
		end
		for i, row in rows do
			local c = 1
			while c <= #row do
				local ink = palette[row:sub(c, c)]
				local w = 1
				if ink then
					while row:sub(c + w, c + w) == row:sub(c, c) and dist[i][c + w] == dist[i][c] do
						w += 1
					end
					local half = (dist[i][c] - 1) + (ink[3] or 0)
					pen.box(x + c - 1, y + n - i, z - half, w, 1, half * 2 + 1, ink[1], { Material = ink[2], Flat = true, Joint = opts.Joint, Pivot = opts.Pivot, Slope = "xy" })
				end
				c += w
			end
		end
	end
	return pen
end

return Pen
