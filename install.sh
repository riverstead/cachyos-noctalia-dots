#!/usr/bin/env bash
set -euo pipefail

# Safe, non-destructive installer for riverstead/cachyos-noctalia-dots
# - Backs up any existing files it would overwrite into ~/.dotfiles-backup-<timestamp>
# - Copies .config and .local trees into $HOME
# - Expands ~/ paths where TOML/JSON tools expect absolute $HOME paths
# - Does NOT touch /boot or run sudo (run `sudo ~/.local/bin/setup-boot-greeter` optionally later)

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$HOME/.dotfiles-backup-$(date +%Y%m%d-%H%M%S)"
BACKED_UP=0

backup_if_exists() {
  local rel="$1"
  local target="$HOME/$rel"
  if [[ -e "$target" ]]; then
    mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
    cp -a "$target" "$BACKUP_DIR/$rel"
    BACKED_UP=1
  fi
}

echo "==> Installing CachyOS + Umbriel + Noctalia dotfiles from $REPO_DIR"

# Back up key existing directories/files before copying
for rel in \
  .config/umbriel \
  .config/noctalia \
  .config/matugen \
  .config/ghostty \
  .config/fish/config.fish \
  .config/fastfetch \
  .config/starship.toml \
  .config/luciole \
  .config/mpv/mpv.conf \
  .config/pipewire/pipewire.conf.d/10-crackfree-audio.conf \
  .config/wireplumber/wireplumber.conf.d/51-sof-headroom.conf; do
  backup_if_exists "$rel"
done

if [[ "$BACKED_UP" -eq 1 ]]; then
  echo "    Backed up existing configs to: $BACKUP_DIR"
fi

# Copy .config and .local cleanly
mkdir -p "$HOME/.config" "$HOME/.local" "$HOME/Pictures/Wallpapers" "$HOME/Pictures/Screenshots"
cp -a "$REPO_DIR/.config/." "$HOME/.config/"
cp -a "$REPO_DIR/.local/." "$HOME/.local/"

# Expand ~/ paths in files whose parsers expect absolute paths
for f in \
  "$HOME/.config/noctalia/config.toml" \
  "$HOME/.config/fastfetch/config.jsonc" \
  "$HOME/.config/matugen/templates/fastfetch.jsonc"; do
  if [[ -f "$f" ]]; then
    sed -i "s|\"~/|\"$HOME/|g" "$f"
  fi
done

# Ensure scripts are executable
chmod +x "$HOME/.local/bin/"* 2>/dev/null || true

# Refresh font, icon, and desktop caches
fc-cache -f >/dev/null 2>&1 || true
gtk-update-icon-cache -f -t "$HOME/.local/share/icons/hicolor" >/dev/null 2>&1 || true
update-desktop-database "$HOME/.local/share/applications" >/dev/null 2>&1 || true

# Reload systemd user units (let user decide which optional services to enable)
systemctl --user daemon-reload 2>/dev/null || true

cat <<EOF

Done! Next steps:
  1. Put your wallpapers in ~/Pictures/Wallpapers (or update [wallpaper] directory in ~/.config/noctalia/config.toml).
  2. Check [output.eDP-1] in ~/.config/umbriel/config.toml and adjust for your display name, resolution, and scale.
  3. Enable core user services:
       systemctl --user enable --now noctalia.service noctalia-palette-watch.path rice-wallpaper-watch.path rice-power-watch.service
     Optional services:
       systemctl --user enable --now easyeffects.service rice-mic-guard.service wayvibes.service
  4. Enable the 4 Noctalia plugins in Noctalia Settings -> Plugins:
       rxtsel/portctl · cleboost/zed-provider · samxu29/umbriel-scratchpad · yocraft/battery-widget
  5. Optional Zen Browser theming:
       Copy ~/.config/zen/{userChrome,userContent}.css into your Zen profile's chrome/ folder,
       and uncomment [templates.zen_browser] & [templates.zen_content] in ~/.config/matugen/config.toml.
  6. Optional Limine + Noctalia Greeter setup (interactive, reversible):
       sudo ~/.local/bin/setup-boot-greeter
EOF
