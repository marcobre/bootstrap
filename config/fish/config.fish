set fish_path $HOME/.config/fish

set fish_greeting
set fish_color_valid_path

# Fish timestamps entries, skips leading spaces and keeps sessions separate.
# Flush pending writes after each command without merging other panes.
if status is-interactive; and not set -q fish_private_mode
    function __dotfiles_history_save --on-event fish_postexec
        builtin history save
    end
end

. ~/.config/bash/aliases.bash
. $fish_path/export.fish
. $fish_path/bindings.fish
. $fish_path/local.fish

# Functions
funcsave fcd >/dev/null
funcsave mkcd >/dev/null
funcsave c_prettyping >/dev/null
funcsave c_mtr >/dev/null
funcsave flushdns >/dev/null
funcsave ql >/dev/null
funcsave sreload >/dev/null
funcsave treload >/dev/null
funcsave supdate >/dev/null
funcsave pupdate >/dev/null
funcsave arasaka >/dev/null

# Aliases
alias ping c_prettyping
alias traceroute c_mtr

# Check if the machine is running on Windows WSL
if test (grep -qi Microsoft /proc/version)
    # Add HDD aliases for WSL cd into mounted drives
    alias C "cd /mnt/c"
    alias D "cd /mnt/d"
end

# Source starship
starship init fish | source

# Setup zoxide (keep at the end): replaces `cd` with zoxide, plus `cdi` for fzf selection
if type -q zoxide
    zoxide init --cmd cd fish | source
end
