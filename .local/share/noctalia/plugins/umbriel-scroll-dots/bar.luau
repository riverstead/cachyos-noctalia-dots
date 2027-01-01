--!nonstrict
-- Umbriel Scroll Dots bar widget: minimalist scrolling-strip minimap.
-- - Tap an unfocused dot: jumps directly to that column (fixed slots = zero hover shift!)
-- - Tap the active pill (or empty gap): cycles cleanly to the next column
-- - Right-click: cycles to the previous column
-- - Scroll wheel / touchpad flick: 1 crisp step per gesture (up/left = prev, down/right = next)

local snapshot = { available = false, outputs = {} }
local hoveredCol: number? = nil
local clickSeq = 0
local lastDotClickMs = 0
local lastScrollMs = 0

local function getActiveState()
  if snapshot.available ~= true or type(snapshot.outputs) ~= "table" then
    return nil
  end
  local outName = barWidget.outputName()
  local state = if outName then snapshot.outputs[outName] else nil
  if not state then
    for _, v in pairs(snapshot.outputs) do
      state = v
      break
    end
  end
  return state
end

local function focusWindow(id: string)
  clickSeq += 1
  noctalia.state.set("scroll_dots.focus", { id = id, seq = clickSeq })
end

local function cycleColumn(step: number)
  local state = getActiveState()
  if not state or state.layout ~= "scrolling" then return end
  local cols = state.columns or {}
  local n = #cols
  if n < 2 then return end

  local curIdx = 1
  for i, c in ipairs(cols) do
    if c.focused == true then
      curIdx = i
      break
    end
  end

  local nextIdx = ((curIdx - 1 + step) % n) + 1
  local target = cols[nextIdx]
  if target and type(target.targetId) == "string" and target.targetId ~= "" then
    focusWindow(target.targetId)
  end
end

local function render()
  local state = getActiveState()
  if not state or state.layout ~= "scrolling" then
    barWidget.setVisible(false)
    return
  end

  local cols = state.columns or {}
  local minCols = tonumber(noctalia.getConfig("min_columns")) or 2
  if #cols < minCols then
    barWidget.setVisible(false)
    return
  end

  local vertical = barWidget.isVertical()
  local dots = {}

  for idx, c in ipairs(cols) do
    local colNum = c.col
    local isFocused = c.focused == true
    local isUrgent = c.urgent == true
    local isStacked = (c.count or 1) > 1
    local isHovered = hoveredCol == colNum

    local fill = if isUrgent then "error"
      elseif isFocused then "primary"
      elseif isHovered then "primary/0.82"
      elseif isStacked then "on_surface/0.46"
      else "on_surface/0.30"

    -- Fixed outer hit-slot prevents neighbors from shifting sideways on hover!
    local slotLen = if isFocused then 24 else 14
    local dotLen = if isFocused then (if isHovered then 22 else 18)
      elseif isHovered then 11
      elseif isStacked then 10
      else 7
    local dotThick = if isHovered then 7 else 6

    local tip = tostring(idx) .. " · " .. (c.title or "Window")
    if isStacked then
      tip = tip .. " (" .. tostring(c.count) .. " rows)"
    end
    if isFocused then
      tip = tip .. "  · click to cycle next"
    end

    local dot = ui.box({
      width = vertical and dotThick or dotLen,
      height = vertical and dotLen or dotThick,
      radius = 4,
      fill = fill,
    })

    table.insert(dots, ui.row({
      key = "col:" .. tostring(colNum),
      height = vertical and slotLen or 20,
      width = vertical and 20 or slotLen,
      align = "center",
      justify = "center",
      tooltip = tip,
      onHover = function(entered: string)
        if entered == "true" then
          if hoveredCol ~= colNum then
            hoveredCol = colNum
            render()
          end
        elseif hoveredCol == colNum then
          hoveredCol = nil
          render()
        end
      end,
      onClick = function()
        lastDotClickMs = noctalia.nowMs()
        if isFocused then
          cycleColumn(1)
        elseif type(c.targetId) == "string" and c.targetId ~= "" then
          focusWindow(c.targetId)
        end
      end,
    }, { dot }))
  end

  barWidget.setVisible(true)
  barWidget.clearTooltip()

  if vertical then
    barWidget.render(ui.column({ gap = 1, align = "center", padding = 2 }, dots))
  else
    barWidget.render(ui.row({ gap = 1, align = "center", padding = 2 }, dots))
  end
end

-- Capsule gap click cycles forward (guarded against double-fire from a dot click)
function onClick()
  if noctalia.nowMs() - lastDotClickMs < 150 then return end
  cycleColumn(1)
end

function onRightClick()
  cycleColumn(-1)
end

-- Official barWidget scroll signature: onScroll(axis, steps, startsGesture)
-- steps < 0 = scroll up / left (previous column), steps > 0 = scroll down / right (next column)
function onScroll(_axis, steps, startsGesture)
  if not startsGesture then return end
  local now = noctalia.nowMs()
  if now - lastScrollMs < 140 then return end
  lastScrollMs = now

  local n = tonumber(steps) or 0
  if n == 0 then return end
  cycleColumn(if n < 0 then -1 else 1)
end

function onConfigChanged()
  render()
end

noctalia.state.watch("scroll_dots.state", function(val)
  if type(val) == "table" then
    snapshot = val
    render()
  end
end)

snapshot = noctalia.state.get("scroll_dots.state") or snapshot
render()
