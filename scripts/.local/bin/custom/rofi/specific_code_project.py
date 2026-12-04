# /// script
# requires-python = ">=3.13"
# dependencies = [
#     "typer",
# ]
# ///

import subprocess
from pathlib import Path

import typer


TMUX_PROJECT = Path("~/.local/bin/custom/tmux_project.sh").expanduser()


def open_in_terminal(name: str, path: str):
    """Open the project's tmux session (nvim + claude windows) in a new terminal window."""
    subprocess.Popen([str(TMUX_PROJECT), "-w", name, path])


def open_project(code_project: str):
    if not code_project:
        print("No project set")
        return

    tmux_name = Path(code_project).name

    open_in_terminal(tmux_name, str(code_project))


app = typer.Typer()


@app.command()
def main(code_project: str):
    open_project(code_project)


if __name__ == "__main__":
    app()
