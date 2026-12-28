# cachyos-noctalia-dots

Personal CachyOS dotfiles built around [Noctalia Shell](https://noctalia.dev). Originally set up for KDE Plasma 6 and now used on [Umbriel](https://github.com/noctalia-dev/umbriel) — Noctalia and the theming setup work on both.

## Stack

| Component | Tool |
|---|---|
| Shell / Bar / Dock / Lockscreen | Noctalia Shell (`5.8`) |
| Compositor | Umbriel (`1.1`) / KDE Plasma 6 |
| File Manager | Luciole |
| Terminal & Shell | Ghostty, Fish, Starship |
| Theming | Noctalia palettes (`faithful`/`vivid`/`soft`/`kintsugi` + custom `Ink-*` for B&W walls) + `noctalia-template-sync` |
| CLI | `fastfetch`, `btop`, `yazi`, `cava`, `atuin`, `zoxide`, `fzf`, `television`, `eza`, `bat`, `lazygit`, `git-delta`, `mpv` |
| GTK / Icons / Cursor / Fonts | `adw-gtk3-dark`, `Papirus-Dark`, `Bibata-Modern-Classic`, `Inter`, `JetBrainsMono Nerd Font` |

## What's Included

- **`.config/noctalia/`** — Floating bar capsules, auto-hiding dock, bottom-center OSD, lockscreen layout, and 3 custom dark palettes (`Ink-Crimson`, `Ink-Kintsugi`, `Ink-Glacier`).
- **`.config/umbriel/`** — Scrolling layout, double borders, modal scratchpads, and motion/blur profiles (`rice-fx.toml`).
- **`.config/matugen/` & `.local/bin/noctalia-template-sync`** — Syncs Noctalia's active palette across Ghostty, Zen Browser (`userChrome.css` / `userContent.css`), Zed, Fish, Starship, Fastfetch, Btop, Cava, Yazi, Lazygit, Delta, Television, and MPV via `noctalia-palette-watch.path`.
- **`.config/ghostty/`, `.config/fish/`, `.config/fastfetch/`** — Ghostty config + optional GLSL cursor shaders, Fish config with spaced transient prompt & abbreviations, Fastfetch layout.
- **`.local/bin/rice` & `session-ctl`** — Helper script for switching contexts (`flow`, `chill`, `focus`, `battery`), schemes, wallpapers, and compositor-aware session actions.
- **`.local/bin/setup-boot-greeter`** — Optional script for theming Limine and setting up `greetd` + `noctalia-greeter`.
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
  atuin git-delta lazygit mise television matugen wl-clipboard \
  adw-gtk-theme papirus-icon-theme bibata-cursor-theme \
  inter-font ttf-jetbrains-mono-nerd

# Umbriel
sudo pacman -S --needed umbriel

# KDE Plasma 6 (optional)
sudo pacman -S --needed spectacle kwin-effect-rounded-corners
```

### Notes

- **Paths:** Replace `~/` with `/home/<your-user>/` in `~/.config/noctalia/config.toml` and `~/.config/fastfetch/config.jsonc` if needed.
- **Display (Umbriel):** Adjust `[output.eDP-1]` in `~/.config/umbriel/config.toml` for your monitor (`umbriel outputs`).
- **Noctalia plugins:** Enable `rxtsel/portctl`, `cleboost/zed-provider`, `yocraft/battery-widget`, and (for Umbriel) `samxu29/umbriel-scratchpad` in Noctalia Settings → Plugins.
- **User services:**
  ```bash
  systemctl --user daemon-reload
  systemctl --user enable --now noctalia.service noctalia-palette-watch.path rice-wallpaper-watch.path rice-power-watch.service
  ```
- **KDE Plasma 6:** Run `qdbus6 org.kde.KWin /KWin reconfigure` and remove `samxu29/umbriel-scratchpad:bar` from `~/.config/noctalia/config.toml` if not using Umbriel.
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
| `Mod + R` / `Mod + Y` / `Mod + W` | Cycle column width / layout / tabbed column |
| `Mod + T` / `Mod + M` / `Mod + F` | Floating / maximize / fullscreen |
| ``Mod + ` `` / `Mod + E` / `Mod + Space` | Scratchpads (Ghostty / Luciole / Quick) |
| `Mod + Alt + R` / `Mod + Alt + W` / `Mod + Alt + L` | `rice gui` / Wallpaper picker / Lock |
| `Mod + V` / `Mod + ;` / `Mod + N` | Clipboard / Emoji / Notifications |
| `Print` / `Shift + Print` / `Mod + Shift + S` | Screenshot region / fullscreen / annotate |
