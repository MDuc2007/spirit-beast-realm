-- Trùm ngoài thế giới cho giao diện: con nào đang có mặt, bao lâu nữa quay lại. Máy chủ ghi ở attribute Boss_<id> của ReplicatedStorage:
-- 0 = đang có mặt, số khác = giờ server sẽ trở lại. Trùm của ba đảo có thời tiết riêng thì chờ đúng thời tiết (Config/Weather).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Enemies = require(Shared.Config.Enemies)
local F = require(Shared.Formulas)
local Format = require(Shared.Format)
local Quests = require(Shared.Config.Quests)
local Signal = require(Shared.Signal)
local Weather = require(Shared.Config.Weather)
local Zones = require(Shared.Config.Zones)

local Bosses = {
	List = {} :: { any }, -- { Def, Zone, Weather }: Weather = thời tiết trùm cần, nil = chỉ hồi theo giờ
	ById = {} :: { [string]: any },
	ByZone = {} :: { [string]: any },
	Changed = Signal.new(), -- (mục, có phải vừa xuất hiện)
}

for _, zone in Zones.List do
	for _, def in Enemies.ByZone[zone.Id] do
		if def.Boss then
			local entry = { Def = def, Zone = zone, Weather = Weather.ByZone[zone.Id] }
			table.insert(Bosses.List, entry)
			Bosses.ById[def.Id], Bosses.ByZone[zone.Id] = entry, entry
		end
	end
end

function Bosses.alive(entry): boolean
	return ReplicatedStorage:GetAttribute("Boss_" .. entry.Def.Id) == 0
end

-- Giây tới lúc xuất hiện lại, 0 = đang có mặt
function Bosses.left(entry): number
	local at = ReplicatedStorage:GetAttribute("Boss_" .. entry.Def.Id)
	return if type(at) == "number" and at > 0 then math.max(0, at - Workspace:GetServerTimeNow()) else 0
end

-- Thời tiết mà trùm đang vắng còn phải chờ. nil = đang có mặt, hoặc chỉ chờ hồi (kể cả hồi lại ngay trong đợt đang có)
function Bosses.waiting(entry): any
	local def = entry.Weather
	if not def or Bosses.alive(entry) or Weather.active(entry.Zone.Id) and Bosses.left(entry) <= Weather.left(entry.Zone.Id) then
		return nil
	end
	return def
end

-- Chữ ngắn: "Here now", "Returns in 2:31", "Sandstorm in 4:12"
function Bosses.status(entry): string
	if Bosses.alive(entry) then
		return "Here now"
	end
	local left, storm = Bosses.left(entry), Bosses.waiting(entry)
	return if left <= 0 then "Any moment now" elseif storm then `{storm.Name} in {Format.time(left)}` else `Returns in {Format.time(left)}`
end

-- Thời gian còn vắng của trùm đang theo dấu, nil = đang có mặt (hoặc không phải trùm)
function Bosses.away(id: string?): string?
	local entry = id and Bosses.ById[id]
	return if not entry or Bosses.alive(entry) then nil else Format.time(Bosses.left(entry))
end

-- Như trên, cho trùm của nhiệm vụ chính đang làm
function Bosses.quest(data): string?
	local quest = Quests.active(data)
	return if quest and quest.Type == "kill" and data.Quest.Progress < quest.Count then Bosses.away(quest.Target) else nil
end

-- Dòng thời tiết ở biển tên đảo
function Bosses.sky(zone): string
	local def, mild = Weather.ByZone[zone.Id], Weather.Mild[zone.Weather] or zone.Weather
	if not def then
		return mild
	end
	return if Weather.active(zone.Id) then def.Name .. "!" else `{mild}, {def.Name} in {Format.time(Weather.wait(zone.Id) or 0)}`
end

-- Đáng báo cho người chơi cấp này: đã mở vùng và không quá thấp so với vùng hiện tại
function Bosses.fits(entry, level: number): boolean
	return level >= entry.Zone.Level and entry.Zone.Index >= F.topZone(level).Index - 1
end

for _, entry in Bosses.List do
	local key = "Boss_" .. entry.Def.Id
	local before = ReplicatedStorage:GetAttribute(key)
	ReplicatedStorage:GetAttributeChangedSignal(key):Connect(function()
		local now = ReplicatedStorage:GetAttribute(key)
		local fresh = now == 0 and type(before) == "number" and before > 0
		before = now
		Bosses.Changed:Fire(entry, fresh)
	end)
end

return Bosses
