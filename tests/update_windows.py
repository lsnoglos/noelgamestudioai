"""Offline transaction tests using the same PowerShell installer shipped to Windows."""
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "scripts"))
from update_bundle import write_updates, digest

SOURCE = Path(__file__).resolve().parents[1] / "scripts" / "NoelUpdate.ps1"


def write(root, rel, data):
    p = root / rel
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_bytes(data)


def run(root, *args, success=True, expected_error=None):
    # Reproduce module discovery problems caused by a foreign host environment.
    env = dict(os.environ)
    env["PSModulePath"] = str(root / "unavailable modules")
    p = subprocess.run(["powershell.exe", "-NoProfile", "-ExecutionPolicy", "Bypass",
                        "-File", str(root / "NoelUpdate.ps1"), "-NoRestart", *args],
                       capture_output=True, text=True, errors="replace", timeout=100, env=env)
    print(p.stdout, p.stderr)
    assert (p.returncode == 0) == success, p.returncode
    if expected_error:
        assert expected_error in p.stdout + p.stderr, (p.stdout, p.stderr)


def tag(root):
    return json.loads((root / "version.json").read_text(encoding="utf-8-sig"))["tag"]


def sums(bundle):
    p = bundle / "NoelStudio-Update.json"
    (bundle / "SHA256SUMS.txt").write_text(digest(p) + "  " + p.name + "\n")


def main():
    with tempfile.TemporaryDirectory(prefix="Noel Studio QA ") as temp:
        folder = Path(temp)
        root = folder / "Installed app"
        source = folder / "New portable"
        bundle = folder / "Release files"
        bundle.mkdir()
        for dest in (root, source):
            write(dest, "NoelGameStudioAI.exe", b"same executable")
            write(dest, "NoelGameStudioAI.pck", b"old core" if dest == root else b"new core")
            write(dest, "NoelUpdate.ps1", SOURCE.read_bytes())
            write(dest, "tools/llama/llama-server.exe", b"same llama")
        write(root, "version.json", b'{"schema":1,"tag":"v0.2.0-alpha.1"}')
        protected = {"tools/lab/venv/model.bin": b"lab", "tools/blender/blender.exe": b"blender",
                     "My project.nls": b"project", "models/qwen.gguf": b"model"}
        for name, data in protected.items():
            write(root, name, data)
        write_updates(source, bundle, "v0.2.0-alpha.3")
        sums(bundle)
        # A missing tools asset must not matter when the installed hashes match.
        (bundle / "NoelStudio-tools.zip").unlink()
        run(root, "-Tag", "v0.2.0-alpha.3", "-LocalBundle", str(bundle))
        assert tag(root).endswith(".3")
        assert (root / "NoelGameStudioAI.pck").read_bytes() == b"new core"
        assert all((root / n).read_bytes() == v for n, v in protected.items())
        print("PASS skipped unchanged tools, upgraded from older version, preserved user files")
        run(root, "-Rollback")
        assert tag(root).endswith(".1")
        assert (root / "NoelGameStudioAI.pck").read_bytes() == b"old core"
        print("PASS rollback of multiple individual files")
        # Corruption must be rejected before any installed files are modified.
        p = bundle / "NoelStudio-core.zip"
        original = p.read_bytes()
        p.write_bytes(original + b"corruption")
        run(root, "-Tag", "v0.2.0-alpha.3", "-LocalBundle", str(bundle), success=False, expected_error="Update ZIP checksum mismatch")
        assert tag(root).endswith(".1") and (root / "NoelGameStudioAI.pck").read_bytes() == b"old core"
        p.write_bytes(original)
        # A manifest with a path outside the allowlist must be rejected even if hashed.
        manifest = bundle / "NoelStudio-Update.json"
        initial = manifest.read_bytes()
        doc = json.loads(initial)
        doc["groups"][0]["files"][0]["path"] = "../outside.txt"
        manifest.write_text(json.dumps(doc))
        sums(bundle)
        run(root, "-Tag", "v0.2.0-alpha.3", "-LocalBundle", str(bundle), success=False, expected_error="Invalid path: ../outside.txt")
        assert not (folder / "outside.txt").exists() and tag(root).endswith(".1")
        manifest.write_bytes(initial)
        sums(bundle)
        # A changed dependency is updated as a group, but extra installed tools stay.
        write(source, "tools/llama/llama-server.exe", b"new llama")
        write(source, "tools/llama/new.dll", b"new dependency")
        write_updates(source, bundle, "v0.2.0-alpha.4")
        sums(bundle)
        run(root, "-Tag", "v0.2.0-alpha.4", "-LocalBundle", str(bundle))
        assert tag(root).endswith(".4") and (root / "tools/llama/llama-server.exe").read_bytes() == b"new llama"
        assert all((root / n).read_bytes() == v for n, v in protected.items())
        run(root, "-Rollback")
        assert tag(root).endswith(".1") and (root / "tools/llama/llama-server.exe").read_bytes() == b"same llama"
        assert not (root / "tools/llama/new.dll").exists(), "Rollback must remove only the newly installed dependency"
        assert all((root / n).read_bytes() == v for n, v in protected.items())
        print("PASS corrupt bundle refused, traversal refused, changed tools upgraded and restored")
        # Same files, higher version: exercise a single backup record and zero ZIP downloads.
        write(source, "NoelGameStudioAI.pck", b"old core")
        write(source, "tools/llama/llama-server.exe", b"same llama")
        (source / "tools/llama/new.dll").unlink()
        write_updates(source, bundle, "v0.2.0-alpha.5")
        sums(bundle)
        (bundle / "NoelStudio-core.zip").unlink()
        (bundle / "NoelStudio-tools.zip").unlink()
        run(root, "-Tag", "v0.2.0-alpha.5", "-LocalBundle", str(bundle))
        assert tag(root).endswith(".5")
        run(root, "-Rollback")
        assert tag(root).endswith(".1")
        assert all((root / n).read_bytes() == v for n, v in protected.items())
        print("PASS single-record rollback and zero ZIP downloads")


if __name__ == "__main__":
    main()
