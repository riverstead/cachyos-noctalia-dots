# CachyOS + KDE Plasma 6 + Noctalia Dots

A clean, dynamic **KDE Plasma 6.8 (Wayland)** setup on **CachyOS** — combining **Noctalia Shell**, **Karousel** scrollable tiling, **16px continuous squircle rounded corners**, custom **Ghostty GLSL kinetic shaders**, **Matugen 4** wallpaper-synced theming, and a custom **`rice`** sensory context controller.

---

## Highlights

- **Shell & Bar:** [Noctalia](https://noctalia.dev) floating obsidian top-bar capsules, snappy auto-hiding bottom dock, Spotlight launcher (with **Zed** project search), and collapsible dev accordion (**Portctl** + **Mini-Docker**).
- **Scrollable Tiling & Visuals:** **Karousel** scrollable tiling (`50% → 75% → 100%` column widths) + **KDE-Rounded-Corners** (`16px` continuous squircles with Matugen-synced active focus rims) + crisp matte Breeze chrome.
- **Auto Wallpaper Theming:** Switching wallpapers automatically recolors KDE, Ghostty, Fish, Starship, Fastfetch, Yazi, Btop, Cava, Zed, Zen Browser, Git Delta, and Lazygit via **Matugen 4** — with automatic monochrome detection (`Vagabond-Ink`) so B&W art never turns default blue.
- **Custom Ghostty Shaders (`cleave`, `arc`, `kintsugi`):**
  - `cleave` — Spatial pixel-shear Backspace cleave + localized RGB prism wake + cinema-scope anamorphic Enter flare.
  - `kintsugi` — Cooling molten-gold baseline thread + gold forge rift & rising gold-leaf embers on Backspace + gold corner focus brackets.
  - `arc` — High-voltage plasma micro-filament + imploding crimson Backspace snap ring.
- **Sensory Context Engine (`rice`):**
  - `rice ctx focus | flow | chill | battery` — switches DND, bar auto-hide, tiling, shaders, power profile, and keyboard sounds atomically.
  - Floating borderless `fzf` **Command Palette** (`rice tui` / `Meta+Shift+P`) with instant HD Kitty-protocol wallpaper previews (`chafa`).
  - **Auto AC/Battery daemon** (`rice-power-watch.service`) — automatically disables shaders/sounds and enables `power-saver` when unplugged.
  - **PipeWire Mic Guard** (`rice-mic-guard.service`) — instantly mutes mechanical keyboard clicks (`wayvibes`) whenever your microphone is active, without false-triggering on audio visualizers.
  - **Build-Done Workspace Pulse** — pulses the originating Noctalia workspace pill when a long terminal command (`>10s`) finishes while you're on another workspace.
- **KWin-Native Utilities:** Instant Screen OCR (`rice-ocr` via Spectacle + Tesseract), KWin Color Picker (`rice-colorpick`), Ghostty centered Wayland Quick-Terminal scratchpad, and EasyEffects presets (`Laptop-Clarity` + `Mic-Studio-RNNoise`).
- **Modern Dev CLI:** `fish`, `starship`, `atuin` (directory-scoped history), `git-delta`, `lazygit`, `mise`, `television`, `zoxide`, `yazi`, `eza`, `bat`, `ripgrep`, `fd`, `btop`, `cava`, `fastfetch`.

---

## Quick Install (CachyOS / Arch)

### 1. Install packages
```bash
sudo pacman -S --needed noctalia luciole matugen ghostty fish starship fastfetch \
  btop cava yazi fzf zoxide eza bat ripgrep fd chafa ffmpeg jq \
  atuin git-delta lazygit mise television \
  spectacle tesseract tesseract-data-eng wl-clipboard easyeffects lsp-plugins-lv2 rnnoise \
  inter-font ttf-jetbrains-mono-nerd tela-circle-icon-theme-black bibata-cursor-theme \
  kwin-effect-rounded-corners
```
*(Optional: install [Karousel](https://github.com/peterfajdiga/karousel) for scrollable tiling and `wayvibes-git` from AUR for mechanical keyboard sounds. If KWin was just updated, rebuild `kwin-effect-rounded-corners` against your current KWin headers.)*

### 2. Copy configs
*(Back up your existing `~/.config` first!)*
```bash
git clone https://github.com/riverstead/cachyos-noctalia-dots.git
cd cachyos-noctalia-dots
cp -r .config/* ~/.config/
cp -r .local/* ~/.local/
chmod +x ~/.local/bin/rice*
fc-cache -f
```
> **Note:** Update `YOUR_ZEN_PROFILE` in `~/.config/matugen/config.toml` if you use Zen Browser, and copy `.config/zen/userChrome.css` into your Zen profile's `chrome/` folder.

### 3. Enable user services & reload KWin
```bash
systemctl --user daemon-reload
systemctl --user enable --now noctalia.service rice-wallpaper-watch.path rice-power-watch.service rice-mic-guard.service
qdbus6 org.kde.KWin /KWin reconfigure
```

---

## Recommended Shortcuts

| Keys | Action |
|---|---|
| `Meta + Left/Right` *(or `A`/`D`)* | Karousel focus left / right column |
| `Meta + R` | Cycle column width (`50% → 75% → 100%`) |
| `Meta + Shift + A/D` | Move window left / right column |
| `Meta + X` | Toggle stacked layout in column |
| `Meta + Space` | Float / unfloat window |
| ``Meta + ` `` | Centered Ghostty Quick-Terminal scratchpad |
| `Meta + Shift + P` | Floating **Rice Command Palette** (`rice gui`) |
| `Meta + Shift + O` | Instant **Screen OCR** (`rice-ocr`) |
| `Meta + Shift + C` | Native KWin **Color Picker** (`rice-colorpick`) |
| `Meta + Alt + S` | Spectacle **Screenshot & Annotate** |
| `Meta` / `Meta+V` / `Meta+.` / `Meta+N` | Noctalia Launcher, Clipboard, Emoji, Notifications |
