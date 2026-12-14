"""Two distinct Godot processes, one controlled by each side of the protocol."""
import pathlib
import subprocess
import sys
import tempfile
import time

with tempfile.TemporaryDirectory() as folder:
    procs = []
    failed = False
    for role in ("host", "guest"):
        with open(pathlib.Path(folder) / role, "wb") as stream:
            args = [sys.argv[1], "--headless", "--script", "tests/lan_play.gd", "--", role]
            if role == "host" and len(sys.argv) > 2:
                args = [sys.argv[1], "--display-driver", "x11", "--audio-driver", "Dummy", "--script", "tests/lan_play.gd", "--", role, sys.argv[2]]
            procs.append((role, subprocess.Popen(args, stdout=stream, stderr=subprocess.STDOUT)))
        time.sleep(.55)
    for role, proc in procs:
        try:
            proc.wait(timeout=68)
        except subprocess.TimeoutExpired:
            proc.kill()
            proc.wait()
        log = (pathlib.Path(folder) / role).read_text(encoding="utf-8", errors="replace")
        print(role, log[:4800])
        failed |= proc.returncode != 0 or "FAIL " in log or "SCRIPT ERROR:" in log or ("ERROR:" in log and len(sys.argv) == 2) or "PASS Partida individual intacta" not in log
    sys.exit(int(failed))
