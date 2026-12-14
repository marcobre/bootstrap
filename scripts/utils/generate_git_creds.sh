#!/bin/bash
# shellcheck disable=SC1091

# Ask for the git name and email and store them in ~/.config/git/.gitconfig.local
# (included by config/git/config). Uses `git config -f`, so other settings in that file
# (e.g. the SSH commit signing written by generate_ssh.sh) are kept.

#==================================
# Source utilities
#==================================
. "$HOME/.dotfiles/scripts/utils/utils.sh"


main() {
    local cfg="$HOME/.config/git/.gitconfig.local"
    local username email

    print_section "Git Credentials"

    ask_for_confirmation "Do you want to update Git Credentials?"
    printf "\n"

    if answer_is_yes; then
        ask "Git Username: "
        username="$(get_answer)"

        ask "Git E-Mail  : "
        email="$(get_answer)"

        mkdir -p "$(dirname "$cfg")"
        git config -f "$cfg" user.name "$username" \
            && git config -f "$cfg" user.email "$email"

        print_result $? "Generate git credentials"
        printf "\n"
    else
        print_warning "Skipped git credentials setup"
    fi
}

main
