#!/usr/bin/env python3
"""Runs search_or_create_issue() of notify-issues and main() of
utils/updates-upload-repo in REPO_DIR, with the GitHub API replaced by answers
that the harness gives. Needs the requests module."""
import contextlib
import datetime
import importlib.machinery
import importlib.util
import io
import json
import os
import sys
import tempfile
from unittest import mock

repo = os.environ["REPO_DIR"]
failed = 0


def check(label, ok, detail=""):
    global failed
    print("    %s   %s" % ("ok  " if ok else "FAIL", label))
    if not ok:
        failed += 1
        if detail:
            print("         " + detail)


def load(name, path):
    loader = importlib.machinery.SourceFileLoader(name, os.path.join(repo, path))
    spec = importlib.util.spec_from_loader(name, loader)
    module = importlib.util.module_from_spec(spec)
    loader.exec_module(module)
    return module


class Response:
    ok = True
    status_code = 200
    reason = "OK"

    def __init__(self, data):
        self.content = json.dumps(data).encode()

    def json(self):
        return json.loads(self.content)


# notify-issues: which issue is adopted for a component version
notify = load("notify_issues", "notify-issues")
title = "core-admin v4.3.1 (r4.3)"


def item(number, login, item_title=title):
    return {"number": number, "title": item_title, "user": {"login": login}}


def adopted(items):
    urls = []

    def get(url, headers=None):
        urls.append(url)
        return Response({"items": items})

    with tempfile.TemporaryDirectory() as cache, \
            mock.patch.dict(os.environ, {"GITHUB_ISSUES_CACHE": cache}), \
            mock.patch.object(notify.requests, "get", get):
        number = notify.search_or_create_issue(
            "QubesOS/updates-status", "r4.3", "core-admin", "v4.3.1", create=False)
    return number, urls


number, urls = adopted([item(11, "attacker"), item(12, "qubesos-bot")])
check("the issue of a bot is adopted, not an earlier one of another user", number == 12, "adopted: %r" % number)
number, _ = adopted([item(11, "qubesos-bot", "core-admin v4.3.1 (r4.3) and more"), item(12, "qubesos-secondary-bot")])
check("an issue with another title is not adopted", number == 12, "adopted: %r" % number)
number, _ = adopted([item(11, "attacker")])
check("an issue that no bot opened is not adopted", number is None, "adopted: %r" % number)
check("the search is for issues and their titles",
      "is:issue" in urls[0] and "in:title" in urls[0], "url: %s" % urls[0])

# updates-upload-repo: which issues get their command signed
upload = load("updates_upload_repo", "utils/updates-upload-repo")


def issue(number, login, body, issue_title="core-admin v4.3.1 (r4.3)"):
    created = (datetime.datetime.now() - datetime.timedelta(days=30)).strftime("%Y-%m-%dT%H:%M:%SZ")
    return {"number": number, "title": issue_title, "id": "ID%d" % number, "body": body,
            "createdAt": created, "labels": {"nodes": []}, "reactions": {"nodes": []},
            "author": {"login": login} if login else None}


def run(issues, *argv):
    signed, queries = [], []

    def graphql(query):
        queries.append(query)
        edges = [{"node": i, "cursor": "c%d" % i["number"]} for i in issues]
        return json.dumps({"data": {"resource": {"issues": {
            "edges": edges, "pageInfo": {"hasNextPage": False}}}}})

    def sign(cmd):
        signed.append(cmd)
        return "SIGNED " + cmd

    out = io.StringIO()
    status = None
    with mock.patch.object(upload, "graphql", graphql), \
            mock.patch.object(upload, "sign_command", sign), \
            mock.patch.object(upload, "comment_issue", lambda *a, **k: None), \
            mock.patch.object(sys, "argv", ["updates-upload-repo"] + list(argv)), \
            contextlib.redirect_stdout(out):
        try:
            upload.main()
        except SystemExit as e:
            status = e.code
        except Exception as e:
            status = "%s: %s" % (type(e).__name__, e)
    return signed, queries, status


cmd = "`Upload core-admin %s r4.3 current repo`" % ("a" * 40)
signed, queries, _ = run([issue(1, "attacker", cmd), issue(2, "qubesos-bot", cmd),
                          issue(3, None, cmd)], "r4.3", "current", "--all")
check("only the command of the issue that a bot opened is signed", len(signed) == 1, "signed %d commands" % len(signed))
check("the query asks for the author of each issue", "author" in queries[0])

signed, _, _ = run([issue(5, "qubesos-bot", cmd)], "r4.3", "cur.ent", "--all")
check("the name of the repository is not a pattern", signed == [], "signed: %r" % signed)

print("    %d checks failed" % failed if failed else "    all checks passed")
sys.exit(1 if failed else 0)
