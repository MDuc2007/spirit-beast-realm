--[[
	Travelling Market: thương nhân đi khinh khí cầu, ghé ngẫu nhiên một vùng, ở lại một lúc rồi đi. Mỗi lần ghé bày hàng khác nhau.
	Trạng thái nằm trên attribute của ReplicatedStorage:
	  Merchant       = JSON { Visit, Zone, X, Z, Until, Goods = { { Id, Kind = "item" | "weapon", Amount, Stock } } }, rỗng = chưa tới
	  Merchant_X, Merchant_Z, Merchant_Until = chỗ dựng xe và giờ rời đi (giờ máy chủ), cho bản đồ
	  Merchant_Next  = giờ máy chủ của lần ghé kế tiếp (chỉ có khi đang đi vắng)
]]
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = script.Parent
local Items = require(Config.Items)
local Weapons = require(Config.Weapons)
local F = require(Config.Parent.Formulas)

local Merchant = {
	Name = "Travelling Market",
	Keeper = { "archer", "Zephyr" }, -- mẫu nhân vật, tên
	First = 150, -- giây từ lúc máy chủ mở tới lần ghé đầu
	Stay = 300,
	Gap = { 420, 780 },
	Reach = 26, -- đứng cách xe chừng này stud thì mua được
	Slots = 5, -- số món thường mỗi lần, thêm 2 vũ khí
	-- Coins = giá bằng tiền của chừng này con quái cùng cấp người mua (cho cả gói); Gems = giá kim cương. Always = lần nào cũng có
	Goods = {
		{ Id = "ironore", Amount = 1, Stock = 5, Coins = 14, Always = true, Weight = 0 },
		{ Id = "moonore", Amount = 1, Stock = 3, Coins = 46, Weight = 12 },
		{ Id = "starore", Amount = 1, Stock = 2, Gems = 60, Weight = 9 },
		{ Id = "stone", Amount = 10, Stock = 3, Coins = 12, Weight = 10 },
		{ Id = "core", Amount = 1, Stock = 2, Gems = 25, Weight = 8 },
		{ Id = "luck", Amount = 1, Stock = 2, Gems = 45, Weight = 9 },
		{ Id = "damage", Amount = 2, Stock = 2, Gems = 55, Weight = 7 },
		{ Id = "petfood", Amount = 5, Stock = 2, Gems = 35, Weight = 7 },
		{ Id = "gearticket", Amount = 1, Stock = 2, Gems = 45, Weight = 8 },
		{ Id = "heroticket", Amount = 1, Stock = 1, Gems = 80, Weight = 6 },
	} :: { any },
	ById = {} :: { [string]: any },
	Weapons = {} :: { any }, -- vũ khí chỉ bán ở đây
}
for _, good in Merchant.Goods do
	Merchant.ById[good.Id] = good
end
for _, def in Weapons.List do
	if def.Merchant then
		table.insert(Merchant.Weapons, def)
	end
end

-- Hàng cho một lần ghé: món luôn có, vài món rút theo Weight, và hai vũ khí (một món hợp cấp vùng nhất, một món bất kỳ)
function Merchant.roll(rng: Random, zone): { any }
	local goods, pool = {}, {}
	for _, good in Merchant.Goods do
		table.insert(if good.Always then goods else pool, good)
	end
	while #goods < Merchant.Slots and #pool > 0 do
		local total = 0
		for _, good in pool do
			total += good.Weight
		end
		local roll = rng:NextNumber() * total
		for i, good in pool do
			roll -= good.Weight
			if roll <= 0 or i == #pool then
				table.insert(goods, table.remove(pool, i))
				break
			end
		end
	end
	local out = {}
	for _, good in goods do
		table.insert(out, { Id = good.Id, Kind = "item", Amount = good.Amount, Stock = good.Stock })
	end
	local fit = Merchant.Weapons[1]
	for _, def in Merchant.Weapons do
		if math.abs(def.Level - zone.MaxLevel) < math.abs(fit.Level - zone.MaxLevel) then
			fit = def
		end
	end
	local others = table.clone(Merchant.Weapons)
	table.remove(others, table.find(others, fit) :: number)
	for _, def in { fit, others[rng:NextInteger(1, #others)] } do
		table.insert(out, { Id = def.Id, Kind = "weapon", Amount = 1, Stock = 1 })
	end
	return out
end

-- Giá một gói cho người chơi cấp level: loại tiền, số tiền
function Merchant.price(good, level: number): (string, number)
	if good.Kind == "weapon" then
		return "Coins", Weapons.ById[good.Id].Merchant
	end
	local def = Merchant.ById[good.Id]
	if def.Gems then
		return "Gems", def.Gems
	end
	return "Coins", math.floor(F.coinWorth({ Level = level }) * def.Coins / 10) * 10
end

function Merchant.good(good): any
	return if good.Kind == "weapon" then Weapons.ById[good.Id] else Items.ById[good.Id]
end

local raw: any, state: any = nil, nil
-- Lần ghé đang diễn ra, nil = đang đi vắng
function Merchant.current(): any
	local text = ReplicatedStorage:GetAttribute("Merchant")
	if text ~= raw then
		raw = text
		state = if type(text) == "string" and text ~= "" then HttpService:JSONDecode(text) else nil
	end
	return state
end

return Merchant
