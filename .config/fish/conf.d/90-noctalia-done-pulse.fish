# Build-Done Workspace Pulse for Noctalia + KWin
# Pulses the originating workspace pill + Noctalia OSD when a long command finishes
# while you switched to another workspace (or took >= 25s).

if not status is-interactive
    exit
end

set -g __rice_cmd_start_desktop ""

function __rice_pulse_preexec --on-event fish_preexec
    if type -q qdbus6
        set -g __rice_cmd_start_desktop (qdbus6 org.kde.KWin /KWin currentDesktop 2>/dev/null)
    end
end

function __rice_pulse_postexec --on-event fish_postexec
    set -l exit_code $status
    set -l dur_ms $CMD_DURATION
    test -n "$dur_ms"; or return
    test "$dur_ms" -ge 10000; or return

    # Ignore interactive TUI / long-lived foreground tools
    set -l cmd_word (string split -m1 ' ' -- (string trim -- "$argv[1]"))[1]
    set -l ignored vim nvim micro nano yazi y btop cava lazygit lg fzf man less ssh rice fastfetch fetch opencode top htop bat
    contains -- "$cmd_word" $ignored; and return

    type -q noctalia; or return

    set -l secs (math -s0 "$dur_ms / 1000")
    set -l label ""
    if test "$secs" -ge 60
        set -l mins (math -s0 "$secs / 60")
        set -l rem (math "$secs % 60")
        set label "$mins""m ""$rem""s"
    else
        set label "$secs""s"
    end

    set -l cur_desktop ""
    if type -q qdbus6
        set cur_desktop (qdbus6 org.kde.KWin /KWin currentDesktop 2>/dev/null)
    end

    set -l icon "emblem-ok-symbolic"
    set -l mark "✓"
    if test "$exit_code" -ne 0
        set icon "dialog-error-symbolic"
        set mark "✗ ($exit_code)"
    end

    # If you moved to a different workspace while waiting, pulse the original workspace pill!
    if test -n "$__rice_cmd_start_desktop"; and test -n "$cur_desktop"; and test "$__rice_cmd_start_desktop" != "$cur_desktop"
        noctalia msg workspace-alert-add "$__rice_cmd_start_desktop" >/dev/null 2>&1 &
        noctalia msg osd-show "$icon" "$mark $cmd_word ($label) — WS $__rice_cmd_start_desktop" >/dev/null 2>&1 &
    else if test "$dur_ms" -ge 25000
        noctalia msg osd-show "$icon" "$mark $cmd_word ($label)" >/dev/null 2>&1 &
    end
end
