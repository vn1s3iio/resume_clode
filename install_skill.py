"""Install the bundled Codex skill for this user without touching sync tasks."""
from pathlib import Path
import datetime
import sys
import tempfile

HERE = Path(__file__).resolve().parent


def install(home):
    if sys.version_info < (3, 10):
        raise SystemExit("Python 3.10+ required")
    target = home / ".agents" / "skills" / "sync-folders"
    target.parent.mkdir(parents=True, exist_ok=True)
    if target.is_symlink() or (target.exists() and not target.is_dir()):
        raise SystemExit(f"Unexpected target: {target}")
    files = {name: (HERE / name).read_bytes() for name in (
        "sync_folders.py", "README.md", "Sync-Resume.ps1", "Watch-Resume.ps1", "tools/sync.sh"
    )}
    files["SKILL.md"] = (HERE / ".agents/skills/sync-folders/SKILL.md").read_bytes()
    compile(files["sync_folders.py"], "sync_folders.py", "exec")
    backup = None
    if target.exists():
        if all((target / k).is_file() and (target / k).read_bytes() == v for k, v in files.items()):
            print("Already installed:", target)
            return
        backups = home / ".agents" / "sync-folders-backups"
        backups.mkdir(exist_ok=True)
        backup = backups / datetime.datetime.now().strftime("%Y%m%d-%H%M%S-%f")
    with tempfile.TemporaryDirectory(dir=target.parent) as temp:
        stage = Path(temp) / "package"
        stage.mkdir()
        for name, data in files.items():
            (stage / name).parent.mkdir(parents=True, exist_ok=True)
            (stage / name).write_bytes(data)
        if backup:
            target.rename(backup)
            print("Previous version saved:", backup)
        try:
            stage.rename(target)
        except OSError:
            if backup:
                backup.rename(target)
            raise
    print("Installed:", target)
    print("Restart Codex and type $sync-folders")


if __name__ == "__main__":
    install(Path.home())
