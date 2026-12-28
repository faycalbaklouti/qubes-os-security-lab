#!/usr/bin/python3
"""Show what the three tools do with an issue of QubesOS/updates-status that
another account opened. GitHub, the signing and the network are stubbed.

Usage: author_demo.py CHECKOUT BUILDERV2_CHECKOUT

CHECKOUT is a qubes-builderv2-github checkout: the base commit or the fix.
"""

import importlib.machinery
import importlib.util
import json
import sys
from pathlib import Path
from types import SimpleNamespace

checkout = Path(sys.argv[1])
sys.path.insert(0, sys.argv[2])

SHA = "0123456789abcdef0123456789abcdef01234567"
TITLE = "core-admin v4.3.1 (r4.3)"
COMMAND = f"Upload-component r4.3 core-admin {SHA} current all"


def load(name, path):
    loader = importlib.machinery.SourceFileLoader(name, str(path))
    spec = importlib.util.spec_from_loader(name, loader)
    module = importlib.util.module_from_spec(spec)
    loader.exec_module(module)
    return module


def graphql_issue(number, author, title, body, labels=()):
    return {
        "number": number,
        "id": f"id{number}",
        "title": title,
        "body": f"`{body}`",
        "createdAt": "2026-01-01T00:00:00Z",
        "author": {"login": author},
        "labels": {"nodes": [{"name": name} for name in labels]},
        "reactions": {"nodes": []},
    }


def run_script(name, argv, issues):
    script = load(name.replace("-", "_"), checkout / "utils" / name)
    page = {
        "edges": [{"node": issue, "cursor": "c"} for issue in issues],
        "pageInfo": {"hasNextPage": False},
    }
    response = json.dumps({"data": {"resource": {"issues": page}}})
    script.graphql = lambda query: response
    script.sign_command = lambda cmd: f"SIGNED[{cmd}]"
    script.comment_issue = lambda _id, no, body, *a, **kw: print(
        f"  comment on issue {no}: {body}"
    )
    script.close_issue = lambda _id, no, *a, **kw: print(f"  close issue {no}")
    sys.argv = [name, *argv]
    script.main()


class FakeIssue:
    def __init__(self, number, title, login):
        self.number = number
        self.title = title
        self.user = SimpleNamespace(login=login)

    def create_comment(self, body):
        print(f"  comment on issue {self.number} (by {self.user.login})")

    def add_to_labels(self, label):
        print(f"  label {label} on issue {self.number} (by {self.user.login})")

    def remove_from_labels(self, label):
        pass


class FakeRepository:
    def __init__(self, issues):
        self.issues = issues

    def get_issues(self):
        return list(self.issues)

    def get_issue(self, number):
        return next(issue for issue in self.issues if issue.number == number)

    def create_issue(self, title, body):
        issue = FakeIssue(99, title, "qubesos-bot")
        self.issues.append(issue)
        print(f"  created issue {issue.number} (by {issue.user.login})")
        return issue


def run_notifier(repository):
    module = load(
        "githubbuilder.notify_issues",
        checkout / "githubbuilder" / "notify_issues.py",
    )
    # skip the random wait before the builder creates its issue
    module.time.sleep = lambda seconds: None
    cli = module.NotifyIssueCli(
        token="",
        release_name="r4.3",
        source_dir=Path("."),
        message_templates_dir=checkout / "templates",
        github_report_repo_name="QubesOS/updates-status",
        min_age_days=5,
    )
    cli.gi = SimpleNamespace(
        get_repo=lambda name: repository,
        get_user=lambda: SimpleNamespace(login="qubesos-bot"),
    )
    number = cli.search_or_create_issue("r4.3", "core-admin", "v4.3.1")
    cli.comment_issue(
        number,
        "Package for host was uploaded to current-testing repository.",
        ["r4.3-host-cur-test"],
        [],
        github_repo="QubesOS/updates-status",
    )


print("1. updates-upload-repo r4.3 current --all")
print("   issue 1: builder, held with buggy. issue 2: random-user, same command")
run_script(
    "updates-upload-repo",
    ["r4.3", "current", "--all"],
    [
        graphql_issue(1, "qubesos-bot", TITLE, COMMAND, ["buggy"]),
        graphql_issue(2, "random-user", TITLE, COMMAND),
    ],
)

print("2. notify_issues: random-user already has an issue with the title")
run_notifier(FakeRepository([FakeIssue(1, TITLE, "random-user")]))

print("3. cleanup-updates-status")
print("   issue 1: builder. issue 2: random-user, newer, same component")
run_script(
    "cleanup-updates-status",
    [],
    [
        graphql_issue(1, "qubesos-bot", TITLE, "", ["r4.3-host-cur-test"]),
        graphql_issue(2, "random-user", "core-admin v9.9.9 (r4.3)", ""),
    ],
)
