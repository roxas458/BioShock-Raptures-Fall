"""Exercise the local rescue utility on a separate, disposable Git project."""
from pathlib import Path
import hashlib
import json
import subprocess
import sys
import tempfile
import zipfile

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tooling"))
from preserve_workspace import snapshot


with tempfile.TemporaryDirectory() as work:
    parent = Path(work)
    root = parent / "game"
    root.mkdir()

    def git(*args):
        return subprocess.check_output(["git", "-C", str(root), *args])

    git("init", "--quiet")
    (root / ".gitignore").write_text(".godot/\n")
    (root / "project.godot").write_bytes(b"config_version=5\n")
    (root / "retired.gd").write_bytes(b"# old\n")
    (root / "equipment.gd").write_bytes(b"# old\n")
    git("add", ".")
    git("-c", "user.name=Fixture", "-c", "user.email=fixture@example.invalid",
        "commit", "-qm", "Fixture")
    (root / "retired.gd").unlink()
    (root / "equipment.gd").write_bytes(b"# staged\n")
    git("add", "equipment.gd")
    script = "# Точная копия\r\n".encode()
    (root / "equipment.gd").write_bytes(script)
    (root / ".godot").mkdir()
    (root / ".godot/cache").write_bytes(b"derived")
    sound = bytes(range(256)) * 4101
    (root / "новый звук.ogg").write_bytes(sound)
    before = git("status", "--porcelain=v1", "-z")
    index = git("write-tree")
    target = parent / "saved.zip"
    report = snapshot(root, target)
    assert report["deleted"] == ["retired.gd"]
    assert report["commit"] == git("rev-parse", "HEAD").decode().strip()
    assert report["files"]["новый звук.ogg"] == hashlib.sha256(sound).hexdigest()
    with zipfile.ZipFile(target) as saved:
        assert saved.read("project/новый звук.ogg") == sound
        assert saved.read("project/equipment.gd") == script
        assert json.loads(saved.read("manifest.json")) == report
        assert "project/.godot/cache" not in saved.namelist()
    for bad_path, failure in [(target, FileExistsError), (root / "copy.zip", ValueError)]:
        try:
            snapshot(root, bad_path)
        except failure:
            pass
        else:
            raise AssertionError("Unsafe output location accepted")
    assert before == git("status", "--porcelain=v1", "-z")
    assert index == git("write-tree")
    print("PASS Verified uncommitted script, new Unicode binary, deletion, unchanged index and no overwrite")
