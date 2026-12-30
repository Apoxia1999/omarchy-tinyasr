#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
[[ -f $HOME/.local/share/omarchy-tinyasr/.installed ]] || { echo "No hay una instalación gestionada."; exit 1; }
exec 9>"$XDG_RUNTIME_DIR/apoxia-tinyasr.lock"
flock -n 9 || { echo "Termina el dictado antes de desinstalar."; exit 1; }
systemctl --user stop tinyasr-dictado.service
python3 configure.py --remove
systemctl --user daemon-reload
if systemctl --user is-active --quiet omarchy-fcitx5; then systemctl --user restart omarchy-fcitx5; fi
hyprctl reload
echo "Para quitar también el widget ejecuta: omarchy plugin remove apoxia.tinyasr"
