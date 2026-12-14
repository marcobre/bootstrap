#!/bin/bash
# shellcheck disable=SC1091

# Make sure GitHub accepts an SSH key from this machine (needed to push the dotfiles).
# Does nothing when `ssh -T git@github.com` already works (existing key, ssh agent, ...).
# The key is uploaded with the GitHub CLI (device-flow login, no copy/paste); without gh,
# or if gh fails, the key is copied and GitHub's key page opens instead.
# Sourced by setup.sh and run by `dotfiles` -> Generate -> Generate SSH ("--skip" = don't
# ask first), so it must `return`, never `exit`. Pattern from alrra/dotfiles.
# The gh calls run in the main shell, not via `execute`: the login needs the terminal.

#==================================
# Source utilities
#==================================
. "$HOME/.dotfiles/scripts/utils/utils.sh"

# GitHub answers an authenticated `ssh -T` with exit code 1 (no shell access)
github_ssh_works() {
    ssh -T -o ConnectTimeout=10 git@github.com &>/dev/null
    [ $? -eq 1 ]
}

# One `Host github.com` block per key, so reruns don't duplicate it
add_ssh_config() {
    local key="$1"
    local config="$HOME/.ssh/config"

    touch "$config" && chmod 600 "$config"
    if grep -qF "IdentityFile $key" "$config"; then
        print_success "ssh config already uses $key"
        return 0
    fi

    {
        printf '\nHost github.com\n'
        printf '  IdentityFile %s\n' "$key"
        printf '  IdentitiesOnly yes\n'
        printf '  AddKeysToAgent yes\n'
        if [ "$(uname)" = "Darwin" ]; then
            printf '  UseKeychain yes\n'
        fi
    } >>"$config"
    print_result $? "Add github.com to the ssh config"
}

copy_public_key() {
    if cmd_exists "pbcopy"; then
        pbcopy <"$1"
    elif cmd_exists "wl-copy"; then
        wl-copy <"$1"
    elif cmd_exists "xclip"; then
        xclip -selection clipboard <"$1"
    else
        return 1
    fi
}

# gh is logged in to github.com with a token that may read/add SSH keys
# (admin:public_key). Logs in or adds the scope when needed.
gh_ready() {
    cmd_exists "gh" || return 1

    if ! gh auth status -h github.com &>/dev/null; then
        print_warning "Log in to GitHub: confirm the code shown below in the browser"
        gh auth login -h github.com -p ssh -w -s admin:public_key --skip-ssh-key || return 1
    fi

    # Listing keys fails without the scope (older login): add it
    if ! gh api user/keys &>/dev/null; then
        print_warning "gh needs permission to manage SSH keys: confirm the code in the browser"
        gh auth refresh -h github.com -s admin:public_key || return 1
    fi
}

# Is this key already on the GitHub account? Compares the key data, not the comment.
gh_key_uploaded() {
    local blob
    blob="$(awk '{print $2}' "$1")"
    gh api user/keys --jq '.[].key' 2>/dev/null | awk '{print $2}' | grep -qxF "$blob"
}

upload_key_with_gh() {
    local pub="$1"

    gh_ready || return 1

    if gh_key_uploaded "$pub"; then
        print_success "The key is already on GitHub, skipping upload"
        return 0
    fi

    gh ssh-key add "$pub" --title "$USER@$(hostname -s)" --type authentication >/dev/null
    print_result $? "Upload public key to GitHub (gh)"
}

# Fallback without gh: clipboard + GitHub's key page
upload_key_manually() {
    if copy_public_key "$1"; then
        print_success "Public key copied to the clipboard"
    else
        print_warning "Copy the public key below"
    fi
    printf '\n%s\n\n' "$(<"$1")"

    print_warning "Add it at https://github.com/settings/ssh/new"
    open_dir "https://github.com/settings/ssh/new"
    ask "Press Enter once the key is added to GitHub "
}

generate_ssh() {
    local key
    key="$HOME/.ssh/dotfiles_$(uname)"

    print_title "GitHub SSH key"

    if github_ssh_works; then
        print_success "GitHub accepts an SSH key from this machine"
        return 0
    fi

    if [ "${1:-}" != "--skip" ]; then
        ask_for_confirmation "GitHub does not accept an SSH key from this machine. Set one up?"
        if ! answer_is_yes; then
            print_warning "Skipped SSH setup"
            return 0
        fi
    fi

    mkdir -p "$HOME/.ssh" && chmod 700 "$HOME/.ssh"

    if [ -f "$key" ]; then
        print_success "Using existing key $key"
    else
        ssh-keygen -t ed25519 -C "$USER@$(hostname -s)" -f "$key"
        print_result $? "Generate SSH key (ed25519)" || return 1
    fi
    [ -f "$key.pub" ] || ssh-keygen -y -f "$key" >"$key.pub"

    if [ "$(uname)" = "Darwin" ]; then
        ssh-add --apple-use-keychain "$key" &>/dev/null
    fi
    add_ssh_config "$key"

    if ! upload_key_with_gh "$key.pub"; then
        cmd_exists "gh" && print_warning "gh could not upload the key, falling back to the manual way"
        upload_key_manually "$key.pub"
    fi

    until github_ssh_works; do
        ask_for_confirmation "GitHub does not accept the key yet. Try again?"
        if ! answer_is_yes; then
            print_warning "Skipped. Run 'dotfiles' -> Generate -> Generate SSH later"
            return 0
        fi
    done
    print_success "GitHub accepts the SSH key"
}

generate_ssh "$@"
