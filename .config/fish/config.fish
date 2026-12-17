if test -f /usr/share/cachyos-fish-config/cachyos-config.fish
    source /usr/share/cachyos-fish-config/cachyos-config.fish
end

fish_add_path -g ~/.local/bin

if type -q starship
    starship init fish | source
end

if type -q zoxide
    zoxide init fish | source
end

if type -q zeditor
    alias zed="zeditor"
end

if type -q fzf
    fzf --fish | source
end

# Live-reload dynamic Fish colors whenever Matugen updates them
function __sync_fish_matugen_colors --on-event fish_prompt
    set -l f ~/.config/fish/conf.d/99-matugen-colors.fish
    if test -f $f
        set -l mtime (stat -c %Y $f 2>/dev/null)
        if test "$mtime" != "$__matugen_fish_colors_mtime"
            set -g __matugen_fish_colors_mtime $mtime
            source $f
        end
    end
end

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
