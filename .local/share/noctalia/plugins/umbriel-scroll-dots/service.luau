--!nonstrict
-- Umbriel Scroll Dots service: watches live workspaces + windows via Umbriel IPC
-- and drives zero-latency typed window-focus actions.

local workspaces = {}
local windows = {}
local available = false

local function shortApp(appId: string?, title: string?): string
  if type(title) == "string" and title ~= "" then
    if #title > 42 then
      return string.sub(title, 1, 41) .. "…"
    end
    return title
  end
  return if type(appId) == "string" and appId ~= "" then appId else "Window"
end

local function publish()
  local byOutput = {}

  -- Map each output -> its active workspace { id, layout, name }
  local activeWs = {}
  for _, ws in ipairs(workspaces) do
    if type(ws) == "table" and ws.active == true and type(ws.output) == "string" then
      activeWs[ws.output] = {
        id = ws.id,
        layout = ws.layout or "scrolling",
        name = tostring(ws.name or ws.index or ""),
      }
    end
  end

  -- Group tiled, non-minimized, non-scratchpad windows on each active workspace by column
  local colMaps = {}
  for _, w in ipairs(windows) do
    if type(w) == "table"
      and not w.floating
      and not w.minimized
      and (w.scratchpad == nil or w.scratchpad == "")
      and type(w.output) == "string"
    then
      local ws = activeWs[w.output]
      if ws and w.workspace == ws.id then
        local c = tonumber(w.column) or 0
        colMaps[w.output] = colMaps[w.output] or {}
        local entry = colMaps[w.output][c]
        if not entry then
          entry = {
            col = c,
            x = tonumber(w.x) or 0,
            focused = false,
            urgent = false,
            count = 0,
            targetId = w.id,
            targetPriority = -1,
            title = shortApp(w.app_id, w.title),
          }
          colMaps[w.output][c] = entry
        end
        entry.count += 1
        if w.focused == true or w.active == true then entry.focused = true end
        if w.urgent == true then entry.urgent = true end

        -- Prefer focusing the active/visible window inside a stacked or tabbed column
        local prio = (if (w.focused == true or w.active == true) then 3 elseif not w.tab_hidden then 2 else 1)
        if prio > entry.targetPriority then
          entry.targetPriority = prio
          entry.targetId = w.id
          entry.title = shortApp(w.app_id, w.title)
        end
      end
    end
  end

  for out, ws in pairs(activeWs) do
    local cols = {}
    if colMaps[out] then
      for _, entry in pairs(colMaps[out]) do
        table.insert(cols, {
          col = entry.col,
          x = entry.x,
          focused = entry.focused,
          urgent = entry.urgent,
          count = entry.count,
          targetId = entry.targetId,
          title = entry.title,
        })
      end
      table.sort(cols, function(a, b)
        if a.col ~= b.col then return a.col < b.col end
        return a.x < b.x
      end)
    end
    byOutput[out] = {
      layout = ws.layout,
      workspace = ws.name,
      columns = cols,
    }
  end

  noctalia.state.set("scroll_dots.state", {
    available = available,
    outputs = byOutput,
  })
end

local function onEvent(event, data)
  if event == "reset" or event == "error" then
    available = false
    workspaces = {}
    windows = {}
    publish()
    return
  end
  if event == "workspaces" and type(data) == "table" then
    workspaces = data
    available = true
    publish()
  elseif event == "windows" and type(data) == "table" then
    windows = data
    available = true
    publish()
  end
end

noctalia.state.watch("scroll_dots.focus", function(val)
  if type(val) ~= "table" or type(val.id) ~= "string" or val.id == "" then
    return
  end
  if noctalia.umbriel and noctalia.umbriel.action then
    noctalia.umbriel.action({ action = "window-focus", window = val.id })
  else
    noctalia.runAsync({ "umbriel", "msg", "window-focus", val.id })
  end
end)

publish()

if noctalia.compositor and noctalia.compositor.name() == "umbriel" then
  noctalia.compositor.subscribe({ events = { "workspaces", "windows" } }, onEvent)
end
