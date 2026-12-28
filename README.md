# CachyOS + Noctalia Shell Dotfiles (Umbriel & KDE Plasma 6)

An architectural, gimmick-free **Obsidian Gallery** desktop setup for **CachyOS / Arch Linux** built around **Noctalia Shell 5.8** — originally crafted for **KDE Plasma 6** and now daily-driven on **Umbriel 1.1**, with full shared theming and automatic session detection so **both compositors work cleanly side by side**.

---

## Philosophy & Shared Core (Works on Both Umbriel & KDE Plasma 6)

- **Untouched Canvas, Solid Obsidian UI:** Zero desktop widgets covering your wallpaper, crisp `0.95–0.96` solid obsidian floating islands & popups with hairline `outline_variant` borders, and selective frosted blur only where it helps.
- **Noctalia Shell 5.8:**
  - Floating top-bar capsules with 1-click wallpaper picker, centered clock, and a hover-accordion utility capsule (`notifications` anchor → `clipboard`, `portctl`, `tray`).
  - Smart auto-hiding bottom dock with subtle magnification (`1.18x`) and bottom-center OSD (`offset_y = 64`) that never overlaps the top clock.
  - Compositor-aware `session-ctl` automatically routes lock/logout/suspend/reboot/shutdown to **Umbriel/Noctalia** or **KDE Plasma 6 (`qdbus6 org.kde.Shutdown`)** depending on your active session.
- **Single-Source-of-Truth Dynamic Palette (`noctalia-template-sync`):**
  - Uses Noctalia's true-to-wallpaper extractors (`faithful`, `vivid`, `soft`, `kintsugi`) instead of Material 3's dark-mode blue fallback — paired with **3 custom obsidian Ink palettes** (`Ink-Crimson`, `Ink-Kintsugi`, `Ink-Glacier`) that activate automatically on monochrome/B&W wallpapers so they never turn flat grey.
  - A ~50ms Python renderer (`noctalia-template-sync`, triggered automatically by `noctalia-palette-watch.path`) reads Noctalia's live resolved palette and syncs **17+ apps to identical hexes**: Umbriel borders, KDE/Qt (`kcolorscheme`), GTK3 (`adw-gtk3-dark`), GTK4, Luciole, Papirus folders, Ghostty, Zen Browser (`userChrome.css` + `userContent.css` for internal pages/PDF.js), Zed, Starship, Fish, Fastfetch, Btop, Cava, Yazi, Lazygit, Git Delta, Television, MPV, Limine, and a custom frameless 3-swatch-fan dock icon (`rice-switcher.svg`).
- **Terminal & Dev CLI:**
  - **Ghostty** (`0.96` opacity, JetBrainsMono Nerd Font + Hugeicons, optional GLSL cursor shaders `cleave`, `arc`, `kintsugi`).
  - **Fish 4 + Starship** with a **spaced transient prompt** (blank breathing line + muted directory anchor so long scrollback stays scannable), native Fish abbreviations (`mon`, `swaps`, `fetch`, `vis`, `lg`, `gs`, etc.), and UTF-8 locale guard.
  - **Fastfetch** card with RAM + swap progress bars, plus `atuin`, `television`, `zoxide`, `yazi`, `eza`, `bat`, `btop`, `cava`, `lazygit`, `git-delta`, `mise`, `zed`, and `mpv` (ModernX theme sync).
- **Sensory Context Controller (`rice`) & Optional Boot Continuity (`setup-boot-greeter`):**
  - `rice ctx focus | flow | chill | battery`, `rice fx`, `rice scheme`, `rice gui` (floating FZF palette with Kitty-protocol wallpaper previews), AC/Battery auto-eco daemon, and PipeWire Mic Guard for `wayvibes`.
  - Reversible `setup-boot-greeter` helper to theme **Limine** from your active wallpaper/palette and configure **`greetd` + `noctalia-greeter`** (both Umbriel and KDE Plasma 6 remain selectable at login).

---

## Compositor-Specific Extras

### Umbriel 1.1 *(Current Primary)*
- Editorial double borders (`2px + 2px`, `12px` radius), subtle unfocused dimming (`0.08`), and selective blur on terminal/scratchpads/overview — zero glowing borders or cursor trails.
- Custom zero-overshoot deceleration curves (`snappy = [0.16, 1.0, 0.3, 1.0]`, `gentle = [0.22, 1.0, 0.36, 1.0]`) across 4 live-reloaded `rice fx` profiles (`flow`, `chill`, `focus`, `battery`).
- Scrolling strip layout + on-the-fly layout cycling (`Mod+Y`), 3 named modal scratchpads (`Mod+Grave` Ghostty, `Mod+E` Luciole, `Mod+Space` quick), `Alt+Tab` MRU carousel, `focus_on_activate`, cursor auto-hide while typing/idle, and Noctalia's boxless **Editorial Lockscreen** (`Cinzel` + `Cormorant Garamond`, battery pill, borderless native media controls, fingerprint unlock, bottom audio wave).

### KDE Plasma 6 *(Original Setup / Fully Supported)*
- `noctalia.service` is wired to both `plasma-workspace-wayland.target` and `umbriel-session.target`.
- Includes `kwinrc`, `kwinrulesrc`, `breezerc`, custom QML Plasma lockscreen (`.local/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen`), and `rice tile` support for [Karousel](https://github.com/peterfajdiga/karousel) scrollable tiling.
- Dynamic `kcolorscheme` + `adw-gtk3-dark` + `noctalia-template-sync` keep Plasma 6 and all apps synced identically (and `rice` retains a standalone Matugen fallback if you ever run Plasma without Noctalia).
- *(Note: the `samxu29/umbriel-scratchpad:bar` widget in `noctalia/config.toml` is Umbriel-only and can be removed from `workspace_hub` if you're Plasma-only.)*

---

## Quick Setup (CachyOS / Arch Linux)

> Feel free to cherry-pick just the pieces you like (Noctalia layout, Ink palettes, Umbriel or KDE Plasma configs, Fish/Ghostty, or `noctalia-template-sync`).

### 1. Install packages
```bash
# Shared core (Noctalia + CLI + theming)
sudo pacman -S --needed noctalia luciole ghostty fish starship fastfetch \
  btop cava yazi fzf zoxide eza bat ripgrep fd chafa ffmpeg jq mpv \
  atuin git-delta lazygit mise television matugen wl-clipboard \
  adw-gtk-theme papirus-icon-theme bibata-cursor-theme \
  inter-font ttf-jetbrains-mono-nerd

# If using Umbriel:
sudo pacman -S --needed umbriel

# If using KDE Plasma 6 (optional extras):
sudo pacman -S --needed spectacle kwin-effect-rounded-corners
```
*(Optional: `noctalia-greeter` + `greetd` for the synced login screen; `tesseract` + `tesseract-data-eng` for `rice-ocr`; [Karousel](https://github.com/peterfajdiga/karousel) on KDE; `wayvibes-git` from AUR for mechanical keyboard sounds.)*

### 2. Copy the configs you want
*(Back up your existing `~/.config` first!)*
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
> **Notes before reloading:**
> - Replace `~/` with your full `/home/<user>/` path in `~/.config/noctalia/config.toml` and `~/.config/fastfetch/config.jsonc` if your version requires absolute paths.
> - **Umbriel users:** Edit `[output.eDP-1]` in `~/.config/umbriel/config.toml` to match your display name, resolution, and scale (`umbriel outputs` lists active outputs).
> - **KDE Plasma 6 users:** Reload KWin after copying with `qdbus6 org.kde.KWin /KWin reconfigure`, and optionally remove `samxu29/umbriel-scratchpad:bar` from `~/.config/noctalia/config.toml`.
> - **Zen Browser (optional):** Copy `.config/zen/{userChrome,userContent}.css` into your Zen profile's `chrome/` folder, enable `toolkit.legacyUserProfileCustomizations.stylesheets` in `about:config`, and uncomment `[templates.zen_browser]` / `[templates.zen_content]` in `~/.config/matugen/config.toml` with your profile name.

### 3. Enable Noctalia plugins & user services
In **Noctalia Settings → Plugins**, enable:
- `rxtsel/portctl`
- `cleboost/zed-provider`
- `yocraft/battery-widget`
- `samxu29/umbriel-scratchpad` *(Umbriel only)*

Then enable the user services you want:
```bash
systemctl --user daemon-reload
systemctl --user enable --now \
  noctalia.service \
  noctalia-palette-watch.path \
  rice-wallpaper-watch.path \
  rice-power-watch.service
```
*(Optional: `rice-mic-guard.service` and `wayvibes.service` if you use mechanical keyboard sounds.)*

---

## Keybindings (Umbriel)

| Keys | Action |
|---|---|
| `Mod` | Noctalia Launcher (type `/` for providers like Zed projects, emoji, calc) |
| `Mod + Return` | Open Ghostty terminal |
| `Mod + Q` | Close focused window |
| `Mod + O` / `Mod + Shift + O` | Umbriel Overview (type to launch, `1–9` to jump) / Spread Overview |
| `Alt + Tab` / `Alt + Shift + Tab` | Noctalia MRU Window Switcher Carousel |
| `Mod + Arrows` *(or `H/J/K/L`)* | Focus window |
| `Mod + Shift + Arrows` *(or `H/J/K/L`)* | Move window / column |
| `Mod + R` / `Mod + Shift + R` | Cycle column width (`33% → 50% → 67% → 100%`) |
| `Mod + Y` | Cycle workspace layout (`scrolling → dwindle → master → stacking`) |
| `Mod + W` | Toggle tabbed column |
| `Mod + T` / `Mod + M` / `Mod + F` | Toggle floating / maximize to edges / fullscreen |
| ``Mod + ` `` / `Mod + E` / `Mod + Space` | Toggle modal scratchpads: Ghostty / Luciole / Quick |
| `Mod + Alt + R` | Floating **Rice Command Palette** (`rice gui`) |
| `Mod + Alt + W` | Noctalia Wallpaper Picker |
| `Mod + Alt + L` | Lock screen |
| `Mod + V` / `Mod + ;` / `Mod + N` | Clipboard / Emoji picker / Notifications |
| `Print` / `Shift+Print` / `Mod+Shift+S` | Region screenshot / Fullscreen / Freeze & Annotate |
| `Mod + /` | Umbriel keybind cheatsheet |

### Useful CLI Commands
- `rice ctx <flow|chill|focus|battery>` — switch full sensory context
- `rice fx <flow|chill|focus|battery>` — switch Umbriel motion & blur profile
- `rice scheme <faithful|vivid|soft|kintsugi>` — switch wallpaper palette personality
- `rice tile <on|off>` — toggle Karousel scrollable tiling (KDE Plasma 6)
- `rice status` — live context, RAM, swap, and active color swatches
- `mon` / `swaps` / `fetch` / `vis` / `lg` — Fish shortcuts for `btop`, swap tiers, `fastfetch`, `cava`, `lazygit`

---

## Credits & Upstream Projects
- [Noctalia Shell](https://noctalia.dev), [Umbriel](https://github.com/noctalia-dev/umbriel), [Luciole](https://github.com/noctalia-dev/luciole) & [KDE Plasma](https://kde.org/plasma-desktop/)
- [Ghostty](https://ghostty.org), [Fish](https://fishshell.com), [Starship](https://starship.rs), [adw-gtk3](https://github.com/lassekongo83/adw-gtk3), [Papirus Icons](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme)
