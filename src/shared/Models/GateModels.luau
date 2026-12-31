-- Cổng dịch chuyển: khung đá do máy chủ dựng, phần phát sáng do máy người chơi dựng (sáng hay tắt tuỳ người đó đã mở khoá chưa).
-- y = 0 là mặt đất, mặt trước hướng -Z.
local rgb = Color3.fromRGB
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local WHITE, INK = Color3.new(1, 1, 1), rgb(24, 20, 52)

local GateModels = {}
GateModels.Tile = 1.7 -- cạnh một ô của mặt cổng
GateModels.Middle = V(0, 7.4, 0) -- tâm mặt cổng

-- { kích thước, vị trí, màu, chất liệu }
function GateModels.stone(color: Color3): { any }
	local stone = rgb(150, 146, 172):Lerp(color, 0.14)
	local pale, dark = stone:Lerp(WHITE, 0.22), stone:Lerp(INK, 0.38)
	local list = {
		{ V(21, 1, 8), CF(0, 0.2, 0), dark, M.Slate },
		{ V(17, 1, 6), CF(0, 0.7, 0), stone, M.Cobblestone },
		-- vòm
		{ V(3, 2.6, 3), CF(-4.2, 13.3, 0), stone, M.Slate },
		{ V(3, 2.6, 3), CF(4.2, 13.3, 0), stone, M.Slate },
		{ V(13.6, 2.6, 3.4), CF(0, 15.4, 0), pale, M.Slate },
		{ V(9, 1.4, 4.2), CF(0, 17.2, 0), dark, M.Slate },
		{ V(4, 5, 4.4), CF(0, 16, 0), stone, M.Slate },
	}
	for _, x in { -7, 7 } do
		table.insert(list, { V(5, 2.4, 5), CF(x, 1.8, 0), dark, M.Slate })
		table.insert(list, { V(3.6, 11, 3.6), CF(x, 8, 0), stone, M.Slate })
		table.insert(list, { V(4.4, 1, 4.4), CF(x, 8.4, 0), pale, M.Slate })
		table.insert(list, { V(5, 2, 5), CF(x, 14.2, 0), pale, M.Slate })
		table.insert(list, { V(3, 1.4, 3), CF(x, 15.8, 0), dark, M.Slate })
		-- mảng rêu, tuyết, tro... theo màu của đảo
		table.insert(list, { V(5.4, 0.6, 5.4), CF(x, 3.1, 0), color:Lerp(INK, 0.12), M.SmoothPlastic })
	end
	return list
end

-- Các khối phát sáng: { kích thước, vị trí, loại }
function GateModels.runes(): { any }
	local list = {}
	for _, x in { -7, 7 } do
		for i, y in { 5.2, 7, 10.2, 12 } do
			for _, z in { -1.85, 1.85 } do
				table.insert(list, { V(if i % 2 == 0 then 1.8 else 0.9, 0.9, 0.3), CF(x, y, z), "rune" })
			end
		end
	end
	table.insert(list, { V(2.2, 2.2, 0.4), CF(0, 16, -2.3) * A(0, 0, math.rad(45)), "rune" })
	table.insert(list, { V(2.2, 2.2, 0.4), CF(0, 16, 2.3) * A(0, 0, math.rad(45)), "rune" })
	table.insert(list, { V(2, 3.4, 2), CF(0, 21.4, 0) * A(0, math.rad(45), 0), "crystal" })
	table.insert(list, { V(1.2, 5, 1.2), CF(0, 21.4, 0) * A(0, math.rad(45), 0), "crystal" })
	return list
end

-- Ô của mặt cổng: danh sách { x, y } tính từ tâm, đơn vị ô. Bo hai góc trên theo vòm.
GateModels.Cells = {} :: { { number } }
for row = -3, 3 do
	for col = -2.5, 2.5 do
		if not (row == 3 and math.abs(col) > 1) then
			table.insert(GateModels.Cells, { col, row })
		end
	end
end

-- Ba nấc màu của xoáy tại một ô, thời điểm t: 1 sáng nhất .. 4 tối nhất
function GateModels.swirl(cell: { number }, t: number): number
	local r = math.sqrt(cell[1] ^ 2 + (cell[2] * 0.85) ^ 2)
	local wave = math.sin(math.atan2(cell[2], cell[1]) * 2 + r * 1.5 - t * 3.4)
	return if r < 0.8 or wave > 0.7 then 1 elseif wave > 0.05 then 2 elseif wave > -0.65 then 3 else 4
end
function GateModels.shades(color: Color3): { Color3 }
	return { color:Lerp(WHITE, 0.75), color:Lerp(WHITE, 0.3), color, color:Lerp(INK, 0.4) }
end

-- Bản thu nhỏ cho bảng cổng
function GateModels.rig(color: Color3, on: boolean)
	local model = Instance.new("Model")
	model.Name = "Gate"
	local function part(size: Vector3, cf: CFrame, tint: Color3, material: Enum.Material?)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size, p.CFrame, p.Color, p.Material = size, cf, tint, material or M.SmoothPlastic
		p.Parent = model
		return p
	end
	for _, s in GateModels.stone(if on then color else rgb(120, 118, 140)) do
		part(s[1], s[2], if on then s[3] else s[3]:Lerp(INK, 0.45), s[4])
	end
	local shades = GateModels.shades(color)
	for _, s in GateModels.runes() do
		if s[2].Z < 0.1 then
			part(s[1], s[2], if on then shades[2] else rgb(64, 60, 92), if on then M.Neon else nil)
		end
	end
	if on then
		for _, cell in GateModels.Cells do
			part(V(GateModels.Tile, GateModels.Tile, 0.5), CF(GateModels.Middle + V(cell[1], cell[2], 0) * GateModels.Tile), shades[GateModels.swirl(cell, 0.6)], M.Neon)
		end
	end
	return { Model = model }
end

return GateModels
