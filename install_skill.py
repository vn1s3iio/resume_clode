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
    guide = (HERE / ".agents/skills/sync-folders/SKILL.md").read_text(encoding="utf8")
    start = guide.index("2. 打开 PowerShell")
    end = guide.index("4. 将示例", start)
    guide = (guide[:start] + '2. 在 Windows PowerShell 中进入全局安装目录。\n\n'
             '```powershell\nSet-Location "$HOME/.agents/skills/sync-folders"\n'
             'py -3 .\\sync_folders.py list\n```\n\n3. ' + guide[end+3:])
    guide = guide.replace("5. 检查仓库", "4. 检查仓库").replace("../../../README.md", "README.md")
    guide = guide.replace("使用仓库根目录的", "使用此 SKILL.md 同目录下的绝对路径调用")
    files = {"SKILL.md": guide.encode(), "sync_folders.py": (HERE / "sync_folders.py").read_bytes(),
             "README.md": (HERE / "README.md").read_bytes()}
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
