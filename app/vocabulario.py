import re
from pathlib import Path

def corregir(texto, archivo=Path(__file__).with_suffix(".txt")):
    try:
        lineas = archivo.read_text(encoding="utf-8-sig").splitlines()
    except (OSError, UnicodeError):
        return texto
    reglas = {}
    for linea in lineas:
        if not linea.strip() or linea.lstrip().startswith("#"):
            continue
        origen, sep, destino = linea.partition("=>")
        clave = " ".join(origen.lower().split())
        forma = (destino if sep else origen).strip()
        if clave and forma:
            reglas[clave] = forma
    if not reglas:
        return texto
    opciones = "|".join(map(re.escape, sorted(reglas, key=len, reverse=True)))
    return re.sub(r"(?<!\w)(?:" + opciones + r")(?!\w)",
                  lambda m: reglas.get(m[0].lower(), m[0]), texto, flags=re.I)
