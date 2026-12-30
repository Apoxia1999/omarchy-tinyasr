"""Pegado temporal con el mecanismo de Omarchy para datos sensibles."""
import subprocess as sp
import time

def insertar(text, target, focus, notice):
    if not target or target != focus():
        return notice("Ha cambiado la ventana. Dictado descartado.")
    owner = sp.Popen(["wl-copy", "--foreground", "--sensitive", "--type",
                      "text/plain;charset=utf-8"], stdin=sp.PIPE)
    try:
        with owner.stdin as pipe:
            pipe.write(text.encode("utf-8"))
        time.sleep(.15)
        if target != focus() or owner.poll() is not None:
            return notice("Ha cambiado la ventana o el portapapeles. Dictado descartado.")
        paste = sp.run(["hyprctl", "dispatch", "o.universal_paste"],
                       capture_output=True, timeout=2)
        if paste.returncode or paste.stdout.strip() != b"ok":
            return notice("No se pudo pegar el dictado.")
        time.sleep(.5)
    finally:
        # Retirar únicamente nuestra oferta, nunca vaciar el portapapeles global.
        if owner.poll() is None:
            owner.terminate()
            try:
                owner.wait(timeout=1)
            except sp.TimeoutExpired:
                owner.kill()
                owner.wait()
