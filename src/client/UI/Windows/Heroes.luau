-- Bộ sưu tập nhân vật: hệ, kiểu chiến đấu, bốn chiêu riêng.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Aim = require(Shared.Aim)
local Elements = require(Shared.Config.Elements)
local F = require(Shared.Formulas)
local HeroModels = require(Shared.Models.HeroModels)
local Heroes = require(Shared.Config.Heroes)
local Rarities = require(Shared.Config.Rarities)
local Stats = require(Shared.Config.Stats)
local Styles = require(Shared.Config.Styles)
local UI = script.Parent.Parent
local State = require(UI.Parent.Controllers.State)
local HeroSwap = require(UI.HeroSwap)
local Kit = require(UI.Kit)
local Manager = require(UI.Manager)

local new, C = Kit.new, Kit.Colors
local WHITE = Color3.new(1, 1, 1)
local Left, Top = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
local Window = {}

local function weakness(id: string): string?
	for _, def in Elements.List do
		if def.Beats == id then
			return def.Name
		end
	end
	return nil
end

function Window.start()
	local window = Kit.window({ Name = "Heroes", Title = "Heroes", Icon = "heroes", Color = C.Orange, Width = 1010, Height = 600, Parent = Manager.Main })
	local content = window.Content
	local selected = State.Data.Hero
	local grid = Kit.grid({ Size = UDim2.new(0, 452, 1, 0), Parent = content, Cell = UDim2.fromOffset(100, 148), Gap = UDim2.fromOffset(9, 10) })

	local side = Kit.inset({ Position = UDim2.fromOffset(462, 0), Size = UDim2.new(1, -462, 1, 0), Parent = content })
	local glow = new("Frame", { Position = UDim2.fromOffset(22, 30), Size = UDim2.fromOffset(150, 210), Corner = 1, Color = C.Orange, Alpha = 0.72, Parent = side })
	local view = Kit.viewport({ Position = UDim2.fromOffset(6, 4), Size = UDim2.fromOffset(182, 262), Angle = 0.3, Sway = 0.6, Parent = side })
	local function label(y: number, h: number, size: number, color: Color3?, extra)
		local props = extra or {}
		props.Position, props.Size, props.TextSize, props.TextColor3 = UDim2.fromOffset((props.X or 0) + 196, y), UDim2.new(1, -208 - (props.X or 0), 0, h), size, color or C.Text
		props.X = nil
		props.TextXAlignment, props.Parent = Left, side
		return Kit.text(props)
	end
	local name = label(10, 32, 27)
	local title = label(40, 18, 14, C.Muted)
	local level = Kit.text({ Display = true, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 12), Size = UDim2.fromOffset(110, 28), TextSize = 21, TextColor3 = C.Gold, TextXAlignment = Enum.TextXAlignment.Right, Parent = side })
	local rarity = label(62, 20, 16)
	local element = Kit.element({ Id = "Neutral", Pixels = 36, Position = UDim2.fromOffset(196, 92), Parent = side })
	local elementName = label(90, 20, 16, nil, { X = 44 })
	local elementInfo = label(109, 18, 13, C.Muted, { X = 44 })
	local styleIcon = Kit.text({ Position = UDim2.fromOffset(196, 136), Size = UDim2.fromOffset(36, 36), TextSize = 25, Outline = false, Parent = side })
	local styleName = label(135, 20, 16, nil, { X = 44 })
	local styleInfo = label(154, 34, 13, C.Muted, { X = 44, TextWrapped = true, TextYAlignment = Top })
	local bonus = label(196, 66, 14, Color3.fromRGB(255, 226, 150), { TextYAlignment = Top, LineHeight = 1.15 })

	-- bốn chiêu
	local rows = {}
	for slot = 1, 4 do
		local row = new("Frame", { Position = UDim2.fromOffset(12, 268 + (slot - 1) * 49), Size = UDim2.new(1, -24, 0, 45), Color = C.Raised, Alpha = 0.55, Corner = 8, Parent = side })
		local icon = Kit.icon({ Position = UDim2.fromOffset(6, 3), Size = UDim2.fromOffset(40, 40), Parent = row })
		local key = Kit.text({ Display = true, Position = UDim2.fromOffset(50, 0), Size = UDim2.fromOffset(24, 45), TextSize = 14, TextColor3 = C.Gold, Parent = row })
		local text = Kit.text({ Position = UDim2.fromOffset(82, 4), Size = UDim2.new(1, -176, 0, 20), TextSize = 15, TextXAlignment = Left, Parent = row })
		local desc = Kit.text({ Position = UDim2.fromOffset(82, 23), Size = UDim2.new(1, -172, 0, 18), TextSize = 12, TextColor3 = C.Muted, TextXAlignment = Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
		local note = Kit.text({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.fromOffset(84, 45), TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right, Parent = row })
		rows[slot] = { Icon = icon, Key = key, Text = text, Desc = desc, Note = note }
	end
	local action, refresh
	local train = Kit.button({ Name = "Skills", Text = "Skills", Pixel = "nova", PixelSize = 32, Color = C.Purple, Position = UDim2.new(1, -172, 1, -58), Size = UDim2.fromOffset(160, 48), TextSize = 19, Parent = side, Callback = function()
		Manager.open("Skills", selected)
	end })
	action = Kit.button({ Text = "", Color = C.Green, Position = UDim2.new(0, 12, 1, -58), Size = UDim2.new(1, -24, 0, 48), TextSize = 20, Parent = side, Callback = function()
		if State.Data.Heroes[selected] ~= nil then
			if State.Data.Hero ~= selected then
				HeroSwap.go(selected)
			end
		else
			Manager.open("Gacha", "hero")
		end
	end })

	local shown
	local function detail()
		local data = State.Data
		local hero = Heroes.ById[selected]
		local owned = data.Heroes[selected]
		local r, e, style = Rarities[hero.Rarity], Elements.ById[hero.Element], Styles.ById[hero.Style]
		if shown ~= selected then
			shown = selected
			view.show(HeroModels.rig(selected, data.Weapon), 1.14)
		end
		glow.BackgroundColor3 = e.Color
		local lv = F.heroLevel(data, selected) -- mỗi nhân vật một cấp riêng
		name.Text, title.Text = hero.Name, hero.Title
		level.Text = if owned then "Lv." .. lv else ""
		rarity.Text = r.Name .. "   " .. (if owned then string.rep("⭐", owned) .. string.rep("☆", Heroes.MaxStars - owned) else "Not owned")
		rarity.TextColor3 = r.Color
		element.set(e.Id)
		elementName.Text, elementName.TextColor3 = e.Name, e.Color:Lerp(WHITE, 0.2)
		elementInfo.Text = if e.Beats then `Strong vs {Elements.ById[e.Beats].Name}  •  Weak vs {weakness(e.Id)}` else e.Desc
		styleIcon.Text, styleName.Text, styleInfo.Text = style.Icon, style.Name, style.Desc
		local lines = {}
		local values = F.heroStats(selected, owned or 0)
		for _, stat in Stats.Order do
			if values[stat] then
				table.insert(lines, string.format("%s %s +%.4g%s", Stats[stat].Icon, Stats[stat].Name, math.floor(values[stat] * 10) / 10, if stat == "Defense" then "" else "%"))
			end
		end
		-- hai chỉ số một dòng cho gọn
		local text = ""
		for i, entry in lines do
			text ..= entry .. (if i == #lines then "" elseif i % 2 == 0 then "\n" else "   ")
		end
		bonus.Text = text
		train.Root.Visible = owned ~= nil
		action.Root.Size = UDim2.new(1, if owned ~= nil then -192 else -24, 0, 48)
		for slot, skill in F.skills(data, selected) do
			local row = rows[slot]
			local open = lv >= skill.Level
			row.Icon.set(skill.Pattern, (skill.Color or e.Color):Lerp(WHITE, 0.1))
			row.Key.Text, row.Text.Text, row.Desc.Text = skill.Key, skill.Name .. (if skill.Lv > 1 then "  Lv." .. skill.Lv else ""), skill.Desc
			row.Note.Text = if open then `{math.floor(skill.Cooldown * 10 + 0.5) / 10}s\n{Aim.label(skill)}` else `Lv.{skill.Level}\n{Aim.label(skill)}`
			row.Note.TextColor3 = if open then C.Muted else C.Red
		end
		if owned == nil then
			action.set("Get from Summon", C.Pink)
		elseif data.Hero == selected then
			action.set("In use", C.Gray)
		else
			action.set("Respawn as Lv." .. lv, C.Green)
		end
	end

	function refresh()
		local data = State.Data
		detail()
		local items = {}
		for i, def in Heroes.List do
			local star = data.Heroes[def.Id]
			if def.Path and star == nil then
				continue -- nhân vật khởi đầu chỉ chọn được một lần: không bày hai nhân vật kia
			end
			table.insert(items, {
				Key = def.Id, Order = i,
				Make = function(parent)
					local card = Kit.card({
						Rarity = def.Rarity, Title = def.Name, TextSize = 14, Lazy = true, Parent = parent,
						Rig = function()
							return HeroModels.rig(def.Id)
						end,
						Callback = function()
							selected = def.Id
							refresh()
						end,
					})
					Kit.element({ Id = def.Element, Pixels = 26, Position = UDim2.fromOffset(4, 4), ZIndex = 5, Parent = card.Face })
					card.Cover = new("Frame", { Size = UDim2.fromScale(1, 1), Color = C.Ink, Alpha = 0.4, Corner = 9, ZIndex = 3, Parent = card.Face })
					card.Level = Kit.text({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 3, 1, -23), Size = UDim2.new(1, -6, 0, 18), TextSize = 14, TextColor3 = C.Gold, ZIndex = 5, Parent = card.Face })
					return card
				end,
				Update = function(card)
					card.Level.Text = if star then "Lv." .. F.heroLevel(data, def.Id) else ""
					card.Mark.Text = if data.Hero == def.Id then "✅" elseif star == nil then "🔒" elseif star > 0 then star .. "⭐" else ""
					card.Selected.Visible = selected == def.Id
					card.Cover.Visible = star == nil
				end,
			})
		end
		grid.set(items)
	end
	Manager.links(window, "Heroes", { { "Heroes", "Heroes", "heroes", C.Orange }, { "Skills", "Skills", "nova", C.Purple }, { "Gear", "Gear", "gear", C.Cyan }, { "Stats", "Stats", "stats", Color3.fromRGB(240, 100, 200) } })
	Manager.register("Heroes", window, function()
		selected = State.Data.Hero
		refresh()
	end)
	State.Changed:Connect(function(roots)
		if window.IsOpen and (roots.Hero or roots.Heroes or roots.Level or roots.HeroLv or roots.SkillLv) then
			refresh()
		end
	end)
end

return Window
