#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")"
app="$HOME/.local/share/omarchy-tinyasr"
if [[ ! -x "$app/dictar" || ! -f "$app/.installed" ]]; then
  exec omarchy-launch-tui --title=TinyASR bash "$PWD/install.sh" --interactive
fi
case "${1:-toggle}" in
  edit) exec omarchy-launch-editor "$app/vocabulario.txt" ;;
  cancel) exec "$app/dictar" cancel ;;
  toggle) exec "$app/dictar" ;;
esac
