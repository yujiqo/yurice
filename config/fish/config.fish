if status is-interactive
  starship init fish | source

  set -gx EDITOR nvim

  alias ls="eza --icons --group-directories-first"
  alias ll="eza -lah --icons --group-directories-first"
  alias l="eza -lh --icons --group-directories-first"
  alias tree="eza --tree --icons --group-directories-first"
  alias less="less -S"
  alias cat="bat --theme base16-256 -S"
  alias top="btop"
  alias lgit="lazygit"

  abbr -a rsync "rsync -ahzP --info=progress2"
  abbr -a rsyncg "rsync -ahzP --info=progress2 --filter=':- .gitignore' --exclude=.git"
end

function files
    setsid -f nautilus $argv[1] (or echo .) &>/dev/null
end

function fastfetch
    set -l generated ~/.cache/yurice/fastfetch.jsonc
    if not test -f $generated
        command fastfetch $argv
        return
    end
    if test (count $argv) -gt 0; or not isatty stdout
        command fastfetch -c $generated $argv
        return
    end

    set -l distro (string match -rg '^ID="?([^"]+)"?' < /etc/os-release 2>/dev/null)
    set -l logo ~/.config/fastfetch/logos/$distro.txt
    if test -z "$distro"; or not test -f $logo
        command fastfetch -c $generated --logo-type small
        return
    end

    set -l logo_width 32
    set -l logo_height 16
    set -l logo_margin 6
    set -l text_columns (math $COLUMNS - $logo_width - $logo_margin)

    set -l rendered (command fastfetch -c $generated --pipe false | awk -v columns=$text_columns -f ~/.config/fastfetch/wrap.awk)

    set -l logo_top (math -s0 "max(0, ($rendered[2] - $logo_height) / 2)")
    set -l height (math "max($rendered[2], $logo_top + $logo_height)")
    if test $height -ge $LINES
        command fastfetch -c $generated --logo-type small
        return
    end

    set -l blank_row (string repeat -n $logo_width ' ')
    set -l blank (string join '\n' (for i in (seq $logo_height); echo $blank_row; end))
    command fastfetch -c (printf '{"logo":{"source":"%s","type":"data-raw","padding":{"top":%s,"left":0,"right":%s}},"modules":[%s]}' $blank $logo_top $logo_margin $rendered[1] | psub -s .jsonc)

    __yurice_stop_logo
    set -g __yurice_logo_pid (sh ~/.config/fastfetch/spin.sh $logo (math $height - $logo_top))
    set -g __yurice_logo_prompts 0
    bind '' __yurice_clear_logo self-insert
end

function __yurice_clear_logo --on-variable COLUMNS --on-variable LINES
    set -q __yurice_logo_pid[1]; or return
    __yurice_stop_logo
    commandline -f clear-screen
end

function __yurice_stop_logo --on-event fish_preexec --on-event fish_exit
    set -q __yurice_logo_pid[1]; or return
    kill $__yurice_logo_pid 2>/dev/null
    set -e __yurice_logo_pid
    bind -e ''
end

function __yurice_stop_logo_on_second_prompt --on-event fish_prompt
    set -q __yurice_logo_pid[1]; or return
    set __yurice_logo_prompts (math $__yurice_logo_prompts + 1)
    if test $__yurice_logo_prompts -gt 1
        __yurice_stop_logo
    end
end

function fish_greeting; end

# path for uv tools
fish_add_path "~/.local/bin"

set -l custom ~/.config/yurice/custom/fish/config.fish
test -f $custom; and source $custom
