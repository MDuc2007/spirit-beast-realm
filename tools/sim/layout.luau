-- Tính AbsolutePosition/AbsoluteSize cho cây GUI.
local E = require("./engine")
local D, isA = E.D, E.isA
local L = {}
local function get(d, k, def) local v = d.props[k]; if v == nil then return def end; if v == "NIL" then return nil end; return v end
local Enum = E.Enum
local function childOf(d, class) for _, c in d.children do if D[c].class == class then return D[c] end end; return nil end
local function utf(s) return utf8.len(s) or #s end
local function textSize(d, scale, maxW)
	local size = get(d, "TextSize", 8) * scale
	local w, lines = 0, 0
	for line in (tostring(get(d, "Text", "")) .. "\n"):gmatch("(.-)\n") do
		local lw = utf(line) * size * 0.56
		if maxW and get(d, "TextWrapped", false) and lw > maxW then lines += math.ceil(lw / maxW); w = maxW else lines += 1; w = math.max(w, lw) end
	end
	return w, lines * size * 1.2 * get(d, "LineHeight", 1)
end
local place
local function ud(u, w, h, s) return w * u.X.Scale + u.X.Offset * s, h * u.Y.Scale + u.Y.Offset * s end
local ZERO2 = E.base.UDim2.new()
local sizeOf
-- danh sách ngang có xuống dòng: chia các con thành từng hàng
local function wrapRows(d, list, w, h, s, gap)
	local rows, row, used = {}, {}, 0
	local kids = {}
	for i, c in d.children do local cd = D[c]; if isA(cd.class, "GuiObject") and get(cd, "Visible", true) then table.insert(kids, { cd, get(cd, "LayoutOrder", 0), i }) end end
	table.sort(kids, function(a, b) if a[2] ~= b[2] then return a[2] < b[2] end; return a[3] < b[3] end)
	for _, kid in kids do
		local kw, kh, ks = sizeOf(kid[1], w, h, s)
		if #row > 0 and used + gap + kw > w + 0.5 then table.insert(rows, row); row = {}; used = 0 end
		used += kw + (if #row > 0 then gap else 0); table.insert(row, { kid[1], kw, kh, ks })
	end
	if #row > 0 then table.insert(rows, row) end
	return rows
end
function sizeOf(d, pw, ph, s)
	local own = childOf(d, "UIScale")
	local k = if own then get(own, "Scale", 1) else 1
	local by = get(d, "SizeConstraint", nil)
	local w, h = ud(get(d, "Size", ZERO2), if by == Enum.SizeConstraint.RelativeYY then ph else pw, if by == Enum.SizeConstraint.RelativeXX then pw else ph, s)
	local auto = get(d, "AutomaticSize", Enum.AutomaticSize.None)
	if auto ~= Enum.AutomaticSize.None and (isA(d.class, "TextLabel") or isA(d.class, "TextButton")) then
		local tw, th = textSize(d, s, if auto == Enum.AutomaticSize.Y then w else nil)
		if auto == Enum.AutomaticSize.X or auto == Enum.AutomaticSize.XY then w = math.max(w, tw) end
		if auto == Enum.AutomaticSize.Y or auto == Enum.AutomaticSize.XY then h = math.max(h, th) end
	end
	local flow = if auto ~= Enum.AutomaticSize.None and d.class == "Frame" then childOf(d, "UIListLayout") else nil
	if flow and get(flow, "Wraps", false) then
		local gapU = get(flow, "Padding"); local gap = if gapU then gapU.Offset * s else 0
		local total = 0
		for i, row in wrapRows(d, flow, w, h, s, gap) do local high = 0; for _, k in row do high = math.max(high, k[3]) end; total += high + (if i > 1 then gap else 0) end
		h = math.max(h, total)
	end
	local fit = childOf(d, "UIAspectRatioConstraint")
	if fit then local r = get(fit, "AspectRatio", 1); if w > h * r then w = h * r else h = w / r end
		if get(fit, "AspectType", nil) == Enum.AspectType.ScaleWithParentSize then local c = math.min(1, pw / math.max(w, 1), ph / math.max(h, 1)); w *= c; h *= c end end -- Roblox không cho vượt khung cha
	return w * k, h * k, s * k
end
local function layoutChildren(d, x, y, w, h, s)
	local pad = childOf(d, "UIPadding")
	if pad then
		local function p(k, full) local u = get(pad, k); return if u then u.Scale * full + u.Offset * s else 0 end
		local l, r, t, b = p("PaddingLeft", w), p("PaddingRight", w), p("PaddingTop", h), p("PaddingBottom", h)
		x += l; y += t; w -= l + r; h -= t + b
		d.padB = b; d.padT = t
	end
	local list, grid = childOf(d, "UIListLayout"), childOf(d, "UIGridLayout")
	local kids = {}
	for i, c in d.children do local cd = D[c]; if isA(cd.class, "GuiObject") then
		if get(cd, "Visible", true) then table.insert(kids, { cd, get(cd, "LayoutOrder", 0), i }) else cd.abs = nil; cd.hidden = true end end end
	local maxY, maxX = 0, 0
	if (list or grid) then table.sort(kids, function(a, b) if a[2] ~= b[2] then return a[2] < b[2] end; return a[3] < b[3] end) end
	if grid then
		local cw, ch = ud(get(grid, "CellSize", E.base.UDim2.fromOffset(100, 100)), w, h, s)
		local gx, gy = ud(get(grid, "CellPadding", E.base.UDim2.fromOffset(5, 5)), w, h, s)
		local cols = math.max(1, math.floor((w + gx + 0.01) / (cw + gx)))
		local rows = math.ceil(#kids / cols)
		local usedW = math.min(cols, #kids) * (cw + gx) - gx
		local ax = get(grid, "HorizontalAlignment", Enum.HorizontalAlignment.Left)
		local ox = if ax == Enum.HorizontalAlignment.Center then (w - usedW) / 2 elseif ax == Enum.HorizontalAlignment.Right then w - usedW else 0
		for i, kid in kids do
			local c, r = (i - 1) % cols, (i - 1) // cols
			place(kid[1], x + ox + c * (cw + gx), y + r * (ch + gy), cw, ch, s)
		end
		maxX, maxY = usedW, rows * (ch + gy) - gy
		grid.contentW, grid.contentH = maxX, math.max(0, maxY)
	elseif list then
		local horizontal = get(list, "FillDirection", Enum.FillDirection.Vertical) == Enum.FillDirection.Horizontal
		local gapU = get(list, "Padding"); local gap = if gapU then gapU.Offset * s + gapU.Scale * (if horizontal then w else h) else 0
		if horizontal and get(list, "Wraps", false) then
			local ha, cy = get(list, "HorizontalAlignment", Enum.HorizontalAlignment.Left).Name, 0
			for _, row in wrapRows(d, list, w, h, s, gap) do
				local used, high = -gap, 0
				for _, k in row do used += k[2] + gap; high = math.max(high, k[3]) end
				local cx = if ha == "Center" then (w - used) / 2 elseif ha == "Right" then w - used else 0
				for _, k in row do place(k[1], x + cx, y + cy + (high - k[3]) / 2, k[2], k[3], k[4], true); cx += k[2] + gap end
				cy += high + gap
			end
			return w, cy
		end
		local sizes, total, cross = {}, 0, 0
		for i, kid in kids do local kw, kh, ks = sizeOf(kid[1], w, h, s); sizes[i] = { kw, kh, ks }; total += (if horizontal then kw else kh) + (if i > 1 then gap else 0); cross = math.max(cross, if horizontal then kh else kw) end
		local ha, va = get(list, "HorizontalAlignment", Enum.HorizontalAlignment.Left), get(list, "VerticalAlignment", Enum.VerticalAlignment.Top)
		local function align(free, a) return if a.Name == "Center" then free / 2 elseif a.Name == "Right" or a.Name == "Bottom" then free else 0 end
		local cur = if horizontal then align(w - total, ha) else align(h - total, va)
		for i, kid in kids do
			local kw, kh, ks = sizes[i][1], sizes[i][2], sizes[i][3]
			if horizontal then place(kid[1], x + cur, y + align(h - kh, va), kw, kh, ks, true); cur += kw + gap
			else place(kid[1], x + align(w - kw, ha), y + cur, kw, kh, ks, true); cur += kh + gap end
		end
		maxX, maxY = if horizontal then total else cross, if horizontal then cross else total
		list.contentW, list.contentH = maxX, maxY
	else
		for _, kid in kids do
			local cd = kid[1]
			local kw, kh, ks = sizeOf(cd, w, h, s)
			local px, py = ud(get(cd, "Position", ZERO2), w, h, s)
			local a = get(cd, "AnchorPoint", E.base.Vector2.zero)
			place(cd, x + px - a.X * kw, y + py - a.Y * kh, kw, kh, ks, true)
			maxX = math.max(maxX, px - a.X * kw + kw); maxY = math.max(maxY, py - a.Y * kh + kh)
		end
	end
	return maxX, maxY
end
function place(d, x, y, w, h, s, scaled)
	local own = childOf(d, "UIScale")
	if own and not scaled then s *= get(own, "Scale", 1) end
	d.hidden = nil
	local old = d.abs
	d.abs = { x = x, y = y, w = w, h = h, s = s }
	if not old or math.abs(old.w - w) > 0.5 or math.abs(old.h - h) > 0.5 then
		if d.propSignals and d.propSignals.AbsoluteSize then table.insert(L.fire, d.propSignals.AbsoluteSize) end
	end
	if d.class == "ScrollingFrame" then
		local cp = get(d, "CanvasPosition", E.base.Vector2.zero)
		local _, my = layoutChildren(d, x - cp.X, y - cp.Y, w, h, s)
		local cw, ch = ud(get(d, "CanvasSize", ZERO2), w, h, s)
		if get(d, "AutomaticCanvasSize", Enum.AutomaticSize.None) ~= Enum.AutomaticSize.None then ch = math.max(ch, my + (d.padB or 0) + (d.padT or 0)) end
		d.abs.cw, d.abs.ch = math.max(cw, w), math.max(ch, h)
	else
		layoutChildren(d, x, y, w, h, s)
	end
end
L.fire = {}
local busy = false
function L.run()
	if busy or not E.dirty then return end
	busy = true
	E.dirty = false
	local vp = E.workspace.CurrentCamera.ViewportSize
	for _, p in E.players:GetPlayers() do
		local g = D[p:FindFirstChild("PlayerGui")]
		for _, c in g.children do local cd = D[c]
			if cd.class == "ScreenGui" and get(cd, "Enabled", true) then local top = if E.inset and not get(cd, "IgnoreGuiInset", false) then E.inset else 0; cd.abs = { x = 0, y = top, w = vp.X, h = vp.Y - top, s = 1 }; layoutChildren(cd, 0, top, vp.X, vp.Y - top, 1) end
		end
	end
	busy = false
	local q = L.fire; L.fire = {}
	for _, s in q do E.fire(s, nil) end
end
E.layout = L.run
E.autoLayout = true
L.get, L.childOf, L.textSize = get, childOf, textSize
return L
