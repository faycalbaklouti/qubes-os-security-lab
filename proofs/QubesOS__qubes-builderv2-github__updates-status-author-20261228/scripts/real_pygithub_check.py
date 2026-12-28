#!/usr/bin/python3
"""Read-only check of NotifyIssueCli on the real, public QubesOS/updates-status
with real PyGithub objects (no token, no writes; only the /user call is stubbed).

Usage: real_pygithub_check.py REPO BUILDERV2_DIR
"""

import sys
from pathlib import Path
from types import SimpleNamespace

repo_dir, builderv2_dir = Path(sys.argv[1]), sys.argv[2]
sys.path.insert(0, builderv2_dir)
sys.path.insert(0, str(repo_dir / "tests"))
from conftest import load_notify_issues_module  # noqa: E402

module = load_notify_issues_module()
cli = module.NotifyIssueCli(
    token="",
    release_name="r4.3",
    source_dir=Path("."),
    message_templates_dir=repo_dir / "templates",
    github_report_repo_name="QubesOS/updates-status",
    min_age_days=5,
)
github_repo = cli.gi.get_repo("QubesOS/updates-status")
issues = list(github_repo.get_issues())
authors = sorted({i.user.login for i in issues})
print(f"{len(issues)} open issues; authors: {authors}")

same_title = [
    (i.number, i.user.login)
    for i in issues
    if i.title == "app-thunderbird v3.0.0 (r4.3)"
]
print(f"open issues titled 'app-thunderbird v3.0.0 (r4.3)': {same_title}")
builders = module.builder_accounts


def search(login, accounts):
    cli.gi.get_user = lambda: SimpleNamespace(login=login)
    module.builder_accounts = accounts
    return cli.search_or_create_issue("r4.3", "app-thunderbird", "v3.0.0", create=False)


newest_bot = next(n for n, a in same_title if a == "qubesos-bot")
adopted = search("fepitre-bot", builders)
checks = [
    (
        "a builder with no issue of its own adopts the issue of another builder",
        adopted == same_title[0][0] and dict(same_title)[adopted] != "fepitre-bot",
    ),
    ("an unrelated account adopts nothing", search("random-user", ()) is None),
    (
        "the token's own account is trusted, whoever it is",
        search("qubesos-bot", ()) == newest_bot,
    ),
]
standing = next(i for i in issues if i.title == "Place for build template commands")
checks.append(
    (
        "a human-created issue is not adopted by a builder",
        cli._find_issue(github_repo, standing.title, set(builders)) is None,
    )
)
for name, ok in checks:
    print(("PASS " if ok else "FAIL ") + name)
sys.exit(0 if all(ok for _, ok in checks) else 1)
