"""Writes dist/manifest.json, which the updater reads to check and install a release."""
import hashlib
import json
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DIST = ROOT / "dist"

version = subprocess.run(["bash", "ci/version.sh"], cwd=ROOT, check=True, capture_output=True, text=True).stdout.strip()
sources = list((ROOT / "addons/amxmodx/scripting").glob("*.sma"))
if not sources:
    print("Nothing to describe: this is not a plugin")
    raise SystemExit
(source,) = sources
name = source.stem

files = []
for path, origin in {
    f"plugins/{name}.amxx": ROOT / f"build/plugins/{name}.amxx",
    f"data/lang/{name}.txt": ROOT / f"addons/amxmodx/data/lang/{name}.txt",
}.items():
    if origin.exists():
        data = origin.read_bytes()
        (DIST / origin.name).write_bytes(data)
        files.append({"path": path, "asset": origin.name, "size": len(data), "sha256": hashlib.sha256(data).hexdigest()})

manifest = {"schema": 1, "plugin": name, "version": version, "files": files}
(DIST / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", "utf-8")
print(json.dumps(manifest, indent=2))
