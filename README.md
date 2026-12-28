# CachyOS + Umbriel + Noctalia Shell Dotfiles

An architectural, gimmick-free **Obsidian Gallery** desktop setup for **CachyOS / Arch Linux** running **Umbriel 1.1** + **Noctalia Shell 5.8** — featuring a single-source-of-truth dynamic palette engine, crisp zero-overshoot motion curves, an editorial lockscreen, kinetic Ghostty terminal ergonomics, crackle-free PipeWire/EasyEffects audio, and an optional KDE Plasma 6 backup session.

---

## Philosophy & Highlights

- **Untouched Canvas, Solid Obsidian UI:** Zero desktop widgets cluttering your wallpaper, crisp `0.95–0.96` solid obsidian floating islands & popups with hairline `outline_variant` borders, and selective frosted blur only where it helps (terminal, scratchpads, overview backdrop).
- **Single-Source-of-Truth Dynamic Palette (`noctalia-template-sync`):**
  - Uses Noctalia's true-to-wallpaper extractors (`faithful`, `vivid`, `soft`, `kintsugi`) instead of Material 3's dark-mode blue fallback — paired with **3 custom obsidian Ink palettes** (`Ink-Crimson`, `Ink-Kintsugi`, `Ink-Glacier`) that automatically activate on monochrome/B&W wallpapers so they never turn lifeless grey.
  - A ~50ms Python renderer (`noctalia-template-sync`, auto-triggered by `noctalia-palette-watch.path`) reads Noctalia's live resolved palette and syncs **17+ apps to 100% pixel-identical hexes**: Umbriel borders, GTK3 (`adw-gtk3-dark`), GTK4, Qt, Luciole, Papirus folders, Ghostty, Zen Browser (`userChrome.css` + `userContent.css` for internal pages/PDF.js), Zed, Starship, Fish, Fastfetch, Btop, Cava, Yazi, Lazygit, Git Delta, Television, MPV, Limine, and a custom frameless 3-swatch-fan dock icon (`rice-switcher.svg`).
- **Umbriel 1.1 Compositor Polish:**
  - Editorial double borders (`2px + 2px`, `12px` radius) and subtle unfocused-window dimming (`0.08`) — no glowing/pulsing borders or cursor trails.
  - Custom zero-overshoot deceleration curves (`snappy = [0.16, 1.0, 0.3, 1.0]`, `gentle = [0.22, 1.0, 0.36, 1.0]`) across 4 live-reloaded `rice fx` profiles (`flow`, `chill`, `focus`, `battery`).
  - Scrolling strip layout by default with on-the-fly layout cycling (`Mod+Y`), 3 named modal scratchpads (`Mod+Grave` Ghostty, `Mod+E` Luciole, `Mod+Space` quick), `Alt+Tab` MRU carousel, `focus_on_activate`, and cursor auto-hide while typing/idle.
- **Noctalia Shell 5.8:**
  - Floating top-bar capsules with 1-click wallpaper picker, icon-only scratchpad indicator, centered clock, and a hover-accordion utility capsule (`notifications` anchor → `clipboard`, `portctl`, `tray`).
  - Smart auto-hiding bottom dock with subtle magnification (`1.18x`) and bottom-center OSD (`offset_y = 64`) that never overlaps the top clock.
  - **Editorial Lockscreen:** Boxless `Cinzel` + `Cormorant Garamond` clock/date, top-right battery pill, borderless native media controls, fingerprint unlock (`fprintd`), and an idle-hiding bottom audio wave.
- **Terminal & Dev CLI:**
  - **Ghostty** (`0.96` opacity, JetBrainsMono Nerd Font + Hugeicons, optional GLSL cursor shaders `cleave`, `arc`, `kintsugi`).
  - **Fish 4 + Starship** with a **spaced transient prompt** (blank breathing line + muted directory anchor so long scrollback stays scannable), native Fish abbreviations (`mon`, `swaps`, `fetch`, `vis`, `lg`, `gs`, etc.), and UTF-8 locale guard.
  - **Fastfetch** card with RAM + dual-tier swap progress bar, plus `atuin`, `television`, `zoxide`, `yazi`, `eza`, `bat`, `btop`, `cava`, `lazygit`, `git-delta`, `mise`, `zed`.
- **Crackle-Free Audio & Laptop Speaker DSP:**
  - PipeWire (`min-quantum = 512`, `quantum = 1024`) + WirePlumber (`api.alsa.headroom = 1024`) to eliminate Intel SOF HDA DSP buffer underruns.
  - EasyEffects presets (`HP-Speaker-Boost` 4-stage acoustic EQ + EBU R128 AutoGain + Compressor + Limiter, `Flat-Headphones`, `Mic-Studio-RNNoise`) running silently via `--service-mode --hide-window`.
  - MPV normalized stereo downmix (`audio-channels=stereo`, `audio-normalize-downmix=yes`) + ModernX theme sync.
- **Sensory Context Controller (`rice`) & Optional Boot Continuity (`setup-boot-greeter`):**
  - `rice ctx focus | flow | chill | battery`, `rice fx`, `rice scheme`, `rice gui` (floating FZF palette with Kitty-protocol wallpaper previews), AC/Battery auto-eco daemon, and PipeWire Mic Guard for `wayvibes`.
  - Reversible `setup-boot-greeter` script to theme **Limine** from your active wallpaper/palette and configure **`greetd` + `noctalia-greeter`**.

---

## Quick Install (CachyOS / Arch Linux)

### 1. Install packages
```bash
sudo pacman -S --needed umbriel noctalia luciole ghostty fish starship fastfetch \
  btop cava yazi fzf zoxide eza bat ripgrep fd chafa ffmpeg jq mpv \
  atuin git-delta lazygit mise television matugen \
  wl-clipboard easyeffects lsp-plugins-lv2 libebur128 rnnoise \
  adw-gtk-theme papirus-icon-theme bibata-cursor-theme \
  inter-font ttf-jetbrains-mono-nerd
```
*(Optional: `noctalia-greeter` + `greetd` for the synced login screen; `tesseract` + `tesseract-data-eng` for `rice-ocr`; `wayvibes-git` from AUR for mechanical keyboard sounds.)*

### 2. Run the safe installer
The included `install.sh` backs up any existing configs it touches to `~/.dotfiles-backup-<timestamp>`, copies `.config` & `.local`, resolves `$HOME` paths, and refreshes font/icon caches (without running `sudo` or touching `/boot`):

```bash
git clone https://github.com/riverstead/cachyos-noctalia-dots.git
cd cachyos-noctalia-dots
chmod +x install.sh
./install.sh
```

### 3. Enable Noctalia plugins & user services
In **Noctalia Settings → Plugins**, enable:
- `rxtsel/portctl`
- `cleboost/zed-provider`
- `samxu29/umbriel-scratchpad`
- `yocraft/battery-widget`

Then enable the user services you want:
```bash
# Core shell, live single-source palette sync, wallpaper watcher & AC/battery auto-eco
systemctl --user enable --now \
  noctalia.service \
  noctalia-palette-watch.path \
  rice-wallpaper-watch.path \
  rice-power-watch.service

# Optional: EasyEffects silent background DSP + wayvibes keyboard sound + mic guard
systemctl --user enable --now easyeffects.service rice-mic-guard.service wayvibes.service
```

### 4. Customize for your hardware
- **Monitor & Scaling:** Edit `[output.eDP-1]` in `~/.config/umbriel/config.toml` to match your display output name, resolution, refresh rate, and scale (`umbriel outputs` lists active outputs).
- **GTK3 Theme:** Set `gtk-theme-name=adw-gtk3-dark` and `gtk-icon-theme-name=Papirus-Dark` (plus `gsettings set org.gnome.desktop.interface gtk-theme 'adw-gtk3-dark'`).
- **Zen Browser (optional):** Copy `.config/zen/userChrome.css` and `.config/zen/userContent.css` into your Zen profile's `chrome/` directory, enable `toolkit.legacyUserProfileCustomizations.stylesheets` in `about:config`, and uncomment `[templates.zen_browser]` / `[templates.zen_content]` in `~/.config/matugen/config.toml` with your profile directory name.
- **Bootloader & Login Greeter (optional, reversible):** Run `sudo ~/.local/bin/setup-boot-greeter` (supports `--limine-only`, `--greeter-only`, `--sync-limine`, `--plymouth-bgrt`, and `--revert`).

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
- `rice status` — live context, RAM, dual-tier swap, and active color swatches
- `mon` / `swaps` / `fetch` / `vis` / `lg` — Fish shortcuts for `btop`, swap tiers, `fastfetch`, `cava`, `lazygit`

---

## Credits & Upstream Projects
- [Umbriel](https://github.com/noctalia-dev/umbriel) & [Noctalia Shell](https://noctalia.dev) + [Luciole](https://github.com/noctalia-dev/luciole)
- [Ghostty](https://ghostty.org), [Fish](https://fishshell.com), [Starship](https://starship.rs), [EasyEffects](https://github.com/wwmm/easyeffects), [adw-gtk3](https://github.com/lassekongo83/adw-gtk3), [Papirus Icons](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme)
