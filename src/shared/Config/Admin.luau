--[[
	Lệnh dành cho admin, gõ trong khung chat.
	Ai được dùng: bảng Names trong server/Services/AdminService. Máy chủ kiểm tra quyền, máy người chơi không quyết định gì.
]]
return {
	Most = 1e9, -- một lệnh cho nhiều nhất chừng này
	BuffMinutes = 15, -- /buff không ghi số phút
	-- { lệnh, tên khác, cách dùng, việc }
	List = {
		{ "gem", "gems", "/gem [player] 500", "Give gems" },
		{ "gold", "coins", "/gold [player] 10000", "Give coins" },
		{ "xp", "exp", "/xp [player] 5000", "Give XP" },
		{ "level", "lv", "/level [player] 50", "Set the current hero's level" },
		{ "buff", "boost", "/buff [player] 30", "All potion boosts, in minutes" },
		{ "heal", "hp", "/heal [player]", "Restore full HP" },
		{ "item", "give", "/item [player] heroticket 5", "Give an item by its id" },
		{ "event", "worldevent", "/event goldenhour", "Start a world event" },
		{ "admin", "cmds", "/admin", "Show this list" },
	},
}
