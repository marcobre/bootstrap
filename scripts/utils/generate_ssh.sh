#!/bin/bash
# shellcheck disable=SC1091

# Make sure GitHub accepts an SSH key from this machine (needed to push the dotfiles).
# Does nothing when `ssh -T git@github.com` already works (existing key, ssh agent, ...).
# Sourced by setup.sh and run by `dotfiles` -> Generate -> Generate SSH ("--skip" = don't
# ask first), so it must `return`, never `exit`. Pattern from alrra/dotfiles.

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

    if copy_public_key "$key.pub"; then
        print_success "Public key copied to the clipboard"
    else
        print_warning "Copy the public key below"
    fi
    printf '\n%s\n\n' "$(<"$key.pub")"

    print_warning "Add it at https://github.com/settings/ssh/new"
    open_dir "https://github.com/settings/ssh/new"
    ask "Press Enter once the key is added to GitHub "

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
