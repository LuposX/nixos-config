--!nonstrict
-- Service entry: owns the wl-mirror process, ports Main.qml from the v4
-- plugin. Entries are separate VMs, so the panel talks to this service
-- through noctalia.state: the panel publishes a "cmd" table, the service
-- publishes mirroring/error status back.

local mirroring = false
local lastError = ""
local activeDestination = nil

-- Auto-mirror: on a laptop, mirror the built-in panel to an external display
-- when one is connected. Each display is handled once per connection, so a
-- manual stop sticks until it is unplugged for UNPLUG_GRACE_TICKS (the grace
-- period keeps suspend/resume blips from counting as a replug).
local UNPLUG_GRACE_TICKS = 5
local autoMirror = true
local handled = {} -- output name -> consecutive ticks it has been absent

local function autoMirrorFile()
  local dir = noctalia.pluginDataDir()
  return dir and (dir .. "/auto-mirror")
end

local function loadAutoMirror()
  local path = autoMirrorFile()
  local saved = path and noctalia.readFile(path)
  if saved then
    autoMirror = noctalia.string.trim(saved) ~= "off"
  end
end

local function shellQuote(s)
  return "'" .. s:gsub("'", "'\\''") .. "'"
end

local function publish()
  noctalia.state.set("mirroring", mirroring)
  noctalia.state.set("error", lastError)
  noctalia.state.set("autoMirror", autoMirror)
end

-- Ports isIgnorableWlMirrorLine / isBackendAttemptFailureLine from Main.qml:
-- wl-mirror logs backend fallback probes to stderr that are not real errors.
local function isIgnorableWlMirrorLine(line)
  local normalized = noctalia.string.trim((line or ""):lower())
  if normalized == "" then
    return true
  end
  return normalized:find("mirror%-extcopy::init%(%): missing ext_image_copy_capture protocol", 1, false) ~= nil
    or normalized:find("mirror::auto_backend_fallback%(%):", 1, false) ~= nil
end

local function isBackendAttemptFailureLine(line)
  local normalized = noctalia.string.trim((line or ""):lower())
  if normalized == "" then
    return false
  end
  return (normalized:find("failed", 1, true) ~= nil and normalized:find("backend", 1, true) ~= nil)
    or (normalized:find("missing", 1, true) ~= nil and normalized:find("protocol", 1, true) ~= nil)
    or (normalized:find("no supported", 1, true) ~= nil and normalized:find("backend", 1, true) ~= nil)
end

local function startMirror(source, destination)
  if mirroring then
    lastError = noctalia.tr("main.error.alreadyMirroring")
    publish()
    return
  end
  if source == "" or destination == "" then
    lastError = noctalia.tr("main.error.selectBothMonitors")
    publish()
    return
  end
  if source == destination then
    lastError = noctalia.tr("main.error.sameMonitor")
    publish()
    return
  end

  lastError = ""
  mirroring = true
  activeDestination = destination
  noctalia.state.set("source", source)
  noctalia.state.set("destination", destination)

  -- Shell string form: stderr must be merged into stdout, since runStream
  -- only delivers stdout lines.
  noctalia.runStream(
    "wl-mirror --fullscreen-output "
      .. shellQuote(destination)
      .. " "
      .. shellQuote(source)
      .. " 2>&1",
    function(line)
      if isIgnorableWlMirrorLine(line) then
        return
      end
      if isBackendAttemptFailureLine(line) then
        lastError = noctalia.tr("main.error.noCompatibleBackend")
        publish()
        return
      end
      local msg = noctalia.string.trim(line)
      if msg ~= "" then
        lastError = msg
        publish()
      end
    end
  )
  publish()
end

local function stopMirror()
  if not mirroring then
    return
  end
  noctalia.runAsync("pkill -x wl-mirror 2>/dev/null")
  -- update() reconciles mirroring with the real process state within a second.
end

local function isInternal(name)
  return name:match("^eDP") ~= nil or name:match("^LVDS") ~= nil or name:match("^DSI") ~= nil
end

local function checkOutputs()
  local present = {}
  local internal = nil
  local externals = {}
  for _, o in ipairs(noctalia.outputs() or {}) do
    present[o.name] = true
    if isInternal(o.name) then
      internal = internal or o.name
    else
      table.insert(externals, o.name)
    end
  end

  -- Without this, the fullscreen mirror window would move to the laptop panel
  -- when its display is unplugged.
  if mirroring and activeDestination and not present[activeDestination] then
    stopMirror()
  end

  for name, absent in pairs(handled) do
    if present[name] then
      handled[name] = 0
    elseif absent + 1 >= UNPLUG_GRACE_TICKS then
      handled[name] = nil
    else
      handled[name] = absent + 1
    end
  end

  -- No built-in panel (desktop, or lid closed): nothing to mirror.
  if not autoMirror or not internal then
    return
  end
  local target = nil
  for _, name in ipairs(externals) do
    if handled[name] == nil then
      target = target or name
      handled[name] = 0
    end
  end
  if target and not mirroring then
    startMirror(internal, target)
  end
end

local function setAutoMirror(enabled)
  autoMirror = enabled
  if enabled then
    handled = {} -- also apply to a display that is already connected
  end
  local path = autoMirrorFile()
  if not path or not noctalia.writeFile(path, enabled and "on" or "off") then
    lastError = noctalia.tr("main.error.saveAutoMirror")
  end
  publish()
end

noctalia.state.watch("cmd", function(cmd)
  if type(cmd) ~= "table" or cmd.seq == nil then
    return
  end
  if cmd.action == "start" then
    startMirror(tostring(cmd.source or ""), tostring(cmd.destination or ""))
  elseif cmd.action == "stop" then
    stopMirror()
    publish()
  elseif cmd.action == "auto" then
    setAutoMirror(cmd.enabled == true)
  end
end)

noctalia.setUpdateInterval(1000)

function update()
  checkOutputs()
  -- Reconcile with reality: wl-mirror can exit on its own (monitor unplug,
  -- crash), and pkill from outside the plugin also has to be picked up.
  noctalia.processMatches(function(matched)
    if matched ~= mirroring then
      mirroring = matched
      if not matched then
        activeDestination = nil
      end
      publish()
    end
  end, "wl-mirror")
end

function onExit(_signal, _reason)
  -- Don't leave a mirror session behind when the plugin stops or reloads.
  if mirroring then
    noctalia.runAsync("pkill -x wl-mirror 2>/dev/null")
  end
end

loadAutoMirror()
publish()
