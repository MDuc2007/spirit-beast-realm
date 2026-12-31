--[[
	Bút vẽ đồ vật bằng hộp xoay: mọi toạ độ tính bằng stud quanh gốc CF, nhân với cỡ S.
	Dùng chung cho cây đá (Nature), lều đèn thùng (Goods), trại (Camp).
]]
local Build = require(script.Parent.Build)
local part = Build.part
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB

local Pen = {}

-- bóng ngả tím xanh, sáng ngả ấm
function Pen.lit(c: Color3, k: number): Color3
	return c:Lerp(rgb(255, 250, 214), k)
end
function Pen.dim(c: Color3, k: number): Color3
	return c:Lerp(rgb(26, 24, 62), k)
end

-- Bút vẽ quanh gốc cây: M = model, CF = gốc, S = cỡ
export type Pen = { M: any, CF: CFrame, S: number }

-- Hộp có tâm (x, y, z); yaw xoay quanh trục đứng trước, rồi mới ngả pitch, roll
function Pen.put(c: Pen, x: number, y: number, z: number, w: number, h: number, d: number, color: Color3, opts: any?, yaw: number?, pitch: number?, roll: number?): any
	local at = c.CF * CF(x * c.S, y * c.S, z * c.S)
	if yaw then
		at *= A(0, yaw, 0)
	end
	if pitch or roll then
		at *= A(pitch or 0, 0, roll or 0)
	end
	return part(c.M, V(w, h, d) * c.S, at, color, opts)
end

-- Khúc nối hai điểm: thân cong, cành, rễ, xương. spin: xoay quanh trục của khúc
function Pen.limb(c: Pen, a: Vector3, b: Vector3, w: number, color: Color3, opts: any?, thick: number?, spin: number?): any
	local way = b - a
	local axis = V(0, 1, 0):Cross(way.Unit)
	local turn = if axis.Magnitude < 1e-3 then CF() else CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(way.Unit.Y, -1, 1)))
	return part(c.M, V(w, way.Magnitude + w * 0.35, thick or w) * c.S, c.CF * CF((a + b) / 2 * c.S) * turn * A(0, spin or 0, 0), color, opts)
end

return Pen
