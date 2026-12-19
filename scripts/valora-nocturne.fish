# Valora Nocturne. Read data only, never evaluate a generated shell fragment.
if not status is-interactive; and not set -q VALORA_FISH_PREVIEW
    return
end

set -l cfg ~/.config
set -q XDG_CONFIG_HOME[1]; and set cfg "$XDG_CONFIG_HOME"
set -l palette d7deed 96d9f3 c3adff a6dfcb ff93a7 8995ac 394363
if test -r "$cfg/valora/fish.palette"
    read -l -a colors < "$cfg/valora/fish.palette"
    if test (count $colors) -eq 7; and not string match -qrv '^[0-9a-fA-F]{6}$' -- $colors
        set palette $colors
    end
end
set -g __valora_colors $palette
set -g fish_color_normal $palette[1]
set -g fish_color_command $palette[2] --bold
set -g fish_color_keyword $palette[2]
set -g fish_color_param $palette[1]
set -g fish_color_option $palette[3]
set -g fish_color_quote $palette[4]
set -g fish_color_operator $palette[4]
set -g fish_color_redirection $palette[3]
set -g fish_color_end $palette[3]
set -g fish_color_escape $palette[3]
set -g fish_color_error $palette[5]
set -g fish_color_cancel $palette[5]
set -g fish_color_valid_path --underline
set -g fish_color_comment $palette[6] --italics
set -g fish_color_autosuggestion $palette[6]
set -g fish_color_selection $palette[1] --background=$palette[7]
set -g fish_color_search_match --background=$palette[7]
set -g fish_color_history_current --bold
set -g fish_color_host $palette[3]
set -g fish_color_host_remote $palette[4]
set -g fish_color_user $palette[2]
set -g fish_color_cwd $palette[2]
set -g fish_color_cwd_root $palette[5]
set -g fish_color_status $palette[5]
set -g fish_pager_color_progress $palette[6]
set -g fish_pager_color_prefix $palette[2] --bold
set -g fish_pager_color_completion $palette[1]
set -g fish_pager_color_description $palette[6]
set -g fish_pager_color_selected_background --background=$palette[7]
set -g __fish_git_prompt_showdirtystate 1

function fish_greeting --description 'Vela and local system information'
    set -l c $__valora_colors
    set_color --bold $c[2]
    if test "$COLUMNS" -lt 52
        printf '  󰈺  Valora  ·  Fish %s\n' $version
        set_color normal
        return
    end
    set -l os Linux
    if test -r /etc/os-release
        while read -l row
            if string match -q 'PRETTY_NAME=*' -- "$row"
                set os (string replace -r '^PRETTY_NAME=' '' -- "$row" | string trim -c '"')
                break
            end
        end < /etc/os-release
    end
    set -l ram (awk '/^MemTotal:/ {printf "%.1f GiB", $2/1048576}' /proc/meminfo)
    set -l wings '  ⢀⣀⠀⠀⠀⠀⠀⠀⣀⡀  ' '  ⠸⣿⣿⣦⡀⢀⣴⣿⣿⠇  ' '   ⠙⢿⣿⣷⣾⣿⡿⠋   ' '   ⢀⣾⡿⢹⡏⢿⣷⡀   ' '   ⠘⠋⠀⠀⠀⠀⠙⠃   '
    set -l lines "  $USER@"(prompt_hostname) "  $os" "󰘚  $ram" "  Fish $version"
    printf '\n'
    for i in 1 2 3 4 5
        set_color $c[(math "2 + floor(($i - 1) / 2)")]
        printf '%s  ' "$wings[$i]"
        if test $i -eq 5
            for tone in $c[2..6]
                set_color $tone
                printf '● '
            end
        else
            set_color normal
            set_color $c[1]
            printf '%s' "$lines[$i]"
        end
        printf '\n'
    end
    set_color normal
    printf '\n'
end

function fish_prompt --description 'Valora Nocturne'
    set -l code $status
    set -l duration $CMD_DURATION
    set -l c $__valora_colors
    set_color $c[3]
    if set -q SSH_CONNECTION; or fish_is_root_user
        printf ' %s@%s  ' (whoami) (prompt_hostname)
    end
    set_color --bold $c[2]
    printf '  %s' (prompt_pwd)
    set_color normal
    if test "$COLUMNS" -ge 60
        set_color $c[3]
        fish_git_prompt '   %s'
        if test -n "$duration"; and test "$duration" -ge 2000
            set_color $c[6]
            printf '   %ss' (math -s1 "$duration / 1000")
        end
    end
    set_color $c[4]
    if test $code -ne 0
        set_color $c[5]
        printf '  × %d' $code
    end
    printf '\n❯ '
    set_color normal
end
