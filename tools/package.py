"""Build a dependency-free, portable source-and-browser release archive."""
import json
import hashlib
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED

root = Path(__file__).resolve().parent.parent
version = json.loads((root / "package.json").read_text())["version"]
destination = root / "releases"
destination.mkdir(exist_ok=True)
archive = destination / f"LUCA-A-Living-Universe-{version}.zip"
with ZipFile(archive, "w", ZIP_DEFLATED) as bundle:
    for folder in ("web", "native", "tools", "tests", "docs"):
        for path in sorted((root / folder).rglob("*")):
            if path.is_file() and "__pycache__" not in path.parts and ".godot" not in path.parts:
                bundle.write(path, "LUCA-A-Living-Universe/" + path.relative_to(root).as_posix())
    for name in ("README.md", "package.json"):
        bundle.write(root / name, "LUCA-A-Living-Universe/" + name)
with ZipFile(archive) as bundle:
    assert bundle.testzip() is None
archive.with_suffix('.zip.sha256').write_text(hashlib.sha256(archive.read_bytes()).hexdigest()+'  '+archive.name+'\n')
print(archive)
