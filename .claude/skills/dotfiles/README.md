# dotfiles

Claude Code skill for managing, diagnosing and extending this dotfiles repository.

## What it does

Gives Claude structured knowledge about this dotfiles repo so it can:

- Diagnose shell startup problems, slow prompts, broken aliases
- Edit `.zshrc`, `.zshenv`, zsh functions, and aliases safely (preserving guard clauses)
- Configure plugins: starship, yazi, atuin, herdr, Neovim/LSP
- Install LSP servers automatically via Mason's `ensure_installed`
- Expose zsh functions to Claude's non-interactive Bash tool
- Handle sops-encrypted secrets without leaking plaintext

Triggers on `/dotfiles`, "check my shell", "fix zsh", "add an alias",
"configure starship/yazi/atuin/herdr", "install plugins", "why is my prompt
slow", or any question about shell config in this repo.

## Installation

### From this repo (local)

Symlink into your Claude Code skills directory:

```bash
ln -s "$(pwd)/.claude/skills/dotfiles" ~/.claude/skills/dotfiles
```

Or copy:

```bash
cp -r .claude/skills/dotfiles ~/.claude/skills/
```

### As a standalone skill (marketplace-ready)

Copy the `.claude/skills/dotfiles/` folder into any project that uses these
dotfiles. The skill is self-contained — no external dependencies beyond the
dotfiles repo structure it expects.

To publish as a Claude Code plugin, package the `dotfiles/` directory with its
`SKILL.md` frontmatter and submit to the Claude Code skill registry. The skill
declares its triggers and scope entirely in `SKILL.md`; no runtime code is needed.

## Requirements

- Claude Code CLI (any version supporting skills)
- This dotfiles repository cloned and symlinked to `~/dotfiles`
- `sops` and `age` installed for secrets management
- Neovim 0.11+ for LSP auto-install via Mason

## Files

| File | Purpose |
|------|---------|
| `SKILL.md` | Skill instructions, diagnosis workflow, editing rules, plugin table |
| `README.md` | This file — installation and usage |

## Usage

Invoke with `/dotfiles` or ask naturally:

```
/dotfiles                    # load the skill
Why is my shell slow?        # triggers diagnosis workflow
Add an alias for kubectl     # edits zsh/aliases.zsh with guard clause
Install ts_ls for React      # adds to mason.lua mandatory_languages
Check herdr config           # reads herdr/config.toml, reports issues
```

The skill loads automatically when Claude detects a matching trigger phrase;
no manual activation needed after installation.