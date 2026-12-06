---
name: dotfiles
description: >
  Manage, diagnose and extend this dotfiles repository. Use for /dotfiles,
  "check my shell", "fix zsh", "add an alias", "configure starship/yazi/atuin/herdr",
  "install plugins", "why is my prompt slow", or any question about .zshrc,
  .zshenv, zsh functions, aliases, or plugin configs in this repo.
---

# dotfiles

Manage this dotfiles repo as a living system: diagnose shell problems, edit
configs safely, install plugins, and expose zsh functions to Claude.

## Scope

This skill covers every config file in the repository root and these directories:

- `zsh/` — `.zshrc`, `.zshenv`, aliases, functions, keybinds, OS-specific modules, autoenv (live env reload)
- `nvim/` — Neovim config, LSP servers, plugins (Telescope, Comment.nvim, Mason)
- `starship/` — prompt configuration (`starship.toml`)
- `yazi/` — file manager config, plugins, flavors
- `atuin/` — shell history config (`config.toml`)
- `herdr/` — terminal multiplexer config (`config.toml`, plugins)
- `secrets/` — sops-encrypted env files (never decrypt or commit plaintext)
- `scripts/` — bootstrap, installers, zsh init scripts

## Diagnosis workflow

When asked to investigate a problem:

1. **Identify the layer**: shell startup (`.zshenv`/`.zshrc`), plugin config,
   LSP, or tool binary. Don't guess — check which file owns the behavior.
2. **Check sourcing order**: `.zshrc` sources modules in a fixed order (see
   `.zshrc` lines 40-65). A missing `_dot_source` call or wrong path silently
   skips a module. Verify with `DOTFILES_VERBOSE=1 zsh -i -c exit`.
3. **Guard clauses matter**: most tool integrations are wrapped in
   `(( $+commands[tool] ))` or `[[ -r "$file" ]]`. A missing binary means the
   block never runs — that's correct, not a bug.
4. **Secrets are sops-only**: `secrets/env.sops.env` is encrypted and tracked.
   Never write plaintext secrets anywhere. Decrypted values come from
   `sops decrypt` at shell startup (`.zshrc` bottom, `.zshenv` bottom).
5. **Measure before optimizing**: use `time zsh -i -c exit` for startup,
   `:LspInfo` for Neovim LSP, `herdr --version` for herdr. Don't tune blindly.

## Editing rules

- **Preserve guard clauses**: never remove `(( $+commands[...] ))` or
  `[[ -r ... ]]` checks. They prevent broken shells on machines without a tool.
- **OS-specific code stays in `zsh/os/`**: don't inline `darwin`/`linux`/`wsl`
  logic into `.zshrc` or shared modules.
- **Aliases go in `zsh/aliases.zsh`**: grouped by category with comments.
  WSL-only aliases go in `zsh/os/wsl.zsh`.
- **Functions go in `zsh/functions/`**: one file per domain (`gcp.zsh`,
  `nvim.zsh`, `ovis.zsh`, `envmgr.zsh`). Sourced recursively by `.zshrc`.
- **Plugin configs stay in their own dirs**: `starship/starship.toml`,
  `yazi/yazi.toml`, `atuin/config.toml`, `herdr/config.toml`. Don't move them.
- **Test after editing**: run `zsh -n .zshrc` (syntax check) and
  `DOTFILES_VERBOSE=1 zsh -i -c exit` (load check) before committing.

## Plugin installation

This repo uses several package managers. Match the tool to the plugin:

| Tool | Install command | Config location |
|------|----------------|-----------------|
| Neovim plugins | `:Lazy sync` inside nvim | `nvim/lazy-lock.json` |
| Mason LSP servers | Auto-installed via `mason-lspconfig.ensure_installed` in `nvim/lua/plugins/lsp/mason.lua` | `~/.local/share/nvim/mason/` |
| Yazi plugins/flavors | `ya pack install <name>` | `yazi/package.toml` |
| Herdr plugins | `herdr plugin install <name>` | `herdr/plugins.json` |
| Zsh plugins (omz) | Listed in `.zshrc` `plugins=()` array | `~/.oh-my-zsh/custom/plugins/` |
| Starship | System package manager (`brew`, `pacman`, `apt`) | `starship/starship.toml` |
| Atuin | System package manager or `curl --proto '=https' --tlsv1.2 -LsSf https://setup.atuin.sh \| sh` | `atuin/config.toml` |

When adding a new LSP server, add it to `mandatory_languages` in
`nvim/lua/plugins/lsp/mason.lua` — it will auto-install on next Neovim start.

## Exposing zsh functions to Claude

Zsh functions in `zsh/functions/` are available in interactive shells but not
to Claude's Bash tool (non-interactive). To make a function callable:

1. Ensure it's in its own file under `zsh/functions/<name>.zsh`.
2. The function must be self-contained (no implicit globals from `.zshrc`).
3. Claude can source it explicitly: `source zsh/functions/<name>.zsh && <fn_name>`.
4. For frequent use, add a wrapper script in `scripts/` that sources the
   function and runs it — Claude can call the script directly.

## Secrets handling

- **Never** commit plaintext secrets. Use `sops encrypt` to add new keys.
- **Never** print decrypted values in tool output or logs.
- The age key lives at `$SOPS_AGE_KEY_FILE` (default `~/.ssh/keys.txt`), set
  in `.zshenv`. Don't hardcode paths.
- `secrets/*.env` (plaintext) is gitignored. Only `secrets/*.sops.env` is tracked.

## Live env reload (autoenv)

`zsh/autoenv.zsh` (sourced from `.zshrc` right after the secrets modules) re-loads
env files in every open zsh without re-sourcing `.zshrc`:

- A precmd hook stats each tracked file with `zstat +mtime` on every prompt and
  re-sources it only when the mtime changed (~0.1ms idle cost).
- Tracked files: `$SOPS_SECRETS_FILE` (`secrets/env.sops.env`, reloaded via
  `load_sops_secrets` and its tmpfs plaintext cache) and `$SECRET_ENV_FILE`
  (legacy plaintext).
- After editing secrets with `secrets_edit`, all open terminals pick the new
  values up on their next prompt and print `autoenv: reloaded env.sops.env`.
- Per-shell opt-out: `DOTFILES_NO_AUTOENV=1`.
- To track another env file, add a `_autoenv_check_file`/source block in
  `_autoenv_reload` following the existing `$SECRET_ENV_FILE` pattern.

## Common problems and fixes

| Symptom | Likely cause | Fix |
|---------|-------------|-----|
| Slow shell startup | herdr auto-launch or atuin sync | Set `HERDR_DISABLE=1` or `ATUIN_NO_SYNC=1` to test; tune in respective configs |
| `gcc` doesn't comment correctly | Missing treesitter parser for filetype | `:TSInstall <lang>` in nvim; Comment.nvim + ts-context-commentstring handles JSX/TSX automatically |
| LSP not attaching | Server not installed via Mason | Check `:Mason`; add to `mandatory_languages` in `mason.lua` |
| Telescope live grep empty | Wrong cwd or ripgrep missing | `:pwd` to verify; `which rg` to check binary |
| Aliases not working | Guard clause failed (tool not installed) | Install the tool or remove the guard if always present |
| Secrets not loading | sops/age key missing or wrong path | Check `$SOPS_AGE_KEY_FILE`; verify `sops decrypt secrets/env.sops.env` works |
| Changed secrets not picked up in another terminal | autoenv hook disabled or file not tracked | Check `precmd_functions` contains `_autoenv_reload`; see Live env reload section |