from pathlib import Path
import stat
import subprocess
import sys

import pytest


SCRIPT = Path(__file__).resolve().parents[1] / "scripts/ensure-ssh-include.py"
INCLUDE = "Include config.d/50-nix.conf\n"


def activate(config: Path, check: bool = True) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        [sys.executable, str(SCRIPT), str(config), "config.d/50-nix.conf"],
        check=check,
        capture_output=True,
        text=True,
    )


def test_fresh_config_is_writable_and_second_run_does_not_touch_it(tmp_path):
    config = tmp_path / ".ssh/config"
    activate(config)
    assert config.read_text() == INCLUDE
    assert stat.S_IMODE(config.stat().st_mode) == 0o600
    original = config.stat().st_ino
    activate(config)
    assert config.stat().st_ino == original


def test_preserve_orbstack_and_insert_before_scoped_includes(tmp_path):
    config = tmp_path / "config"
    orbstack = "Include ~/.orbstack/ssh/config\n"
    hosts = "Host hydrogen\n  Include config.d/*.conf\n  ForwardAgent yes"
    config.write_text(orbstack + hosts)
    activate(config)
    assert config.read_text() == orbstack + INCLUDE + hosts


@pytest.mark.parametrize(
    ("pattern", "expected_insert"),
    [("config.d/*", ""), ('"~/.ssh/config.d/*.conf"', ""), ("config.d/60-*.conf", INCLUDE)],
)
def test_existing_global_glob(tmp_path, pattern, expected_insert):
    config = tmp_path / ".ssh/config"
    config.parent.mkdir()
    global_include = f"include = {pattern} # managed separately\n"
    config.write_text(global_include + "Match all\n")
    activate(config)
    assert config.read_text() == global_include + expected_insert + "Match all\n"


def test_symlink_target_is_not_changed(tmp_path):
    target = tmp_path / "another-config"
    target.write_text("Host example\n")
    config = tmp_path / "config"
    config.symlink_to(target)
    assert activate(config, check=False).returncode != 0
    assert config.is_symlink()
    assert target.read_text() == "Host example\n"
