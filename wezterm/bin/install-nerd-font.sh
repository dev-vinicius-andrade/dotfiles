#!/bin/sh
# Installs a Nerd Font (the "Mono" family) for the current user on Linux or macOS.
# Downloads <Name>.zip from the official ryanoasis/nerd-fonts release, checks it
# against the release's SHA-256.txt and unpacks the Mono faces. No-op when the
# font is already installed. Called by wezterm/lua/fonts.lua; run it by hand too.
#   install-nerd-font.sh [Name] [Version]      e.g. JetBrainsMono latest
set -eu
NAME="${1:-JetBrainsMono}"
VERSION="${2:-latest}"

case "$(uname -s)" in
  Darwin) DEST="${FONT_DEST:-$HOME/Library/Fonts}" ;;
  *)      DEST="${FONT_DEST:-$HOME/.local/share/fonts/${NAME}NerdFont}" ;;
esac
PROBE="${NAME}NerdFontMono-Regular.ttf"

for d in "$DEST" "$HOME/.fonts" "$HOME/.local/share/fonts" /usr/share/fonts /usr/local/share/fonts "$HOME/Library/Fonts" /Library/Fonts; do
  if [ -d "$d" ] && [ -n "$(find "$d" -name "$PROBE" 2>/dev/null | head -n 1)" ]; then
    echo "$NAME Nerd Font already installed."
    exit 0
  fi
done

for tool in curl unzip sha256sum; do
  command -v "$tool" >/dev/null 2>&1 || { [ "$tool" = sha256sum ] && command -v shasum >/dev/null 2>&1 && continue; echo "missing: $tool" >&2; exit 1; }
done

if [ "$VERSION" = latest ]; then
  BASE=https://github.com/ryanoasis/nerd-fonts/releases/latest/download
else
  BASE="https://github.com/ryanoasis/nerd-fonts/releases/download/$VERSION"
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
echo "Downloading $BASE/$NAME.zip"
curl -fsSL "$BASE/$NAME.zip" -o "$TMP/$NAME.zip"
curl -fsSL "$BASE/SHA-256.txt" -o "$TMP/SHA-256.txt"

EXPECTED="$(grep -E "^[0-9a-fA-F]{64}[[:space:]]+\*?$NAME\.zip[[:space:]]*$" "$TMP/SHA-256.txt" | head -n 1 | cut -d' ' -f1)"
[ -n "$EXPECTED" ] || { echo "SHA-256.txt has no entry for $NAME.zip" >&2; exit 1; }
if command -v sha256sum >/dev/null 2>&1; then ACTUAL="$(sha256sum "$TMP/$NAME.zip" | cut -d' ' -f1)"
else ACTUAL="$(shasum -a 256 "$TMP/$NAME.zip" | cut -d' ' -f1)"; fi
[ "$ACTUAL" = "$EXPECTED" ] || { echo "checksum mismatch for $NAME.zip" >&2; exit 1; }

mkdir -p "$DEST"
unzip -oq "$TMP/$NAME.zip" "${NAME}NerdFontMono-*.ttf" -d "$DEST"
command -v fc-cache >/dev/null 2>&1 && fc-cache -f "$DEST" >/dev/null 2>&1 || true
echo "Installed to $DEST. Restart WezTerm."
