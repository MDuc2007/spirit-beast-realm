--[[
	Hình của một đòn trùm trên mặt đất, dùng chung cho cả hai phía: máy chủ hỏi "ai đang đứng trong đó", client vẽ và hỏi "chỗ này có nguy hiểm không".
	Một công thức cho cả hai nên vùng vẽ ra luôn khớp vùng trúng đòn.

	Hình = { Kind, Pos, At, ... }. At = bao nhiêu giây sau khi báo thì đánh. Last = còn cháy thêm bao lâu (không có = đánh một nhịp rồi hết).
	  circle : tròn Radius
	  ring   : vành từ Inner tới Radius (trong Inner là an toàn)
	  arena  : cả sân Radius, trừ các ô Safe = { Vector3 } bán kính SafeRadius
	  line   : dải dài Length rộng Width từ Pos theo Dir. Both = kéo cả về phía sau. Count = nhiều dải chia đều vòng tròn
	  cone   : quạt bán kính Radius, nửa góc Angle (radian) quanh Dir. Count = nhiều quạt chia đều
	  wave   : vòng sóng lan từ tâm ra Radius với tốc độ Speed (stud/giây), nhảy lên để tránh. Last = Radius / Speed
	Layer: vẽ chồng lên hình khác, số lớn nằm trên (các vành lồng nhau).
	line, cone có Spin (radian/giây) thì quét vòng trong lúc Last.
]]
local Hazard = {}
local PI2 = math.pi * 2

export type Shape = {
	Kind: string, Pos: Vector3, At: number, Last: number?, Radius: number?, Inner: number?, Length: number?, Width: number?, Angle: number?,
	Dir: Vector3?, Both: boolean?, Count: number?, Spin: number?, Speed: number?, Safe: { Vector3 }?, SafeRadius: number?, Every: number?, Layer: number?, Fx: string?,
}

Hazard.WaveWidth = 3.4 -- bề dày mào sóng
Hazard.Hop = 1.8 -- chân cao hơn mặt đất chừng này là đã nhảy qua sóng
local STAND = 3 -- tâm người đứng cao hơn mặt đất

function Hazard.ends(s): number
	return s.At + (s.Last or 0)
end

-- Góc của hình lúc t giây sau khi báo
function Hazard.turn(s, t: number): number
	local base = if s.Dir then math.atan2(s.Dir.Z, s.Dir.X) else 0
	return base + (s.Spin or 0) * math.clamp(t - s.At, 0, s.Last or 0)
end

-- Bán kính mào sóng lúc t
function Hazard.front(s, t: number): number
	return (s.Speed or 0) * math.max(0, t - s.At)
end

-- Góc lệch nhỏ nhất tới một trong Count nhánh, trong khoảng -nửa nhánh .. nửa nhánh
local function off(s, bearing: number, t: number): number
	local gap = PI2 / (s.Count or 1)
	return (bearing - Hazard.turn(s, t) + gap / 2) % gap - gap / 2
end

-- Hình có phủ lên điểm p không, tính vào lúc t giây sau khi báo (sóng: mào có đang ở dưới chân không)
function Hazard.covers(s, p: Vector3, t: number): boolean
	local dx, dz = p.X - s.Pos.X, p.Z - s.Pos.Z
	local d = math.sqrt(dx * dx + dz * dz)
	local kind = s.Kind
	if kind == "circle" then
		return d < s.Radius
	elseif kind == "ring" then
		return d >= s.Inner and d < s.Radius
	elseif kind == "arena" then
		if d >= s.Radius then
			return false
		end
		for _, spot in s.Safe or {} do
			local x, z = p.X - spot.X, p.Z - spot.Z
			if x * x + z * z < s.SafeRadius * s.SafeRadius then
				return false
			end
		end
		return true
	elseif kind == "wave" then
		return t >= s.At and d <= s.Radius and math.abs(d - Hazard.front(s, t)) < Hazard.WaveWidth / 2
	elseif kind == "cone" then
		return d < s.Radius and (d < 1 or math.abs(off(s, math.atan2(dz, dx), t)) < s.Angle)
	elseif kind == "line" then
		local gap = PI2 / (s.Count or 1)
		local base = Hazard.turn(s, t)
		for i = 0, (s.Count or 1) - 1 do
			local a = base + i * gap
			local x, z = math.cos(a), math.sin(a)
			local along, side = dx * x + dz * z, dz * x - dx * z
			if along < s.Length and along > (if s.Both then -s.Length else 0) and math.abs(side) < s.Width / 2 then
				return true
			end
		end
	end
	return false
end

-- Đứng yên ở p thì bao nhiêu giây nữa trúng, tính từ lúc t giây sau khi báo. 0 = đang cháy ngay đó, nil = không trúng
function Hazard.hitsIn(s, p: Vector3, t: number): number?
	local last = Hazard.ends(s)
	if t > last then
		return nil
	end
	local from = math.max(t, s.At)
	if s.Kind == "wave" then
		local dx, dz = p.X - s.Pos.X, p.Z - s.Pos.Z
		local d = math.sqrt(dx * dx + dz * dz)
		local at = s.At + d / s.Speed
		return if d < s.Radius and at >= t then at - t else nil
	elseif Hazard.covers(s, p, from) then
		return from - t
	elseif not s.Spin or s.Spin == 0 then
		return nil
	end
	-- hình quét: đi theo chiều quay còn bao nhiêu góc thì mép trước chạm tới
	local dx, dz = p.X - s.Pos.X, p.Z - s.Pos.Z
	local d = math.sqrt(dx * dx + dz * dz)
	if d >= (s.Radius or s.Length) then
		return nil
	end
	local half = if s.Kind == "cone" then s.Angle else math.asin(math.min(1, s.Width / 2 / math.max(d, 0.1)))
	local bearing, turn = math.atan2(dz, dx), Hazard.turn(s, from)
	local best: number? = nil
	for side = 0, if s.Both then 1 else 0 do
		local gap = PI2 / (s.Count or 1)
		local ahead = (if s.Spin > 0 then bearing + side * math.pi - turn else turn - bearing - side * math.pi) % gap
		local wait = math.max(0, ahead - half) / math.abs(s.Spin)
		if from + wait <= last and (not best or wait < best) then
			best = wait
		end
	end
	return if best then from + best - t else nil
end

-- root đứng ở p có đang ở trên cao, qua khỏi sóng không
function Hazard.above(s, p: Vector3): boolean
	return p.Y - s.Pos.Y > STAND + Hazard.Hop
end

return Hazard
