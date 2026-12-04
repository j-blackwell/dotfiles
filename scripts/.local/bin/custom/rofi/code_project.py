# /// script
# requires-python = ">=3.13"
# dependencies = []
# ///

import subprocess
from pathlib import Path


def code_projects():
    directories = []
    base_dirs = ["~/code", "~/code-personal", "~/.config/nvim"]

    for base in base_dirs:
        base_path = Path(base).expanduser()
        if base_path.exists() and base_path.is_dir():
            base_sub_dirs = [d.name for d in base_path.iterdir() if d.is_dir()]
            directories += base_sub_dirs

    directories.append("dotfiles")
    return directories


TMUX_PROJECT = Path("~/.local/bin/custom/tmux_project.sh").expanduser()


def open_in_terminal(name: str, path: str):
    """Open the project's tmux session (nvim + claude windows) in a new terminal window."""
    subprocess.Popen([str(TMUX_PROJECT), "-w", name, path])


def main():
    projects = "\n".join(code_projects())
    result = subprocess.run(
        ["rofi", "-dmenu", "-p", "Select code project"],
        input=projects,
        text=True,
        capture_output=True,
    )
    code_project = result.stdout.strip()

    if not code_project:
        print("Cancel")
        return

    base_dirs = ["~/code", "~/code-personal", "~/.config/nvim"]
    full_path = None

    for base in base_dirs:
        base_path = Path(base).expanduser() / code_project
        if base_path.exists() and base_path.is_dir():
            full_path = str(base_path)
            break

    if not full_path:
        full_path = Path("~/dotfiles").expanduser()

    open_in_terminal(code_project, str(full_path))


if __name__ == "__main__":
    main()
