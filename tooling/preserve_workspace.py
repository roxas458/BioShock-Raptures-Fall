#!/usr/bin/env python3
"""Make a local, verified copy of a Godot working tree, without writing to Git.

The snapshot includes tracked files and new, non-ignored files (including binary
assets). Missing tracked paths are recorded as deletions. The archive is local.
Check the manifest before sharing it. This cannot access a detached disk.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import stat
import subprocess
import tempfile
import zipfile


def snapshot(project, target):
    root, target = project.resolve(), target.resolve()
    if target == root or root in target.parents:
        raise ValueError("Choose a destination outside the project.")
    if not (root / "project.godot").is_file() or not (root / ".git").exists():
        raise ValueError("Expected the Git root of a Godot project.")
    if target.exists():
        raise FileExistsError(target)

    def git(*args):
        return subprocess.check_output(
            ["git", "--no-optional-locks", "-C", str(root), *args])

    def inventory():
        files = git("ls-files", "-z", "--cached", "--others", "--exclude-standard")
        removed = git("diff", "--no-renames", "--name-only", "-z", "--diff-filter=D", "HEAD")
        return (git("rev-parse", "HEAD").decode().strip(),
                sorted({os.fsdecode(name) for name in files.split(b"\0") if name}),
                sorted({os.fsdecode(name) for name in removed.split(b"\0") if name}))

    def fingerprint(path):
        return (path.st_size, path.st_mtime_ns, path.st_ino)

    before = inventory()
    head, files, missing = before
    manifest = {"commit": head, "deleted": missing, "files": {}}
    timestamps = {}
    with tempfile.TemporaryDirectory(dir=target.parent) as stage:
        archive = Path(stage) / "snapshot.zip"
        with zipfile.ZipFile(archive, "x", allowZip64=True) as out:
            for name in files:
                source = root / name
                if name in missing and not source.exists():
                    continue
                metadata = source.lstat()
                if not stat.S_ISREG(metadata.st_mode) or root not in source.resolve().parents:
                    raise ValueError(f"Unexpected link or non-file: {name}")
                timestamps[name] = fingerprint(metadata)
                entry = "project/" + name
                digest = hashlib.sha256()
                with source.open("rb") as src, out.open(entry, "w", force_zip64=True) as dst:
                    for part in iter(lambda: src.read(1024 * 1024), b""):
                        digest.update(part)
                        dst.write(part)
                manifest["files"][name] = digest.hexdigest()
            out.writestr("manifest.json", json.dumps(manifest, indent=2, ensure_ascii=False))
        with zipfile.ZipFile(archive) as check:
            for name, expected in manifest["files"].items():
                with check.open("project/" + name) as src:
                    digest = hashlib.sha256()
                    for part in iter(lambda: src.read(1024 * 1024), b""):
                        digest.update(part)
                if digest.hexdigest() != expected:
                    raise ValueError(f"Verification failed: {name}")
        if inventory() != before or any(
                fingerprint((root / n).stat()) != t for n, t in timestamps.items()):
            raise RuntimeError("The working tree changed during the copy. Run again.")
        # Publish only a complete archive. A concurrent file is never replaced.
        archive.chmod(0o600)
        os.link(archive, target)
    return manifest


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("project", type=Path)
    cli.add_argument("target", type=Path)
    args = cli.parse_args()
    saved = snapshot(args.project, args.target)
    print("Verified", len(saved["files"]), "files from", saved["commit"], "at", args.target)
