#!/bin/bash

export LANG=de_DE.UTF-8
export LANGUAGE=de_DE.UTF-8
export LC_ALL=de_DE.UTF-8

# Dotfiles Path
export DOTFILES_PATH="$HOME/.dotfiles"

# Homebrew (macOS Apple Silicon); no-op where brew isn't installed
[ -x /opt/homebrew/bin/brew ] && eval "$(/opt/homebrew/bin/brew shellenv bash)"

# export PATH=$HOME/bin:/usr/local/bin:$PATH
export PATH="/usr/local/sbin:~/.local/bin:$PATH:~/.cargo/bin"

# Micro True Color
export "MICRO_TRUECOLOR=1"

# Disable Gatekeeper for homebrew
export HOMEBREW_CASK_OPTS="--no-quarantine --no-binaries"

# Export GPG TTY
export GPG_TTY=$(tty)

# Set default editor as defined in aliases.bash
export EDITOR="nv"

# Set default terminal
#export TERM=alacritty

# Enable mouse scroll for less
export LESS=-R
export LESS='--mouse --wheel-lines=3'
export COLUMNS=80

# Setup Bat ("ansi" uses the terminal's colors, i.e. the Hackerman palette)
export BAT_PAGER="less -RF"
export BAT_THEME="ansi"

# History: keep repeats for histreel, but skip commands starting with a space.
HISTFILE="$HOME/.bash_history"
HISTSIZE=100000
HISTFILESIZE=100000
HISTTIMEFORMAT='%F %T '
HISTCONTROL=ignorespace
shopt -s histappend

# Append after each command without importing history from other panes.
# Preserve the exit status for Starship and existing prompt hooks.
_dotfiles_history_append() {
  local last_status=$?
  builtin history -a
  return "$last_status"
}
if [[ $- == *i* && ${PROMPT_COMMAND-} != *_dotfiles_history_append* ]]; then
  PROMPT_COMMAND="_dotfiles_history_append"$'\n'"${PROMPT_COMMAND-}"
fi

# Setup FASD
eval "$(fasd --init auto)"

# FZF Defaults
export FZF_DEFAULT_OPTS='--height 96% --reverse --border rounded --preview "bat --style=numbers --color=always --line-range :500 {}"'
export FZF_CTRL_T_OPTS='fzf --preview "bat --style=numbers --color=always --line-range :500 {}"'

# Refresh shell config
function sreload() {
  source "$HOME/.bashrc"
  source "$HOME/.bash.local"
  source "$HOME/.config/bash/aliases.bash"
  source "$HOME/.config/bash/functions.bash"
  source "$HOME/.config/aliases"
}
export -f sreload

# Source all files
source "$HOME/.bash.local"
source "$HOME/.config/bash/aliases.bash"
source "$HOME/.config/bash/functions.bash"

# forgit
export PATH="$PATH:$FORGIT_INSTALL_DIR/bin"

# Set window title to current directory name
function set_win_title() {
  echo -ne "\033]0; $(basename "$PWD") \007"
}

starship_precmd_user_func="set_win_title"

# Source starship
eval "$(starship init bash)"

# Setup zoxide (keep at the end): replaces `cd` with zoxide, plus `cdi` for fzf selection
command -v zoxide &>/dev/null && eval "$(zoxide init --cmd cd bash)"
