<p align="center">
 <h1 align="center">Marcom Dotfiles</h1>
</p>

![Screenshot of ghostty terminal using zsh shell with spaceship prompt, displaying fastfetch, nvim and custom scripts](assets/screenshots/dotfiles.png)

## Features

- Fully customizable installation depending on OS
- The [installer](scripts/) is separated from configs and install scripts
- A [dotfiles manager](bin/dotfiles/main.sh) for post-install maintenance
- Has post-install scripts for configuring `git`, `ssh` and `gpg`
- Requires git commands for syncing without fancy dotfile managers

## Uses

- Supports `bash`, `zsh`, `fish`, `cmd` and `powershell` with `starship` shell prompt and has `tmux` support except for `cmd` and `powershell`
- Replaces default terminal with `Alacritty`

## Installation

> [!CAUTION]
> If you have no idea what a dotfile is all about, please do not simply run these commands. They will override your configurations with my configurations and install bunch of packages.

Depending on your OS, copy and paste the code to start installation. This code will download my dotfiles and start setup depending on your OS.

### macOS 15 Sequoia and above, Apple Silicon

```bash
bash -c "$(curl -LsS https://raw.githubusercontent.com/marcobre/bootstrap/main/scripts/setup.sh)"
```

### Ubuntu 24.04 Noble Numbat (and above)

```bash
bash -c "$(wget --no-cache -qO - https://raw.githubusercontent.com/marcobre/bootstrap/main/scripts/setup.sh)"
```

### Arch Linux & CachyOS

```bash
bash -c "$(curl -LsS https://raw.githubusercontent.com/marcobre/bootstrap/main/scripts/setup.sh)"
```

### Lite Version (WIP)

This is a minimal installation for Termux app on Android.

```bash
bash -c "$(curl -LsS https://raw.githubusercontent.com/marcobre/bootstrap/main/system/lite/install.sh)"
```

### Windows 10 (version 1809) and above (WIP)

#### Windows

Allow remote scripts to run

```ps
# Allows you to run the script from remote
Set-ExecutionPolicy Bypass -Scope Process

# Allows you to run scripts locally
Set-ExecutionPolicy RemoteSigned -Force
Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned -Force
```

Download the dotfiles and start setup

```ps
Invoke-Expression (Invoke-WebRequest -Uri 'https://raw.githubusercontent.com/marcobre/bootstrap/main/scripts/setup.ps1').Content
```

Reset Execution Policy

```ps
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Restricted
```

#### WSL Ubuntu

To install packages for WSL Ubuntu, run the following command on WSL terminal.

```bash
bash -c "$(wget --no-cache -qO - https://raw.githubusercontent.com/marcobre/bootstrap/main/scripts/setup.sh)"
```

## Post-Installation
At the end of the setup, `~/.dotfiles` becomes a git clone of this repository (fetch over https, push over SSH to `git@github.com:marcobre/bootstrap.git`). There is nothing to do manually. Pushing needs an SSH key that is registered with GitHub: if there is none, the setup creates one and uploads it with the GitHub CLI (`gh`). You only confirm a one-time code in the browser. Without `gh`, the key is copied to the clipboard and GitHub's key page opens.

The same SSH key also signs your commits and tags (`gpg.format ssh`, written to `~/.config/git/.gitconfig.local`) and is added to GitHub as a signing key, so commits show as "Verified". This needs your git email to be a verified email on your GitHub account. If `user.signingkey` is already set (e.g. a GPG key), it is left as it is.

Running the one-liner again updates the clone (`git pull --rebase --autostash`) instead of extracting the archive, so local changes to the configs are kept.
## Using Dotfiles
After installing the dotfiles, you can pretty much start using these configurations right away.
- The configs are symlinked from `~/.dotfiles/config`, so every change to a config file is a git change in `~/.dotfiles`, except for the config files created with `.local` suffix.
- The `dotfiles` command starts the dotfile manager script for running maintenance commands. Its **Sync** menu has
  - **Status**: changed files in `config/` and how far the clone is ahead of or behind GitHub
  - **Pull**: update from GitHub
  - **Push Configs**: pick the changed files in `config/`, review the diff, confirm, then commit and push to `main`. Nothing outside `config/` is pushed
  - **Initialize Repo**: turn `~/.dotfiles` into a git clone (for machines that were set up before this existed)
## Making Your Own Dotfiles

If you want to create your own dotfiles based on my configuration, you should

1. Fork or download this repository
2. Update [setup](scripts/setup.sh) script with your repository settings (do not change the preset `.dotfiles` path)
3. Change the configurations and packages as you wish
4. Push your changes to **your own** repository
5. Run setup bash commands

## Credits

This dotfiles repository is a modified copy of the great [Excalith dotfiles](https://github.com/excalith/.dotfiles) which is heavily ~~knocked-off~~ inspired version of beautiful [Cătălin’s dotfiles](https://github.com/alrra/dotfiles). You should probably check it out !

I have modified this dotfiles with my own taste of config files, extended the scripts and tested them on the current Ubuntu 24.04 LTS version, Arch, CachyOS and OSX.
The other OS specific scripts will be modified in the near future and have not been tested yet.
Big Thanks to Excalith for providing me with a solid framework supporting the Operating Systems i am actively using.

## License

The code is available under the [MIT license](LICENSE).
