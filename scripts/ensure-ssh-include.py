from glob import translate
import os
from pathlib import Path
import re
import shlex
import stat
import sys
from tempfile import NamedTemporaryFile


def read_config(path: Path) -> bytes | None:
    try:
        if not stat.S_ISREG(path.lstat().st_mode):
            raise SystemExit(f"Refusing to rewrite non-regular SSH config: {path}")
        return path.read_bytes()
    except FileNotFoundError:
        return None


def ensure_include(path: Path, drop_in: str) -> None:
    before = read_config(path)
    text = os.fsdecode(before or b"")
    newline = "\r\n" if "\r\n" in text else "\n"
    lines = text.splitlines(keepends=True)
    target = str(path.parent / drop_in)

    index = len(lines)
    for i, line in enumerate(lines):
        keyword, *args = re.split(r"[ \t=]+", line.strip(), maxsplit=1)
        if keyword.lower() in {"host", "match"}:
            index = i
            break
        if keyword.lower() == "include" and args:
            for name in shlex.split(args[0], comments=True):
                pattern = path.parent.parent / name[2:] if name.startswith("~/") else path.parent / name
                if re.fullmatch(translate(str(pattern)), target):
                    return

    prefix = "".join(lines[:index])
    if prefix and not prefix.endswith("\n"):
        prefix += newline
    updated = prefix + f"Include {drop_in}{newline}" + "".join(lines[index:])

    path.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    with NamedTemporaryFile(dir=path.parent, delete=False) as out:
        temp = Path(out.name)
        try:
            out.write(os.fsencode(updated))
            out.close()
            if read_config(path) != before:
                raise SystemExit(f"SSH config changed during activation: {path}")
            temp.replace(path)
        finally:
            temp.unlink(missing_ok=True)


if __name__ == "__main__":
    ensure_include(Path(sys.argv[1]), sys.argv[2])
