#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
if [[ ${1:-} == --interactive ]]; then
  trap 'read -rp "Pulsa Intro para cerrar. " _ || true' EXIT
  echo "TinyASR compilará el motor y el módulo de Fcitx5, configurará atajos libres y reiniciará Fcitx5."
  read -rp "¿Instalar para este usuario? [s/N] " answer
  [[ $answer == [sSyY] ]] || exit 0
fi
[[ $EUID != 0 && $HOME =~ ^/[a-zA-Z0-9._/-]+$ && -f $HOME/.config/hypr/bindings.lua ]] || {
  echo "Ejecuta como usuario en Omarchy con bindings.lua y ruta HOME estándar."; exit 1; }
app="$HOME/.local/share/omarchy-tinyasr"
if [[ ! -f $app/.installed && (-e $HOME/.config/systemd/user/tinyasr-dictado.service || -e $HOME/.local/share/fcitx5/addon/tinyasr.conf) ]]; then
  echo "Ya existe una instalación manual de TinyASR. Se conserva."; exit 1
fi
exec 8>"$XDG_RUNTIME_DIR/tinyasr-install.lock"
flock -n 8 || { echo "Ya hay una instalación en curso."; exit 1; }
declare -A packages=([git]=git [cargo]=rust [rustc]=rust [python3]=python [gzip]=gzip [g++]=gcc [pkg-config]=pkgconf [sha256sum]=coreutils [qs]=quickshell [notify-send]=libnotify [wl-copy]=wl-clipboard [paplay]=libpulse [parec]=libpulse)
for cmd in hyprctl omarchy-launch-editor omarchy-shell systemctl; do
  command -v "$cmd" >/dev/null || { echo "Se necesita Omarchy con $cmd."; exit 1; }
done
missing=()
for cmd in "${!packages[@]}"; do
  command -v "$cmd" >/dev/null || missing+=("${packages[$cmd]}")
done
if ((${#missing[@]})); then
  echo "Paquetes pendientes: ${missing[*]}"
  if [[ -t 0 ]] && command -v pacman >/dev/null; then
    read -rp "¿Instalarlos con sudo pacman -S --needed? [s/N] " answer
    [[ $answer == [sSyY] ]] || exit 1
    sudo pacman -S --needed "${missing[@]}"
  else
    echo "Instala los paquetes y vuelve a ejecutar install.sh."; exit 1
  fi
fi
cargo --version; rustc --version
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"; if [[ ${1:-} == --interactive ]]; then read -rp "Pulsa Intro para cerrar. " _ || true; fi' EXIT
bash build.sh "$tmp/release"
exec 9>"$XDG_RUNTIME_DIR/apoxia-tinyasr.lock"
flock -n 9 || { echo "Termina el dictado antes de actualizar."; exit 1; }
hyprctl -j binds > "$tmp/keys"
if [[ -f $app/.installed ]]; then systemctl --user stop tinyasr-dictado.service; fi
python3 configure.py "$tmp/release" < "$tmp/keys"
systemctl --user daemon-reload
systemctl --user start tinyasr-dictado.service
if [[ -f $tmp/release/libtinyasr.so ]] && systemctl --user is-active --quiet omarchy-fcitx5; then
  systemctl --user restart omarchy-fcitx5
else
  echo "Fcitx5 no disponible. Se usará el pegado temporal."
fi
hyprctl reload
omarchy-shell shell reloadPlugins || true
systemctl --user is-active tinyasr-dictado.service
echo "TinyASR listo. Prueba el botón ASR en un editor."
