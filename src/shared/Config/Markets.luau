--[[
	Khu chợ của từng vùng: trứng, vũ khí, vật phẩm và lò rèn của vùng đó chỉ mua, chỉ quay được khi đứng trong chợ.
	Vị trí: Market trong Zones. Trứng: Zone trong Pets.Eggs. Vũ khí: Zone trong Weapons. Bộ trang bị của lò rèn: Set.
	Smith, Grocer: { nhân vật làm mẫu, tên } của người bán.
]]
local Pets = require(script.Parent.Pets)
local Weapons = require(script.Parent.Weapons)
local Zones = require(script.Parent.Zones)

local Markets = {
	List = {
		{ Id = "meadow", Name = "Meadow Market", Set = "traveler", Smith = { "berserker", "Bram" }, Grocer = { "blossom", "Poppy" }, Items = { "hppotion", "petfood" } },
		{ Id = "forest", Name = "Woodland Market", Set = "warden", Smith = { "ronin", "Alder" }, Grocer = { "druid", "Hazel" }, Items = { "hppotion", "petfood", "xp" } },
		{ Id = "desert", Name = "Sand Bazaar", Set = "sunking", Smith = { "thief", "Rashid" }, Grocer = { "wizard", "Zahra" }, Items = { "hppotion", "petfood", "coin" } },
		{ Id = "snow", Name = "Frost Market", Set = "frostlord", Smith = { "dragoon", "Bjorn" }, Grocer = { "icemage", "Eira" }, Items = { "hppotion", "petfood", "xp", "coin" } },
		{ Id = "volcano", Name = "Ember Market", Set = "inferno", Smith = { "berserker", "Cinder" }, Grocer = { "saint", "Vesta" }, Items = { "hppotion", "petfood", "damage" } },
		{ Id = "crystal", Name = "Astral Market", Set = "galaxy", Smith = { "voidking", "Orion" }, Grocer = { "assassin", "Luna" }, Items = { "hppotion", "petfood", "xp", "coin", "damage" } },
		{ Id = "swamp", Name = "Lantern Bog Market", Set = "plague", Smith = { "thief", "Grimm" }, Grocer = { "druid", "Morga" }, Items = { "hppotion", "petfood", "xp", "damage" } },
		{ Id = "sakura", Name = "Blossom Market", Set = "samurai", Smith = { "ronin", "Hattori" }, Grocer = { "blossom", "Sayuri" }, Items = { "hppotion", "petfood", "xp", "coin" } },
		{ Id = "thunder", Name = "Stormpeak Market", Set = "tempest", Smith = { "dragoon", "Torvald" }, Grocer = { "wizard", "Gale" }, Items = { "hppotion", "petfood", "coin", "damage" } },
		{ Id = "sky", Name = "Cloudtop Market", Set = "seraph", Smith = { "emperor", "Aurelius" }, Grocer = { "saint", "Celeste" }, Items = { "hppotion", "petfood", "xp", "coin", "damage" } },
	} :: { any },
	ById = {} :: { [string]: any },
	Town = { "hppotion" }, -- món bán ở Item Shop trong thị trấn
	Reach = Zones.MarketRadius + 20, -- đứng cách tâm chợ chừng này stud là mua được
}
for _, market in Markets.List do
	market.Zone = Zones.ById[market.Id]
	market.At = market.Zone.Market
	market.Yard = market.At + (market.At - market.Zone.Camp).Unit * 14 -- trước các bệ trứng: chết trên đảo thì hồi sinh ở đây, mặt quay về trứng
	market.Weapons = Weapons.ByZone[market.Id]
	market.Eggs = Pets.EggsByZone[market.Id]
	Markets.ById[market.Id] = market
end

-- Khu chợ tại toạ độ, nil = không ở chợ nào
function Markets.near(at: Vector3?)
	if at and at.Y < 280 then
		for _, market in Markets.List do
			if (at.X - market.At.X) ^ 2 + (at.Z - market.At.Y) ^ 2 < Markets.Reach ^ 2 then
				return market
			end
		end
	end
	return nil
end
function Markets.inTown(at: Vector3?): boolean
	return at ~= nil and at.Y < 280 and at.X * at.X + at.Z * at.Z < Zones.HubRadius ^ 2
end

-- Những chợ bán một vật phẩm, theo thứ tự vùng
function Markets.selling(itemId: string): { any }
	local list = {}
	for _, market in Markets.List do
		if table.find(market.Items, itemId) then
			table.insert(list, market)
		end
	end
	return list
end

return Markets
