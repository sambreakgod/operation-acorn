"""Build the single-threaded Oakwood phone playtest with Godot 4.7.2."""
import gzip
import hashlib
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
OUTPUT = ROOT / "build" / "web"


def godot(*args):
    subprocess.run([os.environ.get("GODOT", "godot"), "--headless", *args],
                   cwd=ROOT, check=True)


def build():
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    (OUTPUT.parent / ".gdignore").touch()
    godot("--import")
    with tempfile.TemporaryDirectory() as tmp:
        folder = Path(tmp)
        index = folder / "index.html"
        godot("--export-release", "Web", str(index))
        html = index.read_text(encoding="utf-8")
        wasm = folder / "index.wasm"
        pack = folder / "index.pck"
        name = "oakwood-" + hashlib.sha256(pack.read_bytes()).hexdigest()[:12] + ".pck"
        pack.rename(folder / name)
        loader = (HERE / "mobile.html").read_text(encoding="utf-8")
        loader += "<script>\n" + (HERE / "touch.js").read_text(encoding="utf-8") + "</script>\n"
        loader = loader.replace("WASM_BYTES", str(wasm.stat().st_size))
        with wasm.open("rb") as src, gzip.open(folder / "engine.bin", "wb", 6) as dst:
            shutil.copyfileobj(src, dst)
        wasm.unlink()
        patches = {
            '<script src="index.js">': loader + '<script src="index.js">',
            'const GODOT_CONFIG = {': 'const GODOT_CONFIG = {"mainPack":"' + name + '",',
            '"index.pck"': '"' + name + '"',
            'const engine = new Engine': 'if(navigator.maxTouchPoints>0) GODOT_CONFIG.args.push("--touch");\nconst engine = new Engine',
            'touch-action: none;': 'touch-action: none; overscroll-behavior: none; -webkit-user-select: none; -webkit-touch-callout: none;',
        }
        for old, new in patches.items():
            if html.count(old) != 1:
                raise RuntimeError(f"Unexpected Godot HTML template at {old!r}")
            html = html.replace(old, new)
        index.write_text(html, encoding="utf-8")
        for notice in HERE.glob("Godot-*.txt"):
            shutil.copy2(notice, folder)
        OUTPUT.mkdir(parents=True, exist_ok=True)
        for previous in OUTPUT.glob("oakwood-*.pck"):
            previous.unlink()
        shutil.copytree(folder, OUTPUT, dirs_exist_ok=True)
        print(f"Playtest built in {OUTPUT}")


if __name__ == "__main__":
    build()
