# Valora Nocturne. Session-local colors and prompt, no universal variables.
if not status is-interactive; and not set -q VALORA_FISH_PREVIEW
    return
end

set -g fish_color_normal d7deed
set -g fish_color_command 96d9f3 --bold
set -g fish_color_param d7deed
set -g fish_color_keyword c3adff
set -g fish_color_option b5befa
set -g fish_color_quote a6dfcb
set -g fish_color_operator c3adff
set -g fish_color_redirection eec28f
set -g fish_color_error ff93a7
set -g fish_color_comment 8995ac
set -g fish_color_autosuggestion 818ba4
set -g fish_color_selection --background=394363
set -g fish_color_search_match --background=394363
set -g fish_pager_color_prefix 96d9f3 --bold
set -g fish_pager_color_completion d7deed
set -g fish_pager_color_description b6a6e4
set -g fish_pager_color_selected_background --background=394363
set -g __fish_git_prompt_showdirtystate 1

function fish_prompt --description 'Valora Nocturne'
    set -l code $status
    set -l duration $CMD_DURATION
    set -l accent c3adff
    if test $code -ne 0
        set accent ff93a7
    end
    set_color $accent
    printf '◢◣  '
    if set -q SSH_CONNECTION; or fish_is_root_user
        printf '%s@%s  ' (whoami) (prompt_hostname)
    end
    set_color --bold 96d9f3
    printf "%s" (prompt_pwd)
    set_color normal
    if test "$COLUMNS" -ge 60
        set_color b6a6e4
        fish_git_prompt '  ·  %s'
        if test -n "$duration"; and test "$duration" -ge 2000
            set_color 8995ac
            printf '  %ss' (math -s1 "$duration / 1000")
        end
    end
    set_color $accent
    if test $code -ne 0
        printf '  × %d' $code
    end
    printf '\n❯ '
    set_color normal
end
