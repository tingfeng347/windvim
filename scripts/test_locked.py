"""Run POSIX regressions against the three external test fixtures in lazy-lock.json."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
PLUGINS = {
    "WINDVIM_TEST_LAZY": "folke/lazy.nvim",
    "WINDVIM_TEST_SNACKS": "folke/snacks.nvim",
    "WINDVIM_TEST_LAZYVIM": "LazyVim/LazyVim",
}


def main():
    lock = json.loads((ROOT / "lazy-lock.json").read_text())
    env = dict(os.environ)
    with tempfile.TemporaryDirectory() as tmp:
        for variable, repo in PLUGINS.items():
            name = repo.split("/")[1]
            commit = lock[name]["commit"]
            dest = Path(tmp) / name
            source = env.get(variable) or f"https://github.com/{repo}.git"
            subprocess.run(["git", "init", "-q", dest], check=True)
            git = ["git", "-C", dest]
            subprocess.run([*git, "fetch", "--depth=1", source, commit], check=True)
            subprocess.run([*git, "checkout", "--detach", commit], check=True)
            env[variable] = str(dest)
        subprocess.run([sys.executable, "-B", "-m", "unittest", "discover", "-s", "tests", "-v"],
                       cwd=ROOT, env=env, check=True)


if __name__ == "__main__":
    main()
