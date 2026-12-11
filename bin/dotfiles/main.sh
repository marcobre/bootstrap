#!/bin/bash
# shellcheck disable=SC1091

#==================================
# Source utilities
#==================================
. "$HOME/.dotfiles/scripts/utils/utils.sh"

df_main() {
  OPT_1="Directory"
  OPT_2="Edit"
  OPT_3="Generate"
  OPT_4="Sync"
  OPT_9="Help"
  OPT_0="Exit"
  CHOICE=$(gum choose --height 10 "$OPT_1" "$OPT_2" "$OPT_3" "$OPT_4" "$OPT_9" "$OPT_0")

  if [ "$CHOICE" == "$OPT_1" ]; then
    df_sub_dir
  elif [ "$CHOICE" == "$OPT_2" ]; then
    df_sub_edit
  elif [ "$CHOICE" == "$OPT_3" ]; then
    df_sub_generate
  elif [ "$CHOICE" == "$OPT_4" ]; then
    df_sub_sync
  elif [ "$CHOICE" == "$OPT_9" ]; then
    df_sub_help
  elif [ "$CHOICE" == "$OPT_0" ]; then
    print_in_green "  Bye!\n"
    exit 0
  fi
}

df_sub_dir() {
  OPT_1="Open Directory"
  OPT_2="CD Into Directory"
  OPT_0="Back"

  os_name="$(get_os)"
  if [ "$os_name" == "macos" ]; then
    OPT_1="Open Directory In Finder"
  elif [ "$os_name" == "ubuntu" ]; then
    OPT_1="Open Directory In File Browser"
  fi

  CHOICE=$(gum choose --height 10 "$OPT_1" "$OPT_2" "$OPT_0")

  if [ "$CHOICE" == "$OPT_1" ]; then
    printf "  Opening .dotfiles directory\n"
    open_dir "$HOME/.dotfiles"
    exit 0
  elif [ "$CHOICE" == "$OPT_2" ]; then
    cd "$HOME/.dotfiles" || exit 1
  elif [ "$CHOICE" == "$OPT_0" ]; then
    df_main
  fi
}

# Show what changed in config/ (the part Push Configs would commit): the changed files,
# the diff of tracked files (through delta where installed) and new files, which have no diff
df_compare() {
  local changed new_files file
  df_is_repo || return 0

  changed=$(df_changed_config)
  if [ -z "$changed" ]; then
    print_success "No changed files in config/"
    return 0
  fi

  print_title "Changed files in config/"
  printf '%s\n' "$changed" | sed 's/^/    /'

  df_git diff HEAD -- config

  new_files=$(df_git ls-files --others --exclude-standard -- config)
  if [ -n "$new_files" ]; then
    print_title "New files (not tracked yet)"
    while IFS= read -r file; do
      printf '    %s\n' "$file"
    done <<<"$new_files"
  fi
}

# Open ~/.dotfiles in $EDITOR. Aliases from the shared aliases file are loaded, because
# this script runs in its own bash and EDITOR may be an alias (zsh sets EDITOR="nv").
df_launch_editor() {
  local editor="${EDITOR:-}"

  shopt -s expand_aliases
  [ -f "$HOME/.config/bash/aliases.bash" ] && . "$HOME/.config/bash/aliases.bash"

  if [ -z "$editor" ]; then
    print_warning "EDITOR is not set. Set it in your shell config, e.g. export EDITOR=nvim"
    return 1
  elif ! command -v "${editor%% *}" &>/dev/null; then
    print_warning "EDITOR is '$editor', but that command was not found"
    return 1
  fi

  printf "  Launching .dotfiles project in %s\n" "$editor"
  eval "$editor \"\$HOME/.dotfiles\""
}

df_sub_edit() {
  OPT_1="Compare Changes"
  OPT_2="Launch In Editor"
  OPT_0="Back"
  CHOICE=$(gum choose --height 10 "$OPT_1" "$OPT_2" "$OPT_0")

  if [ "$CHOICE" == "$OPT_1" ]; then
    df_compare
    df_sub_edit
  elif [ "$CHOICE" == "$OPT_2" ]; then
    df_launch_editor && exit 0
    df_sub_edit
  elif [ "$CHOICE" == "$OPT_0" ]; then
    df_main
  fi
}

df_sub_generate() {
  OPT_1="Generate Symlinks"
  OPT_2="Generate SSH"
  OPT_3="Generate GPG"
  OPT_0="Back"
  CHOICE=$(gum choose --height 10 "$OPT_1" "$OPT_2" "$OPT_3" "$OPT_0")

  if [ "$CHOICE" == "$OPT_1" ]; then
    gum confirm "Do You Want To $CHOICE?"
    if [ $? -eq 0 ]; then
      bash ~/.dotfiles/system/symlink.sh
    else
      df_sub_generate
    fi
  elif [ "$CHOICE" == "$OPT_2" ]; then
    gum confirm "Do You Want To $CHOICE?"
    if [ $? -eq 0 ]; then
      bash ~/.dotfiles/scripts/utils/generate_ssh.sh "--skip"
    else
      df_sub_generate
    fi
  elif [ "$CHOICE" == "$OPT_3" ]; then
    gum confirm "Do You Want To $CHOICE?"
    if [ $? -eq 0 ]; then
      bash ~/.dotfiles/scripts/utils/generate_gpg.sh "--skip"
    else
      df_sub_generate
    fi
  elif [ "$CHOICE" == "$OPT_0" ]; then
    df_main
  fi
}

#==================================
# Sync (~/.dotfiles is a git clone, see scripts/utils/init_dotfile_repo.sh)
# Push only ever touches config/
#==================================
DF_DIR="$HOME/.dotfiles"

df_git() {
  git -C "$DF_DIR" "$@"
}

df_is_repo() {
  if [ ! -d "$DF_DIR/.git" ]; then
    print_warning "$DF_DIR is not a git repository (choose Initialize Repo)"
    return 1
  fi
}

# Changed files under config/ (modified, deleted, new), one path per line
df_changed_config() {
  local entry
  df_git -c core.quotepath=off status --porcelain -z --untracked-files=all -- config |
    while IFS= read -r -d '' entry; do
      printf '%s\n' "${entry:3}"
    done
}

# Sets DF_AHEAD / DF_BEHIND relative to origin/main (after a fetch)
df_ahead_behind() {
  local counts
  df_git fetch -q origin || return 1
  counts=$(df_git rev-list --left-right --count 'HEAD...@{u}' 2>/dev/null)
  DF_AHEAD="${counts%%[[:space:]]*}"
  DF_BEHIND="${counts##*[[:space:]]}"
  DF_AHEAD="${DF_AHEAD:-0}"
  DF_BEHIND="${DF_BEHIND:-0}"
}

df_push_now() {
  if df_git push origin main; then
    print_success "Pushed to origin/main"
  else
    print_error "Push failed. The commit is kept locally, fix the SSH key and choose Push again"
  fi
}

df_sync_status() {
  local changed other
  df_is_repo || return 0

  if df_ahead_behind; then
    printf "  origin/main: %s commit(s) ahead, %s behind\n" "$DF_AHEAD" "$DF_BEHIND"
  else
    print_warning "Could not reach the remote"
  fi

  changed=$(df_changed_config)
  if [ -z "$changed" ]; then
    print_success "No changed files in config/"
  else
    print_title "Changed files in config/"
    printf '%s\n' "$changed" | sed 's/^/    /'
  fi

  other=$(df_git status --porcelain -- . ':!config')
  if [ -n "$other" ]; then
    print_warning "Changes outside config/ are not part of Push:"
    printf '%s\n' "$other" | sed 's/^/    /'
  fi
}

df_sync_pull() {
  df_is_repo || return 0
  if df_git pull --rebase --autostash; then
    print_success "Dotfiles are up to date (new config files need Generate > Generate Symlinks)"
  else
    print_error "Pull failed, check 'git -C $DF_DIR status'"
  fi
}

df_sync_push() {
  local files=() picked=() file selected default_msg msg

  df_is_repo || return 0
  if ! df_ahead_behind; then
    print_error "Could not reach the remote"
    return 0
  fi
  if [ "$DF_BEHIND" -gt 0 ]; then
    print_warning "origin/main has $DF_BEHIND newer commit(s), choose Pull first"
    return 0
  fi

  while IFS= read -r file; do
    [ -n "$file" ] && files+=("$file")
  done < <(df_changed_config)

  if [ "${#files[@]}" -eq 0 ]; then
    if [ "$DF_AHEAD" -gt 0 ]; then
      print_warning "No changed config files, but $DF_AHEAD commit(s) are not pushed yet"
      gum confirm "Push them to origin/main?" && df_push_now
    else
      print_success "Nothing to push"
    fi
    return 0
  fi

  # Everything is preselected. Deselect machine specific changes, e.g. include lines
  # that another app (Scene, ...) added to a linked config file.
  selected=$(gum choose --no-limit --height 15 \
    --header "Files to commit (space: toggle, enter: confirm)" \
    --selected "$(IFS=,; echo "${files[*]}")" \
    "${files[@]}") || return 0
  while IFS= read -r file; do
    [ -n "$file" ] && picked+=("$file")
  done <<<"$selected"
  if [ "${#picked[@]}" -eq 0 ]; then
    print_warning "Nothing selected"
    return 0
  fi

  print_title "Changes"
  df_git diff -- "${picked[@]}"
  for file in "${picked[@]}"; do
    df_git ls-files --error-unmatch -- "$file" &>/dev/null || printf "  new file: %s\n" "$file"
  done

  gum confirm "Commit and push ${#picked[@]} file(s) to origin/main?" || {
    print_warning "Cancelled"
    return 0
  }

  default_msg="Update dotfiles from $(hostname -s)"
  msg=$(gum input --value "$default_msg" --placeholder "Commit message") || return 0
  msg="${msg:-$default_msg}"

  if df_git add -A -- "${picked[@]}" && df_git commit -q -m "$msg" -- "${picked[@]}"; then
    df_push_now
  else
    print_error "Commit failed"
  fi
}

df_sub_sync() {
  OPT_1="Status"
  OPT_2="Pull"
  OPT_3="Push Configs"
  OPT_4="Initialize Repo"
  OPT_0="Back"
  CHOICE=$(gum choose --height 10 "$OPT_1" "$OPT_2" "$OPT_3" "$OPT_4" "$OPT_0")

  if [ "$CHOICE" == "$OPT_1" ]; then
    df_sync_status
    df_sub_sync
  elif [ "$CHOICE" == "$OPT_2" ]; then
    df_sync_pull
    df_sub_sync
  elif [ "$CHOICE" == "$OPT_3" ]; then
    df_sync_push
    df_sub_sync
  elif [ "$CHOICE" == "$OPT_4" ]; then
    bash "$DF_DIR/scripts/utils/init_dotfile_repo.sh"
    df_sub_sync
  elif [ "$CHOICE" == "$OPT_0" ]; then
    df_main
  fi
}

df_sub_help() {
  OPT_1="Terminal"
  OPT_2="NeoVim"
  OPT_3="Yabai"
  OPT_0="Back"

  os_name="$(get_os)"
  if [ "$os_name" == "macos" ]; then
    CHOICE=$(gum choose --height 10 "$OPT_1" "$OPT_2" "$OPT_3" "$OPT_0")
  elif [ "$os_name" == "ubuntu" ]; then
    CHOICE=$(gum choose --height 10 "$OPT_1" "$OPT_2" "$OPT_0")
  else
    CHOICE=$(gum choose --height 10 "$OPT_1" "$OPT_2" "$OPT_0")
  fi

  if [ "$CHOICE" == "$OPT_1" ]; then
    cat <~/.dotfiles/bin/dotfiles/alacritty.txt | gum filter
  elif [ "$CHOICE" == "$OPT_2" ]; then
    cat <~/.dotfiles/bin/dotfiles/neovim.txt | gum filter
  elif [ "$CHOICE" == "$OPT_3" ]; then
    cat <~/.dotfiles/bin/dotfiles/yabai.txt | gum filter
  elif [ "$CHOICE" == "$OPT_0" ]; then
    df_main
  fi
}

main() {
  gum style \
    --foreground 212 --border-foreground 212 --border rounded \
    --align center --width 40 --margin "0 0" --padding "0 0" \
    'Marcom Dotfiles' 'Maintenance'

  print_in_green "\n  Select an option\n"
  df_main
}

# Only run the menu when executed, so the functions can be sourced for testing
if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  main
fi
