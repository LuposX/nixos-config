--!nonstrict
-- Day agenda panel: today's events as an hourly day view, laid out like Google
-- Calendar's day view but drawn with the current Noctalia palette. Events come
-- from noctalia.calendarEvents() (synced Google / CalDAV calendars).
--
-- Layout: three columns of the same total height. The hour labels on the left,
-- the current-time marker in the middle, and the events on the right. Every
-- event is one block spanning its full duration. Only the current-time line
-- breaks a block, as in Google Calendar, and the line takes its 2 px out of the
-- block so nothing below it moves. The columns are built from fixed-height
-- boxes, so their positions stay exact.

local PX_PER_MIN = 0.7 -- 42 px per hour, so 05:00-24:00 fits on screen
local DAY_MIN = 1440
local DEFAULT_START = 5 * 60 -- the view starts at 05:00 and ends at 23:00,
local DEFAULT_END = 24 * 60 -- widened when an event falls outside that range
local MIN_BLOCK_MIN = 30 -- shortest block, so short events stay readable
local GUTTER_W = 44
local MARKER_W = 14
local LINE_PX = 2 -- thickness of the current-time line
local HOUR_LINE_PX = 1 -- thickness of the hour rules in free time
local USE_CALENDAR_COLORS = false -- true: accent stripes use each Google calendar's colour

local lastMinute = -1

-- Title patterns (Lua patterns) for entries that are not appointments, such as
-- the "Week 52 of 2026" all-day entries from the week-number calendar.
local HIDDEN_TITLE_PATTERNS = {
	"^Week %d+ of %d+$",
}

local function isHidden(e)
	local title = e.title or ""
	for _, pattern in ipairs(HIDDEN_TITLE_PATTERNS) do
		if string.find(title, pattern) ~= nil then
			return true
		end
	end
	return false
end

local function clockText(unixSeconds)
	return noctalia.formatTime("%H:%M", unixSeconds)
end

-- Unix seconds of local midnight, and the seconds elapsed since then.
local function todayBounds(nowS)
	local h = tonumber(noctalia.formatTime("%H", nowS))
	local m = tonumber(noctalia.formatTime("%M", nowS))
	local s = tonumber(noctalia.formatTime("%S", nowS))
	local sinceMidnight = h * 3600 + m * 60 + s
	return nowS - sinceMidnight, sinceMidnight
end

local function add(list, node)
	if node ~= nil then
		table.insert(list, node)
	end
end

-- A transparent spacer of `px` pixels, or nil when there is nothing to take up.
local function gapPx(px)
	if px <= 0 then
		return nil
	end
	return ui.box({ height = px })
end

local function accentFor(e)
	if USE_CALENDAR_COLORS and e.colorHex ~= nil and e.colorHex ~= "" then
		return e.colorHex
	end
	return "primary"
end

-- One event block, `heightPx` tall. The text is drawn only where it fits.
local function eventBlock(e, nowMin, heightPx, showText)
	local isCurrent = e.s <= nowMin and nowMin < e.e

	local text = {}
	if showText and heightPx >= 15 then
		local title = e.title
		if title == nil or title == "" then
			title = "(no title)"
		end
		local timeText = clockText(e.startMs / 1000) .. " – " .. clockText(e.endMs / 1000)
		local titleLabel = ui.label({ text = title, fontSize = 13, fontWeight = "semibold", color = "on_surface", maxLines = 1 })
		if heightPx >= 30 then
			-- Two lines (a 45-minute block and longer): the title, then the time and location.
			table.insert(text, titleLabel)
			local detail = timeText
			if e.location ~= nil and e.location ~= "" then
				detail = detail .. "  ·  " .. e.location
			end
			table.insert(text, ui.label({ text = detail, fontSize = 12, color = "on_surface/0.7", maxLines = 1 }))
		else
			-- One line: the title, then the time after it in regular weight.
			table.insert(text, ui.row({ gap = 6, align = "center" }, {
				titleLabel,
				ui.label({ text = timeText, fontSize = 12, color = "on_surface/0.7", maxLines = 1 }),
			}))
		end
	end

	return ui.row({
		height = heightPx,
		fill = isCurrent and "primary/0.35" or "primary/0.18",
		radius = 6,
	}, {
		ui.box({ width = 4, height = heightPx, fill = accentFor(e) }),
		ui.column({ flexGrow = 1, paddingH = 6, paddingV = 0, gap = 1 }, text),
	})
end

-- Timed events grouped into clusters of overlapping events. Each cluster has one
-- lane per overlap, which keeps overlapping events side by side.
local function buildClusters(timed)
	local clusters = {}
	local cur = nil
	for _, e in ipairs(timed) do
		if cur ~= nil and e.s < cur.e then
			table.insert(cur.items, e)
			if e.e > cur.e then
				cur.e = e.e
			end
		else
			cur = { s = e.s, e = e.e, items = { e } }
			table.insert(clusters, cur)
		end
	end
	for _, c in ipairs(clusters) do
		local laneEnds, lanes = {}, {}
		for _, e in ipairs(c.items) do
			local lane = nil
			for li = 1, #laneEnds do
				if laneEnds[li] <= e.s then
					lane = li
					break
				end
			end
			if lane == nil then
				lane = #laneEnds + 1
				lanes[lane] = {}
			end
			laneEnds[lane] = e.e
			table.insert(lanes[lane], e)
		end
		c.lanes = lanes
	end
	return clusters
end

-- The items of one lane over [s, e) in minutes: events, and the gaps between them.
local function laneItems(lane, s, e)
	local items, at = {}, s
	for _, ev in ipairs(lane) do
		if ev.s > at then
			table.insert(items, { gap = true, s = at, e = ev.s })
		end
		table.insert(items, { gap = false, s = ev.s, e = ev.e, ev = ev })
		at = ev.e
	end
	if at < e then
		table.insert(items, { gap = true, s = at, e = e })
	end
	return items
end

-- A free stretch [a, b) of one lane. It gets a 1 px rule at every hour boundary
-- inside it, and the red current-time line at `nowMin`. Each rule takes its
-- thickness out of the piece after it, so the stretch keeps its height. An event
-- crossing an hour has no rule, which is what hides the rule there.
local function emitGap(kids, a, b, nowMin, showLine)
	local marks = {}
	for hb = math.ceil(a / 60) * 60, b - 1, 60 do
		table.insert(marks, { t = hb, thick = HOUR_LINE_PX, color = "on_surface/0.12" })
	end
	if showLine and nowMin >= a and nowMin < b then
		table.insert(marks, { t = nowMin, thick = LINE_PX, color = "error" })
	end
	table.sort(marks, function(x, y)
		return x.t < y.t
	end)

	local at, cut = a, 0
	for _, m in ipairs(marks) do
		add(kids, gapPx((m.t - at) * PX_PER_MIN - cut))
		table.insert(kids, ui.box({ height = m.thick, fill = m.color }))
		at, cut = m.t, m.thick
	end
	add(kids, gapPx((b - at) * PX_PER_MIN - cut))
end

-- Appends one item to `kids`. Gaps get rules, and events get the current-time
-- line, which splits the event there. The line takes LINE_PX out of the second
-- part, so the event keeps its full height.
local function emitItem(kids, it, nowMin, showLine)
	local a, b = it.s, it.e
	if it.gap then
		emitGap(kids, a, b, nowMin, showLine)
		return
	end

	if showLine and nowMin >= a and nowMin < b then
		local first = (nowMin - a) * PX_PER_MIN
		local second = math.max(0, (b - nowMin) * PX_PER_MIN - LINE_PX)
		-- The title stays with the first part when it fits, otherwise with the second.
		local textFirst = first >= 15
		if first > 0 then
			table.insert(kids, eventBlock(it.ev, nowMin, first, textFirst))
		end
		table.insert(kids, ui.box({ height = LINE_PX, fill = "error" }))
		if second > 0 then
			table.insert(kids, eventBlock(it.ev, nowMin, second, not textFirst))
		end
	else
		table.insert(kids, eventBlock(it.ev, nowMin, (b - a) * PX_PER_MIN, true))
	end
end

-- One overlap group: its lanes side by side, each lane a column of blocks and gaps.
local function clusterRow(c, nowMin, showLine)
	local h = (c.e - c.s) * PX_PER_MIN
	local laneCols = {}
	for _, lane in ipairs(c.lanes) do
		local kids = {}
		for _, it in ipairs(laneItems(lane, c.s, c.e)) do
			emitItem(kids, it, nowMin, showLine)
		end
		table.insert(laneCols, ui.column({ flexGrow = 1, height = h }, kids))
	end
	return ui.row({ height = h, gap = 4, align = "start" }, laneCols)
end

-- The events column. Gaps and overlap groups alternate in time order, and its
-- height is exactly H.
local function eventsColumn(clusters, winStart, winEnd, H, nowMin, showMarker)
	local kids = {}
	local cursor = winStart
	for _, c in ipairs(clusters) do
		if c.s > cursor then
			emitItem(kids, { gap = true, s = cursor, e = c.s }, nowMin, showMarker)
		end
		table.insert(kids, clusterRow(c, nowMin, showMarker))
		cursor = c.e
	end
	if winEnd > cursor then
		emitItem(kids, { gap = true, s = cursor, e = winEnd }, nowMin, showMarker)
	end
	return ui.column({ flexGrow = 1, height = H }, kids)
end

-- Hour labels: one cell per hour, each with a rule above it. The rules sit in
-- this column only, so they never cross an event.
local function hourColumn(winStart, winEnd, H)
	local cells = {}
	for hs = winStart, winEnd - 60, 60 do
		table.insert(cells, ui.column({ height = 60 * PX_PER_MIN, gap = 0 }, {
			ui.box({ height = 1, fill = "on_surface/0.12" }),
			ui.label({
				height = 60 * PX_PER_MIN - 1,
				text = string.format("%02d:00", math.floor(hs / 60)),
				fontSize = 13,
				color = "on_surface/0.8",
				textAlign = "end",
			}),
		}))
	end
	return ui.column({ width = GUTTER_W, height = H }, cells)
end

-- The current-time marker: the time, with a red dot, level with the red line.
-- The hour rules run through this column too, so there is no empty strip between
-- the labels and the events. The current-time dot sits on the red line.
-- The vertical divider runs the full height of the marker column, between the
-- hour labels and the events. The red dot sits on it, and the red line starts
-- at the dot and runs into the events.
local DIVIDER_X = 8 -- left edge of the divider inside the marker column
local DIVIDER_W = 2
local DIVIDER_COLOR = "on_surface/0.25"
local RULE_COLOR = "on_surface/0.12"

-- One stretch of height h: the divider, plus the hour rule across it when `rule` is set.
local function markerSegment(h, rule)
	return ui.row({ height = h, width = MARKER_W, gap = 0 }, {
		ui.box({ width = DIVIDER_X, height = h, fill = rule }),
		ui.box({ width = DIVIDER_W, height = h, fill = DIVIDER_COLOR }),
		ui.box({ flexGrow = 1, height = h, fill = rule }),
	})
end

local function markerColumn(winStart, winEnd, H, nowMin, nowText)
	local nowY = (nowMin - winStart) * PX_PER_MIN
	local marks = {}
	for hb = math.ceil(winStart / 60) * 60, winEnd - 1, 60 do
		table.insert(marks, { y = (hb - winStart) * PX_PER_MIN, h = HOUR_LINE_PX, rule = true })
	end
	-- The dot is 10 px tall, centred on nowY, so the line sits at nowY.
	table.insert(marks, { y = nowY - 5, h = 10, rule = false })
	table.sort(marks, function(x, y)
		return x.y < y.y
	end)

	local kids, cursor = {}, 0
	for _, m in ipairs(marks) do
		local top = math.max(m.y, cursor)
		if top > cursor then
			table.insert(kids, markerSegment(top - cursor, nil))
		end
		if m.rule then
			table.insert(kids, markerSegment(m.h, RULE_COLOR))
		else
			table.insert(kids, ui.row({ key = "now", height = 10, width = MARKER_W, gap = 0, align = "center" }, {
				ui.box({ width = DIVIDER_X - 4, height = 10 }),
				ui.box({ width = 10, height = 10, radius = 5, fill = "error" }),
			}))
		end
		cursor = top + m.h
	end
	if H > cursor then
		table.insert(kids, markerSegment(H - cursor, nil))
	end
	return ui.column({ width = MARKER_W, height = H }, kids)
end

local function render()
	local nowMs = noctalia.nowMs()
	local nowS = nowMs / 1000
	lastMinute = math.floor(nowMs / 60000)
	local dayStartS, sinceMidnight = todayBounds(nowS)
	local dayEndS = dayStartS + 86400
	local nowMin = sinceMidnight / 60

	local events = noctalia.calendarEvents()
	local timed, allDay = {}, {}
	local status = nil

	if events == nil then
		status = "Calendar not synced yet."
	else
		for _, e in ipairs(events) do
			local startS, endS = e.startMs / 1000, e.endMs / 1000
			if endS > dayStartS and startS < dayEndS and not isHidden(e) then
				if e.allDay then
					table.insert(allDay, e)
				else
					local s = math.clamp((startS - dayStartS) / 60, 0, DAY_MIN)
					local en = math.clamp((endS - dayStartS) / 60, 0, DAY_MIN)
					if en - s < MIN_BLOCK_MIN then
						if s + MIN_BLOCK_MIN <= DAY_MIN then
							en = s + MIN_BLOCK_MIN
						else
							s = DAY_MIN - MIN_BLOCK_MIN
							en = DAY_MIN
						end
					end
					table.insert(timed, { title = e.title, colorHex = e.colorHex, location = e.location, startMs = e.startMs, endMs = e.endMs, s = s, e = en })
				end
			end
		end
		table.sort(timed, function(a, b)
			if a.s == b.s then
				return a.e < b.e
			end
			return a.s < b.s
		end)
		if #timed == 0 and #allDay == 0 then
			status = "No events today."
		end
	end

	-- The view covers 05:00-23:00, widened to include every timed event and the current time.
	local winStart, winEnd = DEFAULT_START, DEFAULT_END
	for _, e in ipairs(timed) do
		winStart = math.min(winStart, math.floor(e.s / 60) * 60)
		winEnd = math.max(winEnd, math.ceil(e.e / 60) * 60)
	end
	winEnd = math.max(winEnd, math.ceil(nowMin / 60) * 60)
	winStart = math.clamp(winStart, 0, DAY_MIN)
	winEnd = math.clamp(winEnd, 0, DAY_MIN)

	local H = (winEnd - winStart) * PX_PER_MIN
	local showMarker = nowMin >= winStart and nowMin < winEnd
	local clusters = buildClusters(timed)

	local body = ui.row({ gap = 0, align = "start" }, {
		hourColumn(winStart, winEnd, H),
		markerColumn(winStart, winEnd, H, nowMin, clockText(nowS)),
		eventsColumn(clusters, winStart, winEnd, H, nowMin, showMarker),
	})

	local header = {
		ui.label({ text = noctalia.formatTime("%A", nowS), fontSize = 13, color = "on_surface/0.6" }),
		ui.label({ text = noctalia.formatTime("%d %B %Y", nowS), fontSize = 22, fontWeight = "bold", color = "on_surface" }),
	}
	if #allDay > 0 then
		local chips = {}
		for _, e in ipairs(allDay) do
			table.insert(chips, ui.column({ fill = "primary/0.25", radius = 6, padding = 6 }, {
				ui.label({ text = e.title or "", fontSize = 13, maxLines = 1 }),
			}))
		end
		table.insert(header, ui.column({ gap = 4 }, chips))
	end
	if status ~= nil then
		table.insert(header, ui.label({ text = status, fontSize = 14, color = "on_surface/0.7" }))
	end
	-- Diagnostic: how many events the shell has synced, and how many are timed today.
	local synced = events and #events or 0
	table.insert(header, ui.label({
		text = string.format("%d synced · %d timed today", synced, #timed),
		fontSize = 11,
		color = "on_surface/0.5",
	}))

	panel.render(ui.column({ padding = 18, gap = 12, flexGrow = 1 }, {
		ui.column({ gap = 4 }, header),
		ui.scroll({ flexGrow = 1, revealKey = "now" }, { body }),
	}))
end

function onOpen(context)
	render()
	panel.setNeedsFrameTick(true)
end

function onFrameTick(deltaMs)
	if math.floor(noctalia.nowMs() / 60000) ~= lastMinute then
		render()
	end
end

function onClose()
	panel.setNeedsFrameTick(false)
end
