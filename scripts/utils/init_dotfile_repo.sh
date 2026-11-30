#!/bin/bash
# shellcheck disable=SC1091

# Turn ~/.dotfiles (extracted from the GitHub tarball, so no .git folder) into a
# git clone of the repository, keeping every file as it is.
# Fetch uses https (no credentials needed), push uses the SSH url.
# Sourced by setup.sh and run standalone by `dotfiles` -> Sync -> Initialize Repo,
# so it must `return`, never `exit`.

#==================================
# Source utilities
#==================================
. "$HOME/.dotfiles/scripts/utils/utils.sh"

init_dotfile_repo() {
    local repo="${GITHUB_REPOSITORY:-marcobre/bootstrap}"
    local dir="$HOME/.dotfiles"
    local fetch_url="https://github.com/$repo.git"
    local push_url="git@github.com:$repo.git"

    print_title "Dotfiles git repository"

    if [ -d "$dir/.git" ]; then
        print_success "$dir is already a git repository"
        return 0
    fi

    if ! cmd_exists "git"; then
        print_warning "git is not installed, skipping (run 'dotfiles' -> Sync -> Initialize Repo later)"
        return 0
    fi

    # `reset` (mixed) moves HEAD and the index to origin/main but leaves the working
    # tree alone, so local edits show up as changes instead of being overwritten.
    execute \
        "git -C '$dir' init -q -b main \
        && git -C '$dir' remote add origin '$fetch_url' \
        && git -C '$dir' remote set-url --push origin '$push_url' \
        && git -C '$dir' fetch -q origin main \
        && git -C '$dir' reset -q origin/main \
        && git -C '$dir' branch -q --set-upstream-to=origin/main main" \
        "Initialize git repository in $dir"
}

init_dotfile_repo
