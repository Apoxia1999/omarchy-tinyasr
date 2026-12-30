import os, socket, tempfile
from pathlib import Path
from insertar import insertar as pegar

def request(data):
    runtime = Path(os.environ["XDG_RUNTIME_DIR"])
    with tempfile.TemporaryDirectory(dir=runtime) as d, socket.socket(socket.AF_UNIX,socket.SOCK_DGRAM) as sock:
        sock.settimeout(.35)
        sock.bind(d+"/reply")
        sock.connect(str(runtime/"tinyasr-ime.sock"))
        sock.send(data)
        return sock.recv(64)

def contexto():
    try:
        return request(b"?")
    except OSError:
        return b"none"

def insertar(text, target, focus, notice, original):
    if not target or target != focus():
        return notice("Ha cambiado la ventana. Dictado descartado.")
    current = contexto()
    if b"private" in (original,current):
        return notice("Campo privado. Dictado descartado.")
    if original != current:
        return notice("Ha cambiado el campo. Dictado descartado.")
    if current == b"none":
        return pegar(text,target,focus,notice)
    if current.startswith(b"id:") and len(current)==19:
        try:
            if request(current[3:]+text.encode()) == b"ok":
                return
        except OSError:
            pass
    notice("No se pudo confirmar la inserción. No se repetirá el dictado.")
