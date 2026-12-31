--[[
	Trả lời một chỗ có nguy hiểm không và chạy đi đâu thì an toàn, gom mọi loại báo đòn về một nơi:
	chiêu trùm ("BossSkill"), vòng tròn kiểu cũ ("Telegraph": cú dậm, bẫy, thiên thạch), nổ cả sân ("Blast").
	Dùng cho nút AUTO và mọi chỗ cần né:
	  Danger.at(position)    -> số giây tới lúc chỗ đó trúng đòn nếu đứng yên; 0 = đang cháy ngay đó; nil = an toàn
	  Danger.safe(position)  -> chỗ an toàn gần nhất chạy kịp tới; nil = đang đứng chỗ an toàn rồi
	  Danger.hop(position)   -> số giây tới lúc vòng sóng tới chân, nhảy lên để tránh (nhảy khi còn dưới 0,25); nil = không có sóng. Sóng không tính trong at và safe
	Hình và cách tính ở Shared.Hazard, trùng với máy chủ.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Hazard = require(Shared.Hazard)
local Net = require(Shared.Net)
local WorldMap = require(Shared.WorldMap)
local Zones = require(Shared.Config.Zones)

local Danger = {
	List = {} :: { any }, -- { Shape, Start (os.clock), Boss = mã quái? }
	Margin = 1.6, -- chừa thêm chừng này stud quanh mép
}
local V = Vector3.new
local PI2 = math.pi * 2
local RINGS = { 3, 6, 9, 13, 17, 22, 28, 35, 43 }
local SPOKES = 16
local RUN = 20 -- tốc độ chạy dùng để ước lượng
local AWAY = 1.2 -- chỗ mới phải còn yên ít nhất chừng này giây sau khi tới nơi

function Danger.add(shape, boss: number?)
	table.insert(Danger.List, { Shape = shape, Start = os.clock(), Boss = boss })
end

function Danger.clear(boss: number)
	for i = #Danger.List, 1, -1 do
		if Danger.List[i].Boss == boss then
			table.remove(Danger.List, i)
		end
	end
end

local function prune(now: number)
	for i = #Danger.List, 1, -1 do
		local item = Danger.List[i]
		if now - item.Start > Hazard.ends(item.Shape) + 0.12 then
			table.remove(Danger.List, i)
		end
	end
end

-- Giây tới lúc trúng, chừa lề margin: thử thêm bốn điểm quanh chân
local function soon(position: Vector3, now: number, margin: number): number?
	local best: number? = nil
	for _, item in Danger.List do
		local s = item.Shape
		if s.Kind == "wave" or math.abs(position.Y - s.Pos.Y) > 24 then
			continue
		end
		local t = now - item.Start
		for i = 0, if margin > 0 then 4 else 0 do
			local p = if i == 0 then position else position + V(if i == 1 then margin elseif i == 2 then -margin else 0, 0, if i == 3 then margin elseif i == 4 then -margin else 0)
			local wait = Hazard.hitsIn(s, p, t)
			if wait and (not best or wait < best) then
				best = wait
			end
		end
	end
	return best
end

function Danger.at(position: Vector3): number?
	local now = os.clock()
	prune(now)
	return soon(position, now, 0)
end

-- Vòng sóng gần nhất sắp tới chân
function Danger.hop(position: Vector3): number?
	local now = os.clock()
	prune(now)
	local best: number? = nil
	for _, item in Danger.List do
		if item.Shape.Kind == "wave" then
			local wait = Hazard.hitsIn(item.Shape, position, now - item.Start)
			if wait and (not best or wait < best) then
				best = wait
			end
		end
	end
	return best
end

-- Chỗ đứng được: không xuống nước, không trèo vách; đang ở trong sân trùm thì không chạy ra hào
local function firm(from: Vector3, p: Vector3): boolean
	if from.Y > 280 then
		return true -- phòng riêng: sàn phẳng
	end
	local h = WorldMap.height(p.X, p.Z)
	if h <= WorldMap.WaterLevel or math.abs(h - WorldMap.height(from.X, from.Z)) > 5 then
		return false
	end
	for _, zone in Zones.List do
		local arena = zone.Arena
		if (Vector2.new(from.X, from.Z) - arena).Magnitude < 54 then
			return (Vector2.new(p.X, p.Z) - arena).Magnitude < 52
		end
	end
	return true
end

function Danger.safe(position: Vector3): Vector3?
	local now = os.clock()
	prune(now)
	if not soon(position, now, Danger.Margin * 0.5) then
		return nil
	end
	local best, low = nil, math.huge
	local function try(p: Vector3)
		if not firm(position, p) then
			return
		end
		local gap = (p - position) * V(1, 0, 1)
		local travel = gap.Magnitude / RUN
		local wait = soon(p, now, Danger.Margin)
		local cost = travel
		if wait then
			local spare = wait - travel
			cost += if spare < 0 then 30 - spare elseif spare < AWAY then 12 - spare else 3 / (spare + 1)
		end
		-- đường chạy không băng qua chỗ đang cháy hoặc sắp nổ đúng lúc đi ngang
		for i = 1, 3 do
			local at = soon(position + gap * (i / 4), now, 0)
			if at and at < travel * i / 4 + 0.15 and at > travel * i / 4 - 0.6 then
				cost += 4
			end
		end
		if cost < low then
			best, low = p, cost
		end
	end
	for _, r in RINGS do
		for i = 0, SPOKES - 1 do
			local a = (i + r % 2 / 2) / SPOKES * PI2
			try(position + V(math.cos(a) * r, 0, math.sin(a) * r))
		end
		if low < r / RUN then
			break -- vòng xa hơn không thể tốt hơn
		end
	end
	for _, item in Danger.List do
		local s = item.Shape
		for _, spot in s.Safe or {} do
			try(V(spot.X, position.Y, spot.Z))
		end
		if s.Kind == "ring" then
			local d = (position - s.Pos) * V(1, 0, 1)
			try(V(s.Pos.X, position.Y, s.Pos.Z) + (if d.Magnitude > 1 then d.Unit else V(1, 0, 0)) * s.Inner * 0.6)
		end
	end
	return best
end

function Danger.start()
	Net.on("BossSkill", function(pack)
		if pack.Cancel then
			Danger.clear(pack.Boss)
		end
		for _, shape in pack.Shapes or {} do
			Danger.add(shape, pack.Boss)
		end
	end)
	-- listed: vòng này đã nằm trong gói BossSkill
	Net.on("Telegraph", function(position: Vector3, radius: number, time: number, _, listed: boolean?)
		if not listed then
			Danger.add({ Kind = "circle", Pos = position, Radius = radius, At = time })
		end
	end)
	Net.on("Blast", function(center: Vector3, radius: number, safe: { Vector3 }, safeRadius: number, time: number)
		Danger.add({ Kind = "arena", Pos = center, Radius = radius, Safe = safe, SafeRadius = safeRadius, At = time })
	end)
end

return Danger
