-- Cửa hàng: vũ khí, vật phẩm, thuyền, nâng cấp. Vũ khí và phần lớn vật phẩm chỉ mua được ở khu chợ của vùng (Config/Markets);
-- mở ở chỗ khác thì nút ghi tên khu chợ và chỉ đường tới đó. Mở từ quầy trong chợ thì chỉ hiện hàng của chợ ấy.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Format = require(Shared.Format)
local Game = require(Shared.Config.Game)
local GearModels = require(Shared.Models.GearModels)
local Events = require(Shared.Config.Events)
local F = require(Shared.Formulas)
local Heroes = require(Shared.Config.Heroes)
local Items = require(Shared.Config.Items)
local Markets = require(Shared.Config.Markets)
local Net = require(Shared.Net)
local Weapons = require(Shared.Config.Weapons)
local UI = script.Parent.Parent
local State = require(UI.Parent.Controllers.State)
local Kit = require(UI.Kit)
local Manager = require(UI.Manager)
local Source = require(UI.Source)
local Toast = require(UI.Toast)
local WorldEvent = require(UI.WorldEvent)

local new, C = Kit.new, Kit.Colors
local Window = {}

function Window.start()
	local window = Kit.window({ Name = "Shop", Title = "Shop", Icon = "shop", Color = C.Red, Width = 940, Height = 580, Parent = Manager.Main })
	local content = window.Content
	local tab = "weapon"
	local market -- mở từ quầy của khu chợ nào
	local area = Kit.inset({ Position = UDim2.fromOffset(0, 58), Size = UDim2.new(1, 0, 1, -58), Parent = content })
	local grid = Kit.grid({ Size = UDim2.fromScale(1, 1), Parent = area, Cell = UDim2.fromOffset(208, 203), Gap = UDim2.fromOffset(11, 11) })

	-- Ô hàng lớn: thẻ + nút mua
	local function product(parent, props)
		local root = new("Frame", { Alpha = 1, Parent = parent })
		local card = Kit.card({ Rarity = props.Rarity, Rig = props.Rig, Art = props.Art, Room = if props.Art then 56 else nil, Lazy = true, Size = UDim2.new(1, 0, 1, -44), Parent = root })
		card.Title.Text = props.Title or ""
		card.Title.TextSize = 16
		card.Title.Size = UDim2.new(1, -10, 0, 46)
		local button = Kit.button({ Text = "", Color = C.Green, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 42), TextSize = 17, Corner = 14, Parent = root, Callback = props.Callback })
		local out = { Root = root, Card = card, Button = button, Built = false }
		function out.build()
			card.build()
			out.Built = true
		end
		return out
	end

	local function buy(action: string, ...)
		local args = { ... }
		return function()
			Toast.result(Net.call(action, table.unpack(args)))
		end
	end

	-- Vật phẩm không mua được ở chỗ đang đứng: chữ, màu, hàm chỉ đường tới khu chợ gần cấp nhất
	local function place(def): (string?, Color3?, (() -> ())?)
		local here = Source.here()
		if here and table.find(here.Items, def.Id) or Source.inTown() and table.find(Markets.Town, def.Id) then
			return nil
		end
		local best
		for _, m in Markets.selling(def.Id) do
			if not best or m.Zone.Level <= State.Data.Level then
				best = m
			end
		end
		return Source.market(best.Id, "item")
	end

	local List = {}
	function List.weapon(data)
		local items, style = {}, Heroes.ById[data.Hero].Style
		for i, def in Weapons.List do
			if market and def.Zone ~= market.Id then
				continue
			end
			table.insert(items, {
				Key = `w{def.Id}{style}`, Order = i, -- hình vũ khí đổi theo kiểu đánh của nhân vật
				Make = function(parent)
					return product(parent, {
						Rarity = def.Rarity,
						Callback = function()
							local _, _, go = Source.weapon(def)
							if State.Data.Weapon == def.Id then
								Manager.open("Gear", "Weapon")
							elseif go and not State.Data.Weapons[def.Id] then
								go()
							else
								Toast.result(Net.call("BuyWeapon", def.Id))
							end
						end,
						Rig = function()
							local rig = GearModels.weapon(def.Id, nil, style)
							rig.Model:PivotTo(CFrame.Angles(0, math.rad(20), math.rad(-38)))
							return rig
						end,
					})
				end,
				Update = function(p)
					local level = F.weaponLevel(data, def.Id)
					local source, color = Source.weapon(def)
					p.Card.Title.Text = `{F.weaponName(def.Id, style)}{if level > 0 then " +" .. level else ""}\n⚔️ {Format.number(F.weaponDamage(def.Id, level))}  ⚡ {def.Speed}/s  🎯 {def.Targets}`
					p.Card.Badge.Text = "Lv." .. def.Level
					p.Card.Mark.Text = if data.Weapon == def.Id then "✅" else ""
					if data.Weapon == def.Id then
						p.Button.set(if level < Weapons.MaxLevel then "⬆️ Upgrade" else "Max level", if level < Weapons.MaxLevel then C.Orange else C.Gray)
					elseif data.Weapons[def.Id] then
						p.Button.set(if data.Level < def.Level then "🔒 Requires Lv." .. def.Level else "Equip", if data.Level < def.Level then C.Gray else C.Cyan)
					elseif source then
						p.Button.Label.TextSize = 14
						p.Button.set(source, color)
					elseif data.Level < def.Level then
						p.Button.set("🔒 Requires Lv." .. def.Level, C.Gray)
					else
						p.Button.set("🪙 " .. Format.number(def.Cost), if data.Coins >= def.Cost then C.Green else C.Red)
					end
				end,
			})
		end
		return items
	end
	function List.item(data)
		local items = {}
		for i, def in Items.List do
			if def.Zone or def.Gather or def.Fish or market and not table.find(market.Items, def.Id) then
				continue -- quặng không bán, xem ở cửa sổ Craft
			end
			if not def.Cost and not def.CoinCost then
				-- không bán: xếp cuối, nút ghi chỗ kiếm
				table.insert(items, {
					Key = "i" .. def.Id, Order = 100 + i,
					Make = function(parent)
						return product(parent, {
							Rarity = def.Rarity, Title = def.Name .. "\n" .. def.Desc,
							Callback = function()
								if def.Use == "smelt" then
									Manager.open("Merchant")
									return
								end
								Toast.show(`{def.Name}: not sold. Get it from {string.lower(def.Source)}.`, "info")
							end,
							Art = "item/" .. def.Id,
						})
					end,
					Update = function(p)
						p.Card.Title.TextSize = 14
						p.Card.Title.Size = UDim2.new(1, -10, 0, 58)
						p.Card.Mark.Text = "x" .. (data.Items[def.Id] or 0)
						p.Button.Label.TextSize = 14
						p.Button.set("🔒 " .. def.Source, C.Base)
					end,
				})
			else
				table.insert(items, {
					Key = "i" .. def.Id, Order = i,
					Make = function(parent)
						return product(parent, {
							Rarity = def.Rarity, Title = def.Name .. "\n" .. def.Desc,
							Callback = function()
								local _, _, go = place(def)
								if go then
									go()
								else
									Toast.result(Net.call("BuyItem", def.Id, 1))
								end
							end,
							Art = "item/" .. def.Id,
						})
					end,
					Update = function(p)
						p.Card.Title.TextSize = 14
						p.Card.Title.Size = UDim2.new(1, -10, 0, 58)
						p.Card.Mark.Text = "x" .. (data.Items[def.Id] or 0)
						local currency, cost = F.itemCost(def, F.topLevel(data), 1)
						local off = 1 - Events.mult("price")
						p.Card.Badge.Text = if off > 0 then `-{math.floor(off * 100 + 0.5)}%` else ""
						p.Card.Badge.TextColor3 = C.Gold
						local text, color = place(def)
						p.Button.Label.TextSize = if text then 14 else 17
						if text then
							p.Button.set(text, color)
						else
							p.Button.set((if currency == "Coins" then "🪙 " else "💎 ") .. Format.number(cost), if data[currency :: string] >= cost then C.Green else C.Red)
						end
					end,
				})
			end
		end
		return items
	end
	function List.upgrade(data)
		local function entry(key: string, order: number, icon: string, title: string, cost: number?)
			return {
				Key = "u" .. key, Order = order,
				Make = function(parent)
					return product(parent, {
						Rarity = "Legendary", Title = title, Callback = buy("BuyUpgrade", key),
						Art = icon,
					})
				end,
				Update = function(p)
					p.Card.Title.Text = title
					p.Button.set(if cost then "💎 " .. cost else "Maxed", if not cost then C.Gray elseif data.Gems >= cost then C.Green else C.Red)
				end,
			}
		end
		return {
			entry("slot", 1, "pets", `Extra pet slot\nYou have {data.PetSlots}/{Game.MaxPetSlots}`, Items.SlotCosts[data.PetSlots - Game.BasePetSlots + 1]),
			entry("storage", 2, "bag", `Pet storage +{Items.StorageStep}\nYou have {data.PetStorage}/{Game.MaxPetStorage}`, Items.StorageCosts[(data.PetStorage - Game.BasePetStorage) // Items.StorageStep + 1]),
		}
	end

	local function refresh()
		grid.set(List[tab](State.Data))
	end
	local tabs = Kit.tabs({
		Items = { { "weapon", "Weapons", C.Red, "attack" }, { "item", "Items", C.Green, "bag" }, { "upgrade", "Upgrades", C.Orange, "buff" } }, Size = UDim2.new(1, 0, 0, 46), Position = UDim2.fromOffset(0, 2), Width = 170, Parent = content,
		Callback = function(id)
			tab = id
			grid.Scroll.CanvasPosition = Vector2.zero
			refresh()
		end,
	})
	Manager.links(window, "Shop", { { "Shop", "Shop", "shop", C.Red }, { "Gacha", "Summon", "gacha", C.Pink, 120 }, { "Craft", "Craft", "craft", Color3.fromRGB(222, 118, 40) } })
	WorldEvent.Changed:Connect(function() -- giá đổi khi có ngày hội chợ
		if window.IsOpen then
			refresh()
		end
	end)
	-- id: tên thẻ, hoặc { Tab, Market } khi mở từ quầy trong khu chợ
	Manager.register("Shop", window, function(id)
		market = if type(id) == "table" then Markets.ById[id.Market] else nil
		window.Title.Text = if market then market.Name else "Shop"
		tabs.Buttons.upgrade.Button.Root.Visible = market == nil
		tabs.select(if type(id) == "table" then id.Tab else id or tab)
	end)
	State.Changed:Connect(function(roots)
		if window.IsOpen and (roots.Hero or roots.Coins or roots.Gems or roots.Weapon or roots.WeaponLv or roots.Weapons or roots.Items or roots.PetSlots or roots.PetStorage) then
			refresh()
		end
	end)
end

return Window
