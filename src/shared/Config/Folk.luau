--[[
	Sổ tên NPC của từng nơi, dùng để theo dấu đúng một người (bảng Map, các nút "📍").
	Máy chủ ghi chỗ đứng của từng người vào thuộc tính Guide_<Key>_<nơi> của Workspace; client đọc ra điểm cần tới.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = ReplicatedStorage.Shared.Config
local Markets = require(Config.Markets)
local Pets = require(Config.Pets)
local Quests = require(Config.Quests)
local WorldMap = require(ReplicatedStorage.Shared.WorldMap)

export type Person = { Key: string, Place: string, Name: string, Role: string, Icon: string }
local Folk = {
	-- Người câu cá ngồi ở đầu bến câu: { nhân vật làm mẫu, tên, lời chào }
	Anglers = {
		hub = { "novice", "Old Finn", "Best seat in the whole realm! Show me your catch." },
		meadow = { "archer", "Willow", "Shh... the carp are listening. Got any fish for me?" },
		forest = { "druid", "Mossback", "Slow water, big fish. I buy them all." },
		desert = { "thief", "Dune Pete", "Fish in a desert? Trust me, friend." },
		snow = { "icemage", "Frida", "My line froze twice today. How is yours?" },
		volcano = { "berserker", "Ashby", "Fresh fish, half cooked already. Ha!" },
		crystal = { "wizard", "Glimmer", "The fish here shine at night. Sell me one!" },
		swamp = { "druid", "Grandma Moor", "Mind the hands in the water, dear. Any fish today?" },
		sakura = { "ronin", "Master Ito", "Patience. The river gives when the petals fall." },
		thunder = { "dragoon", "Sparky Olaf", "Hold the rod low when it thunders. Trust me." },
		sky = { "saint", "Brother Nimbus", "We fish the clouds here. They fish back sometimes." },
		cove = { "assassin", "Barnacle Joe", "No questions. Just fish." },
		frost = { "dragoon", "Nils", "Sit down, cast a line, stay a while." },
	} :: { [string]: { string } },
	-- Người bán thú cưỡi đứng ở chuồng cạnh mọi bến câu
	Grooms = {
		hub = { "ronin", "Captain Reed", "Sold my last ship, bought a stable. Best trade I ever made." },
		meadow = { "thief", "Plank Penny", "Strong legs, soft saddle. She runs, I promise!" },
		forest = { "archer", "Birch", "Wolves choose their riders. This one likes you." },
		desert = { "berserker", "Rusty Omar", "Long roads, hot sand. Don't walk it, friend." },
		snow = { "dragoon", "Ivar", "Mind the ice. My beasts can take it. Can you?" },
		volcano = { "novice", "Cinder Jack", "Fireproof? Mostly. Hop on!" },
		crystal = { "blossom", "Prisma", "She glides like a dream over the dark ground." },
		swamp = { "assassin", "Silent Wren", "Do not step off the path. Ride over it." },
		sakura = { "blossom", "Momiji", "A swift mount and falling petals. What more do you need?" },
		thunder = { "berserker", "Brokk", "My beasts sleep through lightning. Pick one!" },
		sky = { "archer", "Aria", "It is a long way down. Better hold on to something." },
		cove = { "druid", "Old Barnaby", "Sore feet? I have a spare pony." },
		frost = { "icemage", "Sigrid", "Nobody walks home from here. Take a mount." },
	} :: { [string]: { string } },
	Reach = 30, -- đứng cách người câu cá chừng này stud là mua bán được
}

local TOWN: { Person } = {
	{ Key = "weapon", Place = "hub", Name = "Ember the Smith", Role = "Upgrades", Icon = "gear" },
	{ Key = "item", Place = "hub", Name = "Miss Flora", Role = "Items", Icon = "shop" },
	{ Key = "gacha", Place = "hub", Name = "Priestess", Role = "Hero summon", Icon = "gacha" },
	{ Key = "pet", Place = "hub", Name = "Beast Keeper", Role = "Pets & fusion", Icon = "pets" },
	{ Key = "trade", Place = "hub", Name = "Trader", Role = "Trade", Icon = "trade" },
	{ Key = "modes", Place = "hub", Name = "Void Herald", Role = "Game modes", Icon = "modes" },
}

-- Mọi NPC của một nơi (mã vùng hoặc "hub")
function Folk.of(place: string): { Person }
	local list: { Person } = {}
	local function add(key: string, name: string, role: string, icon: string)
		table.insert(list, { Key = key, Place = place, Name = name, Role = role, Icon = icon })
	end
	local market = Markets.ById[place]
	if place == "hub" then
		list = table.clone(TOWN)
	elseif market then
		add("npc", Quests.Givers[place].Name, "Quests", "quests")
		add("weapon", market.Smith[2], "Weapons", "gear")
		add("item", market.Grocer[2], "Items", "shop")
		add("egg", Pets.EggById[market.Eggs[1].Id].Name, "Pet eggs", "pets")
		add("forge", "Divine Forge", "Roll gear", "item/core")
		add("craft", "Crafting Table", "Craft", "craft")
	end
	if WorldMap.DockOf[place] and Folk.Anglers[place] then
		add("fish", Folk.Anglers[place][2], "Fish & rods", "rod")
		add("mount", Folk.Grooms[place][2], "Mounts", "mount")
	end
	return list
end

function Folk.find(place: string, key: string): Person?
	for _, person in Folk.of(place) do
		if person.Key == key then
			return person
		end
	end
	return nil
end

-- Chỗ đứng của một người, nil = thế giới chưa dựng xong
function Folk.at(place: string, key: string): Vector3?
	local at = Workspace:GetAttribute(if key == "egg" then "Guide_egg_" .. Markets.ById[place].Eggs[1].Id else `Guide_{key}_{place}`)
	return if typeof(at) == "Vector3" then at else nil
end

-- Người ở bến gần nhất ("fish" hoặc "mount"): { Land, chỗ đứng, khoảng cách }
local function closest(from: Vector3, key: string): (string?, Vector3?, number)
	local land, best, low = nil, nil, math.huge
	for id in Folk.Anglers do
		local at = Folk.at(id, key)
		local d = if at then ((at - from) * Vector3.new(1, 0, 1)).Magnitude else math.huge
		if d < low then
			land, best, low = id, at, d
		end
	end
	return land, best, low
end

function Folk.angler(from: Vector3): (string?, Vector3?, number)
	return closest(from, "fish")
end

function Folk.groom(from: Vector3): (string?, Vector3?, number)
	return closest(from, "mount")
end

return Folk
