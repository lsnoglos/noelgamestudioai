"""Build a separate debug template for the standalone ARM64 UCI process."""
import hashlib
import tarfile
import zipfile
import shutil

URL = "https://github.com/official-stockfish/Stockfish/releases/download/sf_18/stockfish-android-armv8.tar"
SHA = "e2eca54b0e3189ec7de338133c2b34fa8f5cdec3d2473519b414a5cb6815e768"


def prepare(folder, archive):
    with archive.open("rb") as src:
        if hashlib.file_digest(src, "sha256").hexdigest() != SHA:
            raise ValueError("Stockfish inválido")
    dest = folder / "android_chess.apk"
    shutil.copyfile(folder / "android_debug.apk", dest)
    with tarfile.open(archive) as tar, zipfile.ZipFile(dest, "a", zipfile.ZIP_DEFLATED) as apk:
        for name, target in [
            ("stockfish-android-armv8", "lib/arm64-v8a/libstockfish.so"),
            ("Copying.txt", "assets/stockfish/Copying.txt"),
            ("AUTHORS", "assets/stockfish/AUTHORS.txt"),
        ]:
            with tar.extractfile("stockfish/" + name) as src, apk.open(target, "w") as out:
                shutil.copyfileobj(src, out)
        apk.writestr("assets/stockfish/source.txt", "Stockfish 18 GPLv3 https://github.com/official-stockfish/Stockfish/tree/sf_18\n" + URL)


if __name__ == "__main__":
    import sys
    with zipfile.ZipFile(sys.argv[1]) as apk:
        data = apk.read("lib/arm64-v8a/libstockfish.so")
        if hashlib.sha256(data).hexdigest() != "cc3b3b74466b6d85cdc0f8cfdad4111c6a44bd0698f4eab96fea7b359a54d3d4":
            raise SystemExit("Stockfish ARM64 alterado")
        for name in ("Copying.txt", "AUTHORS.txt", "source.txt"):
            if not apk.read("assets/stockfish/" + name):
                raise SystemExit(name)
        print("PASS Stockfish ARM64 y licencia en APK")
