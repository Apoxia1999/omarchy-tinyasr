"""Install user files only. System services are handled by the shell wrappers."""
import json
import os
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent
START = "-- BEGIN apoxia.tinyasr"
END = "-- END apoxia.tinyasr"

def configure(home, build=None, keys=()):
    app = home / ".local/share/omarchy-tinyasr"
    service = home / ".config/systemd/user/tinyasr-dictado.service"
    addon = home / ".local/share/fcitx5/addon/tinyasr.conf"
    bindings = home / ".config/hypr/bindings.lua"
    marker = app / ".installed"
    if not marker.is_file() and (not build or service.exists() or addon.exists() or (app.exists() and any(app.iterdir()))):
        raise SystemExit("Instalación ajena o ausente. No se sobrescribirá nada.")
    original = bindings.read_text()
    clean = original
    if START in original or END in original:
        if original.count(START)!=1 or original.count(END)!=1 or original.index(END)<original.index(START):
            raise SystemExit("Revisa los marcadores de TinyASR en bindings.lua")
        before, after = original.split(START)
        clean = before + after.split(END)[1].removeprefix("\n")
    updated = clean
    if build:
        if not marker.exists() and "tinyasr" in original.lower():
            raise SystemExit("Ya hay un atajo para TinyASR. Revisa bindings.lua.")
        lines = []
        for combo, name, mask in [("F10","F10",0),("SUPER + ALT + R","R",72)]:
            if any((str(k.get("key","")).upper()==name or (name=="F10" and k.get("keycode")==76))
                   and (k.get("modmask")==mask or k.get("catch_all"))
                   and not str(k.get("description","")).startswith("TinyASR · ") for k in keys):
                print("Se conserva el atajo existente",combo)
                continue
            lines.append(f'o.bind("{combo}", "TinyASR · Dictado", "{app}/dictar")')
        if lines:
            updated = clean.rstrip("\n")+"\n"+START+"\n"+"\n".join(lines)+"\n"+END+"\n"
        app.mkdir(mode=0o700,parents=True,exist_ok=True)
        service.parent.mkdir(parents=True,exist_ok=True)
        for f in build.iterdir():
            if f.is_dir():
                shutil.copytree(f, app/f.name, dirs_exist_ok=True)
            else:
                shutil.copy2(f, app/f.name)
        if not (app/"vocabulario.txt").exists():
            shutil.copyfile(app/"vocabulario.ejemplo.txt",app/"vocabulario.txt")
        (app/"dictation.state").write_text("idle")
        shutil.copyfile(ROOT/service.name,service)
        if (build/"libtinyasr.so").exists():
            addon.parent.mkdir(parents=True,exist_ok=True)
            addon.write_text((ROOT/"fcitx/tinyasr.conf").read_text().replace("@APP@",str(app)))
        marker.write_text("apoxia.tinyasr\n")
    else:
        if (app/"vocabulario.txt").exists():
            import tempfile
            with tempfile.NamedTemporaryFile(dir=home,prefix="tinyasr-vocabulario-",suffix=".txt",delete=False) as save:
                save.write((app/"vocabulario.txt").read_bytes())
                print("Diccionario guardado en",save.name)
        service.unlink(missing_ok=True)
        if addon.exists() and str(app) in addon.read_text():
            addon.unlink()
        for f in [*(ROOT/"app").iterdir(),Path("libtinyasr.so"),Path("vocabulario.txt"),Path("dictation.state"),marker]:
            (app/f.name).unlink(missing_ok=True)
        for f in ["dictado","transcribe","silero_vad.onnx","tinypar.tpar","en-es-it-pt.tzf"]:
            (app/"local"/f).unlink(missing_ok=True)
        for d in [app/"local",app]:
            if d.is_dir() and not any(d.iterdir()):
                d.rmdir()
    if updated != original:
        backup = bindings.with_suffix(".lua.before-tinyasr")
        if not backup.exists():
            shutil.copy2(bindings,backup)
        bindings.write_text(updated)

if __name__ == "__main__":
    if sys.argv[1:] == ["--remove"]:
        configure(Path.home())
    else:
        configure(Path.home(),Path(sys.argv[1]),json.load(sys.stdin))
