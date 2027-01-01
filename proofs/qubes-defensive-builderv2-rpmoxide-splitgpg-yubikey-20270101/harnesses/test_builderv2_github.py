"""Checks for qubes-builderv2-github.

The `github` module (PyGithub) is replaced by an empty stand-in, the ISO
action class is recorded instead of run, and nothing touches GitHub or a
builder.  TREE is the checkout under test, BUILDER the qubes-builderv2 checkout
that provides the `qubesbuilder` package.
"""
import importlib.util
import os
import sys
import types
from pathlib import Path

import pytest

TREE = Path(os.environ["TREE"])
sys.path[:0] = [str(TREE), os.environ["BUILDER"]]

github = types.ModuleType("github")
github.Github = github.Auth = object
github.GithubException = type("GithubException", (Exception,), {})
sys.modules.setdefault("github", github)

from githubbuilder import notify_issues  # noqa: E402


def closed_issue_numbers(line):
    match = notify_issues.fixes_re.search(line)
    if not match:
        return []
    return [
        int(notify_issues.cleanup_re.sub("", s))
        for s in match.group(0).split()[1:]
    ]


@pytest.mark.parametrize(
    "line",
    [
        "Fixes https://github.com/torproject/tor/issues/1234",
        "Closes https://github.com/QubesOS/qubes-core-admin/issues/1234",
        "fixes https://github.com/QubesOS/qubes-core-admin/pull/1234",
    ],
)
def test_foreign_repository_references_close_nothing(line):
    assert closed_issue_numbers(line) == []


@pytest.mark.parametrize(
    "line",
    [
        "Fixes QubesOS/qubes-issues#1234",
        "closes QubesOS/Qubes-issues#1234",
        "Fixes https://github.com/QubesOS/qubes-issues/issues/1234",
    ],
)
def test_qubes_issues_references_still_close(line):
    assert closed_issue_numbers(line) == [1234]


class RecordedISO:
    instances = []

    def __init__(self, **kwargs):
        self.kwargs = kwargs
        self.instances.append(self)

    def build(self):
        pass


@pytest.mark.parametrize("final", [False, True])
def test_build_iso_passes_final_flag(monkeypatch, final):
    spec = importlib.util.spec_from_file_location(
        "github_command", TREE / "github-command.py"
    )
    command = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(command)
    import githubbuilder.action

    monkeypatch.setattr(githubbuilder.action, "AutoActionISO", RecordedISO)
    RecordedISO.instances.clear()
    argv = ["action", "--no-signer-github-command-check", "--dry-run"]
    argv += ["build-iso", "/nonexistent", "builder.yml", "4.3.0", "202701010000"]
    if final:
        argv.append("--final")
    args = command.build_parser().parse_args(argv)
    config = types.SimpleNamespace(get=lambda key, default=None: default)
    assert command._run_action_impl(args, config) == ("handled", None)
    (iso,) = RecordedISO.instances
    assert iso.kwargs["is_final"] is final
    assert iso.kwargs["repository_publish"] == ("iso" if final else "iso-testing")
