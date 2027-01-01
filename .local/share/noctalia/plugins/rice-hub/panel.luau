--!nonstrict
-- Rice Hub v2: Native frosted-glass Noctalia control deck for ~/.local/bin/rice.
-- Features real hover glow cards, live wallpaper preview, clickable Faithful+
-- color swatches, native animated toggles/segmented/slider controls, Ghostty
-- GPU shader chips, and WayVibes sound-pack switcher.

local CONTEXTS = {
  { id = "flow",    key = "1", glyph = "bolt",        name = "Flow",    sub = "Springs · Glass" },
  { id = "chill",   key = "2", glyph = "moon-stars",  name = "Chill",   sub = "Silk · Night Light" },
  { id = "focus",   key = "3", glyph = "focus-2",     name = "Focus",   sub = "Sumi · DND · Crisp" },
  { id = "battery", key = "4", glyph = "battery-eco", name = "Battery", sub = "Eco · Zero FX" },
}

local SHADERS_ROW1 = {
  { id = "cleave",   glyph = "swords",   name = "Cleave" },
  { id = "kintsugi", glyph = "sparkles", name = "Kintsugi" },
  { id = "arc",      glyph = "bolt",     name = "Arc" },
  { id = "warp",     glyph = "wind",     name = "Warp" },
}

local SHADERS_ROW2 = {
  { id = "tail",  glyph = "comet",     name = "Tail" },
  { id = "glow",  glyph = "sun-high",  name = "Glow" },
  { id = "slash", glyph = "slash",     name = "Slash" },
  { id = "off",   glyph = "ban",       name = "Off" },
}

local SOUNDPACKS = {
  { id = "nk-cream",                arg = "nk-cream", name = "NK Cream" },
  { id = "eg-oreo",                 arg = "eg-oreo",  name = "EG Oreo" },
  { id = "topre-purple-hybrid-pbt", arg = "topre",    name = "Topre" },
  { id = "cherrymx-black-pbt",      arg = "black",    name = "MX Black" },
  { id = "cherrymx-brown-pbt",      arg = "brown",    name = "MX Brown" },
  { id = "cherrymx-blue-pbt",       arg = "blue",     name = "MX Blue" },
}

local isOpen = false
local busy = false
local statusMsg = ""
local statusErr = false
local hoveredKey: string? = nil
local copiedSwatch: string? = nil

local state = {
  context = "flow",
  mode = "dark",
  automatch = "on",
  shader = "cleave",
  soundPack = "nk-cream",
  soundVol = 1.4,
  soundOn = false,
  onAc = true,
  wallpaperPath = "",
  wallpaperName = "",
  paletteName = "",
  hex = {
    primary = "",
    secondary = "",
    tertiary = "",
    error = "",
  },
}

local render, refresh

local function homePath(rel: string): string
  local home = noctalia.getenv("HOME") or ""
  return home .. "/" .. rel
end

local function basename(path: string?): string
  if type(path) ~= "string" or path == "" then return "—" end
  return string.match(path, "([^/]+)$") or path
end

local function parseEnvFile(raw: string?): { [string]: string }
  local out = {}
  if type(raw) ~= "string" then return out end
  for line in string.gmatch(raw, "[^\r\n]+") do
    local k, v = string.match(line, '^([A-Z0-9_]+)="?(.-)"?$')
    if k and v then out[k] = v end
  end
  return out
end

local function readActivePaletteHex(mode: string)
  local settings = noctalia.readFile(homePath(".local/state/noctalia/settings.toml")) or ""
  local palName = string.match(settings, 'custom_palette%s*=%s*"([^"]+)"') or "Auto-Faithful-A"
  state.paletteName = palName
  local palRaw = noctalia.readFile(homePath(".config/noctalia/palettes/" .. palName .. ".json"))
  if not palRaw then return end
  local ok, parsed = pcall(noctalia.json.decode, palRaw)
  if not ok or type(parsed) ~= "table" then return end
  local bucket = parsed[mode] or parsed.dark
  if type(bucket) ~= "table" then return end
  state.hex = {
    primary = tostring(bucket.primary or ""),
    secondary = tostring(bucket.secondary or ""),
    tertiary = tostring(bucket.tertiary or ""),
    error = tostring(bucket.error or ""),
  }
end

local function readLocalState()
  local env = parseEnvFile(noctalia.readFile(homePath(".cache/rice/state.env")))
  if env.CONTEXT and env.CONTEXT ~= "" then state.context = env.CONTEXT end
  if env.MODE and env.MODE ~= "" then state.mode = env.MODE end
  if env.AUTOMATCH and env.AUTOMATCH ~= "" then state.automatch = env.AUTOMATCH end
  if env.GHOSTTY_SHADER and env.GHOSTTY_SHADER ~= "" then state.shader = env.GHOSTTY_SHADER end
  if env.SOUND_PACK and env.SOUND_PACK ~= "" then state.soundPack = env.SOUND_PACK end
  local vol = tonumber(env.SOUND_VOL)
  if vol and vol >= 0.1 and vol <= 5.0 then state.soundVol = vol end

  local wall = env.CURRENT_WALL or ""
  local settings = noctalia.readFile(homePath(".local/state/noctalia/settings.toml")) or ""
  local lastWall = string.match(settings, '%[wallpaper%.last%][^%[]-path%s*=%s*"([^"]+)"')
  if lastWall and lastWall ~= "" then wall = lastWall end
  state.wallpaperPath = wall
  state.wallpaperName = basename(wall)

  readActivePaletteHex(state.mode)
end

refresh = function()
  readLocalState()
  render()

  local cmd = "systemctl --user is-active --quiet wayvibes.service && echo SOUND=1 || echo SOUND=0; "
    .. "grep -q '^1$' /sys/class/power_supply/AC*/online /sys/class/power_supply/ADP*/online 2>/dev/null && echo AC=1 || echo AC=0"
  noctalia.runAsync({ "sh", "-c", cmd }, function(res)
    if not isOpen then return end
    local out = res.stdout or ""
    state.soundOn = string.find(out, "SOUND=1", 1, true) ~= nil
    state.onAc = string.find(out, "AC=1", 1, true) ~= nil
    readLocalState()
    render()
  end)
end

local function runRice(args: { string }, label: string, timeoutMs: number?)
  if busy then return end
  busy = true
  statusErr = false
  statusMsg = label .. "…"
  render()

  local full = { homePath(".local/bin/rice") }
  for _, a in ipairs(args) do table.insert(full, a) end

  noctalia.runAsync(full, function(res)
    busy = false
    if res.exitCode == 0 then
      statusErr = false
      statusMsg = label .. " · done"
    else
      statusErr = true
      local detail = string.match(res.stderr or "", "([^\r\n]+)")
        or string.match(res.stdout or "", "([^\r\n]+)")
        or ""
      if #detail > 48 then detail = string.sub(detail, 1, 47) .. "…" end
      statusMsg = if detail ~= "" then (label .. " failed: " .. detail) else (label .. " failed")
    end
    refresh()
  end, timeoutMs or 25000)
end

local function setHovered(key: string, entered: string)
  if entered == "true" then
    if hoveredKey ~= key then
      hoveredKey = key
      render()
    end
  elseif hoveredKey == key then
    hoveredKey = nil
    render()
  end
end

-- ── UI Builders ──────────────────────────────────────────────────────────────

local function sectionHeader(glyph: string, text: string, rightNodes: { any }?)
  local children: { any } = {
    ui.glyph({ name = glyph, size = 13, color = "primary" }),
    ui.label({
      text = text,
      fontSize = 11,
      fontWeight = "bold",
      color = "on_surface_variant",
      flexGrow = 1,
    }),
  }
  if rightNodes then
    for _, n in ipairs(rightNodes) do table.insert(children, n) end
  end
  return ui.row({ gap = 7, align = "center" }, children)
end

local function contextCard(c)
  local key = "ctx:" .. c.id
  local active = string.lower(state.context) == c.id
  local hov = hoveredKey == key

  local fill = if active then (if hov then "primary/0.28" else "primary/0.20")
    elseif hov then "surface_variant/0.52"
    else "surface_variant/0.24"

  local border = if active then "primary"
    elseif hov then "primary/0.65"
    else "outline_variant/0.40"

  return ui.column({
    key = key,
    width = 154,
    padding = 11,
    gap = 6,
    radius = 14,
    align = "start",
    fill = fill,
    border = border,
    borderWidth = if active or hov then 1.5 else 1,
    tooltip = "Switch to " .. c.name .. " context (" .. c.key .. ")",
    onHover = function(entered: string) setHovered(key, entered) end,
    onClick = function()
      state.context = c.id
      runRice({ "ctx", c.id }, "Context → " .. c.name)
    end,
  }, {
    ui.row({ gap = 8, align = "center" }, {
      ui.row({
        width = 26,
        height = 26,
        radius = 8,
        align = "center",
        justify = "center",
        fill = if active then "primary/0.28" elseif hov then "primary/0.16" else "on_surface/0.08",
      }, {
        ui.glyph({
          name = c.glyph,
          size = 15,
          color = if active or hov then "primary" else "on_surface_variant",
        }),
      }),
      ui.label({
        text = c.name,
        fontSize = 13,
        fontWeight = "bold",
        color = if active or hov then "on_surface" else "on_surface_variant",
        flexGrow = 1,
      }),
      ui.label({
        text = c.key,
        fontSize = 10,
        color = if active then "primary" else "on_surface_variant",
      }),
    }),
    ui.label({
      text = c.sub,
      fontSize = 10,
      color = "on_surface_variant",
    }),
  })
end

local function swatchChip(label: string, token: string, hex: string)
  local key = "sw:" .. token
  local hov = hoveredKey == key
  local isCopied = copiedSwatch == token
  local displayHex = if isCopied then "Copied!" elseif hex ~= "" then hex else token

  return ui.row({
    key = key,
    flexGrow = 1,
    paddingH = 9,
    paddingV = 7,
    gap = 9,
    radius = 11,
    align = "center",
    fill = if isCopied then (token .. "/0.18") elseif hov then "surface_variant/0.50" else "surface_variant/0.24",
    border = if isCopied or hov then token else "outline_variant/0.35",
    borderWidth = if isCopied or hov then 1.5 else 1,
    tooltip = "Copy " .. label .. " (" .. (if hex ~= "" then hex else token) .. ")",
    onHover = function(entered: string) setHovered(key, entered) end,
    onClick = function()
      if hex ~= "" and noctalia.copyToClipboard(hex, "text/plain") then
        copiedSwatch = token
        statusErr = false
        statusMsg = "Copied " .. label .. " " .. hex
        render()
      end
    end,
  }, {
    ui.row({
      width = 24,
      height = 24,
      radius = 7,
      align = "center",
      justify = "center",
      fill = token,
    }, {
      if isCopied then ui.glyph({ name = "check", size = 14, color = "on_" .. token }) else ui.spacer({ width = 1, height = 1 }),
    }),
    ui.column({ gap = 1, flexGrow = 1 }, {
      ui.label({
        text = label,
        fontSize = 11,
        fontWeight = "bold",
        color = "on_surface",
      }),
      ui.label({
        text = displayHex,
        fontSize = 10,
        color = if isCopied then token else "on_surface_variant",
      }),
    }),
    if hov then ui.glyph({ name = "copy", size = 13, color = "on_surface_variant" }) else ui.spacer({ width = 1, height = 1 }),
  })
end

render = function()
  if not isOpen then return end

  local powerText = if state.onAc then "AC" else "Battery"
  local wallLabel = if state.wallpaperName ~= "" then state.wallpaperName else "No wallpaper"
  if #wallLabel > 32 then wallLabel = string.sub(wallLabel, 1, 31) .. "…" end

  -- ── Header ──
  local header = ui.row({ gap = 10, align = "center" }, {
    ui.row({
      width = 36,
      height = 36,
      radius = 11,
      align = "center",
      justify = "center",
      fill = "primary/0.20",
      border = "primary/0.55",
      borderWidth = 1,
    }, {
      ui.glyph({ name = "palette", size = 19, color = "primary" }),
    }),
    ui.column({ gap = 2, flexGrow = 1 }, {
      ui.label({ text = "Rice Hub", fontSize = 17, fontWeight = "bold", color = "on_surface" }),
      ui.label({
        text = powerText .. "  ·  " .. wallLabel,
        fontSize = 11,
        color = "on_surface_variant",
      }),
    }),
    ui.button({
      key = "btn:sync",
      text = "Sync",
      glyph = "refresh",
      variant = "ghost",
      controlSize = "sm",
      tooltip = "Re-sync Faithful+ palette across apps",
      enabled = not busy,
      onClick = function() runRice({ "sync" }, "Syncing palette") end,
    }),
    ui.button({
      key = "btn:backup",
      text = "Backup",
      glyph = "cloud-upload",
      variant = "ghost",
      controlSize = "sm",
      tooltip = "Push dotfiles & plugins to private GitHub repo",
      enabled = not busy,
      onClick = function() runRice({ "backup" }, "Backing up to GitHub", 60000) end,
    }),
    ui.button({
      key = "btn:tui",
      glyph = "terminal-2",
      variant = "ghost",
      controlSize = "sm",
      tooltip = "Open classic terminal TUI menu",
      onClick = function()
        noctalia.runAsync({ homePath(".local/bin/rice"), "gui" })
        panel.close()
      end,
    }),
    ui.button({
      key = "btn:close",
      glyph = "x",
      variant = "ghost",
      controlSize = "sm",
      tooltip = "Close (Esc)",
      onClick = function() panel.close() end,
    }),
  })

  -- ── Section 1: Contexts ──
  local ctxCards = {}
  for _, c in ipairs(CONTEXTS) do table.insert(ctxCards, contextCard(c)) end

  -- ── Section 2: Wallpaper Preview + Faithful+ Swatches ──
  local hasWallImg = state.wallpaperPath ~= "" and noctalia.fileExists(state.wallpaperPath)
  local wallHov = hoveredKey == "wall:preview"

  local wallPreview = if hasWallImg then
    ui.image({
      key = "wall:preview",
      path = state.wallpaperPath,
      width = 188,
      height = 104,
      radius = 12,
      fit = "cover",
      border = if wallHov then "primary" else "outline_variant/0.55",
      borderWidth = if wallHov then 1.5 else 1,
      tooltip = "Click to open Wallpaper Picker",
      onHover = function(entered: string) setHovered("wall:preview", entered) end,
      onClick = function()
        panel.close()
        noctalia.runAsync({ "noctalia", "msg", "panel-toggle", "wallpaper" })
      end,
    })
  else
    ui.column({
      key = "wall:preview",
      width = 188,
      height = 104,
      radius = 12,
      align = "center",
      justify = "center",
      fill = "surface_variant/0.30",
      border = "outline_variant/0.40",
      borderWidth = 1,
      onClick = function()
        panel.close()
        noctalia.runAsync({ "noctalia", "msg", "panel-toggle", "wallpaper" })
      end,
    }, {
      ui.glyph({ name = "photo", size = 26, color = "on_surface_variant" }),
    })

  local wallCol = ui.column({ gap = 8, width = 188 }, {
    wallPreview,
    ui.row({ gap = 6 }, {
      ui.button({
        key = "btn:prev_wall",
        text = "Prev",
        glyph = "chevron-left",
        variant = "secondary",
        controlSize = "sm",
        flexGrow = 1,
        enabled = not busy,
        onClick = function() runRice({ "prev" }, "Previous wallpaper") end,
      }),
      ui.button({
        key = "btn:next_wall",
        text = "Next",
        glyph = "chevron-right",
        variant = "secondary",
        controlSize = "sm",
        flexGrow = 1,
        enabled = not busy,
        onClick = function() runRice({ "next" }, "Next wallpaper") end,
      }),
    }),
  })

  local autoOn = state.automatch ~= "off"
  local paletteControls = ui.row({ gap = 10, align = "center" }, {
    ui.row({ gap = 7, align = "center", flexGrow = 1 }, {
      ui.label({ text = "Faithful+", fontSize = 12, fontWeight = "semibold", color = "on_surface" }),
      ui.toggle({
        key = "tog:automatch",
        checked = autoOn,
        enabled = not busy,
        onChange = function(val: string)
          local nxt = if val == "true" then "on" else "off"
          state.automatch = nxt
          runRice({ "automatch", nxt }, "Faithful+ " .. string.upper(nxt))
        end,
      }),
    }),
    ui.segmented({
      key = "seg:mode",
      height = 30,
      options = {
        { label = "Dark", value = "dark", glyph = "moon" },
        { label = "Light", value = "light", glyph = "sun" },
      },
      selectedIndex = if state.mode == "light" then 1 else 0,
      enabled = not busy,
      onChange = function(_idx: string, val: string)
        if val ~= state.mode then
          state.mode = val
          runRice({ "mode", val }, "Theme → " .. val)
        end
      end,
    }),
  })

  local paletteCol = ui.column({ gap = 8, flexGrow = 1 }, {
    paletteControls,
    ui.row({ gap = 8 }, {
      swatchChip("Primary", "primary", state.hex.primary),
      swatchChip("Secondary", "secondary", state.hex.secondary),
    }),
    ui.row({ gap = 8 }, {
      swatchChip("Tertiary", "tertiary", state.hex.tertiary),
      swatchChip("Error", "error", state.hex.error),
    }),
  })

  -- ── Section 3: Ghostty Shaders (Native ui.button) ──
  local shRow1, shRow2 = {}, {}
  for _, sh in ipairs(SHADERS_ROW1) do
    local active = string.lower(state.shader) == sh.id
    table.insert(shRow1, ui.button({
      key = "sh:" .. sh.id,
      text = sh.name,
      glyph = sh.glyph,
      variant = if active then "primary" else "secondary",
      selected = active,
      controlSize = "sm",
      flexGrow = 1,
      enabled = not busy,
      onClick = function()
        state.shader = sh.id
        runRice({ "shader", sh.id }, "Ghostty shader → " .. sh.name)
      end,
    }))
  end
  for _, sh in ipairs(SHADERS_ROW2) do
    local active = string.lower(state.shader) == sh.id
    table.insert(shRow2, ui.button({
      key = "sh:" .. sh.id,
      text = sh.name,
      glyph = sh.glyph,
      variant = if active then "primary" else "secondary",
      selected = active,
      controlSize = "sm",
      flexGrow = 1,
      enabled = not busy,
      onClick = function()
        state.shader = sh.id
        runRice({ "shader", sh.id }, "Ghostty shader → " .. sh.name)
      end,
    }))
  end

  -- ── Section 4: Mechanical Typing Sound (Toggle + Slider + Native Buttons) ──
  local soundHeaderRight = {
    ui.label({
      text = string.format("%.1f×", state.soundVol),
      fontSize = 11,
      color = "on_surface_variant",
    }),
    ui.slider({
      key = "sld:soundvol",
      width = 120,
      min = 0.2,
      max = 3.5,
      step = 0.1,
      value = state.soundVol,
      controlSize = "sm",
      enabled = not busy,
      onChange = function(val: string)
        local n = tonumber(val)
        if n then
          state.soundVol = n
          render()
        end
      end,
      onDragEnd = function()
        runRice({ "sound", "vol", string.format("%.1f", state.soundVol) },
          string.format("Sound vol → %.1f×", state.soundVol))
      end,
    }),
    ui.toggle({
      key = "tog:sound",
      checked = state.soundOn,
      enabled = not busy,
      onChange = function(val: string)
        local on = val == "true"
        state.soundOn = on
        runRice({ "sound", if on then "on" else "off" }, if on then "WayVibes ON" else "WayVibes OFF")
      end,
    }),
  }

  local packRow = {}
  for _, p in ipairs(SOUNDPACKS) do
    local active = state.soundPack == p.id and state.soundOn
    table.insert(packRow, ui.button({
      key = "pk:" .. p.id,
      text = p.name,
      variant = if active then "primary" else "secondary",
      selected = active,
      controlSize = "sm",
      flexGrow = 1,
      enabled = not busy,
      onClick = function()
        state.soundPack = p.id
        state.soundOn = true
        runRice({ "sound", "pack", p.arg }, "Sound pack → " .. p.name)
      end,
    }))
  end

  -- ── Footer ──
  local footerText = if statusMsg ~= ""
    then statusMsg
    else "1–4 context   ·   click wallpaper to browse   ·   click swatch to copy hex   ·   R refresh"

  panel.render(ui.column({ flexGrow = 1, padding = 18, gap = 12 }, {
    header,
    ui.separator({ thickness = 1, color = "outline_variant/0.45" }),

    ui.column({ gap = 8 }, {
      sectionHeader("sparkles", "CONTEXT & MOTION FX"),
      ui.row({ gap = 8, align = "center" }, ctxCards),
    }),
    ui.separator({ thickness = 1, color = "outline_variant/0.35" }),

    ui.column({ gap = 8 }, {
      sectionHeader("photo", "WALLPAPER & FAITHFUL+ PALETTE"),
      ui.row({ gap = 12, align = "start" }, { wallCol, paletteCol }),
    }),
    ui.separator({ thickness = 1, color = "outline_variant/0.35" }),

    ui.column({ gap = 8 }, {
      sectionHeader("cursor-text", "GHOSTTY GPU CURSOR SHADER"),
      ui.row({ gap = 8 }, shRow1),
      ui.row({ gap = 8 }, shRow2),
    }),
    ui.separator({ thickness = 1, color = "outline_variant/0.35" }),

    ui.column({ gap = 8 }, {
      sectionHeader("keyboard", "MECHANICAL TYPING SOUND", soundHeaderRight),
      ui.row({ gap = 6 }, packRow),
    }),

    ui.row({ gap = 6, align = "center" }, {
      ui.glyph({
        name = if statusErr then "alert-circle" elseif statusMsg ~= "" then "check" else "info-circle",
        size = 13,
        color = if statusErr then "error" elseif statusMsg ~= "" then "primary" else "on_surface_variant",
      }),
      ui.label({
        text = footerText,
        fontSize = 11,
        color = if statusErr then "error" elseif statusMsg ~= "" then "primary" else "on_surface_variant",
      }),
    }),
  }))
end

-- ── Lifecycle & Keys ─────────────────────────────────────────────────────────

function onOpen()
  isOpen = true
  hoveredKey = nil
  copiedSwatch = nil
  statusMsg = ""
  statusErr = false
  refresh()
end

function onClose()
  isOpen = false
  hoveredKey = nil
end

function onKey(chord, pressed)
  if not pressed then return end
  if chord == "Escape" then
    panel.close()
  elseif chord == "r" then
    copiedSwatch = nil
    statusMsg = "Refreshed"
    statusErr = false
    refresh()
  else
    local n = tonumber(chord)
    if n and n >= 1 and n <= #CONTEXTS then
      local c = CONTEXTS[n]
      state.context = c.id
      runRice({ "ctx", c.id }, "Context → " .. c.name)
    end
  end
end
