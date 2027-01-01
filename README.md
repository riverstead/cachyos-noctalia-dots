# cachyos-noctalia-dots

Personal CachyOS dotfiles built around [Noctalia Shell](https://noctalia.dev) and [Umbriel](https://github.com/noctalia-dev/umbriel) (with KDE Plasma 6 support as well). Features real frosted glass, spring physics, a custom OKLab wallpaper palette engine (**Faithful+**), and four native Noctalia v5 Luau plugins.

## Stack

| Component | Tool |
|---|---|
| Shell / Bar / Dock / Lockscreen | Noctalia Shell (`5.8`) — frosted glass capsules, live blurred lockscreen, custom Luau plugins |
| Compositor | Umbriel (`1.1`, spring physics + `squash` + centered scrolling) / KDE Plasma 6 |
| File Manager | Luciole |
| Terminal & Shell | Ghostty (with custom GLSL cursor shaders), Fish, Starship, Fastfetch |
| Theming | **Faithful+** OKLab palette generator (`rice-faithful-gen`) + custom `Ink-*` fallbacks for B&W walls + `noctalia-template-sync` |
| CLI | `fastfetch`, `btop`, `yazi`, `cava`, `atuin`, `zoxide`, `fzf`, `television`, `eza`, `bat`, `lazygit`, `git-delta`, `mpv` |
| GTK / Icons / Cursor / Fonts | `adw-gtk3-dark`, `Papirus-Dark`, Hugeicons bar SVGs, `Posy_Cursor_Black_125_175`, `Inter`, `JetBrainsMono Nerd Font` |

## What's Included

- **`.config/noctalia/`** — Real compositor-blurred frosted glass bar capsules & floating dock (`0.74` opacity, click-through dead-zone gaps), unified Hugeicons SVGs (`cachyos`, `wallpaper`, `clipboard`, `control-center`, `session`, `cpu`, `ram`), app-grid launcher, live frosted-glass lockscreen (`Cinzel` / `Cormorant Garamond` + 48-band visualizer), and 3 custom dark ink palettes (`Ink-Crimson`, `Ink-Kintsugi`, `Ink-Glacier`).
- **`.config/umbriel/`** — Spring-physics motion (`crisp`, `fluid`, `settle`), built-in `squash` window moves, weighted drag inertia, `center_focused = "always"` scrolling rail, double borders, modal scratchpads, and context-aware FX profiles (`rice-fx.toml`).
- **`.local/share/noctalia/plugins/`** — Four native Noctalia v5 Luau plugins:
  - **`local/rice-hub`** (`Mod + Alt + R` / Dock icon) — Frosted-glass control deck with hover-glow context cards (`Flow` / `Chill` / `Focus` / `Battery`), live wallpaper thumbnail, clickable Faithful+ color swatches (click to copy `#hex`), animated Dark/Light & Faithful+ controls, Ghostty shader chips, WayVibes sound-pack switcher + volume slider, and 1-click `Sync` / `Backup` / `TUI`.
  - **`local/layout-picker`** (`Mod + Y`) — Top-center animated per-workspace Umbriel layout carousel (`Scrolling`, `Dwindle`, `Master`, `Stacking`) with `Current → Target` transition header, live preview, `Esc` revert, and real-time sync when cycling externally via `Mod + Shift + Y`.
  - **`local/umbriel-scroll-dots`** *(top-left bar)* — Minimalist scrolling-strip column minimap driven by Umbriel's live event stream (zero polling). Fixed-width hover slots prevent shift; click any dot to jump, tap the active pill/gap to cycle next, right-click for previous, or scroll wheel to step column-by-column.
  - **`local/gifi`** (`Mod + ;`) — Fast offline Emoji, Kaomoji, Math Symbols, and GIPHY/KLIPY GIF picker with shared frequently-used history and `wtype` auto-paste.
- **`.local/bin/rice` & `rice-faithful-gen`** — Event-driven OKLab dynamic palette generator (extracts up to 3 focal hues with sky de-biasing, rich deep reds, atomic A/B reload slots, and B&W ink fallbacks) plus full desktop context, shader, sound, and wallpaper control.
- **`.config/matugen/` & `.local/bin/noctalia-template-sync`** — Syncs Noctalia's active palette across Ghostty, Zen Browser (`userChrome.css` / `userContent.css`), Zed, Fish, Starship, Fastfetch (with a live ANSI Pac-Man arcade color bar), Btop, Cava, Yazi, Lazygit, Delta, Television, and MPV via `noctalia-palette-watch.path`.
- **`.config/ghostty/`, `.config/fish/`, `.config/fastfetch/`** — Ghostty config + GLSL cursor shaders, Fish config with spaced transient prompt & abbreviations, and Musashi sumi-ink Fastfetch layout.
- **`.local/bin/session-ctl` & `setup-boot-greeter`** — Compositor-aware session actions + optional Limine / `greetd` + `noctalia-greeter` setup script.
- **KDE Plasma 6 files** — `kwinrc`, `kwinrulesrc`, `breezerc`, and custom Plasma lockscreen QML.

## Setup

Back up your existing configs first, then copy whatever parts you want:

```bash
git clone https://github.com/riverstead/cachyos-noctalia-dots.git
cd cachyos-noctalia-dots
cp -r .config/* ~/.config/
cp -r .local/* ~/.local/
chmod +x ~/.local/bin/*
fc-cache -f
gtk-update-icon-cache -f -t ~/.local/share/icons/hicolor
update-desktop-database ~/.local/share/applications
```

### Packages (Arch / CachyOS)

```bash
# Core
sudo pacman -S --needed noctalia luciole ghostty fish starship fastfetch \
  btop cava yazi fzf zoxide eza bat ripgrep fd chafa ffmpeg jq mpv \
  atuin git-delta lazygit mise television matugen wl-clipboard wtype \
  adw-gtk-theme papirus-icon-theme inter-font ttf-jetbrains-mono-nerd

# Umbriel
sudo pacman -S --needed umbriel

# Cursor (AUR — optional; swap to Bibata in umbriel/config.toml if preferred)
paru -S --needed posy-improved-cursors

# KDE Plasma 6 (optional)
sudo pacman -S --needed spectacle kwin-effect-rounded-corners
```

### Notes

- **Paths:** Replace `~/` with `/home/<your-user>/` in `~/.config/noctalia/config.toml` and `~/.config/fastfetch/config.jsonc` (and `~/.config/matugen/templates/fastfetch.jsonc`) if needed.
- **Display (Umbriel):** Adjust `[output.eDP-1]` in `~/.config/umbriel/config.toml` for your monitor (`umbriel outputs`).
- **Noctalia plugins:** Enable the bundled local plugins (`local/gifi`, `local/layout-picker`, `local/umbriel-scroll-dots`, `local/rice-hub`) plus `rxtsel/portctl`, `cleboost/zed-provider`, `yocraft/battery-widget`, and (for Umbriel) `samxu29/umbriel-scratchpad` in Noctalia Settings → Plugins (or via `noctalia msg plugins enable <id>`).
- **User services:**
  ```bash
  systemctl --user daemon-reload
  systemctl --user enable --now noctalia.service noctalia-palette-watch.path rice-wallpaper-watch.path rice-power-watch.service
  ```
- **KDE Plasma 6:** Run `qdbus6 org.kde.KWin /KWin reconfigure` and remove `samxu29/umbriel-scratchpad:bar` and `local/umbriel-scroll-dots:dots` from `~/.config/noctalia/config.toml` if not using Umbriel.
- **Zen Browser (optional):** Copy `.config/zen/{userChrome,userContent}.css` into your profile's `chrome/` folder, enable `toolkit.legacyUserProfileCustomizations.stylesheets` in `about:config`, and uncomment the Zen entries in `~/.config/matugen/config.toml`.

## Keybinds (Umbriel)

| Keys | Action |
|---|---|
| `Mod` | Launcher |
| `Mod + Return` | Ghostty |
| `Mod + Q` | Close window |
| `Mod + O` / `Mod + Shift + O` | Overview / Spread overview |
| `Alt + Tab` | Window switcher |
| `Mod + H/J/K/L` *(or Arrows)* | Focus window |
| `Mod + Shift + H/J/K/L` | Move window / column |
| `Mod + R` / `Mod + W` | Cycle column width / tabbed column |
| `Mod + Y` / `Mod + Shift + Y` | Visual Layout Picker (`local/layout-picker`) / instant layout cycle |
| `Mod + T` / `Mod + M` / `Mod + F` | Floating / maximize / fullscreen |
| ``Mod + ` `` / `Mod + E` / `Mod + Space` | Scratchpads (Ghostty / Luciole / Quick) |
| `Mod + Alt + R` / `Mod + Alt + W` / `Mod + Alt + L` | Rice Hub (`local/rice-hub`) / Wallpaper picker / Lock |
| `Mod + V` / `Mod + ;` / `Mod + N` | Clipboard / Gifi Emoji & GIF picker / Notifications |
| `Print` / `Shift + Print` / `Mod + Shift + S` | Screenshot region / fullscreen / annotate |
| `XF86PowerOff` | Noctalia session menu *(pair with `HandlePowerKey=ignore` in logind)* |
