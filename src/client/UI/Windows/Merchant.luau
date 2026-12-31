-- Travelling Market: hàng của lần ghé này, đếm ngược tới lúc rời đi; đang đi vắng thì đếm tới lần ghé kế tiếp. Kèm thẻ báo khi thương nhân tới.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local F = require(Shared.Formulas)
local Format = require(Shared.Format)
local GearModels = require(Shared.Models.GearModels)
local HeroModels = require(Shared.Models.HeroModels)
local Heroes = require(Shared.Config.Heroes)
local Merchant = require(Shared.Config.Merchant)
local Net = require(Shared.Net)
local WorldMap = require(Shared.WorldMap)
local Zones = require(Shared.Config.Zones)
local UI = script.Parent.Parent
local Guide = require(UI.Parent.Controllers.Guide)
local Sound = require(UI.Parent.Controllers.Sound)
local State = require(UI.Parent.Controllers.State)
local Alerts = require(UI.Alerts)
local Kit = require(UI.Kit)
local Manager = require(UI.Manager)
local Toast = require(UI.Toast)
local Travel = require(UI.Travel)

local new, C = Kit.new, Kit.Colors
local WHITE = Color3.new(1, 1, 1)
local RED, GOLD = Color3.fromRGB(226, 78, 96), Color3.fromRGB(255, 200, 76)
local Window = {}

-- Đứng cạnh xe hàng chưa
local function close(now): boolean
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return root ~= nil and root.Position.Y < 280 and (Vector2.new(root.Position.X, root.Position.Z) - Vector2.new(now.X, now.Z)).Magnitude < Merchant.Reach
end

local function clock(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

-- Chân người bán hàng đứng cạnh xe
local function keeper(now): Vector3
	local at = workspace:GetAttribute("Guide_merchant")
	return if typeof(at) == "Vector3" and (Vector2.new(at.X, at.Z) - Vector2.new(now.X, now.Z)).Magnitude < 60 then at - Vector3.new(0, 2.5, 0) else WorldMap.ground(now.X, now.Z)
end

-- Tới vùng có thương nhân (nếu đã mở checkpoint) rồi chỉ đường tới xe
local function visit(now)
	Guide.track({ Id = "merchant", Name = Merchant.Name, Color = RED, Icon = "merchant", Point = keeper(now), Lift = 10.7, Radius = 3.4, Reach = 10 })
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local here = root and WorldMap.zoneAt(root.Position.X, root.Position.Z)
	if here and here.Id == now.Zone then
		Manager.close()
	else
		Travel.go(now.Zone, true)
	end
end

function Window.start()
	local window = Kit.window({ Name = "Merchant", Title = Merchant.Name, Icon = "merchant", Color = RED, Width = 940, Height = 540, Parent = Manager.Main })
	local content = window.Content
	local bought: { [string]: number } = {}
	local seen = -1 -- lần ghé mà bought đang ghi

	local side = Kit.inset({ Size = UDim2.new(0, 226, 1, 0), Parent = content })
	new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 34), Size = UDim2.fromOffset(170, 170), Corner = 1, Color = GOLD, Alpha = 0.65, Parent = side })
	local view = Kit.viewport({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(206, 236), Angle = 0.25, Parent = side })
	Kit.text({ Position = UDim2.fromOffset(8, 244), Size = UDim2.new(1, -16, 0, 28), Text = Merchant.Keeper[2], TextSize = 22, TextColor3 = GOLD, Parent = side })
	local place = Kit.text({ Position = UDim2.fromOffset(8, 274), Size = UDim2.new(1, -16, 0, 22), TextSize = 15, TextColor3 = C.Muted, Parent = side })
	local timer = Kit.text({ Position = UDim2.fromOffset(8, 304), Size = UDim2.new(1, -16, 0, 48), TextSize = 18, TextWrapped = true, Parent = side })
	local go = Kit.button({ Name = "Visit", Text = "📍 Show the way", Color = C.Green, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -14), Size = UDim2.new(1, -28, 0, 50), TextSize = 18, Parent = side, Callback = function()
		local now = Merchant.current()
		if now then
			visit(now)
		end
	end })

	local away = Kit.text({ Position = UDim2.fromOffset(250, 0), Size = UDim2.new(1, -260, 1, 0), Text = "The Travelling Market is on the road.\nIt visits a random island and sells ores, swords and rare goods.\nYou will see a notice when it lands.", TextSize = 19, TextWrapped = true, TextColor3 = C.Muted, Visible = false, Parent = content })
	local grid = Kit.grid({ Position = UDim2.fromOffset(238, 0), Size = UDim2.new(1, -238, 1, 0), Cell = UDim2.fromOffset(150, 214), Gap = UDim2.fromOffset(9, 10), Empty = "", Parent = content })

	local refresh
	local function buy(now, slot: number)
		return function()
			if not close(now) then
				visit(now)
				return
			end
			local ok, message, count = Net.call("MerchantBuy", now.Visit, slot)
			if ok then
				bought["s" .. slot] = count
				Sound.play("coin", 1)
			end
			Toast.result(ok, message)
			refresh()
		end
	end

	local function goods(now)
		local items, data = {}, State.Data
		local style = Heroes.ById[data.Hero].Style
		for i, good in now.Goods do
			local def = Merchant.good(good)
			local weapon = good.Kind == "weapon"
			table.insert(items, {
				Key = `{now.Visit}/{i}/{style}`, Order = i,
				Make = function(parent)
					local frame = new("Frame", { Name = "Good_" .. good.Id, Alpha = 1, Parent = parent })
					local out: any = { Root = frame, Built = false }
					local card = Kit.card({
						Rarity = def.Rarity, Size = UDim2.new(1, 0, 1, -48), Parent = frame, Lazy = true, Callback = buy(now, i), Room = 58,
						Title = if weapon then "" else def.Name .. "\n" .. def.Desc, Sub = "", TextSize = 12,
						Art = if weapon then nil else "item/" .. good.Id,
						Rig = if weapon
							then function()
								local rig = GearModels.weapon(def.Id, nil, style)
								rig.Model:PivotTo(CFrame.Angles(0, math.rad(20), math.rad(-38)))
								return rig
							end
							else nil,
					})
					card.Title.Size = UDim2.new(1, -8, 0, 56)
					out.Card = card
					out.Button = Kit.button({ Name = "Buy", Text = "", Color = C.Green, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 42), TextSize = 16, Parent = frame, Callback = buy(now, i) })
					function out.build()
						card.build()
						out.Built = true
					end
					return out
				end,
				Update = function(p)
					local left = good.Stock - (bought["s" .. i] or 0)
					local currency, cost = Merchant.price(good, F.topLevel(data))
					p.Card.Badge.Text = if weapon then "Lv." .. def.Level elseif good.Amount > 1 then "x" .. good.Amount else ""
					p.Card.Mark.Text = if weapon then "" else `{left} left`
					if weapon then
						p.Card.Title.Text = `{F.weaponName(def.Id, style)}\n⚔️ {Format.number(F.weaponDamage(def.Id, 0))}  ⚡ {def.Speed}/s`
					end
					if weapon and data.Weapons[def.Id] then
						p.Button.set("Owned", C.Gray)
					elseif left <= 0 then
						p.Button.set("Sold out", C.Gray)
					elseif weapon and data.Level < def.Level then
						p.Button.set("🔒 Lv." .. def.Level, C.Gray)
					else
						p.Button.set((if currency == "Coins" then "🪙 " else "💎 ") .. Format.number(cost), if data[currency] >= cost then C.Green else C.Red)
					end
				end,
			})
		end
		return items
	end

	local function tick()
		local now = Merchant.current()
		local at = Workspace:GetServerTimeNow()
		if now then
			timer.Text = "Leaves in " .. clock(now.Until - at)
			go.Root.Visible = not close(now)
		else
			local next = ReplicatedStorage:GetAttribute("Merchant_Next")
			timer.Text = if next then "Next visit in " .. clock(next - at) else "Landing soon"
		end
	end
	function refresh()
		local now = Merchant.current()
		if now and seen ~= now.Visit then
			seen = now.Visit
			table.clear(bought)
			local ok, list = Net.call("MerchantStock")
			if ok and type(list) == "table" then
				bought = list
			end
		end
		away.Visible = now == nil
		go.Root.Visible = now ~= nil
		place.Text = if now then "Now in " .. Zones.ById[now.Zone].Name else "On the road"
		place.TextColor3 = if now then Zones.ById[now.Zone].Color:Lerp(WHITE, 0.4) else C.Muted
		grid.set(if now then goods(now) else {})
		tick()
	end
	Manager.register("Merchant", window, function()
		view.show(HeroModels.rig(Merchant.Keeper[1]))
		seen = -1 -- hỏi lại máy chủ đã mua bao nhiêu
		refresh()
	end)
	State.Changed:Connect(function(roots)
		if window.IsOpen and (roots.Coins or roots.Gems or roots.Weapons or roots.Level) then
			refresh()
		end
	end)

	-- thẻ báo khi thương nhân tới một vùng mình vào được; nhắc lại một lần khi sắp đi mà mình đang ở gần
	local warned = 0
	local function arrived()
		local now = Merchant.current()
		if window.IsOpen then
			refresh()
		end
		if not now then
			if Guide.Track and Guide.Track.Id == "merchant" then
				Guide.track(nil)
			end
			return
		end
		local zone = Zones.ById[now.Zone]
		if State.Data.Level < zone.Level or now.Until - Workspace:GetServerTimeNow() < 20 then
			return
		end
		Sound.play("open", 1.1)
		Alerts.card({
			Key = "merchant", Title = Merchant.Name, Color = RED, Sub = `Landed in {zone.Name}!`,
			Draw = function(box)
				Kit.icon({ Id = "merchant", Size = UDim2.fromScale(1, 1), Parent = box })
			end,
		})
	end
	ReplicatedStorage:GetAttributeChangedSignal("Merchant"):Connect(arrived)
	task.delay(6, arrived) -- vào game giữa lần ghé
	task.spawn(function()
		while true do
			task.wait(1)
			if window.IsOpen then
				tick()
			end
			local now = Merchant.current()
			if now and warned ~= now.Visit and now.Until - Workspace:GetServerTimeNow() < 60 then
				warned = now.Visit
				local character = Players.LocalPlayer.Character
				local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if root and root.Position.Y < 280 and (root.Position - WorldMap.ground(now.X, now.Z)).Magnitude < 260 then
					Toast.show("The Travelling Market leaves in 1 minute", "info")
				end
			end
		end
	end)
end

return Window
