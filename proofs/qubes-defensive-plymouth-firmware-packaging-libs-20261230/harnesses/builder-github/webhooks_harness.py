#!/usr/bin/env python3
"""Runs the Flask app of webhooks/webhooks.py and its two services in REPO_DIR.

qrexec-client-vm is a small script of the harness: subprocess.Popen is changed
so that the program of every call is that script, which records its arguments
and what it reads from stdin. Needs Flask."""
import hashlib
import hmac
import importlib.util
import json
import os
import subprocess
import sys
import tempfile
from unittest import mock

repo = os.environ["REPO_DIR"]
work = tempfile.mkdtemp(prefix="webhooks", dir=os.environ.get("VERIFY_TMP") or None)
failed = 0
SECRET = "s3cret"


def check(label, ok, detail=""):
    global failed
    print("    %s   %s" % ("ok  " if ok else "FAIL", label))
    if not ok:
        failed += 1
        if detail:
            print("         " + detail.replace(work, "<work>"))


# a build VM list and the stand-in for qrexec-client-vm
home = os.path.join(work, "home")
os.makedirs(os.path.join(home, ".config", "qubes-builder-github"))
with open(os.path.join(home, ".config", "qubes-builder-github", "build-vms.list"), "w") as f:
    f.write("build\n")
calls = os.path.join(work, "calls")
stdin_file = os.path.join(work, "stdin")
client = os.path.join(work, "qrexec-client-vm")
with open(client, "w") as f:
    f.write('#!/bin/sh\necho "$1 $2" >> "%s"\ncat > "%s"\n' % (calls, stdin_file))
os.chmod(client, 0o755)
real_popen = subprocess.Popen


class Popen(real_popen):
    def __init__(self, args, *a, **k):
        super().__init__([client] + list(args[1:]), *a, **k)


def recorded():
    # a service that does not wait for its child leaves the call to finish
    while True:
        try:
            os.wait()
        except ChildProcessError:
            break
    if not os.path.exists(calls):
        return []
    with open(calls) as f:
        lines = f.read().splitlines()
    os.unlink(calls)
    return lines


sys.path.insert(0, os.path.join(repo, "webhooks"))
os.environ["HOME"] = home


def load_app(config):
    path = os.path.join(work, "webhooks.conf")
    with open(path, "w") as f:
        json.dump(config, f)
    os.environ["WEBHOOKS_CONFIG"] = path
    spec = importlib.util.spec_from_file_location("webhooks_under_test", os.path.join(repo, "webhooks", "webhooks.py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def push(repository):
    return json.dumps({"repository": {"full_name": repository}}).encode()


def github(client_, body, secret=SECRET, service="trigger_build", signature=None):
    if signature is None:
        signature = "sha256=" + hmac.new(secret.encode(), body, hashlib.sha256).hexdigest()
    return client_.post("/api/services/" + service, data=body,
                        headers={"X-GitHub-Event": "push", "X-Hub-Signature-256": signature})


with mock.patch.object(subprocess, "Popen", Popen):
    # no secret in the configuration
    try:
        app = load_app({"services": ["trigger_build"]}).app
    except AttributeError:
        check("the app does not start without a webhook secret", True)
    else:
        response = app.test_client().post("/api/services/trigger_build", data=push("org/qubes-core-admin"),
                                          headers={"X-GitHub-Event": "push"})
        check("the app does not start without a webhook secret", False,
              "an unsigned event got status %d and qrexec calls %r" % (response.status_code, recorded()))

    module = load_app({"services": ["trigger_build", "process_comment"], "webhook_secret": SECRET})
    app = module.app.test_client()
    body = push("org/qubes-core-admin")

    check("an event with a valid signature starts the build", github(app, body).status_code == 200
          and recorded() == ["build qubesbuilder.TriggerBuild+core-admin"])
    response = github(app, body, secret="other")
    check("an event with another signature is refused", response.status_code == 403 and recorded() == [],
          "status %d" % response.status_code)
    response = app.post("/api/services/trigger_build", data=body, headers={"X-GitHub-Event": "push"})
    check("an event without a signature is refused", response.status_code == 403 and recorded() == [],
          "status %d" % response.status_code)
    response = app.post("/api/services/trigger_build", data=body,
                        headers={"X-Gitlab-Event": "Job Hook", "X-Gitlab-Token": "other"})
    check("a GitLab event with another token is refused", response.status_code == 403, "status %d" % response.status_code)
    response = app.post("/api/services/trigger_build", data=body,
                        headers={"X-Gitlab-Event": "Job Hook", "X-Gitlab-Token": SECRET})
    check("a GitLab event with the token is accepted", response.status_code == 200, "status %d" % response.status_code)
    recorded()
    response = app.post("/api/services/trigger_build", data=body,
                        headers={"X-Gitlab-Event": "Job Hook", "X-Gitlab-Token": "\u00e9"})
    check("a token with a character that is not ASCII is refused", response.status_code == 403,
          "status %d" % response.status_code)

    compared = []
    real_compare = hmac.compare_digest

    def compare(a, b):
        compared.append(1)
        return real_compare(a, b)

    with mock.patch.object(hmac, "compare_digest", compare):
        github(app, body)
        app.post("/api/services/trigger_build", data=body,
                 headers={"X-Gitlab-Event": "Job Hook", "X-Gitlab-Token": SECRET})
    recorded()
    check("both secrets are compared with hmac.compare_digest", len(compared) == 2, "%d comparisons" % len(compared))

    for name in ("org/qubes-core-admin;id", "org/qubes-$(id)", "org/qubes- core", "org/qubes-../x", "org/qubes-a.b"):
        github(app, push(name))
        check("the repository %r does not reach qrexec" % name, recorded() == [])
    github(app, push("org/qubes-gui_agent-linux"))
    check("a repository name with - and _ reaches qrexec",
          recorded() == ["build qubesbuilder.TriggerBuild+gui_agent-linux"])

    comment = "-----BEGIN PGP SIGNED MESSAGE-----\nUpload x\n"
    body = json.dumps({"action": "created", "comment": {"body": comment}}).encode()
    response = github(app, body, service="process_comment")
    with open(stdin_file) as f:
        sent = f.read()
    check("a comment with a signed message goes to the build VM, with its text",
          response.status_code == 200 and recorded() == ["build qubesbuilder.ProcessGithubCommand"]
          and sent == comment + "\n", "status %d, sent %r" % (response.status_code, sent))

    # the service must not leave the process of a call behind
    sys.path.insert(0, os.path.join(repo, "webhooks"))
    from services import trigger_build  # noqa: E402
    trigger_build.Service().qrexec("build", "qubesbuilder.TriggerBuild+core-admin")
    try:
        left = os.waitpid(-1, 0)[0]
    except ChildProcessError:
        left = None
    check("the process of the qrexec call is waited for", left is None, "a child process was left to wait for")
    recorded()

print("    %d checks failed" % failed if failed else "    all checks passed")
sys.exit(1 if failed else 0)
