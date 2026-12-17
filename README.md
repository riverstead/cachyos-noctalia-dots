# CachyOS + KDE Plasma 6 + Noctalia Setup

A simple, clean **KDE Plasma 6 (Wayland)** desktop on **CachyOS** — using **Noctalia** for the top bar, dock, launcher, and control center, with colors that automatically match whatever wallpaper you pick.

## What's Inside

- **Top bar, dock & popups:** [Noctalia](https://noctalia.dev) — floating dark pills at the top, auto-hiding dock at the bottom, Spotlight-style launcher, and clean solid popups.
- **Auto wallpaper colors:** Changing your wallpaper in Noctalia automatically matches your KDE colors, terminal, shell, and apps. Pure black-and-white wallpapers automatically use a custom dark-ink palette (`Vagabond-Ink`) instead of turning blue.
- **Terminal & shell:** Ghostty, `fish`, Starship prompt, `fastfetch`, `btop`, `cava`, and `yazi`.
- **Apps & look:** Luciole file manager, `Inter` + `JetBrainsMono Nerd Font`, `Tela-circle-black-dark` icons, `Bibata-Modern-Classic` cursor, and a clean custom KDE lockscreen.

---

## Quick Setup (3 Steps)

### 1. Install the packages
```bash
paru -S noctalia luciole matugen ghostty fish starship fastfetch btop cava yazi \
  ffmpeg zoxide fzf eza bat \
  tela-circle-icon-theme-black bibata-cursor-theme \
  inter-font ttf-jetbrains-mono-nerd
```

### 2. Copy the config files
*(Back up your existing `~/.config` first if you have custom configs you want to keep.)*
```bash
git clone https://github.com/riverstead/cachyos-noctalia-dots.git
cd cachyos-noctalia-dots
cp -r .config/* ~/.config/
cp -r .local/* ~/.local/
chmod +x ~/.local/bin/wallpaper-sync
fc-cache -f
```

### 3. Switch from the default KDE panel to Noctalia
1. Right-click KDE's default bottom taskbar → **Enter Edit Mode** → **Delete Panel**.
2. Start Noctalia and the automatic wallpaper color sync:
   ```bash
   systemctl --user daemon-reload
   systemctl --user enable --now noctalia.service rice-wallpaper-watch.path
   ```
3. Put your wallpapers in `~/Pictures/Wallpapers` and pick one using the wallpaper icon on the top-left of the bar.
4. In **KDE System Settings**, pick **Icons → `Tela-circle-black-dark`** and **Cursors → `Bibata-Modern-Classic`**.

---

## Optional Extras & Details

<details>
<summary><strong>Keyboard Shortcuts & Window Animations</strong></summary>

### Recommended Shortcuts
In **KDE System Settings → Keyboard → Shortcuts**, bind these to the included desktop actions:
- `Super` → **Noctalia Launcher**
- `Super + V` → **Noctalia Clipboard**
- `Super + N` → **Noctalia Notifications**
- `Super + .` → **Noctalia Emoji Picker**
- `Super + E` → **Luciole** (File Manager)

### Smooth Window Animations (0% Idle GPU)
In **KDE System Settings → Window Management → Desktop Effects**:
- **Animation speed:** slightly slower than fast (`0.75` — feels smoother than default)
- **Turn on:** `Scale` (open/close), `Magic Lamp` (minimize to dock), `Slide` (workspaces), `Slide Back`, `Sheet` (dialogs), and a very light `Dim Inactive` (`14%`, excluding desktop & panels)

</details>

<details>
<summary><strong>Zen Browser Dynamic Colors (Optional)</strong></summary>

If you use **Zen Browser** (with the Nebula Sine mod) and want its sidebar to match your wallpaper too:
1. Copy `.config/zen/userChrome.css` into `~/.config/zen/<your-profile>/chrome/`.
2. Open `~/.config/matugen/config.toml`, uncomment `[templates.zen_browser]`, and replace `YOUR_ZEN_PROFILE` with your profile folder name.
3. In Zen's `about:config`, set `toolkit.legacyUserProfileCustomizations.stylesheets` to `true`.
4. Run `~/.local/bin/wallpaper-sync` and restart Zen.

</details>

<details>
<summary><strong>Ghostty Cursor Shaders & Typing Sounds (Optional)</strong></summary>

- **Ghostty shaders:** Edit `~/.config/ghostty/shader-active` to pick any shader from `~/.config/ghostty/shaders/` (or leave the file empty to turn shaders off), then press `Ctrl + Shift + F5` in Ghostty.
- **Dock apps:** Add or remove pinned apps under `[dock]` in `~/.config/noctalia/config.toml`.
- **Mechanical typing sounds (`wayvibes`):**
  1. Install `paru -S wayvibes-git`, add yourself to the `input` group (`sudo usermod -aG input $USER`), and reboot.
  2. Drop any soundpack folder into `~/.local/share/wayvibes/soundpacks/` and set its name/volume in `~/.config/systemd/user/wayvibes.service`.
  3. Turn on or off anytime:
     ```bash
     systemctl --user enable --now wayvibes.service   # on
     systemctl --user disable --now wayvibes.service  # off
     ```

</details>

<details>
<summary><strong>How Auto-Theming Works Under the Hood</strong></summary>

- `rice-wallpaper-watch.path` watches for wallpaper changes in Noctalia and runs `~/.local/bin/wallpaper-sync`.
- `wallpaper-sync` checks whether the wallpaper is monochrome or colorful:
  - **Monochrome:** applies the custom `Vagabond-Ink` obsidian palette in Noctalia + monochrome Matugen colors.
  - **Colorful:** switches Noctalia to dynamic wallpaper colors (`m3-content`) + tonal Matugen colors.
- Matugen then updates KDE (`MatugenDynamic`), Ghostty, Fish, Starship, Fastfetch, Btop, Cava, Yazi, and (if enabled) Zen Browser, and keeps the KDE lockscreen wallpaper in sync.

</details>
