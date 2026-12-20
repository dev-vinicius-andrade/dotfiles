# herdr config

herdr has no include mechanism, so `config.toml` is generated from the small
files in `config.d/` and is not tracked.

```
python herdr/build-config.py        # auto-detects windows | wsl | linux | darwin
herdr server reload-config          # then restart the client for keybind changes
```

| Folder | Included |
| --- | --- |
| `config.d/*.toml` | always (core, keys, ui) |
| `config.d/plugins/*.toml` | only when the `# requires-plugin:` id is in `plugins.json` |
| `config.d/platform/<target>/` | `windows`, `wsl`, `linux`, `darwin` (`unix/` = all but windows) |
| `config.d/host/<hostname>/` | one machine |

Rules: define each `[table]` in one file only; `[[keys.command]]` may repeat.
The build parses the result and runs `herdr config check`; it refuses to write
when herdr reports an issue (keybind conflicts show up there).

Prefix is `ctrl+g` (press it twice to send it to the pane).
Windows is not in `.dotfiles.config.json` yet (the herdr link is linux/darwin):
run the build there and it writes `%APPDATA%\herdr\config.toml`.
