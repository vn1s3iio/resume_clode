"""Windows folder uploads. Python 3.10+, Git for Windows."""
import argparse
import datetime
import fnmatch
import json
import os
from pathlib import Path
import re
import shutil
import stat
import subprocess
import sys
import tempfile

ROOT = Path(os.getenv("LOCALAPPDATA", Path.home())) / "FolderSync"
SKIP = ".git .ssh .aws .env .env.* *.pem *.key *.pfx *.p12 id_rsa id_ed25519 *.tmp ~$* desktop.ini thumbs.db .npmrc .netrc".split()


def save(path, value):
    with tempfile.NamedTemporaryFile(dir=ROOT, delete=False, mode="w", encoding="utf8") as f:
        json.dump(value, f, ensure_ascii=False, indent=2)
    os.replace(f.name, path)


def load(path):
    return json.loads(path.read_text(encoding="utf8"))


def schedule(value):
    match = re.fullmatch(r"(?:(MON|TUE|WED|THU|FRI|SAT|SUN)@)?([01]\d|2[0-3]):([0-5]\d)", value.upper())
    if match:
        day, hour, minute = match.groups()
        return (["WEEKLY", "/D", day] if day else ["DAILY"]) + ["/ST", hour + ":" + minute]
    if re.fullmatch(r"([1-9]|1\d|2[0-3])h", value):
        return ["HOURLY", "/MO", value[:-1], "/ST", "00:00"]
    raise ValueError("时间格式示例 20:00、SUN@18:00、2h")


def validate(c):
    if not re.fullmatch(r"[A-Za-z0-9-]+/[A-Za-z0-9_][A-Za-z0-9_.-]*", c["repo"]):
        raise ValueError("仓库格式 owner/repo")
    if not re.fullmatch(r"[\w.-]+(?:/[\w.-]+)*", c["dest"]) or any(
        p.lower() in (".", "..", ".git", ".github") for p in c["dest"].split("/")
    ):
        raise ValueError("请指定独立的仓库子目录")
    if c["branch"].startswith("-"):
        raise ValueError("无效分支")
    subprocess.run(["git", "check-ref-format", "refs/heads/" + c["branch"]], check=True)
    schedule(c["at"])
    src = Path(c["source"])
    if not src.is_dir() or src.parent == src or ROOT.resolve().is_relative_to(src):
        raise ValueError("源目录无效，不能使用磁盘根目录或包含任务配置的目录")


def files(src, patterns, folder=None):
    for p in (folder or src).iterdir():
        info = p.lstat()
        rel = p.relative_to(src).as_posix()
        if (stat.S_ISLNK(info.st_mode) or getattr(info, "st_file_attributes", 0) & 0x406
                or any(fnmatch.fnmatchcase(s.lower(), pat.lower())
                       for pat in patterns for s in (rel, p.name))):
            continue
        if stat.S_ISDIR(info.st_mode):
            yield from files(src, patterns, p)
        elif stat.S_ISREG(info.st_mode):
            if info.st_size > 100 * 1024**2:
                raise ValueError(f"超过 100 MiB，需排除 {rel}")
            yield rel, p


def sync(c, preview=False):
    validate(c)
    name = c["name"]
    state = ROOT / (name + ".state")
    previous = load(state) if state.exists() else {}
    url = "https://github.com/" + c["repo"] + ".git"
    ref = "refs/heads/" + c["branch"]
    with tempfile.TemporaryDirectory() as tmp:
        def git(*args, data=None):
            return subprocess.run(["git", *args], cwd=tmp, input=data,
                                  stdout=subprocess.PIPE, check=True).stdout

        git("init", "-q")
        if git("ls-remote", "--heads", url, ref):
            git("fetch", "-q", "--depth=1", url, ref)
            git("update-ref", "HEAD", "FETCH_HEAD")
            git("read-tree", "HEAD")
        elif git("ls-remote", "--heads", url):
            raise ValueError("请指定已有分支，或使用空仓库")
        # Work only with the index. Never check out or execute destination files.
        current = {}
        for row in git("ls-files", "-s", "-z").split(b"\0"):
            if row:
                meta, path = row.split(b"\t", 1)
                current[path.decode()] = meta.split()[1].decode()
        new = {}
        records = []
        for rel, p in files(Path(c["source"]), SKIP + c["exclude"]):
            path = c["dest"] + "/" + rel
            oid = git("hash-object", "-w", "--no-filters", "--", str(p)).decode().strip()
            new[path] = oid
            if preview:
                print(path)
            if current.get(path) != oid:
                records.append(f"100644 {oid}\t{path}")
        if not new:
            raise ValueError("没有可上传文件，已停止")
        if c["delete"]:
            for path in previous.keys() - new.keys():
                if path.startswith(c["dest"] + "/") and path in current:
                    if current[path] != previous[path]:
                        raise ValueError("远端已修改，停止删除 " + path)
                    records.append("0 " + "0"*40 + "\t" + path)
        if records:
            git("update-index", "-z", "--index-info", data=("\0".join(records)+"\0").encode())
        if preview:
            print(url, ref, c["at"], "同步删除", c["delete"])
            print("将持续上传新增及修改文件，包括 .gitignore 忽略的文件。请核实仓库可见性和文件清单。")
            if input("输入 YES 确认上传并创建任务 > ") != "YES":
                raise ValueError("已取消")
        if records:
            git("-c", "user.name=FolderSync", "-c", "user.email=foldersync@users.noreply.github.com",
                "commit", "-qm", "Sync " + c["dest"])
            git("push", url, "HEAD:" + ref)
        save(state, new)
        return f"{len(new)} files, {len(records)} changes"


def run(c, preview=False):
    log = ROOT / (c["name"] + ".log")
    try:
        result = sync(c, preview)
    except Exception as exc:
        result = "FAILED " + str(exc)
        raise
    finally:
        with log.open("a", encoding="utf8") as f:
            print(datetime.datetime.now().isoformat(), result, file=f)
    print(c["name"], result)


def task(c, action):
    name = "FolderSync-" + c["name"]
    if action == "install":
        installed = ROOT / (c["name"] + ".py")
        if Path(__file__).resolve() != installed:
            shutil.copyfile(__file__, installed)
        command = subprocess.list2cmdline([sys.executable, str(installed), "auto", c["name"]])
        args = ["/Create", "/TN", name, "/TR", command, "/IT", "/SC", *schedule(c["at"]), "/F"]
    else:
        args = ["/Change", "/TN", name, "/DISABLE" if action == "pause" else "/ENABLE"]
    subprocess.run(["schtasks.exe", *args], check=True)


def main():
    parser = argparse.ArgumentParser()
    cmds = parser.add_subparsers(dest="action", required=True)
    for op in ("list", "all", "add", "time", "pause", "resume", "run", "auto", "status"):
        cmd = cmds.add_parser(op)
        if op not in ("list", "all"):
            cmd.add_argument("name")
        if op == "add":
            cmd.add_argument("source")
            cmd.add_argument("repo")
            cmd.add_argument("--branch", default="main")
            cmd.add_argument("--dest")
            cmd.add_argument("--exclude", action="append", default=[])
            cmd.add_argument("--delete", action="store_true")
        if op in ("add", "time"):
            cmd.add_argument("at")
    a = parser.parse_args()
    ROOT.mkdir(parents=True, exist_ok=True)
    if a.action == "auto":
        os.environ.update(GIT_TERMINAL_PROMPT="0", GCM_INTERACTIVE="never")
    if a.action in ("list", "all"):
        failed = False
        for path in sorted(ROOT.glob("*.json")):
            try:
                c = load(path)
                if a.action == "list":
                    print(c["name"], c["source"], c["repo"], c["branch"], c["dest"], c["at"],
                          "paused" if c["paused"] else "enabled")
                elif not c["paused"]:
                    run(c)
            except Exception as exc:
                print(path.stem, exc, file=sys.stderr)
                failed = True
        return int(failed)
    if not re.fullmatch("[a-z][a-z0-9_-]{0,39}", a.name) or Path(a.name).is_reserved():
        raise ValueError("任务名请用小写英文字母开头，可含数字、短横线和下划线")
    path = ROOT / (a.name + ".json")
    if a.action == "add":
        if path.exists():
            raise ValueError("任务名已存在")
        c = vars(a).copy()
        del c["action"]
        c.update(source=str(Path(a.source).resolve(strict=True)), dest=a.dest or a.name, paused=True)
        for other in ROOT.glob("*.json"):
            old = load(other)
            if old["repo"].lower() == c["repo"].lower() and old["branch"] == c["branch"]:
                x, y = old["dest"].lower()+"/", c["dest"].lower()+"/"
                if x.startswith(y) or y.startswith(x):
                    raise ValueError("目标目录与已有任务重叠")
        run(c, True)
        save(path, c)
        task(c, "install")
        c["paused"] = False
    else:
        c = load(path)
        if a.action == "status":
            log = ROOT / (a.name + ".log")
            if log.exists():
                print(*log.read_text(encoding="utf8").splitlines()[-5:], sep="\n")
            return subprocess.call(["schtasks.exe", "/Query", "/TN", "FolderSync-"+a.name, "/V", "/FO", "LIST"])
        if a.action in ("run", "auto"):
            if a.action == "run" or not c["paused"]:
                run(c)
            return
        if a.action == "time":
            c["at"] = a.at
            task(c, "install")
            if c["paused"]:
                task(c, "pause")
        else:
            task(c, a.action)
            c["paused"] = a.action == "pause"
    save(path, c)


if __name__ == "__main__":
    sys.exit(main())
