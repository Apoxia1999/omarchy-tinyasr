# TinyASR para Omarchy

**Pulsa F10, habla en español y deja de hablar.** El texto aparece en el campo activo tras cuatro segundos de silencio. Para terminar antes, pulsa F10 de nuevo. El reconocimiento se ejecuta en la CPU del equipo. No necesita cuenta, clave de API ni conexión después de la instalación.

Complemento comunitario para **Omarchy con Hyprland, Wayland, Quickshell y configuración Lua**. Construido sobre [TinyASR de dkaraush](https://github.com/dkaraush/tinyasr). No se ha probado en GNOME, KDE ni otros escritorios.

## Instalar desde GitHub

En un equipo con Omarchy, pega esta URL en el instalador de plugins de Omarchy y activa el widget en la barra.

```text
https://github.com/Apoxia1999/omarchy-tinyasr
```

También puedes hacerlo desde una terminal con este comando.

```bash
omarchy plugin add https://github.com/Apoxia1999/omarchy-tinyasr --enable
```

1. **Haz clic en ASR** en la barra. La primera vez se abrirá una terminal. Confirma la instalación con `s`. Puedes revisar [install.sh](install.sh) y [build.sh](build.sh) antes de aceptar.
2. Espera a que aparezca «TinyASR listo». Pulsa Intro para cerrar la terminal. La descarga de modelos ocupa unos 34 MiB. La compilación puede tardar varios minutos.
3. Abre un editor, coloca el cursor en un documento vacío y pulsa **F10**. Di «Esta es una prueba de dictado» y espera cuatro segundos. El tono descendente indica que el micrófono se ha cerrado.

Si estás usando un asistente en el otro equipo, puedes pegarle esta frase.

> Instala https://github.com/Apoxia1999/omarchy-tinyasr en este Omarchy. Revisa el instalador, añade el plugin con `omarchy plugin add` y `--enable`, ejecuta `bash ~/.config/omarchy/plugins/apoxia.tinyasr/install.sh` y comprueba el servicio y los atajos. Conserva cualquier configuración previa.

## Requisitos

- Sesión de usuario de Omarchy con `omarchy plugin`, `~/.config/hypr/bindings.lua`, systemd de usuario y un micrófono que funcione con PipeWire-Pulse o PulseAudio. Usa las rutas estándar de Omarchy y un directorio personal sin espacios.
- Git, Python 3, Rust estable con Cargo y soporte de la edición 2024, compilador C++, pkgconf, gzip, libnotify, wl-clipboard y libpulse. Si faltan comandos, el instalador interactivo ofrece instalar sus paquetes con pacman. Solo ese paso puede pedir sudo. Ejecuta el instalador con tu usuario habitual.
- Fcitx5 es opcional, recomendado para insertar sin portapapeles. Si está instalado con sus cabeceras, se compila un módulo local. El instalador reinicia `omarchy-fcitx5` si está activo. FFmpeg es opcional para transcribir archivos.
- Si usas rustup o mise, comprueba que `cargo --version` y `rustc --version` funcionan antes de instalar. Para preparar manualmente un equipo Arch sin Rust puedes usar el siguiente comando. Si ya tienes un gestor de Rust, omite el paquete `rust`.

```bash
sudo pacman -S --needed git base-devel rust python gzip libpulse libnotify wl-clipboard fcitx5
```

## Controles

| Acción | Resultado |
| --- | --- |
| F10 o Super + Alt + R | Empezar o terminar. No hace falta mantener la tecla pulsada. |
| Clic izquierdo en ASR | Alternar dictado |
| Clic derecho | Editar vocabulario en tu editor de Omarchy |
| Clic central | Cancelar y descartar |
| Cuatro segundos sin voz | Terminar. Si no había voz, no se escribe nada. |

El instalador omite los atajos que detecte ocupados. El límite por dictado es de cinco minutos. Al empezar suena un tono ascendente y aparece «Escuchando» con un contador. El degradado rojo marca la ventana de destino. Si al terminar está activa otra ventana, se descarta el resultado.

### Vocabulario y ajustes

Guarda una palabra o frase por línea en `~/.local/share/omarchy-tinyasr/vocabulario.txt`. Las primeras 64 expresiones válidas reciben prioridad. Las reglas con flecha corrigen palabras completas sin distinguir mayúsculas. Se aplican al siguiente dictado.

```text
Omarchy
TinyASR
o marchi => Omarchy
tiny asr => TinyASR
```

En Neovim pulsa `i` para editar y luego Esc, `:wq` e Intro para guardar. Para quitar la viñeta sin perder el contador, ejecuta `touch ~/.local/share/omarchy-tinyasr/sin-tinte`. Elimina ese archivo para recuperarla.

Para transcribir un archivo con FFmpeg, usa `~/.local/share/omarchy-tinyasr/tinyasr "audio.wav" es`. El modo archivo también admite `en`, `it` y `pt`.

## Privacidad y funcionamiento

El motor procesa muestras de 16 kHz en memoria por bloques de 80 ms. No crea grabaciones ni lleva un historial de dictados. La unidad de systemd limita el motor a sockets locales. La aplicación donde escribes puede guardar o sincronizar el texto.

Cuando Fcitx5 expone un campo compatible, el módulo envía el texto directamente. Si no hay contexto compatible, se usa el pegado de Omarchy con una copia temporal marcada como sensible. Esto **sustituye el portapapeles anterior**. Otros gestores podrían conservarla. No uses el dictado para contraseñas. La identificación de campos privados depende de la aplicación.

## Diagnóstico

Si el primer clic no abre el instalador, ejecútalo en una terminal. Para revisar el estado sin abrir el micrófono, usa los demás comandos.

```bash
bash ~/.config/omarchy/plugins/apoxia.tinyasr/install.sh
systemctl --user status tinyasr-dictado.service
journalctl --user -u tinyasr-dictado.service -n 25
hyprctl configerrors
hyprctl binds | grep TinyASR
pactl get-default-source
```

Si el instalador detecta una instalación manual previa, se detiene para evitar sobrescribirla. Si no aparece ASR, ejecuta `omarchy plugin enable apoxia.tinyasr`. Si el menú de plugins no está disponible, comprueba que tu versión de Omarchy incluye el shell de Quickshell.

## Actualizar o desinstalar

Termina primero el dictado. Para actualizar tanto el widget como el motor, ejecuta ambos comandos.

```bash
omarchy plugin update apoxia.tinyasr
bash ~/.config/omarchy/plugins/apoxia.tinyasr/install.sh
```

Para desinstalar, retira primero el motor y luego el widget. Se guarda una copia del vocabulario en tu directorio personal y se quita el bloque de atajos de TinyASR.

```bash
bash ~/.config/omarchy/plugins/apoxia.tinyasr/uninstall.sh
omarchy plugin remove apoxia.tinyasr
```

## Desarrollo y licencia

[build.sh](build.sh) descarga solo el código y los tres modelos necesarios de [TinyASR c2e03f2](https://github.com/dkaraush/tinyasr/tree/c2e03f26442ab2e4b9e14c3919a85eede2f86d84), comprueba sus [sumas SHA-256](engine/models.sha256), aplica un [parche de detección de silencio](engine/silencio.patch) y compila con Cargo sin conexión. El repositorio no incluye los modelos ni binarios ejecutables precompilados.

Para probar la configuración en un directorio temporal sin modificar el escritorio ni grabar audio, ejecuta desde la raíz del repositorio lo siguiente.

```bash
omarchy plugin validate "$PWD"
dest=$(mktemp -d)
bash build.sh "$dest"
python3 -B tests/smoke.py "$dest"
```

Código bajo [Apache 2.0](LICENSE). Reconocimiento y modelos de [TinyASR](https://github.com/dkaraush/tinyasr#license), Apache 2.0. Detección de voz de [Silero VAD](https://github.com/snakers4/silero-vad), MIT. Proyecto independiente de Omarchy y Superwhisper.
