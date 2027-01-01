--!nonstrict
-- Per-workspace visual layout picker for Umbriel.
-- Shows Current -> Target transition, previews live per workspace,
-- stays synced with external layout changes (e.g. Mod+Shift+Y),
-- Enter applies, Esc reverts cleanly to the original workspace layout.

local LAYOUTS = {
  {
    mode = "scrolling",
    name = "Scrolling",
    hint = "Horizontal strip · default",
    art = "scroll",
  },
  {
    mode = "dwindle",
    name = "Dwindle",
    hint = "Binary split tiling",
    art = "dwindle",
  },
  {
    mode = "master",
    name = "Master",
    hint = "Main window + side stack",
    art = "master",
  },
  {
    mode = "stacking",
    name = "Stacking",
    hint = "Floating windows + title bars",
    art = "stacking",
  },
}

local ANIMATE = true
local DURATION = 160 -- ms

local isOpen = false
local index = 1
local originalMode: string? = nil
local appliedMode: string? = nil
local pendingTarget: string? = nil
local wsLabel = "Workspace"
local kept = false
local revertOnClose = false
local openGen = 0

-- Latest workspace snapshot kept warm by compositor subscription
local liveMode: string? = nil
local liveWsLabel = "Workspace"

local cards, dots, headerRow
local elapsed, frames, fromX = 0, 0, 0
local draw, selectIdx, animateToExternal, keep, revertAndClose

local function findIndex(mode: string?): number?
  if not mode then return nil end
  for i, item in ipairs(LAYOUTS) do
    if item.mode == mode then return i end
  end
  return nil
end

local function modeLabel(mode: string?): string
  local i = findIndex(mode)
  if i then return LAYOUTS[i].name end
  return mode or "Unknown"
end

local function setWorkspaceLayout(mode: string)
  if appliedMode == mode then return end
  appliedMode = mode
  noctalia.runAsync({ "umbriel", "msg", "workspace-set-layout", mode })
end

local function stopAnim()
  fromX = 0
  pendingTarget = nil
  panel.setNeedsFrameTick(false)
end

-- ── Schematic Layout Previews ────────────────────────────────────────────────

local artScale = 1.0

local function tile(w: number, h: number, accent: boolean?)
  return ui.box({
    width = math.floor(w * artScale),
    height = math.floor(h * artScale),
    radius = 4,
    fill = accent and "primary/0.78" or "on_surface/0.22",
  })
end

local function row(children) return ui.row({ gap = 4 }, children) end
local function col(children) return ui.column({ gap = 4 }, children) end

local function art(kind: string)
  if kind == "scroll" then
    return row({ tile(22, 76), tile(94, 76, true), tile(22, 76) })
  elseif kind == "dwindle" then
    return row({
      tile(70, 76, true),
      col({
        tile(70, 36),
        row({ tile(33, 36), tile(33, 36) }),
      }),
    })
  elseif kind == "master" then
    return row({
      tile(86, 76, true),
      col({ tile(54, 36), tile(54, 36) }),
    })
  end
  -- stacking (floating overlapping windows with mini title bars)
  return row({
    col({ tile(44, 8), tile(44, 46) }),
    col({ tile(64, 9, true), tile(64, 60, true) }),
    col({ tile(30, 8), tile(30, 40) }),
  })
end

-- ── Card & Transition Header Builders ────────────────────────────────────────

local function buildHeader()
  local target = LAYOUTS[index]
  local changing = originalMode ~= nil and originalMode ~= target.mode

  if changing then
    return ui.row({
      gap = 10,
      padding = 8,
      radius = 12,
      fill = "primary/0.16",
      align = "center",
    }, {
      ui.label({
        text = wsLabel,
        fontSize = 12,
        color = "on_surface_variant",
      }),
      ui.label({
        text = "·",
        fontSize = 12,
        color = "on_surface_variant",
      }),
      ui.label({
        text = modeLabel(originalMode),
        fontSize = 13,
        color = "on_surface_variant",
      }),
      ui.label({
        text = "→",
        fontSize = 14,
        fontWeight = "bold",
        color = "primary",
      }),
      ui.label({
        text = target.name,
        fontSize = 14,
        fontWeight = "bold",
        color = "primary",
      }),
    })
  end

  return ui.row({
    gap = 10,
    padding = 8,
    radius = 12,
    fill = "surface_variant/0.35",
    align = "center",
  }, {
    ui.label({
      text = wsLabel,
      fontSize = 12,
      color = "on_surface_variant",
    }),
    ui.label({
      text = "·",
      fontSize = 12,
      color = "on_surface_variant",
    }),
    ui.label({
      text = "Current: " .. target.name,
      fontSize = 13,
      fontWeight = "bold",
      color = "on_surface",
    }),
  })
end

local function card(i: number, centre: boolean)
  local item = LAYOUTS[i]
  local isOriginal = originalMode == item.mode
  artScale = centre and 1.55 or 0.88
  local w = math.floor(146 * artScale)

  local titleText = tostring(i) .. " · " .. item.name
  if isOriginal then
    titleText = titleText .. " (current)"
  end

  return ui.column({
    key = item.mode,
    width = w + 28,
    padding = 12,
    gap = 8,
    radius = 16,
    align = "center",
    opacity = centre and 1.0 or 0.48,
    fill = centre and "primary/0.20" or "surface_variant/0.38",
    onClick = function()
      if centre then keep() else selectIdx(i) end
    end,
  }, {
    ui.column({
      width = w,
      height = math.floor(78 * artScale),
      align = "center",
      clip = true,
    }, { art(item.art) }),
    ui.label({
      text = titleText,
      fontWeight = "bold",
      fontSize = centre and 17 or 12,
      color = centre and "on_surface" or "on_surface_variant",
    }),
    ui.label({
      text = item.hint,
      fontSize = centre and 12 or 10,
      color = "on_surface_variant",
    }),
  })
end

local function show(x: number)
  panel.render(ui.column({ padding = 16, gap = 12, align = "center" }, {
    headerRow,
    ui.row({ gap = 14, align = "center", translateX = x }, cards),
    ui.row({ gap = 6, align = "center" }, dots),
    ui.label({
      text = "← / → preview   ·   1–4 jump   ·   Enter apply   ·   Esc revert",
      fontSize = 11,
      color = "on_surface_variant",
    }),
  }))
end

draw = function()
  if not isOpen then return end
  local n = #LAYOUTS
  headerRow = buildHeader()
  cards = {
    card((index - 2) % n + 1, false),
    card(index, true),
    card(index % n + 1, false),
  }
  dots = {}
  for i = 1, n do
    table.insert(dots, ui.box({
      width = i == index and 22 or 8,
      height = 8,
      radius = 4,
      fill = i == index and "primary" or "on_surface/0.28",
    }))
  end
  show(fromX)
end

-- User navigated inside the picker (will preview layout in Umbriel)
selectIdx = function(i: number)
  local n = #LAYOUTS
  local new = (i - 1) % n + 1
  if new == index then return end
  local forward = (new - index) % n <= n / 2
  index = new
  kept = false
  if ANIMATE then
    fromX, elapsed, frames = forward and 84 or -84, 0, 0
    pendingTarget = LAYOUTS[index].mode
    draw()
    panel.setNeedsFrameTick(true)
  else
    pendingTarget = nil
    setWorkspaceLayout(LAYOUTS[index].mode)
    draw()
  end
end

-- External compositor change (e.g. Mod+Shift+Y): slide card to match without re-applying
animateToExternal = function(mode: string)
  local new = findIndex(mode)
  if not new then return end
  appliedMode = mode
  kept = true -- external explicit toggle sticks unless Esc is pressed
  if new == index then
    draw()
    return
  end
  local n = #LAYOUTS
  local forward = (new - index) % n <= n / 2
  index = new
  pendingTarget = nil
  if ANIMATE then
    fromX, elapsed, frames = forward and 84 or -84, 0, 0
    draw()
    panel.setNeedsFrameTick(true)
  else
    draw()
  end
end

keep = function()
  stopAnim()
  setWorkspaceLayout(LAYOUTS[index].mode)
  kept = true
  revertOnClose = false
  panel.close()
end

revertAndClose = function()
  stopAnim()
  kept = false
  revertOnClose = true
  panel.close()
end

-- ── Umbriel Live Workspace Sync ──────────────────────────────────────────────

local function handleWorkspacesList(arr)
  if type(arr) ~= "table" then return end
  for _, ws in ipairs(arr) do
    if type(ws) == "table" and ws.focused then
      local mode = ws.layout
      local nm = ws.name or ws.index
      local label = if nm ~= nil and tostring(nm) ~= "" then ("Workspace " .. tostring(nm)) else "Workspace"
      liveWsLabel = label
      if type(mode) == "string" and mode ~= "" then
        liveMode = mode
        if isOpen then
          wsLabel = label
          if originalMode == nil then
            originalMode = mode
            appliedMode = mode
            local found = findIndex(mode)
            if found then index = found end
            draw()
          elseif mode ~= appliedMode and mode ~= pendingTarget then
            animateToExternal(mode)
          else
            draw()
          end
        end
      end
      break
    end
  end
end

if noctalia.compositor and noctalia.compositor.name() == "umbriel" then
  noctalia.compositor.subscribe({ events = { "workspaces" } }, function(event, data)
    if event == "workspaces" and type(data) == "table" then
      handleWorkspacesList(data)
    end
  end)
end

-- ── Panel Lifecycle & Input ──────────────────────────────────────────────────

function onFrameTick(delta)
  if fromX == 0 then return stopAnim() end
  elapsed = elapsed + (tonumber(delta) or 16)
  frames = frames + 1
  local left = 1 - math.min(elapsed / DURATION, 1)
  if left <= 0 or frames >= 30 then
    local target = pendingTarget
    stopAnim()
    show(0)
    if target then
      setWorkspaceLayout(target)
    end
  else
    show(math.floor(fromX * left * left * left))
  end
end

function onOpen()
  openGen += 1
  local myGen = openGen
  isOpen = true
  kept = false
  revertOnClose = false
  pendingTarget = nil
  fromX = 0

  -- Seed immediately from live subscription snapshot if available
  if liveMode then
    originalMode = liveMode
    appliedMode = liveMode
    wsLabel = liveWsLabel
    local found = findIndex(liveMode)
    if found then index = found end
  else
    originalMode = nil
    appliedMode = nil
    wsLabel = "Workspace"
  end
  draw()

  -- Confirm fresh state via IPC on open as fallback
  noctalia.runAsync({ "umbriel", "workspaces", "--json" }, function(res)
    if myGen ~= openGen or not isOpen then return end
    local ok, list = pcall(noctalia.json.decode, res.stdout or "")
    if ok and type(list) == "table" then
      local arr = if #list > 0 then list elseif type(list.data) == "table" then list.data else list
      handleWorkspacesList(arr)
    end
  end)
end

function onClose()
  openGen += 1
  isOpen = false
  stopAnim()
  if originalMode and (revertOnClose or not kept) and appliedMode ~= originalMode then
    noctalia.runAsync({ "umbriel", "msg", "workspace-set-layout", originalMode })
  end
  originalMode = nil
  appliedMode = nil
  revertOnClose = false
end

function onKey(chord, pressed)
  if not pressed then return end
  if chord == "Left" or chord == "Up" or chord == "h" then
    selectIdx(index - 1)
  elseif chord == "Right" or chord == "Down" or chord == "l" or chord == "Tab" then
    selectIdx(index + 1)
  elseif chord == "Return" then
    keep()
  elseif chord == "Escape" then
    revertAndClose()
  else
    local n = tonumber(chord)
    if n and n >= 1 and n <= #LAYOUTS then
      selectIdx(n)
    end
  end
end
