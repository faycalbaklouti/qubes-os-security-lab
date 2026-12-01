"""Static analyzers: their output goes to the reviewers as hints, never as findings."""

import subprocess
from collections.abc import Sequence
from pathlib import Path
from typing import Final

VENV: Final = Path("/srv/qubes-lab/harness/venv/bin")
MAX_LINES_PER_TOOL: Final = 400
SHEBANG_BYTES: Final = 64
SHELL_SHEBANGS: Final = (b"#!/bin/sh", b"#!/bin/bash", b"#!/usr/bin/env bash", b"#!/usr/bin/env sh")


def _shell_scripts(tree: Path, files: Sequence[str]) -> list[str]:
    return [
        name
        for name in files
        if name.endswith(".sh")
        or ((tree / name).is_file() and (tree / name).read_bytes()[:SHEBANG_BYTES].startswith(SHELL_SHEBANGS))
    ]


def _commands(tree: Path, files: Sequence[str]) -> list[tuple[str, list[str]]]:
    c_files = [name for name in files if name.endswith((".c", ".h"))]
    py_files = [name for name in files if name.endswith(".py")]
    sh_files = _shell_scripts(tree, files)
    commands = [
        (
            "semgrep (p/default)",
            [
                str(VENV / "semgrep"),
                "scan",
                "--config",
                "p/default",
                "--metrics",
                "off",
                "--quiet",
                "--text",
                "--disable-version-check",
                *files,
            ],
        )
    ]
    if c_files:
        commands.append(
            (
                "cppcheck",
                [
                    "/usr/bin/cppcheck",
                    "--enable=warning,portability",
                    "--inline-suppr",
                    "--quiet",
                    "--template={file}:{line}: {severity}: {message} [{id}]",
                    *c_files,
                ],
            )
        )
        commands.append(
            (
                "flawfinder (level 3 and up)",
                [
                    str(VENV / "flawfinder"),
                    "--minlevel=3",
                    "--columns",
                    "--quiet",
                    "--dataonly",
                    *c_files,
                ],
            )
        )
    if py_files:
        commands.append(("bandit (medium and up)", [str(VENV / "bandit"), "-q", "-ll", "-f", "txt", *py_files]))
    if sh_files:
        commands.append(("shellcheck", ["/usr/bin/shellcheck", "-f", "gcc", "-S", "warning", *sh_files]))
    return commands


def run(tree: Path, files: Sequence[str]) -> str:
    """Run every analyzer that fits the files and return their output, capped per tool."""
    sections: list[str] = []
    for label, command in _commands(tree, files):
        done = subprocess.run(command, cwd=tree, capture_output=True, text=True, check=False)
        lines = (done.stdout + done.stderr).splitlines()
        cut = len(lines) - MAX_LINES_PER_TOOL
        note = f"\n[{cut} more lines cut]" if cut > 0 else ""
        sections.append(f"## {label} (exit {done.returncode})\n" + "\n".join(lines[:MAX_LINES_PER_TOOL]) + note)
    return "\n\n".join(sections)
