--!nonstrict
-- Shows a full-screen cue for the events of the "Daily Routine" calendar.
-- "Run: Put your running clothes on" shows "Run" in large letters with the
-- rest below it. Each event is shown once, at its start or, if the laptop was
-- off or asleep then, as soon as it is back while the event is still running.
-- The event's normal reminder is not affected.

local CALENDAR = "Daily Routine"
-- Events that may also start late: minutes after their end during which they are
-- still shown when the laptop comes back, unless another event has begun.
local LATE = { ["Zazen"] = 120 }
-- The first time the laptop is started or woken on a new day, this is shown at
-- once, whatever the time. Its event then only counts if that never happened,
-- e.g. because the laptop was on all night.
local FIRST = "Meditate"
local DAY_START_H = 4 -- before this hour it is still the day before
local SETTLE_MS = 12000 -- let the other programs open first after login
-- Events that only get their normal reminder (exact titles).
local SKIP = { ["Food"] = true, ["Sleep"] = true, ["Church St.Bernhard"] = true }

local dataDir = noctalia.pluginDataDir()
local shownPath = dataDir and (dataDir .. "/shown.json")

-- End times of events already shown, so a shell restart doesn't repeat them.
local shown = {}
if shownPath then
	local raw = noctalia.readFile(shownPath)
	local decoded = raw and noctalia.json.decode(raw)
	if type(decoded) == "table" then
		shown = decoded
	end
end

local function save(now)
	for key, endMs in pairs(shown) do
		if now >= endMs then
			shown[key] = nil
		end
	end
	if shownPath then
		noctalia.writeFile(shownPath, noctalia.json.encode(shown))
	end
end

noctalia.setUpdateInterval(5000)

local function cueOf(e)
	local cue = noctalia.string.trim(e.title or "")
	if e.calendarName ~= CALENDAR or e.allDay or cue == "" or SKIP[cue] then
		return nil
	end
	cue = string.gsub(cue, "%c", " ")
	local title, text = string.match(cue, "^([^:]+):%s*(.*)$")
	return title or cue, text or ""
end

local lastTick, awakeSince = nil, 0

-- One key per day, so it happens once.
local function firstKey(now)
	return "first:" .. noctalia.formatTime("%Y-%m-%d", now / 1000 - DAY_START_H * 3600)
end

-- True while other cues should wait: just after waking, and when Liturgy opens.
local function firstOfDay(now)
	-- Updates come every few seconds; a gap means the laptop was asleep.
	if lastTick == nil or now - lastTick > 60000 then
		awakeSince = now
	end
	lastTick = now
	local awake = now - awakeSince
	local key = firstKey(now)
	if awake >= SETTLE_MS and awake < 60000 and not shown[key] then
		shown[key] = now + 86400000
		save(now)
		noctalia.runAsync({ "routine-cue", FIRST, "" })
		return true
	end
	return awake < SETTLE_MS
end

function update()
	if firstOfDay(noctalia.nowMs()) then
		return
	end
	local events = noctalia.calendarEvents()
	if events == nil then
		return
	end
	local now = noctalia.nowMs()
	local running = false
	for _, e in ipairs(events) do
		if cueOf(e) and now >= e.startMs and now < e.endMs then
			running = true
		end
	end
	for _, e in ipairs(events) do
		local title, text = cueOf(e)
		if title then
			local key = string.format("%s@%d", e.id, e.startMs)
			local lastMs = e.endMs + (LATE[title] or 0) * 60000
			local due = now >= e.startMs and (now < e.endMs or (now < lastMs and not running))
			if title == FIRST then
				due = due and not shown[firstKey(now)]
			end
			if due and not shown[key] then
				shown[key] = lastMs
				if title == FIRST then
					shown[firstKey(now)] = now + 86400000
				end
				save(now)
				noctalia.runAsync({ "routine-cue", title, text, string.format("%d", e.endMs) })
			end
		end
	end
end
