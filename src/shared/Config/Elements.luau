local rgb = Color3.fromRGB

--[[
	Hệ nguyên tố. Vòng khắc: Fire > Nature > Earth > Wind > Ice > Fire; Light và Dark khắc nhau.
	Status: hiệu ứng khi trúng chiêu hoặc đòn kết của combo.
	  burn  = mất máu theo thời gian (Power = % sát thương đòn, chia đều Duration)
	  slow  = giảm tốc (Power = phần giảm)          stun  = choáng (trùm miễn nhiễm)
	  drain = hồi máu cho người đánh (Power = phần sát thương)
	  push  = đẩy lùi (Power = stud, trùm miễn nhiễm)
	  mark  = nhận thêm sát thương (Power)           bless = hồi máu theo % máu tối đa (Power)
]]
local List = {
	{ Id = "Neutral", Name = "Neutral", Icon = "⚪", Color = rgb(226, 230, 240), Desc = "No strengths, no weaknesses." },
	{ Id = "Fire", Name = "Fire", Icon = "🔥", Color = rgb(255, 104, 52), Beats = "Nature", Desc = "Burns enemies over time.", Status = { Kind = "burn", Power = 0.35, Duration = 3 } },
	{ Id = "Nature", Name = "Nature", Icon = "🌿", Color = rgb(108, 226, 96), Beats = "Earth", Desc = "Steals life with every skill.", Status = { Kind = "drain", Power = 0.012 } },
	{ Id = "Earth", Name = "Earth", Icon = "⛰️", Color = rgb(240, 182, 92), Beats = "Wind", Desc = "Stuns enemies for a moment.", Status = { Kind = "stun", Duration = 0.9 } },
	{ Id = "Wind", Name = "Wind", Icon = "🌪️", Color = rgb(128, 255, 196), Beats = "Ice", Desc = "Blows enemies away.", Status = { Kind = "push", Power = 9 } },
	{ Id = "Ice", Name = "Ice", Icon = "❄️", Color = rgb(134, 222, 255), Beats = "Fire", Desc = "Slows enemies down.", Status = { Kind = "slow", Power = 0.45, Duration = 2.5 } },
	{ Id = "Light", Name = "Light", Icon = "✨", Color = rgb(255, 232, 128), Beats = "Dark", Desc = "Skills heal you a little.", Status = { Kind = "bless", Power = 0.03 } },
	{ Id = "Dark", Name = "Dark", Icon = "🌑", Color = rgb(178, 92, 255), Beats = "Light", Desc = "Marked enemies take more damage.", Status = { Kind = "mark", Power = 0.15, Duration = 4 } },
}

local Elements = {
	List = List,
	ById = {},
	Strong = 1.3,
	Weak = 0.8,
	-- Hệ mặc định của quái theo vùng; quái có thể ghi đè bằng trường Element
	Zone = { meadow = "Nature", forest = "Nature", desert = "Earth", snow = "Ice", volcano = "Fire", crystal = "Dark", swamp = "Dark", sakura = "Nature", thunder = "Wind", sky = "Light" },
	Enemy = { bee = "Wind", vulture = "Wind", spider = "Dark", goblin = "Earth", mummy = "Dark", slimeking = "Ice", voideye = "Light", crystalgolem = "Earth", plaguetoad = "Nature", lanternyokai = "Fire", oni = "Fire", runegolem = "Earth", archon = "Light" },
}
for index, def in List do
	def.Index = index
	Elements.ById[def.Id] = def
end

-- Hệ số sát thương khi hệ `attack` đánh hệ `target`
function Elements.multiplier(attack: string?, target: string?): number
	local a, b = Elements.ById[attack or "Neutral"], Elements.ById[target or "Neutral"]
	if not a or not b then
		return 1
	elseif a.Beats == b.Id then
		return Elements.Strong
	elseif b.Beats == a.Id then
		return Elements.Weak
	end
	return 1
end

function Elements.ofEnemy(def): string
	return def.Element or Elements.Enemy[def.Id] or Elements.Zone[def.Zone] or "Neutral"
end

return Elements
