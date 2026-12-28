source /usr/share/cachyos-fish-config/cachyos-config.fish

# Ensure explicit UTF-8 locale tag so TUI tools like btop detect UTF-8 cleanly
if not string match -qi '*utf*8*' -- "$LANG"
    set -gx LANG C.UTF-8
end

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

# Cached tool init loader: auto-regenerates whenever the tool binary's mtime is newer than its cache file
set -g __fish_init_cache_dir ~/.cache/fish-init
function __fish_cache_init --argument-names tool cache_name
    set -l bin (command -s $tool)
    test -n "$bin"; or return 1
    set -l cache "$__fish_init_cache_dir/$cache_name.fish"
    if not test -f $cache; or test (path mtime $bin) -gt (path mtime $cache)
        command mkdir -p $__fish_init_cache_dir
        set -l tmp "$cache.$fish_pid.tmp"
        if eval $argv[3..] >$tmp
            command mv -f $tmp $cache
        else
            command rm -f $tmp
            return 1
        end
    end
    source $cache
end

# Enable mise (cached hooks + immediate shims in PATH; full hook-env runs on first prompt & cd)
__fish_cache_init mise mise '
    echo "fish_add_path --global --move --path ~/.local/share/mise/shims"
    env -u MISE_SHELL -u __MISE_DIFF -u __MISE_SESSION -u __MISE_ORIG_PATH mise activate fish | awk '\''
        /^set -gx (__MISE_ORIG_PATH|PATH) / { next }
        /^# `mise activate fish/ { skip=1; next }
        skip && /^set -g __mise_skip_first_prompt_pwd/ { skip=0; next }
        skip { next }
        { print }
    '\''
'

if status is-interactive
    # Enable Starship prompt (cached full init; Dynamic Material You via Matugen)
    if __fish_cache_init starship starship 'starship init fish --print-full-init'
        # Starship transient prompt (Fish 4.1+ native fish_transient_prompt)
        # Keeps a clean breathing line + compact folder anchor + colored `❯ ` so past commands stand out cleanly in scrollback
        function starship_transient_prompt_func
            argparse --ignore-unknown 'status=' 'keymap=' -- $argv 2>/dev/null
            set -l cmd_status $_flag_status
            test -n "$cmd_status"; or set cmd_status "$STARSHIP_CMD_STATUS"
            set -l keymap $_flag_keymap
            test -n "$keymap"; or set keymap "$STARSHIP_KEYMAP"

            set -l prompt_color $fish_color_user[1]
            if test -n "$cmd_status"; and test "$cmd_status" != "0"
                set prompt_color $fish_color_error[1]
            else if test "$keymap" = "vicmd"
                set prompt_color $fish_color_keyword[1]
            end
            test -n "$prompt_color"; or set prompt_color 86d496

            # Leading blank line separates each command cleanly from previous output
            printf '\n'
            set_color 7a8088
            printf '%s ' (prompt_pwd --full-length-dirs=2)
            set_color --bold $prompt_color
            if test "$keymap" = "vicmd"
                printf '❮ '
            else
                printf '❯ '
            end
            set_color normal
        end

        function starship_transient_rprompt_func
            set_color 6e6e6e
            date '+%H:%M:%S' | string trim
            set_color normal
        end

        enable_transience
    end

    # Enable zoxide (cached smart `z` directory jumping)
    __fish_cache_init zoxide zoxide 'zoxide init fish'

    # Enable fzf native Fish keybindings (Alt+C cd; Ctrl+T handed to Television below, Ctrl+R to Atuin)
    __fish_cache_init fzf fzf 'fzf --fish'

    # Enable Television smart context-aware autocomplete (Ctrl+T) + Alt+S channel picker (preserves Atuin on Ctrl+R)
    if __fish_cache_init tv tv "tv init fish | string match -rv 'ctrl-r tv_shell_history'"
        function __rice_tv_smart
            set -l result (tv)
            if test -n "$result"
                commandline -i -- $result
            end
            commandline -f repaint
        end
        bind alt-s __rice_tv_smart
        bind -M insert alt-s __rice_tv_smart
    end

    # Enable Atuin (cached; directory-scoped SQLite Ctrl+R history; keeps Fish Up-arrow prefix search)
    __fish_cache_init atuin atuin 'atuin init fish --disable-up-arrow'

    # Live-reload dynamic fish colors whenever Matugen updates them (uses Fish 4 built-in `path mtime`)
    if test -f ~/.config/fish/conf.d/99-matugen-colors.fish
        set -g __rice_fish_colors_mtime (path mtime ~/.config/fish/conf.d/99-matugen-colors.fish)
    end
    function __rice_sync_fish_colors --on-event fish_prompt
        set -l f ~/.config/fish/conf.d/99-matugen-colors.fish
        if test -f $f
            set -l mtime (path mtime $f)
            if test "$mtime" != "$__rice_fish_colors_mtime"
                set -g __rice_fish_colors_mtime $mtime
                source $f
            end
        end
    end

    # Clean command-replacement wrappers (stay as aliases/functions)
    if type -q zeditor
        alias zed='zeditor'
    end
    if type -q eza
        alias ls='eza --icons --group-directories-first'
    end
    if type -q bat
        alias cat='bat --paging=never'
    end

    # Replace legacy CachyOS nav/listing aliases & bang-bang keybinds with clean native Fish 4 abbreviations
    functions -e ll lt la .. ... .... ..... ...... 2>/dev/null
    bind -e '!' 2>/dev/null
    bind -e '$' 2>/dev/null
    bind -M insert -e '!' 2>/dev/null
    bind -M insert -e '$' 2>/dev/null

    # Native Fish 4 history expansion abbrs (`!!` = last command, `!$` = last arg of last command)
    function __abbr_last_history_item
        echo $history[1]
    end
    function __abbr_last_history_arg
        echo $history[1] | read -t -a tokens
        test (count $tokens) -gt 0; and echo $tokens[-1]
    end
    abbr -a --position anywhere !! --function __abbr_last_history_item
    abbr -a --position anywhere '!$' --function __abbr_last_history_arg

    # Navigation abbreviations (work anywhere on the command line; Fish auto-cd handles bare paths)
    abbr -a .. 'cd ..'
    abbr -a --position anywhere ... '../..'
    abbr -a --position anywhere .... '../../..'
    abbr -a --position anywhere ..... '../../../..'

    # Listing & utility abbreviations
    if type -q eza
        abbr -a ll 'eza -la --icons --git --group-directories-first'
        abbr -a la 'eza -a --icons --group-directories-first'
        abbr -a lt 'eza --tree --level=2 --icons'
    end
    abbr -a fetch 'fastfetch'
    abbr -a vis 'cava'
    abbr -a mon 'btop'
    abbr -a swaps 'swapon --show && echo && free -h'
    abbr -a lg 'lazygit'

    # Git abbreviations
    abbr -a gs 'git status -sb'
    abbr -a gd 'git diff'
    abbr -a gds 'git diff --staged'
    abbr -a gl 'git log --oneline --graph -20'
    abbr -a ga 'git add'
    abbr -a gaa 'git add --all'
    abbr -a gc 'git commit'
    abbr -a gcm 'git commit -m'
    abbr -a gcam 'git commit -am'
    abbr -a gca 'git commit --amend --no-edit'
    abbr -a gsw 'git switch'
    abbr -a gswc 'git switch -c'
    abbr -a gp 'git push'
    abbr -a gpl 'git pull --rebase'
    abbr -a gf 'git fetch --prune'
    abbr -a gst 'git stash'
    abbr -a gstp 'git stash pop'

    # Docker abbreviations
    abbr -a d 'docker'
    abbr -a dc 'docker compose'
    abbr -a dcu 'docker compose up -d'
    abbr -a dcd 'docker compose down'
    abbr -a dcl 'docker compose logs -f --tail 50'
    abbr -a dps 'docker ps --format "table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}"'

    # Arch / Pacman & Systemd abbreviations
    abbr -a pac 'sudo pacman'
    abbr -a paci 'sudo pacman -S'
    abbr -a pacr 'sudo pacman -Rns'
    abbr -a pacq 'pacman -Qs'
    abbr -a pacu 'sudo pacman -Syu'
    abbr -a sc 'systemctl'
    abbr -a scu 'systemctl --user'
    abbr -a jc 'journalctl -xeu'
    abbr -a jcu 'journalctl --user -xeu'
end
