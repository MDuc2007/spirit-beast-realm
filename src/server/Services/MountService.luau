-- Thú cưỡi: mua ở chuồng cạnh bến câu, gọi ra cưỡi ở đâu cũng được ngoài thế giới. Tốc độ do CharacterService tính, hình vẽ ở máy người chơi.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local F = require(Shared.Formulas)
local Folk = require(Shared.Config.Folk)
local Mounts = require(Shared.Config.Mounts)
local Net = require(Shared.Net)
local CharacterService = require(script.Parent.CharacterService)
local DataService = require(script.Parent.DataService)
local GatherService = require(script.Parent.GatherService)

local MountService = {}
local CALM = 3 -- vừa trúng đòn trong ngần này giây thì chưa lên yên được

-- Vì sao chưa cưỡi được; nil = được
local function blocked(player: Player): string?
	local session = DataService.session(player)
	local _, _, root = CharacterService.parts(player)
	local now = os.clock()
	if not session or not root then
		return "You can't ride right now"
	elseif session.Room or session.Afk or root.Position.Y > 280 then
		return "You can't ride here"
	elseif CharacterService.inPvp(player) then
		return "You can't ride during a PvP fight"
	elseif session.StunUntil and session.StunUntil > now or now - (session.HurtAt or 0) < CALM then
		return "You are under attack!"
	end
	return nil
end

-- Lên yên con id (nil = con đang dùng); đang cưỡi mà không nêu id khác thì xuống
function MountService.ride(player: Player, id: any): (boolean, string?)
	local data, session = DataService.get(player), DataService.session(player)
	if not data or not session then
		return false
	elseif id ~= nil and (type(id) ~= "string" or not Mounts.ById[id] or not data.Boats[id]) then
		return false, "You don't own this mount"
	end
	local def = Mounts.ById[id or data.Boat] or Mounts.List[1]
	if session.Mount and (id == nil or session.Mount == def.Id) then
		CharacterService.dismount(player)
		return true
	end
	local why = blocked(player)
	if why then
		return false, why
	end
	if data.Boat ~= def.Id then
		DataService.set(player, "Boat", def.Id)
	end
	GatherService.stop(player)
	return CharacterService.mount(player, def.Id)
end

function MountService.start()
	Net.action("BuyMount", function(player, id)
		local data = DataService.get(player)
		local def = type(id) == "string" and Mounts.ById[id]
		local _, _, root = CharacterService.parts(player)
		if not data or not def then
			return false
		elseif not root or root.Position.Y > 280 or select(3, Folk.groom(root.Position)) > Folk.Reach then
			return false, "Talk to a mount seller at a stable"
		elseif data.Boats[id] then
			return false, "You already own this mount"
		elseif F.topLevel(data) < def.Level then
			return false, "Requires Lv." .. def.Level
		elseif not DataService.spend(player, "Coins", def.Cost) then
			return false, "Not enough coins"
		end
		DataService.set(player, { "Boats", id }, true)
		DataService.set(player, "Boat", id)
		return true, `{def.Name} is yours!`
	end)
	Net.action("Ride", MountService.ride)
end

return MountService
