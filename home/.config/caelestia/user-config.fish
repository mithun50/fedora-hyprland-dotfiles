command -v fzf &>/dev/null && fzf --fish | source

# --- Modern CLI tools ---
abbr cat 'bat'                       # syntax-highlighted cat
abbr df 'duf'                        # pretty disk usage
abbr du 'ncdu'                       # interactive folder sizes
set -gx FZF_DEFAULT_COMMAND 'fd --type f --hidden --exclude .git'
set -gx FZF_CTRL_T_COMMAND $FZF_DEFAULT_COMMAND
set -gx FZF_CTRL_T_OPTS "--preview 'bat --color=always --style=numbers --line-range=:200 {}'"
set -gx FZF_ALT_C_COMMAND 'fd --type d --hidden --exclude .git'
