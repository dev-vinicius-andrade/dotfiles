<div align="center">

If you support my work and want to keep me motivated to continue developing useful open source tools, consider leaving a [GitHub star](https://github.com/dev-vinicius-andrade/dotfiles/stargazers). ⭐ And if you really think it is worth it, support me by [buying me a coffee](https://buymeacoffee.com/andradev.io). ☕

<a href="https://buymeacoffee.com/andradev.io"><img src="https://cdn.buymeacoffee.com/buttons/v2/default-yellow.png" alt="Buy Me A Coffee" height="48"></a>

</div>

# dotfiles

Repository to version my current dotfiles and scripts to set up my development environment.

Currently, I'm using the same dotfiles to work either on MacOS and Windows WSL.

The main goal of this repository is to automate the setup of my development environment, installing all dependencies and setting up the configuration files.

## Quick start

| OS | Steps |
|---|---|
| Linux / macOS / WSL | `git clone git@github.com:dev-vinicius-andrade/dotfiles.git ~/dotfiles && cd ~/dotfiles && ./init.sh && envmgr dotfiles register . && envmgr dotfiles link` |
| Windows (PowerShell 7) | `git clone https://github.com/dev-vinicius-andrade/dotfiles.git ~/dotfiles; cd ~/dotfiles; pwsh -File install.ps1` |

Links come from `.dotfiles.config.json` (per-OS destinations). Then:

- **secrets**: copy your age key to `~/.config/sops/age/keys.txt`; values live encrypted in
  `secrets/env.sops.env` (`secrets_edit` / `Edit-Secrets`). See [secrets/README.md](secrets/README.md).
- **machine-only settings**: `~/.zshenv.local`, `~/.zshrc.local` (or `profile.local.ps1` on Windows), never committed.
- **yazi plugins**: `ya pkg install` (pinned in `yazi/package.toml`).
- **herdr plugins**: `herdr plugin install aimdevlee/herdr-nvim-nav` and `herdr plugin install thanhdat77/herdr-navigator`.
- **debug shell startup**: `DOTFILES_VERBOSE=1 zsh -i -c exit`; skip herdr with `DOTFILES_NO_HERDR=1`.

Layout: `zsh/os/{linux,darwin,wsl}.zsh` hold OS-specific bits, everything else in `zsh/` is shared.
A gitleaks pre-commit hook (`.githooks/`) and CI workflow block committed secrets.

## Context profiles (envmgr)

One command switches a shell between contexts (cloud account, cluster). Each context is an
[envmgr](https://github.com/andradev-io/environment-manager) profile that sets
`CLOUDSDK_ACTIVE_CONFIG_NAME`, `GOOGLE_APPLICATION_CREDENTIALS` and `KUBECONFIG`.

Once per machine:

1. For each context, create a gcloud configuration, put its key file under `~/.gcp/` and its
   kubeconfig (that context only) under `~/.kube/contexts/`. These files hold credentials:
   keep them private and out of git.
2. Copy `scripts/envmgr/contexts.example` to `~/.envmgr-contexts` and list your contexts.
3. Create the profiles, checking with a dry run first:

   ```shell
   bash "$DOT_FILES_DIR/scripts/envmgr/profiles.sh" --dry-run
   bash "$DOT_FILES_DIR/scripts/envmgr/profiles.sh"
   ```

   ```powershell
   & "$env:DOT_FILES_DIR\scripts\envmgr\profiles.ps1" -DryRun
   & "$env:DOT_FILES_DIR\scripts\envmgr\profiles.ps1"
   ```

Then, in zsh or PowerShell 7:

- `ep` lists the profiles.
- `ep <context>` switches this shell; the prompt shows the context.
- `epd` puts back the values from before.

Run the script again after editing the list. It never deletes a profile: use
`envmgr profile delete <name>`. Don't give a profile a variable that is also in the sops
secrets file, because every new zsh loads that file again. Don't run `envmgr hook --install`
here: the shell profiles are links into this repository, so it would write a path from one
machine into them.

## Table of contents

Checkout the table of contents to navigate through the repository documentation.

- [Clone and give script permission](#clone-and-give-script-permission)
  - [Clone and give script permission Macos](#clone-and-give-script-permission-macos)
  - [Clone and give script permission Linux](#clone-and-give-script-permission-linux)
  - [Clone and give script permission Windows WSL](#clone-and-give-script-permission-windows-wsl)

  - [Running](#running)
    - [Running on MacOS](#running-on-macos)
    - [Running on Linux](#running-on-linux)
    - [Running on Windows WSL](#running-on-windows-wsl)
    - [Init Script Options](#init-script-options)
- [Examples of running the script](#examples-of-running-the-script)
  - [Running without options](#running-without-options)
  - [Auto accept package licenses](#auto-accept-package-licenses)
  - [Skip already runned tasks](#skip-already-runned-tasks)
  - [Installing only some dependencies](#installing-only-some-dependencies)
  - [Skipping specific tasks](#skipping-specific-tasks)
  - [A complete example](#a-complete-example)
  - [Help](#help)
- [Init Script Options](#init-script-options)

### Clone and give script permission

Take a look at the following sections to clone the repository and give the script permission to run according to your operating system.

- [Clone and give script permission Macos](#clone-and-give-script-permission-macos)
- [Clone and give script permission Linux](#clone-and-give-script-permission-linux)
- [Clone and give script permission Windows WSL](#clone-and-give-script-permission-windows-wsl)

#### Clone and give script permission Macos

If you are using **MacOS**, you can clone the repository and give the script permission to run.

```shell
cd ~/ && git clone git@github.com:dev-vinicius-andrade/dotfiles.git && \
chmod +x ~/dotfiles/init.zsh
```

#### Clone and give script permission Linux

I'll separate this in two sections:

- [Clone and give script permission Linux](#clone-and-give-script-permission-linux)
- [Clone and give script permission Windows WSL](#clone-and-give-script-permission-windows-wsl)

##### Clone and give script permission Linux Os

If you are using a **Linux Os**, you can clone the repository and give the script permission to run.

```shell
cd ~/ && git clone git@github.com:dev-vinicius-andrade/dotfiles.git && \
chmod +x ~/dotfiles/init.zsh
```

##### Clone and give script permission Windows Wsl

> You can checkout more about installing **WSL** in [Microsoft Docs](https://learn.microsoft.com/en-us/windows/wsl/install) case you don't have it.

If you are using Windows WSL, like I'm, that could be a *little bit tricky*.

As my linux tests were made on WSL, I figured out that the best way to clone the repository was to clone it directly on windows home directory.

- [Clone the repository on Windows](#clone-the-repository-on-windows)
- [Give script permission on WSL](#give-script-permission-on-wsl)

###### Clone the repository on Windows

So, let's use power shell to clone the re and navigate to your home directory and clone the repository.

```powershell
cd ~ && git clone git@github.com:dev-vinicius-andrade/dotfiles.git 
```

###### Give script permission on WSL

As I wanted to use the same dotfiles in different systems, with different usernames, the best way i found to work with was:

- Connect to the WSL Distribution terminal [Microsoft Docs](https://learn.microsoft.com/en-us/windows/wsl/install)
- Create a symbolic link to the dotfiles folder in the WSL home directory

> Notes: If you cloned the repository in another location rather than the user home directory, you should change the path in the commands below.

```shell
ln -sn "$(wslpath $(cmd.exe /C "echo %USERPROFILE%" 2>/dev/null) | tr -d '\r')/dotfiles" ~/dotfiles
```

- Give the script permission to run

```shell
chmod +x ~/dotfiles/init.sh
```

### Running

After cloning the repository and giving the script permission to run, you can run the script to install all dependencies and set up the environment.

> As some tasks need sudo permission, you may need to enter your password during the script execution.

- [Running on MacOS](#running-on-macos)
- [Running on Linux](#running-on-linux)
- [Running on Windows WSL](#running-on-windows-wsl)

#### Running on MacOS

After [cloning the repository and giving the script permission](#clone-and-give-script-permission) to run, you can run the script to install all/or a specif set of dependencies and set up the environment.
> Notes: The script location depends where you cloned the repository.
> As some tasks need sudo permission, you may need to enter your password during the script execution.

```shell
~/dotfiles/init.sh #options
```

Checkout the [Init Script Options](#init-script-options) section to see the available options.

#### Running on Linux

After [cloning the repository and giving the script permission](#clone-and-give-script-permission) to run, you can run the script to install all/or a specif set of dependencies and set up the environment.
> Notes: The script location depends where you cloned the repository.
> As some tasks need sudo permission, you may need to enter your password during the script execution.

```shell
~/dotfiles/init.sh #options
```

Checkout the [Init Script Options](#init-script-options) section to see the available options.

#### Running on Windows WSL

After [cloning the repository and giving the script permission](#clone-and-give-script-permission-windows-wsl) to run, you can run the script to install all/or a specif set of dependencies and set up the environment.

- Connect to the WSL Distribution terminal [Microsoft Docs](https://learn.microsoft.com/en-us/windows/wsl/install)
- You can follow the same instructions as the [Running on Linux](#running-on-linux) section.

## Examples of running the script

> Notes: The script location depends where you cloned the repository.
> As some tasks need sudo permission, you may need to enter your password during the script execution.

### Running without options

```shell
# The script will run all the tasks and asks for your inputs to continue;
~/dotfiles/init.sh
```

### Auto accept package licenses

```shell
# If you want to auto accept all package licenses, you can pass the -y|--yes|-Y flag
~/dotfiles/init.sh -y #options
```

Checkout the [Init Script Options](#init-script-options) section to see the available options.

### Skip already runned tasks

Or you can run it passing some [Init Script Options](#init-script-options) section to see the available options.

```shell
## The script will run all the tasks that are not already runned.
## The -y|--yes|-Y flag will auto accept package licenses
~/dotfiles/init.sh --skip #-y|--yes|-Y to auto accept package licenses
```

### Installing only some dependencies

You can also run the script to install only some dependencies.
In the example below, the script will run only the wezterm init script.

```shell
# The script will run only the wezterm init script.
~/dotfiles/init.sh --wezterm
```

### Skipping specific tasks

You can also skip some specific tasks.
In the example below, the script will skip the wezterm init script.
So, it will run all the tasks except the wezterm init script.

```shell
# The script will skip the wezterm init script.
~/dotfiles/init.sh --skip-wezterm
```

### A complete example

Let's assume you've run the script before with **--skip-wezterm** and now you want to install it.

```shell
# The script will run only the wezterm init script.
~/dotfiles/init.sh --skip_package_installation --skip_update --wezterm
# This will skip the package manager installation and updates, auto accept all package licenses and run only the wezterm init script.
```

### Help

As the code can be updated, make it's more reliable to check the available options directly in the script using the --help flag.
> Notes: The script location depends where you cloned the repository.
> As some tasks need sudo permission, you may need to enter your password during the script execution.

```shell
~/dotfiles/init.sh --help
```

## Init Script Options

The script has some options that you can use to install only run some specific tasks.
As the code can be updated, make it's more reliable to check the available options directly in the script using the --help flag.
> Notes: The script location depends where you cloned the repository.
> As some tasks need sudo permission, you may need to enter your password during the script execution.

```shell
~/dotfiles/init.sh --help
```

> <name_of_init_script>  can be one of the files in the scripts/zsh/init folder without the extension.

- **-y|--yes| -Y** : accepts all packages installation licenses

- **--skip**: Skip the already runned tasks

- **--skip-<name_of_init_script>** :  You set the skip flag for the individual scripts if needed.

- **--<name_of_init_script>** : Run only the specified init script
- **--skip-package-installation** | **-spi** : Skip the package manager installation
- **--skip-update** | **-su** : Skip the package manager update and upgrade
- **--additional-packages** : Install additional that are not in the package manager
- **--help** : Will print the available options to run the script

## Project structure

- [**init.sh**](https://github.com/dev-vinicius-andrade/dotfiles/blob/main/init.sh)             Script to install all dependencies and set up the environment
- [**.zshrc**](https://github.com/dev-vinicius-andrade/dotfiles/blob/main/.zshrc)               Zsh configuration file
- [**.zshenv**](https://github.com/dev-vinicius-andrade/dotfiles/blob/main/.zshenv)             Zsh Public environment variables
- [**alacritty**](https://github.com/dev-vinicius-andrade/dotfiles/tree/main/alacritty)         Alacritty configuration files and themes
- [**nushell**](https://github.com/dev-vinicius-andrade/dotfiles/tree/main/nushell)             Nushell configuration files
- [**nvim**](https://github.com/dev-vinicius-andrade/dotfiles/tree/main/nvim)                   Neovim configuration files/plugins
- [**starship**](https://github.com/dev-vinicius-andrade/dotfiles/tree/main/starship)           Starship configuration files
- [**tmux**](https://github.com/dev-vinicius-andrade/dotfiles/tree/main/tmux)                   Tmux configuration files
- [**zsh**](https://github.com/dev-vinicius-andrade/dotfiles/tree/main/zsh)                     Zsh configuration files
- [**scripts**](https://github.com/dev-vinicius-andrade/dotfiles/tree/main/scripts)             Scripts to automate the environment setup
- [**wezterm**](https://github.com/dev-vinicius-andrade/dotfiles/tree/main/wezterm)             Wezterm configuration files
- [**nushell**](https://github.com/dev-vinicius-andrade/dotfiles/tree/main/nushell)             Nushell configuration files
