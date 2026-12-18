source /usr/share/cachyos-fish-config/cachyos-config.fish

# Smart greeting: auto-run fastfetch in Ghostty windows (even 50% Karousel tiles), skip tiny splits/IDE terminals
function fish_greeting
    if begin; test "$TERM" = "xterm-ghostty"; or set -q GHOSTTY_RESOURCES_DIR; end
        if test "$COLUMNS" -ge 65; and test "$LINES" -ge 16
            fastfetch
        end
    end
end

# Add user scripts (`rice`, etc.) to PATH
fish_add_path -g ~/.local/bin

# Enable Starship prompt (Dynamic Material You via Matugen)
if type -q starship
    starship init fish | source
end

# Enable zoxide (smart `z` directory jumping)
if type -q zoxide
    zoxide init fish | source
end

# Alias `zed` to Arch/CachyOS's `zeditor` binary so `zed .` works in Ghostty
if type -q zeditor
    alias zed="zeditor"
end

# Enable fzf native Fish keybindings (Ctrl+T files, Alt+C cd)
if type -q fzf
    fzf --fish | source
end

# Enable Atuin (directory-scoped SQLite Ctrl+R history; keeps Fish Up-arrow prefix search)
if type -q atuin
    atuin init fish --disable-up-arrow | source
end

# Enable mise (auto-switch Node/Bun/Python/env per project directory)
if type -q mise
    mise activate fish | source
end

# Enable Television smart fuzzy picker (Alt+S channel picker)
if type -q tv
    function __rice_tv_smart
        set -l result (tv)
        if test -n "$result"
            commandline -i -- $result
        end
        commandline -f repaint
    end
    bind \es __rice_tv_smart
end

# Live-reload dynamic fish colors whenever Matugen updates them
function __rice_sync_fish_colors --on-event fish_prompt
    set -l f ~/.config/fish/conf.d/99-matugen-colors.fish
    if test -f $f
        set -l mtime (stat -c %Y $f 2>/dev/null)
        if test "$mtime" != "$__rice_fish_colors_mtime"
            set -g __rice_fish_colors_mtime $mtime
            source $f
        end
    end
end

# Clean modern CLI shortcuts
if type -q eza
    alias ls='eza --icons --group-directories-first'
    alias ll='eza -la --icons --git --group-directories-first'
    alias lt='eza --tree --level=2 --icons'
end
if type -q bat
    alias cat='bat --paging=never'
end
alias fetch='fastfetch'
alias vis='cava'
alias mon='btop'
alias lg='lazygit'
alias gs='git status -sb'
alias gd='git diff'
alias gl='git log --oneline --graph -20'
