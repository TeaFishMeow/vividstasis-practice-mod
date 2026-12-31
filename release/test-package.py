"""Check the player ZIP and run the Windows installer on disposable, synthetic data."""
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import zipfile
import zlib

HERE = Path(__file__).resolve().parent
REPO = HERE.parent
ZIP = HERE / "vividstasis-practice-mod-v1.2.0.zip"


def digest(data):
    return hashlib.sha256(data).hexdigest()


def check_zip(dest):
    assert ZIP.with_suffix(".zip.sha256").read_text().split() == [digest(ZIP.read_bytes()), ZIP.name]
    files = (HERE / "package-manifest.txt").read_text().splitlines()
    with zipfile.ZipFile(ZIP) as package:
        assert package.namelist() == files and len(set(files)) == len(files)
        for name in files:
            target = (REPO / name).resolve()
            assert target.is_relative_to(REPO) and (dest / name).resolve().is_relative_to(dest)
            assert target.suffix.lower() in {".ps1", ".cmd", ".delta", ".json", ".png", ".md", ".txt"} or name == "LICENSE"
            assert package.read(name) == target.read_bytes(), name
        package.extractall(dest)

    mod = dest / "PracticeMod"
    manifest = json.loads((mod / "version.json").read_text())
    for field in ("original", "practice", "legacy_practice", "delta", "ime_guard"):
        assert len(bytes.fromhex(manifest[field])) == 32
    assert manifest["legacy_practice"] == "85683b639fa009e7f349d17e8eed60ba6d9f10390ece8214f2689cf3a37c70b2"
    assert manifest["legacy_practice_hashes"] == [
        "85683b639fa009e7f349d17e8eed60ba6d9f10390ece8214f2689cf3a37c70b2",
        "2696b017d3a0dc2f762f929b36208d9048a676182c6dca6aa42c27957f043084",
        "f4c19265cac7304142de35f4fea8d4f685cec9870b14ab42060a27e19f332260",
    ]
    raw = (mod / "practice.delta").read_bytes()
    assert digest(raw) == manifest["delta"]
    assert digest((mod / "ime_guard.ps1").read_bytes()) == manifest["ime_guard"]
    assert sum(old + copy for old, _, copy in manifest["sections"]) == 2764969219
    assert len(zlib.decompress(raw)) == sum(new for _, new, _ in manifest["sections"])
    print("Verified ZIP, exact file list, payload hashes, manifest and v1.0.0 upgrade hash.", flush=True)


def exercise(package, game):
    # Deliberately vary block lengths, including a zero-length block. The
    # original and the old patched data are synthetic and never executable.
    mod = package / "PracticeMod"
    exe = game / "VIVIDSTASIS.exe"
    current = game / "data.win"
    backup = game / "data.win.original.bak"
    helper = game / "PracticeMod" / "ime_guard.ps1"
    receipt = helper.with_name(".vsp-ime-owner")
    archive = mod / "practice.delta"
    original = b"orig" + b"x" * (4 * 1024 * 1024 + 63) + b"tail"
    expected = b"replacement" + original[4:-4] + b"ok!"
    old = b"previous-v1.1"
    older = b"previous-v1.0"
    diff = bytes((b ^ a) for a, b in zip(b"orig".ljust(11, b"\0"), b"replacement"))
    diff += bytes(a ^ b for a, b in zip(b"tail", b"ok")) + b"!"
    delta = zlib.compress(diff)
    archive.write_bytes(delta)
    marker = b"# fixture only\n"
    (mod / "ime_guard.ps1").write_bytes(marker)
    (mod / "version.json").write_text(json.dumps(dict(
        version="fixture", original=digest(original), practice=digest(expected),
        legacy_practice=digest(old), legacy_practice_hashes=[digest(old), digest(older)],
        delta=digest(delta), ime_guard=digest(marker),
        sections=[[4, 11, len(original) - 8], [4, 2, 0], [0, 1, 0]]
    )))
    game.mkdir(parents=True)
    exe.write_bytes(b"test fixture")
    current.write_bytes(original)

    def snapshot():
        return {p.relative_to(game): digest(p.read_bytes()) for p in game.rglob("*") if p.is_file()}

    def run(mode, error=None):
        before = snapshot()
        proc = subprocess.run(
            ["powershell.exe", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File",
             str(package / "Install-VividStasisPracticeMod.ps1"), "-NoGui", "-GamePath", str(game), "-Mode", mode],
            cwd=package, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=90,
        )
        output = proc.stdout.decode("utf-8", "replace")
        if error:
            assert proc.returncode and error in " ".join(output.split()), output
        else:
            assert proc.returncode == 0, output
        if error or mode == "Verify":
            assert snapshot() == before, f"Unexpected file mutation in {mode}"
        assert not list(game.glob("*.tmp"))
        print(f"{mode} - {error or 'OK'}", flush=True)

    run("Verify")
    assert not backup.exists()
    archive.write_bytes(b"truncated")
    run("Install", "Patch checksum mismatch")
    archive.write_bytes(delta)
    current.write_bytes(b"unknown")
    run("Install", "Unknown data.win")
    run("Uninstall", "Unknown data.win")
    current.write_bytes(old)
    run("Install", "original backup is missing")
    backup.write_bytes(b"bad backup")
    run("Install", "failed verification")
    backup.unlink()
    current.write_bytes(original)
    helper.parent.mkdir()
    helper.write_bytes(b"user-owned script")
    run("Install", "different PracticeMod")
    helper.unlink()
    run("Install")
    assert current.read_bytes() == expected and backup.read_bytes() == original
    assert helper.read_bytes() == marker and receipt.is_file()
    run("Verify")
    stable = snapshot()
    run("Install")
    assert stable == snapshot()
    run("Uninstall")
    assert current.read_bytes() == original and not helper.exists() and not receipt.exists()
    current.write_bytes(old)
    helper.write_bytes(marker)
    run("Install")
    assert current.read_bytes() == expected and not receipt.exists()
    run("Uninstall")
    assert current.read_bytes() == original and helper.read_bytes() == marker
    current.write_bytes(older)
    run("Install")
    assert current.read_bytes() == expected
    run("Uninstall")
    assert current.read_bytes() == original
    helper.unlink()
    run("Install")
    helper.write_bytes(b"user edit")
    run("Verify", "missing or changed")
    run("Uninstall")
    assert current.read_bytes() == original and helper.read_bytes() == b"user edit"
    assert backup.read_bytes() == original
    print("Fresh install, update, repair guards, repeat install, restore and ownership checks passed.")


if __name__ == "__main__":
    with tempfile.TemporaryDirectory(prefix="vsp-package-") as work:
        root = Path(work).resolve()
        assert root.parent == Path(tempfile.gettempdir()).resolve()
        package = root / "package"
        check_zip(package)
        if os.name == "nt" and shutil.which("powershell.exe"):
            exercise(package, root / "Steam [QA] 测试" / "vividstasis")
        else:
            print("Windows PowerShell tests require a Windows runner.")
