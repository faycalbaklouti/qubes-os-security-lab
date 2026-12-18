import datetime
import hashlib
import json
import os
import subprocess
import tempfile
import threading
import urllib.parse
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

import pytest

import resubmit_apply as ra

TOKEN = "ghp" + "_" + "TESTTOKEN0123456789abcdefSECRET"
US = ("faycalbaklouti", "133955468+faycalbaklouti@users.noreply.github.com")
TITLE = "core: keep the thing working [bug:low]"
BODY = "Fixes the thing.\n\nModels used: patch by Claude Fable 5.2, text by Claude Opus 5.5.\nWritten with AI assistance.\n"
REPLY = ("I moved the check into the existing helper, as you suggested.\n\n"
         "Written with AI assistance (patch by Claude Fable 5.2, text by Claude Fable 5.2).\n")
REPLY_SHA = hashlib.sha256(REPLY.encode()).hexdigest()
BEN = ("Ben Grande", "ben@example.invalid")
BEN_ENV = {"GIT_AUTHOR_NAME": BEN[0], "GIT_AUTHOR_EMAIL": BEN[1], "GIT_COMMITTER_NAME": BEN[0],
           "GIT_COMMITTER_EMAIL": BEN[1], "GIT_AUTHOR_DATE": "1700000000 +0100"}
US_COMMITTER = {"GIT_COMMITTER_NAME": US[0], "GIT_COMMITTER_EMAIL": US[1]}
CARRIED_FROM = "QubesOS/r#855"
CARRY = {"carried_commits": {"a" * 40: "b" * 40}, "carried_from": CARRIED_FROM}


def iso(delta_hours=0):
    t = datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(hours=delta_hours)
    return t.strftime("%Y-%m-%dT%H:%M:%SZ")


def sh(*argv, cwd=None, env=None):
    return subprocess.run(argv, cwd=cwd, env=dict(os.environ, **(env or {})), check=True,
                          capture_output=True, text=True).stdout.strip()


def commit(repo, msg, who=US, fname=None):
    path = os.path.join(repo, fname or msg.split()[0] + ".txt")
    with open(path, "w") as f:
        f.write(msg + "\n")
    sh("git", "add", "-A", cwd=repo)
    env = {"GIT_AUTHOR_NAME": who[0], "GIT_AUTHOR_EMAIL": who[1], "GIT_COMMITTER_NAME": who[0],
           "GIT_COMMITTER_EMAIL": who[1], "GIT_AUTHOR_DATE": "1700000000 +0100"}
    sh("git", "commit", "-q", "-m", msg, "-m", "Body line.", cwd=repo, env=env)
    return sh("git", "rev-parse", "HEAD", cwd=repo)


@pytest.fixture(scope="session")
def gpg_key():
    home = tempfile.mkdtemp(prefix="gpg")
    env = {"GNUPGHOME": home}
    sh("gpg", "--batch", "--pinentry-mode", "loopback", "--passphrase", "", "--quick-gen-key",
       "Resubmit Test <t@example.invalid>", "ed25519", "sign", "0", env=env)
    fpr = [ln.split(":")[9] for ln in sh("gpg", "--with-colons", "--list-keys", env=env).splitlines()
           if ln.startswith("fpr")][0]
    yield home, fpr
    subprocess.run(["gpgconf", "--kill", "all"], env=dict(os.environ, GNUPGHOME=home))


class Stub:
    """GitHub REST stand-in: PR head and commit verification are read from the fork repo itself."""

    def __init__(self, fork, branch):
        self.fork, self.branch = fork, branch
        self.pr = {"state": "open", "title": "core: old title [bug:low]", "body": "old body",
                   "head": {"ref": branch, "repo": {"clone_url": "file://" + fork, "full_name": "faycalbaklouti/r"}},
                   "base": {"ref": "main", "repo": {"clone_url": None, "full_name": "QubesOS/r"}}}
        self.comments, self.review_comments, self.reviews = [], [], []
        self.head_override = None
        self.patch_fail = self.comment_fail = False
        self.unverified = False
        self.auth, self.requests = set(), []

    def head(self):
        return self.head_override or sh("git", "-C", self.fork, "rev-parse", "refs/heads/" + self.branch)

    def handle(self, h):
        path = urllib.parse.urlparse(h.path)
        page = int(urllib.parse.parse_qs(path.query).get("page", ["1"])[0])
        self.auth.add(h.headers.get("Authorization"))
        self.requests.append((h.command, path.path))
        p = path.path
        if p == "/repos/QubesOS/r/pulls/1" and h.command == "GET":
            return 200, dict(self.pr, head=dict(self.pr["head"], sha=self.head())), None
        if p == "/repos/QubesOS/r/pulls/1" and h.command == "PATCH":
            if self.patch_fail:
                return 500, {"message": "boom", "echo": h.headers.get("Authorization")}, None
            n = int(h.headers["Content-Length"])
            self.pr.update(json.loads(h.rfile.read(n)))
            return 200, self.pr, None
        if p == "/repos/QubesOS/r/issues/1/comments" and h.command == "POST":
            if self.comment_fail:
                return 500, {"message": "boom", "echo": h.headers.get("Authorization")}, None
            n = int(h.headers["Content-Length"])
            cid = 9000 + len(self.comments)
            c = {"id": cid, "user": {"login": "faycalbaklouti", "type": "User"}, "created_at": iso(),
                 "updated_at": iso(), "html_url": "https://github.com/QubesOS/r/pull/1#issuecomment-%d" % cid,
                 "body": json.loads(h.rfile.read(n))["body"]}
            self.comments.append(c)
            return 201, c, None
        if p.startswith("/repos/QubesOS/r/issues/comments/") and h.command == "GET":
            cid = int(p.rsplit("/", 1)[1])
            found = [c for c in self.comments if c.get("id") == cid]
            return (200, found[0], None) if found else (404, {"message": "not found"}, None)
        lists = {"/repos/QubesOS/r/issues/1/comments": self.comments,
                 "/repos/QubesOS/r/pulls/1/comments": self.review_comments,
                 "/repos/QubesOS/r/pulls/1/reviews": self.reviews}
        if p in lists:
            items = lists[p][(page - 1) * 2:page * 2]
            more = len(lists[p]) > page * 2
            link = '<http://%s:%d%s?per_page=100&page=%d>; rel="next"' % (*h.server.server_address, p, page + 1)
            return 200, items, link if more else None
        if p.startswith("/repos/faycalbaklouti/r/commits/"):
            sha = p.rsplit("/", 1)[1]
            good = not self.unverified and sh("git", "-C", self.fork, "log", "-1", "--format=%G?", sha) == "G"
            return 200, {"commit": {"verification": {"verified": good, "reason": "valid" if good else "unsigned"}}}, None
        return 404, {"message": "not found"}, None


@pytest.fixture
def env(tmp_path, gpg_key, monkeypatch):
    gnupg, fpr = gpg_key
    monkeypatch.setenv("GNUPGHOME", gnupg)
    monkeypatch.setenv("GIT_CONFIG_GLOBAL", "/dev/null")
    monkeypatch.setenv("GIT_CONFIG_NOSYSTEM", "1")
    upstream, fork, work = (str(tmp_path / n) for n in ("upstream.git", "fork.git", "work"))
    sh("git", "init", "-q", "-b", "main", work)
    commit(work, "base upstream commit", who=("Upstream Dev", "dev@example.invalid"))
    sh("git", "clone", "-q", "--bare", work, upstream)
    sh("git", "clone", "-q", "--bare", work, fork)
    sh("git", "checkout", "-q", "-b", "fix/x", cwd=work)
    old_head = commit(work, "old version of the fix")
    sh("git", "push", "-q", fork, "fix/x", cwd=work)
    sh("git", "checkout", "-q", "-b", "rework", "main", cwd=work)
    commit(work, "first new commit")
    new_head = commit(work, "second new commit")
    tree = sh("git", "rev-parse", "HEAD^{tree}", cwd=work)
    bundle = str(tmp_path / "item.bundle")
    sh("git", "bundle", "create", "-q", bundle, "main..rework", cwd=work)

    queue = tmp_path / "queue"
    for d in ("items", "verdicts", "held", "done", "claimed"):
        (queue / d).mkdir(parents=True)
    (tmp_path / "body.md").write_text(BODY)
    (tmp_path / "ghub").write_text("user  " + TOKEN + "\n")
    (tmp_path / "check.args").write_text("")
    checker = tmp_path / "style-check"
    checker.write_text('#!/bin/sh\necho "$@" >> %s\necho "INFO size: 10 words"\necho "result: 0 failures, 0 warnings"\n'
                       % (tmp_path / "check.args"))
    checker.chmod(0o755)
    logger = tmp_path / "log_action.sh"
    logger.write_text('#!/bin/sh\nprintf -- "- %%s\\n" "$*" >> %s\n' % (tmp_path / "ACTIONS.md"))
    logger.chmod(0o755)

    stub = Stub(fork, "fix/x")
    stub.pr["base"]["repo"]["clone_url"] = "file://" + upstream

    class H(BaseHTTPRequestHandler):
        def log_message(self, *a):
            pass

        def _do(self):
            code, payload, link = stub.handle(self)
            data = json.dumps(payload).encode()
            self.send_response(code)
            self.send_header("Content-Length", str(len(data)))
            if link:
                self.send_header("Link", link)
            self.end_headers()
            self.wfile.write(data)

        do_GET = do_PATCH = do_POST = _do

    server = ThreadingHTTPServer(("127.0.0.1", 0), H)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    for k, v in {"RESUBMIT_QUEUE_HOST": "", "RESUBMIT_QUEUE_ROOT": str(queue),
                 "RESUBMIT_GITHUB_API": "http://127.0.0.1:%d" % server.server_address[1],
                 "RESUBMIT_TOKEN_FILE": str(tmp_path / "ghub"), "RESUBMIT_STYLE_CHECK": str(checker),
                 "RESUBMIT_LOG_ACTION": str(logger), "RESUBMIT_SCRATCH": str(tmp_path / "scratch"),
                 "RESUBMIT_SIGNING_KEY": fpr, "RESUBMIT_POLL_DELAY": "0", "RESUBMIT_POLL_TRIES": "2"}.items():
        monkeypatch.setenv(k, v)

    argvs = []
    real_run = subprocess.run

    def recording_run(argv, *a, **kw):
        if threading.current_thread() is threading.main_thread():
            argvs.append(list(argv))
        return real_run(argv, *a, **kw)
    monkeypatch.setattr(ra.subprocess, "run", recording_run)

    ctx = type("Ctx", (), {})()
    ctx.__dict__.update(tmp=tmp_path, queue=queue, stub=stub, fork=fork, work=work, old_head=old_head,
                        new_head=new_head, tree=tree, bundle=bundle, argvs=argvs, fpr=fpr, checker=checker,
                        upstream=upstream)

    def write_item(kind="pr-revision", title_file=False, reply=False, item_over=None, **verdict_over):
        item = {"id": "T-1", "kind": kind, "target": "QubesOS/r#1", "not_before": "",
                "body_file": str(tmp_path / "body.md"), "planned": [bundle] if kind == "pr-revision" else []}
        if reply:
            if not (tmp_path / "reply.txt").exists():
                (tmp_path / "reply.txt").write_text(REPLY)
            item["reply_file"] = str(tmp_path / "reply.txt")
            verdict_over.setdefault("reply_sha256", REPLY_SHA)
        if kind == "pr-revision":
            item.update(branch="fix/x", base="main", head_commit=new_head, tree_hash=tree)
        title = stub.pr["title"]
        if title_file:
            (tmp_path / "title.txt").write_text(TITLE + "\n")
            item["title_file"] = str(tmp_path / "title.txt")
            title = TITLE
        item.update(item_over or {})
        verdict = {"decision": "post", "reason": "ok", "tree_hash": tree if kind == "pr-revision" else None,
                   "body_sha256": hashlib.sha256(BODY.encode()).hexdigest(), "title": title,
                   "pr_head_seen": old_head, "last_other_activity_seen": "", "checked_at": iso(),
                   "judge_model": "anthropic/claude-opus-5-5"}
        verdict.update(verdict_over)
        for d in (item, verdict):
            for k in [k for k, v in d.items() if v is None]:
                del d[k]
        (queue / "items" / "T-1.json").write_text(json.dumps(item))
        (queue / "verdicts" / "T-1.json").write_text(json.dumps(verdict))
    ctx.write_item = write_item
    yield ctx
    server.shutdown()


def fork_head(ctx):
    return sh("git", "-C", ctx.fork, "rev-parse", "refs/heads/fix/x")


def held_text(ctx):
    return (ctx.queue / "held" / "T-1.md").read_text()


def assert_released(ctx):
    assert not (ctx.queue / "claimed" / "T-1").exists()
    assert not (ctx.tmp / "scratch" / "T-1").exists()


def test_pr_revision_happy_path(env):
    env.write_item(title_file=True)
    assert ra.main(["T-1"]) == 0
    head = fork_head(env)
    assert head != env.new_head
    assert sh("git", "-C", env.fork, "rev-parse", head + "^{tree}") == env.tree
    log = sh("git", "-C", env.fork, "log", "--format=%G?|%an|%ae|%ad|%cn|%s%x1e", "--date=raw", "-2", head)
    records = [r.strip() for r in log.split("\x1e") if r.strip()]
    assert records == ["G|%s|%s|1700000000 +0100|%s|%s" % (US[0], US[1], US[0], s)
                       for s in ("second new commit", "first new commit")]
    message = lambda repo, c: subprocess.run(["git", "-C", repo, "cat-file", "commit", c], capture_output=True,
                                             check=True).stdout.split(b"\n\n", 1)[1]
    assert message(env.fork, head) == message(env.work, env.new_head)
    assert sh("git", "-C", env.fork, "rev-parse", head + "~2") == sh("git", "-C", env.fork, "rev-parse", "main")
    assert env.stub.pr["body"] == BODY and env.stub.pr["title"] == TITLE
    done = (env.queue / "done" / "T-1.md").read_text()
    assert head in done and hashlib.sha256(BODY.encode()).hexdigest() in done
    assert "pull/1" in (env.tmp / "ACTIONS.md").read_text()
    assert (env.tmp / "check.args").read_text().split()[:6] == ["--kind", "pr-body", "--repo", "QubesOS/r",
                                                                "--title", "core:"]
    assert_released(env)


def test_revision_deepens_when_the_bundle_base_is_old(env):
    sh("git", "checkout", "-q", "main", cwd=env.work)
    for i in range(60):
        commit(env.work, "upstream %d" % i, who=("Upstream Dev", "dev@example.invalid"), fname="up.txt")
    sh("git", "push", "-q", env.stub.pr["base"]["repo"]["clone_url"][7:], "main", cwd=env.work)
    env.write_item()
    assert ra.main(["T-1"]) == 0
    assert any("--depth=500" in a for a in env.argvs)
    head = fork_head(env)
    assert sh("git", "-C", env.fork, "log", "--format=%ae", "-2", head).split() == [US[1]] * 2
    assert sh("git", "-C", env.fork, "log", "-1", "--format=%s", head + "~2") == "base upstream commit"


def test_pr_body_edit_happy_path(env):
    env.write_item(kind="pr-body-edit")
    assert ra.main(["T-1"]) == 0
    assert not any(a[:1] == ["git"] for a in env.argvs)
    assert fork_head(env) == env.old_head
    assert env.stub.pr["body"] == BODY and env.stub.pr["title"] == "core: old title [bug:low]"
    assert ("PATCH", "/repos/QubesOS/r/pulls/1") in env.stub.requests
    assert (env.queue / "done" / "T-1.md").exists()
    assert_released(env)


def test_pr_body_edit_allow_closed(env):
    env.stub.pr.update(state="closed", merged=False)
    env.write_item(kind="pr-body-edit")
    p = env.queue / "items" / "T-1.json"
    d = json.loads(p.read_text()); d["allow_closed"] = True; p.write_text(json.dumps(d))
    assert ra.main(["T-1"]) == 0
    assert not any(a[:1] == ["git"] for a in env.argvs)
    assert env.stub.pr["body"] == BODY
    assert (env.queue / "done" / "T-1.md").exists()


def test_pr_revision_and_merged_still_hold_when_closed(env):
    env.stub.pr.update(state="closed", merged=False)
    env.write_item(kind="pr-revision")
    p = env.queue / "items" / "T-1.json"
    d = json.loads(p.read_text()); d["allow_closed"] = True; p.write_text(json.dumps(d))
    assert ra.main(["T-1"]) == 1 and "the PR is closed" in held_text(env)
    (env.queue / "held" / "T-1.md").unlink()
    env.stub.pr.update(state="closed", merged=True)
    env.write_item(kind="pr-body-edit")
    d = json.loads(p.read_text()); d["allow_closed"] = True; p.write_text(json.dumps(d))
    assert ra.main(["T-1"]) == 1 and "the PR is closed" in held_text(env)


def test_dry_run_rebuilds_and_signs_but_changes_nothing(env, capsys):
    env.write_item()
    assert ra.main(["T-1", "--dry-run"]) == 0
    assert fork_head(env) == env.old_head
    assert env.stub.pr["body"] == "old body"
    assert not any(m == "PATCH" for m, _p in env.stub.requests)
    assert "dry run passed" in capsys.readouterr().out
    assert not os.listdir(env.queue / "done") and not os.listdir(env.queue / "held")
    assert not (env.tmp / "ACTIONS.md").exists()
    assert_released(env)


@pytest.mark.parametrize("setup, reason", [
    (lambda c: c.stub.pr.update(state="closed"), "the PR is closed"),
    (lambda c: setattr(c.stub, "head_override", "f" * 40), "the pre-judge saw"),
    (lambda c: c.stub.comments.append({"user": {"login": "marmarek", "type": "User"},
                                       "created_at": iso(-30), "updated_at": iso(-30)}),
     "newer than last_other_activity_seen"),
    (lambda c: c.stub.reviews.append({"user": {"login": "marmarek", "type": "User"}, "submitted_at": iso(-30)}),
     "newer than last_other_activity_seen"),
    (lambda c: c.stub.review_comments.append({"user": {"login": "ben-grande", "type": "User"},
                                              "created_at": iso(-40), "updated_at": iso(-29)}),
     "newer than last_other_activity_seen"),
    (lambda c: c.stub.reviews.append({"user": {"login": "marmarek", "type": "User"}, "state": "APPROVED",
                                      "commit_id": c.stub.head(), "submitted_at": iso(-36)}),
     "approved on its current head by marmarek"),
])
def test_step2_holds(env, setup, reason):
    env.write_item(last_other_activity_seen=iso(-35))
    setup(env)
    assert ra.main(["T-1"]) == 1
    assert reason in held_text(env)
    assert fork_head(env) == env.old_head and env.stub.pr["body"] != BODY
    assert_released(env)


def test_activity_paginated_and_own_comments_ignored(env):
    env.stub.comments += [{"user": {"login": ra.ME, "type": "User"}, "created_at": iso(-1), "updated_at": iso(-1)}] * 3
    env.stub.comments.append({"user": {"login": "marmarek", "type": "User"}, "created_at": iso(-26),
                              "updated_at": iso(-26)})
    env.write_item(last_other_activity_seen=iso(-30))
    assert ra.main(["T-1"]) == 1
    assert "newer than last_other_activity_seen" in held_text(env)
    assert sum(1 for r in env.stub.requests if r[1] == "/repos/QubesOS/r/issues/1/comments") == 2


def test_a_note_after_the_seen_time_is_ignored(env):
    env.stub.comments.append({"user": {"login": "DemiMarie", "type": "User"}, "created_at": iso(-40), "updated_at": iso(-40)})
    env.write_item(last_other_activity_seen=iso(-35) + ' (DemiMarie, "Should Sequoia be used instead?"; web page read)')
    assert ra.main(["T-1"]) == 0
    assert ra.parse_time("2026-12-14T16:53:26Z") == ra.parse_time("2026-12-14T16:53:26+00:00 (note)")
    with pytest.raises(ValueError):
        ra.parse_time("yesterday")


@pytest.mark.parametrize("user", [{"login": "codecov[bot]", "type": "Bot"}, {"login": "qubesos-bot", "type": "User"},
                                  {"login": "codecov-commenter", "type": "User"}])
def test_a_bot_editing_its_ci_comment_does_not_hold_a_revision(env, user):
    env.stub.comments.append({"user": user, "created_at": iso(-40), "updated_at": iso(-1)})
    env.write_item(last_other_activity_seen=iso(-35))
    assert ra.main(["T-1"]) == 0


def test_revision_not_held_by_recent_review_already_seen(env):
    seen = iso(-1)
    env.stub.reviews.append({"user": {"login": "marmarek", "type": "User"}, "submitted_at": seen})
    env.write_item(last_other_activity_seen=seen)
    assert ra.main(["T-1"]) == 0


def test_approval_of_an_older_head_does_not_hold_a_revision(env):
    env.stub.reviews.append({"user": {"login": "marmarek", "type": "User"}, "state": "APPROVED",
                             "commit_id": "e" * 40, "submitted_at": iso(-36)})
    env.write_item(last_other_activity_seen=iso(-35))
    assert ra.main(["T-1"]) == 0


def test_body_edit_not_held_by_an_approval(env):
    env.stub.reviews.append({"user": {"login": "marmarek", "type": "User"}, "state": "APPROVED",
                             "commit_id": env.stub.head(), "submitted_at": iso(-36)})
    env.write_item(kind="pr-body-edit", last_other_activity_seen=iso(-35))
    assert ra.main(["T-1"]) == 0


def test_body_edit_not_held_by_recent_review_already_seen(env):
    seen = iso(-1)
    env.stub.reviews.append({"user": {"login": "marmarek", "type": "User"}, "submitted_at": seen})
    env.write_item(kind="pr-body-edit", last_other_activity_seen=seen)
    assert ra.main(["T-1"]) == 0


def test_checker_fail_holds(env):
    env.checker.write_text('#!/bin/sh\necho "FAIL dash: em or en dash at line 3"\necho "result: 1 failures"\nexit 1\n')
    env.write_item()
    assert ra.main(["T-1"]) == 1
    assert "FAIL dash" in held_text(env)
    assert fork_head(env) == env.old_head and env.stub.pr["body"] != BODY


@pytest.mark.parametrize("body, title_ok, reason", [
    (BODY.replace("Models used:", "Models:"), True, "Models used:"),
    (BODY.replace("Written with AI assistance.\n", ""), True, "the last line"),
    (BODY, False, "[kind:priority]"),
])
def test_mechanical_text_checks(env, body, title_ok, reason):
    (env.tmp / "body.md").write_text(body)
    env.write_item(body_sha256=hashlib.sha256(body.encode()).hexdigest())
    if not title_ok:
        env.stub.pr["title"] = "core: no tag"
        env.write_item(body_sha256=hashlib.sha256(body.encode()).hexdigest(), title="core: no tag")
    assert ra.main(["T-1"]) == 1
    assert reason in held_text(env)


@pytest.mark.parametrize("over, msg", [
    ({"decision": "hold"}, "decision is 'hold'"),
    ({"body_sha256": "0" * 64}, "body sha256"),
    ({"title": "something else [bug:low]"}, "title file"),
    ({"tree_hash": "1" * 40}, "verdict tree"),
    ({"judge_model": None}, "verdict without judge_model"),
    ({"judge_model": ""}, "verdict without judge_model"),
    ({"judge_model": "ai-gateway/gemini/gemini-4-neon"}, "'ai-gateway/gemini/gemini-4-neon' is not a Claude model"),
    ({"judge_model": ["anthropic/claude-opus-5-5"]}, "['anthropic/claude-opus-5-5'] is not a Claude model"),
])
def test_step1_refusals_write_nothing(env, over, msg, capsys):
    env.write_item(title_file=True, **over)
    assert ra.main(["T-1"]) == 2
    assert msg in capsys.readouterr().err
    assert not os.listdir(env.queue / "held") and not os.listdir(env.queue / "done")
    assert not env.stub.requests
    assert_released(env)


@pytest.mark.parametrize("marker", ["held/T-1.md", "done/T-1.md", "claimed/T-1"])
def test_not_claimed_when_marker_exists(env, marker):
    env.write_item()
    target = env.queue / marker
    target.mkdir() if marker.startswith("claimed") else target.write_text("x")
    assert ra.main(["T-1"]) == 2
    assert target.exists()
    assert fork_head(env) == env.old_head


def test_force_with_lease_rejection(env, monkeypatch):
    env.write_item()
    real_push = ra.Applier.step4_push

    def racing_push(self):
        sh("git", "checkout", "-q", "fix/x", cwd=env.work)
        commit(env.work, "someone pushed meanwhile")
        sh("git", "push", "-q", env.fork, "fix/x", cwd=env.work)
        return real_push(self)
    monkeypatch.setattr(ra.Applier, "step4_push", racing_push)
    assert ra.main(["T-1"]) == 1
    text = held_text(env)
    assert "command failed" in text and ("stale info" in text or "rejected" in text)
    raced = fork_head(env)
    assert sh("git", "-C", env.fork, "log", "-1", "--format=%s", raced) == \
        "someone pushed meanwhile"
    assert env.stub.pr["body"] != BODY
    assert "rebuilt 2 signed commit(s)" in text
    assert_released(env)


def test_not_verified_on_github_after_push_holds_before_patch(env):
    env.write_item()
    env.stub.unverified = True
    assert ra.main(["T-1"]) == 1
    text = held_text(env)
    assert "not show commit" in text and "pushed " in text
    assert env.stub.pr["body"] != BODY


def ben_pr(ctx):
    """Push two commits by Ben, signed with the scratch key as his, on top of main as pull request 855 of upstream."""
    w = ctx.work
    sh("git", "checkout", "-q", "-b", "ben", "main", cwd=w)
    ctx.originals = []
    for msg in ("libvirt device node cache", "pci device cache"):
        with open(os.path.join(w, msg.split()[0] + ".txt"), "w") as f:
            f.write(msg + "\n")
        sh("git", "add", "-A", cwd=w)
        sh("git", "commit", "-q", "-S" + ctx.fpr, "-m", msg, "-m", "Body line.", cwd=w, env=BEN_ENV)
        ctx.originals.append(sh("git", "rev-parse", "HEAD", cwd=w))
    push_pr(ctx)


def push_pr(ctx):
    sh("git", "push", "-q", "-f", ctx.upstream, "ben:refs/pull/855/head", cwd=ctx.work)


def copy_of(w, original, *commit_args):
    """Commit what is staged as our copy of original, with its message and author (git commit -C)."""
    sh("git", "commit", "-q", "--allow-empty", "-C", original, *commit_args, cwd=w, env=US_COMMITTER)
    return sh("git", "rev-parse", "HEAD", cwd=w)


def rebundle(ctx, build):
    """Rebundle the revision as our first new commit, the copies that build(work) commits and returns, then our
    second new commit."""
    w = ctx.work
    sh("git", "checkout", "-q", "-b", "carry", "main", cwd=w)
    commit(w, "first new commit")
    copies = build(w)
    ctx.new_head = commit(w, "second new commit")
    ctx.tree = sh("git", "rev-parse", "HEAD^{tree}", cwd=w)
    sh("git", "bundle", "create", "-q", ctx.bundle, "main..carry", cwd=w)
    return copies


def carry_bundle(ctx, *commit_args, change=None):
    """Rebundle with Ben's two commits rebased by us and return the copies; commit_args and change, new content for
    the file that Ben's first commit adds, make the first copy differ from its original."""
    def build(w):
        sh("git", "cherry-pick", "--no-commit", ctx.originals[0], cwd=w)
        if change is not None:
            with open(os.path.join(w, "libvirt.txt"), "w", newline="") as f:
                f.write(change)
            sh("git", "add", "-A", cwd=w)
        copies = [copy_of(w, ctx.originals[0], *commit_args)]
        sh("git", "cherry-pick", "--no-commit", ctx.originals[1], cwd=w)
        return copies + [copy_of(w, ctx.originals[1])]
    return rebundle(ctx, build)


def write_carried(ctx, carried, source=CARRIED_FROM):
    """Queue the revision of the current bundle, naming carried (copy: original) from source; None names none."""
    over = {"carried_commits": carried, "carried_from": source if carried else None}
    ctx.write_item(item_over=dict(over, head_commit=ctx.new_head, tree_hash=ctx.tree), tree_hash=ctx.tree, **over)


def test_revision_carries_listed_foreign_commits_with_their_authors_kept(env):
    ben_pr(env)
    write_carried(env, dict(zip(carry_bundle(env), env.originals)))
    assert ra.main(["T-1"]) == 0
    head = fork_head(env)
    assert sh("git", "-C", env.fork, "rev-parse", head + "^{tree}") == env.tree
    assert sh("git", "-C", env.fork, "rev-parse", head + "~4") == sh("git", "-C", env.fork, "rev-parse", "main")
    log = sh("git", "-C", env.fork, "log", "--format=%G?|%an|%ae|%ad|%cn|%ce|%s", "--date=raw", "-4", head)
    rows = [(US, "second new commit"), (BEN, "pci device cache"), (BEN, "libvirt device node cache"),
            (US, "first new commit")]
    assert log.splitlines() == ["G|%s|%s|1700000000 +0100|%s|%s|%s" % (*who, *US, s) for who, s in rows]
    carried = sh("git", "-C", env.fork, "rev-parse", head + "~2", head + "~1").split()
    done = (env.queue / "done" / "T-1.md").read_text()
    assert [ln for ln in done.splitlines() if all(x in ln for x in [CARRIED_FROM, *carried, *env.originals])]
    assert_released(env)


@pytest.mark.parametrize("listed", [0, 1])
def test_revision_still_holds_an_unlisted_foreign_commit(env, listed):
    ben_pr(env)
    copies = carry_bundle(env)
    write_carried(env, dict(zip(copies[:listed], env.originals)) or None)
    assert ra.main(["T-1"]) == 1
    assert ("commit %s is authored by Ben Grande <ben@example.invalid>, not by us; not re-signing it" % copies[listed]
            in held_text(env))
    assert fork_head(env) == env.old_head and env.stub.pr["body"] != BODY


PATCH_DIFFERS = "(git patch-id --verbatim differs)"


@pytest.mark.parametrize("commit_args, change, reason", [
    (["--author=B. Grande <ben@example.invalid>"], None, "has author B. Grande <ben@example.invalid>"),
    (["--author=Ben Grande <email>"], None, "has author Ben Grande <email>"),
    (["--date=1700000060 +0100"], None, "has author Ben Grande <ben@example.invalid> 1700000060 +0100"),
    (["--trailer", "Signed-off-by: %s <%s>" % BEN], None, "has another commit message than its original"),
    ([], "libvirt device node cache, changed on the way\n", PATCH_DIFFERS),
    ([], "libvirt  device node cache\n", PATCH_DIFFERS),
], ids=["name", "email", "date", "message", "content", "spacing"])
def test_revision_holds_a_carried_commit_unlike_its_original(env, commit_args, change, reason):
    ben_pr(env)
    write_carried(env, dict(zip(carry_bundle(env, *commit_args, change=change), env.originals)))
    assert ra.main(["T-1"]) == 1
    assert reason in held_text(env)
    assert fork_head(env) == env.old_head and env.stub.pr["body"] != BODY


@pytest.mark.parametrize("tail, reason", [("merge", "has 2 parents; only a one-parent commit is carried"),
                                          ("empty", "makes no change; only a change is carried")])
def test_revision_holds_a_carried_commit_without_a_change_of_its_own(env, tail, reason):
    ben_pr(env)
    w = env.work
    if tail == "merge":
        sh("git", "checkout", "-q", "-b", "side", "main", cwd=w)
        commit(w, "side change", who=BEN)
        sh("git", "checkout", "-q", "ben", cwd=w)
        sh("git", "merge", "-q", "--no-ff", "-m", "Merge side", "side", cwd=w, env=BEN_ENV)
    else:
        sh("git", "commit", "-q", "--allow-empty", "-m", "Nothing yet", cwd=w, env=BEN_ENV)
    original = sh("git", "rev-parse", "HEAD", cwd=w)
    push_pr(env)
    write_carried(env, dict.fromkeys(rebundle(env, lambda w: [copy_of(w, original)]), original))
    assert ra.main(["T-1"]) == 1
    assert reason in held_text(env)
    assert fork_head(env) == env.old_head and env.stub.pr["body"] != BODY


def test_revision_holds_a_carried_commit_already_on_the_base_branch(env):
    w, dev = env.work, ("Upstream Dev", "dev@example.invalid")
    sh("git", "checkout", "-q", "main", cwd=w)
    reverted = commit(w, "feature commit", who=dev)
    sh("git", "revert", "--no-edit", reverted, cwd=w,
       env=dict(US_COMMITTER, GIT_AUTHOR_NAME=dev[0], GIT_AUTHOR_EMAIL=dev[1]))
    sh("git", "push", "-q", env.upstream, "main", cwd=w)
    ben_pr(env)

    def build(w):
        sh("git", "cherry-pick", "--no-commit", reverted, cwd=w)
        return [copy_of(w, reverted)]
    write_carried(env, dict.fromkeys(rebundle(env, build), reverted))
    assert ra.main(["T-1"]) == 1
    assert "the original %s of carried commit" % reverted in held_text(env)
    assert "is already on main" in held_text(env)
    assert fork_head(env) == env.old_head and env.stub.pr["body"] != BODY


@pytest.mark.parametrize("rebundle_first, listed, source, reason", [
    (False, [("orig1", "orig1")], CARRIED_FROM, "is not one of the 2 commits between main and the bundle head"),
    (False, [("head", "head")], CARRIED_FROM, "is authored by us; only someone else's commit is carried"),
    (True, [("copy1", "orig1"), ("copy2", "orig2")], "QubesOS/r#856", "cannot fetch QubesOS/r#856"),
    (True, [("copy1", "copy1"), ("copy2", "orig2")], CARRIED_FROM, "is not in QubesOS/r#855"),
])
def test_revision_holds_a_wrongly_listed_carried_commit(env, rebundle_first, listed, source, reason):
    ben_pr(env)
    named = {"orig1": env.originals[0], "orig2": env.originals[1], "head": env.new_head}
    if rebundle_first:
        named.update(zip(("copy1", "copy2"), carry_bundle(env)))
    write_carried(env, {named[c]: named[o] for c, o in listed}, source)
    assert ra.main(["T-1"]) == 1
    assert reason in held_text(env)
    assert fork_head(env) == env.old_head and env.stub.pr["body"] != BODY


@pytest.mark.parametrize("item_carry, verdict_carry, msg", [
    (CARRY, {}, "item carried_commits"),
    (CARRY, dict(CARRY, carried_from="QubesOS/r#856"), "item carried_from"),
    *[(c, c, msg) for c, msg in [
        (dict(CARRY, carried_from="other/r#855"), "is not a pull request of QubesOS/r"),
        (dict(CARRY, carried_from=CARRIED_FROM + "x"), "is not a pull request"),
        ({"carried_from": CARRIED_FROM}, "as full commit IDs"),
        (dict(CARRY, carried_commits={"a" * 12: "b" * 40}), "as full commit IDs"),
        (dict(CARRY, carried_commits=["a" * 40]), "as full commit IDs"),
        (dict(CARRY, carried_commits={"a" * 40: "b" * 40, "c" * 40: "b" * 40}), "to the same original"),
    ]],
])
def test_malformed_carried_commits_refuse(env, capsys, item_carry, verdict_carry, msg):
    env.write_item(item_over=item_carry, **verdict_carry)
    assert ra.main(["T-1"]) == 2
    assert msg in capsys.readouterr().err
    assert not os.listdir(env.queue / "held") and not os.listdir(env.queue / "done")
    assert fork_head(env) == env.old_head and not env.stub.requests
    assert_released(env)


@pytest.mark.parametrize("failing", ["patch_fail", "comment_fail"])
def test_token_never_in_argv_logs_or_errors(env, capsys, failing):
    env.write_item(title_file=True, reply=failing == "comment_fail")
    setattr(env.stub, failing, True)
    assert ra.main(["T-1"]) == 1
    out = capsys.readouterr()
    held = held_text(env)
    assert "HTTP 500" in held and "***" in held
    assert "Bearer " + TOKEN in env.stub.auth
    actions = (env.tmp / "ACTIONS.md").read_text() if (env.tmp / "ACTIONS.md").exists() else ""
    for blob in [out.out, out.err, held, actions] + [" ".join(a) for a in env.argvs]:
        assert TOKEN not in blob
    assert ("posted the reply" not in actions) and (bool(actions) == (failing == "comment_fail"))


def test_token_reaches_git_only_through_environment(env, monkeypatch):
    seen_env = []
    real = ra.subprocess.run

    def spy(argv, *a, **kw):
        if argv[:1] == ["git"] and ("push" in argv or "fetch" in argv):
            seen_env.append(kw.get("env") or {})
        return real(argv, *a, **kw)
    monkeypatch.setattr(ra.subprocess, "run", spy)
    env.write_item()
    assert ra.main(["T-1"]) == 0
    assert seen_env and all(TOKEN not in e.get("GIT_CONFIG_VALUE_0", "") and
                            e.get("GIT_CONFIG_VALUE_0", "").startswith("Authorization: Basic ")
                            for e in seen_env if "GIT_CONFIG_VALUE_0" in e)
    for blob in [" ".join(a) for a in env.argvs] + [(env.tmp / "ACTIONS.md").read_text(),
                                                   (env.queue / "done" / "T-1.md").read_text()]:
        assert TOKEN not in blob


def our_replies(ctx):
    return [c for c in ctx.stub.comments if c["user"]["login"] == ra.ME and c["body"] == REPLY]


def pushes(ctx):
    return [a for a in ctx.argvs if a[:1] == ["git"] and "push" in a]


@pytest.mark.parametrize("kind", ["pr-revision", "pr-body-edit"])
def test_reply_posted_after_the_change(env, kind):
    env.write_item(kind=kind, reply=True)
    assert ra.main(["T-1"]) == 0
    assert env.stub.pr["body"] == BODY and len(our_replies(env)) == 1
    url = our_replies(env)[0]["html_url"]
    order = [r for r in env.stub.requests if r[0] in ("PATCH", "POST")]
    assert order == [("PATCH", "/repos/QubesOS/r/pulls/1"), ("POST", "/repos/QubesOS/r/issues/1/comments")]
    assert ("GET", "/repos/QubesOS/r/issues/comments/%d" % our_replies(env)[0]["id"]) in env.stub.requests
    assert len(pushes(env)) == (1 if kind == "pr-revision" else 0)
    done = (env.queue / "done" / "T-1.md").read_text()
    assert "- reply comment: " + url in done and REPLY_SHA in done
    assert ["--kind", "reply", "--repo", "QubesOS/r"] in [ln.split()[:4] for ln in
                                                         (env.tmp / "check.args").read_text().splitlines()]
    assert "posted the reply " + url in (env.tmp / "ACTIONS.md").read_text()
    assert_released(env)


def test_dry_run_checks_the_reply_but_posts_nothing(env, capsys):
    env.stub.comments.append({"user": {"login": ra.ME, "type": "User"}, "created_at": iso(-1),
                              "updated_at": iso(-1), "body": "an older reply", "html_url": "u"})
    env.write_item(kind="pr-body-edit", reply=True)
    assert ra.main(["T-1", "--dry-run"]) == 0
    assert "would post the reply" in capsys.readouterr().out
    assert not any(m in ("PATCH", "POST") for m, _p in env.stub.requests)
    assert "--kind reply" in (env.tmp / "check.args").read_text()
    assert not os.listdir(env.queue / "done") and not os.listdir(env.queue / "held")


@pytest.mark.parametrize("reply, over, msg", [
    (True, {"reply_sha256": "0" * 64}, "reply sha256"),
    (True, {"reply_sha256": None}, "must come together"),
    (False, {"reply_sha256": REPLY_SHA}, "must come together"),
])
def test_reply_step1_refusals(env, capsys, reply, over, msg):
    env.write_item(reply=reply, **over)
    assert ra.main(["T-1"]) == 2
    assert msg in capsys.readouterr().err
    assert not os.listdir(env.queue / "held") and not os.listdir(env.queue / "done")
    assert fork_head(env) == env.old_head and not env.stub.requests
    assert_released(env)


@pytest.mark.parametrize("reply_text, reason", [
    (REPLY, "FAIL ai-tells"),
    (REPLY.replace("Written with AI assistance", "Thanks"), "does not start with 'Written with AI assistance'"),
])
def test_reply_text_checks_hold_before_any_change(env, reply_text, reason):
    if reason.startswith("FAIL"):
        env.checker.write_text('#!/bin/sh\ncase "$2" in reply) echo "FAIL ai-tells: helpdesk opener"; exit 1;; esac\n'
                               'echo "result: 0 failures"\n')
    (env.tmp / "reply.txt").write_text(reply_text)
    env.write_item(reply=True, reply_sha256=hashlib.sha256(reply_text.encode()).hexdigest())
    assert ra.main(["T-1"]) == 1
    assert reason in held_text(env)
    assert fork_head(env) == env.old_head and env.stub.pr["body"] != BODY
    assert not any(m in ("PATCH", "POST") for m, _p in env.stub.requests)


def test_existing_identical_reply_holds_without_posting(env):
    env.stub.comments.append({"id": 1, "user": {"login": ra.ME, "type": "User"}, "created_at": iso(-1),
                              "updated_at": iso(-1), "body": REPLY,
                              "html_url": "https://github.com/QubesOS/r/pull/1#issuecomment-1"})
    env.write_item(reply=True)
    assert ra.main(["T-1"]) == 1
    text = held_text(env)
    assert "already exists (https://github.com/QubesOS/r/pull/1#issuecomment-1)" in text
    assert len(our_replies(env)) == 1 and not pushes(env)
    assert fork_head(env) == env.old_head and env.stub.pr["body"] != BODY


def test_reply_post_failure_after_push_holds_and_never_pushes_again(env):
    env.write_item(reply=True)
    env.stub.comment_fail = True
    assert ra.main(["T-1"]) == 1
    text = held_text(env)
    assert "Already live on the PR: the pushed commits and the body. Only the reply is missing." in text
    assert str(env.tmp / "reply.txt") in text and REPLY_SHA in text and "HTTP 500" in text
    assert fork_head(env) != env.old_head and env.stub.pr["body"] == BODY and not our_replies(env)
    assert len(pushes(env)) == 1

    env.stub.comment_fail = False
    assert ra.main(["T-1"]) == 2
    assert len(pushes(env)) == 1 and not our_replies(env)



@pytest.mark.parametrize("body, disclose, ok", [
    ("Fix.\n\nWritten with AI assistance: AI models wrote the patch and this text, and I ran the tests by hand.\n", True, True),
    ("Fix.\n\nModels used: patch by Claude Opus 5.5, text by Claude Opus 5.5.\nWritten with AI assistance.\n", True, True),
    ("Fix.\n\nModels used: text by Claude Opus 5.5.\n", False, True),
    ("Fix.\n\nWritten with AI assistance.\n", True, False),
    ("Fix.\n", False, False),
])
def test_disclosure_forms(body, disclose, ok):
    assert (ra.disclosure_problems(body, disclose) == []) is ok
