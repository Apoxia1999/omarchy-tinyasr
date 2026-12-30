"""Run against the output of build.sh, with no microphone or desktop changes."""
from pathlib import Path
import tempfile, time, sys, socket, subprocess
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from configure import configure

build=Path(sys.argv[1]).resolve()
with tempfile.TemporaryDirectory() as d:
    home=Path(d)
    bindings=home/".config/hypr/bindings.lua"
    bindings.parent.mkdir(parents=True)
    bindings.write_text("-- Test\n")
    keys=[{"key":"F10","modmask":0,"description":"Reserved"}]
    configure(home,build,keys)
    app=home/".local/share/omarchy-tinyasr"
    assert "F10" not in bindings.read_text()
    assert "SUPER + ALT + R" in bindings.read_text()
    vocab=app/"vocabulario.txt"
    vocab.write_text("test => prueba\n")
    configure(home,build,keys)
    assert bindings.read_text().count("o.bind(")==1
    assert vocab.read_text()=="test => prueba\n"
    sys.path.insert(0,str(app))
    from vocabulario import corregir
    assert corregir("Test, tests")=="prueba, tests"
    address=str(home/"test.sock")
    engine=subprocess.Popen(["./dictado",address,"4"],cwd=app/"local")
    try:
        for i in range(100):
            if Path(address).exists(): break
            time.sleep(.025)
        with socket.socket(socket.AF_UNIX) as s:
            s.settimeout(8)
            s.connect(address)
            s.sendall(bytes(128000))
            assert s.recv(1)==bytes(1)
            s.shutdown(socket.SHUT_WR)
            assert s.recv(1)==b""
    finally:
        engine.terminate()
        engine.wait()
    configure(home)
    assert bindings.read_text()=="-- Test\n"
    assert not (app/"dictar").exists()
    assert next(home.glob("tinyasr-vocabulario-*.txt")).read_text()=="test => prueba\n"
    print("OK")
