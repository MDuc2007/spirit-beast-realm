--[[
	Sự kiện ngẫu nhiên của thế giới. Server chọn theo Weight, không lặp lại sự kiện vừa diễn ra.
	Trạng thái nằm trên attribute của ReplicatedStorage:
	  WorldEvent  = JSON { Id, Name, Icon, Color (hex), Desc, StartedAt, EndsAt, Zone?, X?, Z?, Killed?, Goal? } hoặc nil
	  NextEventAt = giờ server của sự kiện kế tiếp (chỉ có khi đang chờ)
	Mult: hệ số áp dụng khi sự kiện diễn ra, đọc bằng Events.mult(loại) ở cả server lẫn client:
	  coin, xp, luck, price (giá cửa hàng vật phẩm), honor, loot, elite, mobHp, mobDamage
]]
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local rgb = Color3.fromRGB

local List: { any } = {
	{
		Id = "invasion", Name = "Invasion", Icon = "⚔️", Color = rgb(255, 72, 88), Theme = "war", Duration = 300, Weight = 14,
		Desc = "Monsters flood one island. Fight them off together!",
		Goal = 30, Alive = 10, MinKills = 2, Gems = 25, Stones = 8,
	},
	{
		Id = "meteor", Name = "Meteor Shower", Icon = "☄️", Color = rgb(255, 176, 70), Theme = "meteor", Duration = 240, Weight = 13,
		Desc = "Treasure meteors are falling. Follow the golden beams!",
		Count = 5, Every = 32, Lifetime = 120, Loot = 2,
	},
	{
		Id = "bloodmoon", Name = "Blood Moon", Icon = "🌕", Color = rgb(214, 36, 60), Theme = "blood", Duration = 240, Weight = 12,
		Desc = "Monsters are tougher, elites are everywhere and loot is doubled.",
		Mult = { loot = 2, elite = 4, mobHp = 1.5, mobDamage = 1.3 },
	},
	{
		Id = "goldenhour", Name = "Golden Hour", Icon = "💰", Color = rgb(255, 208, 64), Theme = "gold", Duration = 180, Weight = 11,
		Desc = "All coins you earn are doubled.", Mult = { coin = 2 },
	},
	{
		Id = "wisdom", Name = "Wisdom Wind", Icon = "📘", Color = rgb(92, 178, 255), Theme = "wind", Duration = 180, Weight = 11,
		Desc = "All XP you earn is doubled.", Mult = { xp = 2 },
	},
	{
		Id = "luckystars", Name = "Lucky Stars", Icon = "🌠", Color = rgb(122, 240, 150), Theme = "stars", Duration = 180, Weight = 10,
		Desc = "Your pet luck is doubled. Time to hatch!", Mult = { luck = 2 },
	},
	{
		Id = "rampage", Name = "Rampaging Boss", Icon = "👹", Color = rgb(255, 98, 46), Theme = "fury", Duration = 300, Weight = 12,
		Desc = "A furious boss has escaped its arena. Bring it down for extra rewards!",
		Hp = 1.4, Loot = 2.5, Gems = 30, Stones = 10,
	},
	{
		Id = "goldrush", Name = "Golden Slime Hunt", Icon = "👑", Color = rgb(255, 224, 96), Theme = "gold", Duration = 210, Weight = 10,
		Desc = "Golden slimes are hiding on the islands and they are full of coins and gems!",
		Zones = 3, PerZone = 4, Hp = 2.5, Loot = 12, Gems = 5,
	},
	{
		Id = "market", Name = "Market Day", Icon = "🛒", Color = rgb(96, 226, 214), Theme = "festival", Duration = 180, Weight = 9,
		Desc = "Everything in the Item Shop is 50% off.", Mult = { price = 0.5 },
	},
	{
		Id = "frenzy", Name = "PvP Frenzy", Icon = "🔥", Color = rgb(196, 84, 255), Theme = "arena", Duration = 240, Weight = 8,
		Desc = "Turn on PvP: every knockout gives double honor.", Mult = { honor = 2 },
	},
}

local Events = {
	List = List,
	ById = {} :: { [string]: any },
	First = 120, -- giây từ lúc server mở tới sự kiện đầu tiên
	MinGap = 180, -- khoảng nghỉ ngẫu nhiên giữa hai sự kiện
	MaxGap = 360,
}
for index, def in List do
	def.Index = index
	Events.ById[def.Id] = def
end

local raw: any, state: any = nil, nil

-- Sự kiện đang diễn ra (bảng đã giải mã) hoặc nil
function Events.current(): any
	local json = ReplicatedStorage:GetAttribute("WorldEvent")
	if json ~= raw then
		raw = json
		local ok, value = pcall(function()
			return if json then HttpService:JSONDecode(json :: any) else nil
		end)
		state = if ok then value else nil
	end
	return state
end

function Events.mult(kind: string): number
	local event = Events.current()
	local def = event and Events.ById[event.Id]
	return if def and def.Mult and def.Mult[kind] then def.Mult[kind] else 1
end

return Events
