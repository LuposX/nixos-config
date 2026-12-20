--!nonstrict
-- Day agenda panel: today's events as an hourly day view, laid out like Google
-- Calendar's day view but drawn with the current Noctalia palette. Events come
-- from noctalia.calendarEvents() (synced Google / CalDAV calendars).
--
-- The day is a column of hour bands. Each band is a row: an hour label, then the
-- event lanes for that hour. The current-time marker is its own band between
-- two hour bands. Everything is flow layout, so labels, lanes and the marker
-- always line up and nothing needs absolute positioning.

local PX_PER_MIN = 0.6 -- 36 px per hour, so 05:00-23:00 fits on screen
local DAY_MIN = 1440
local DEFAULT_START = 5 * 60 -- the view starts at 05:00 and ends at 23:00,
local DEFAULT_END = 23 * 60 -- widened when an event falls outside that range
local MIN_BLOCK_MIN = 30 -- shortest block, so short events stay readable
local GUTTER_W = 56
local NOW_ROW_H = 18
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

local function accentFor(e)
	if USE_CALENDAR_COLORS and e.colorHex ~= nil and e.colorHex ~= "" then
		return e.colorHex
	end
	return "primary"
end

-- One event (or the part of it that falls inside the band [a, b) in minutes).
-- The title and times are shown only in the band where the event starts.
local function eventBlock(e, a, b, nowMin)
	local heightPx = (b - a) * PX_PER_MIN
	local isCurrent = e.s <= nowMin and nowMin < e.e
	local startsHere = e.s >= a

	local text = {}
	if startsHere and heightPx >= 16 then
		local title = e.title
		if title == nil or title == "" then
			title = "(no title)"
		end
		table.insert(text, ui.label({ text = title, fontSize = 14, fontWeight = "semibold", color = "on_surface", maxLines = 1 }))
		if heightPx >= 34 then
			local detail = clockText(e.startMs / 1000) .. " – " .. clockText(e.endMs / 1000)
			if e.location ~= nil and e.location ~= "" then
				detail = detail .. "  ·  " .. e.location
			end
			table.insert(text, ui.label({ text = detail, fontSize = 12, color = "on_surface/0.7", maxLines = 1 }))
		end
	end

	return ui.row({
		height = heightPx,
		fill = isCurrent and "primary/0.35" or "primary/0.18",
		radius = 6,
	}, {
		ui.box({ width = 4, height = heightPx, fill = accentFor(e), radius = 2 }),
		ui.column({ flexGrow = 1, padding = 6, gap = 1 }, text),
	})
end

-- The blocks and gaps of one lane inside the band [a, b).
local function gapOf(minutes)
	if minutes <= 0 then
		return nil
	end
	return ui.spacer({ height = minutes * PX_PER_MIN })
end

local function laneSegments(lane, a, b, nowMin)
	local kids = {}
	local cursor = a
	for _, e in ipairs(lane) do
		if e.e > a and e.s < b then
			local s0 = math.max(e.s, a)
			local e0 = math.min(e.e, b)
			add(kids, gapOf(s0 - cursor))
			table.insert(kids, eventBlock(e, a, b, nowMin))
			cursor = e0
		end
	end
	add(kids, gapOf(b - cursor))
	return kids
end

-- An hour band: the label on the left, then every cluster that overlaps [a, b).
local function hourBand(a, b, nowMin, clusters)
	if b - a < 0.5 then
		return nil
	end
	local h = (b - a) * PX_PER_MIN
	local onHour = a % 60 == 0

	local gutterKids = {}
	if onHour then
		table.insert(gutterKids, ui.label({
			text = string.format("%02d:00", math.floor(a / 60)),
			fontSize = 12,
			color = "on_surface/0.6",
			textAlign = "end",
		}))
	end
	local gutter = ui.column({ width = GUTTER_W, padding = 4 }, gutterKids)

	local area = {}
	for _, c in ipairs(clusters) do
		if c.s < b and c.e > a then
			local laneCols = {}
			for li = 1, #c.lanes do
				table.insert(laneCols, ui.column({ flexGrow = 1, height = h }, laneSegments(c.lanes[li], a, b, nowMin)))
			end
			table.insert(area, ui.row({ flexGrow = #c.lanes, height = h, gap = 4, align = "start" }, laneCols))
		end
	end
	if #area == 0 then
		table.insert(area, ui.spacer({ flexGrow = 1 }))
	end

	local row = ui.row({ height = h, gap = 6, align = "start" }, {
		gutter,
		ui.row({ flexGrow = 1, height = h, gap = 6, align = "start" }, area),
	})
	if onHour then
		-- Hour rule across the whole day view, above the band.
		return ui.column({ gap = 0 }, { ui.box({ height = 1, fill = "on_surface/0.12" }), row })
	end
	return row
end

-- The current-time marker: a red dot and line across the lanes, with the time in the gutter.
local function nowBand(nowText)
	return ui.row({ key = "now", height = NOW_ROW_H, gap = 6, align = "center" }, {
		ui.column({ width = GUTTER_W, padding = 0 }, {
			ui.label({ text = nowText, fontSize = 12, fontWeight = "bold", color = "error", textAlign = "end" }),
		}),
		ui.box({ width = 10, height = 10, radius = 5, fill = "error" }),
		ui.box({ height = 2, fill = "error", flexGrow = 1 }),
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

	local clusters = buildClusters(timed)

	local bands = {}
	for hs = math.floor(winStart / 60) * 60, winEnd - 60, 60 do
		local he = hs + 60
		local a, b = math.max(hs, winStart), math.min(he, winEnd)
		if nowMin >= a and nowMin < b then
			add(bands, hourBand(a, nowMin, nowMin, clusters))
			add(bands, nowBand(clockText(nowS)))
			add(bands, hourBand(nowMin, b, nowMin, clusters))
		else
			add(bands, hourBand(a, b, nowMin, clusters))
		end
	end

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
		ui.scroll({ flexGrow = 1, revealKey = "now" }, {
			ui.column({ gap = 0 }, bands),
		}),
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
