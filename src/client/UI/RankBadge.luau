-- Dấu bậc nhỏ (II, III, MAX) ở góc một nút chiêu. RankBadge.new(nút, nút tròn hay không) trả về hàm đặt bậc 1-4; bậc 1 thì ẩn.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SkillLevels = require(ReplicatedStorage.Shared.Config.SkillLevels)
local Kit = require(script.Parent.Kit)

local RankBadge = {}

function RankBadge.new(parent: GuiObject, round: boolean): (number) -> ()
	local chip = Kit.new("Frame", { Name = "Rank", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, if round then -10 else -8, 0, if round then 9 else 5), Size = UDim2.fromOffset(24, 18), Corner = 6, Color = Kit.Colors.Gold, Stroke = { 2, Kit.Colors.Ink, 0 }, Visible = false, ZIndex = 6, Parent = parent })
	local scale = Kit.new("UIScale", { Parent = chip })
	local text = Kit.text({ Size = UDim2.fromScale(1, 1), TextSize = 13, ZIndex = 7, Parent = chip })
	local shown = 0
	return function(rank: number)
		if rank == shown then
			return
		end
		local def = SkillLevels.Ranks[rank]
		chip.Visible = rank > 1
		chip.Size = UDim2.fromOffset(if #def.Short > 2 then 34 else 24, 18)
		chip.BackgroundColor3, text.Text = def.Color, def.Short
		if shown > 0 and rank > shown then
			Kit.bump(scale, 2)
		end
		shown = rank
	end
end

return RankBadge
