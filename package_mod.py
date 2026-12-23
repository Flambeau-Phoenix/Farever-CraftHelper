"""Package a verified build using a local HLX plugins directory."""
from pathlib import Path
from hashlib import sha256
import sys
import zipfile

root = Path(__file__).resolve().parent
helpers = Path(sys.argv[1])
pins = {
    "sfimgui/sfimgui.hdll": "37e0cfd12dabfd4856ac94cede4680d6335203c27f245c60f2a0acf70cd8aa54",
    "sfcursor/sfcursor.hdll": "79cbebb146a4d9b495d76f30c22d9941ad821902142cd4f0e6913e482eab88be",
    "sfimgui/fonts/NotoSans-Regular.ttf": "34fcb1c5138655fe0f94b065dda8990bc6ef1c8a5e4746dbb77ec7ee15ad3462",
}
base = "hlx/mods/CraftHelper/"
files = {base + "crafthelper.hl": (root / "build/crafthelper.hl").read_bytes()}
notices = sorted((root / "licenses").glob("*.txt"))
if len(notices) != 8:
    raise ValueError("Check bundled notices")
files[base + "NOTICE.txt"] = b"\n\n".join(p.read_bytes() for p in [root / "NOTICE.md", *notices])
for rel, digest in pins.items():
    data = (helpers / rel).read_bytes()
    if sha256(data).hexdigest() != digest:
        raise ValueError("Unrecognized shared dependency " + rel)
    files["hlx/plugins/" + rel] = data
out = root / "dist"
# Keep the text fallback separate from the release with the approved item atlas.
if b"\x89PNG\r\n\x1a\n" not in files[base + "crafthelper.hl"]:
    out = out / "text-only"
out.mkdir(parents=True, exist_ok=True)
archive = out / "CraftHelper-v1.2.0.zip"
with zipfile.ZipFile(archive, "w") as bundle:
    for path, data in files.items():
        bundle.writestr(zipfile.ZipInfo(path), data, compress_type=zipfile.ZIP_DEFLATED)
with zipfile.ZipFile(archive) as bundle:
    if bundle.testzip() or set(bundle.namelist()) != set(files):
        raise ValueError("Archive verification failed")
    for path, expected in files.items():
        if bundle.read(path) != expected:
            raise ValueError(path)
checksum = sha256(archive.read_bytes()).hexdigest()
binary_hash = sha256(files[base + "crafthelper.hl"]).hexdigest()
(out / "SHA256SUMS.txt").write_text(
    f"{checksum}  {archive.name}\n{binary_hash}  crafthelper.hl\n", encoding="ascii")
# Publish the loose binary only after verifying the release archive.
(out / "crafthelper.hl").write_bytes(files[base + "crafthelper.hl"])
print(archive.name, checksum)
