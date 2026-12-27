import base64
import datetime
import hashlib
import json
import os
import re
import secrets
import shutil
import subprocess
import sys
import tempfile
import threading
import urllib.parse
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.environ.get("RESUBMIT_APPLY_DIR", os.path.join(HERE, "..", "OPS-RESUBMIT-APPLY-REPLY")))
sys.path.insert(0, HERE)

import post_apply as pa  # noqa: E402

TOKEN = "gh" + "p_" + secrets.token_hex(18)
ME = pa.ME
US = (ME, "133955468+faycalbaklouti@users.noreply.github.com")
SLUG = "QubesOS/r"
REPO_URL = "https://github.com/" + SLUG
SEC_LEAD = ("Security grounds: a malicious qube that controls only its own qrexec calls can reach a second service "
            "in the target qube. Shown on Qubes OS 4.3.2.")
MODELS = "Models used: finding by Claude Fable 5.2, patch by Claude Fable 5.2, text by Claude Fable 5.2."
PR_TITLE = "firewall: limit the example to one port [sec:low]"
PR_BODY = SEC_LEAD + "\n\nThe policy line now names the port.\n\n" + MODELS + "\nWritten with AI assistance.\n"
ISSUE_PROOF = "https://github.com/faycalbaklouti/qubes-os-security-lab/blob/" + "a" * 40 + "/proofs/Test_1.0-x/README.md"
ISSUE_TITLE = "Paranoid restore can assign a device [sec:mid]"
ISSUE_BODY = ("### Qubes OS release\n\nR4.3\n\n### Brief summary\n\n" + SEC_LEAD + "\n\n### Steps to reproduce\n\n1. x\n\n"
              "### Expected behavior\n\nRefused.\n\n### Actual behavior\n\nAssigned.\n\n### Additional information\n\n"
              + ISSUE_PROOF + "\n\n" + MODELS + "\nWritten with AI assistance.\n")
COMMENT = "The start-up side is covered by the new PR.\n\nWritten with AI assistance (text by Claude Fable 5.2).\n"
OLD_TITLE, NEW_TITLE = "core: old title [sec:low]", "core: clearer title [sec:low]"
BODIES = {"comment": COMMENT, "reply": COMMENT, "issue-edit": PR_BODY, "new-issue": ISSUE_BODY, "new-pr": PR_BODY}
BEN = ("Ben Grande", "ben@example.invalid")
BEN_ENV = {"GIT_AUTHOR_NAME": BEN[0], "GIT_AUTHOR_EMAIL": BEN[1], "GIT_COMMITTER_NAME": BEN[0],
           "GIT_COMMITTER_EMAIL": BEN[1], "GIT_AUTHOR_DATE": "1700000000 +0100"}
US_COMMITTER = {"GIT_COMMITTER_NAME": US[0], "GIT_COMMITTER_EMAIL": US[1]}
CARRIED_FROM = SLUG + "#855"
CARRY = {"carried_commits": {"a" * 40: "b" * 40}, "carried_from": CARRIED_FROM}
# Item and verdict both carry each of these; step 1 refuses it with the message.
CARRY_REFUSALS = [
    (dict(CARRY, carried_from="other/r#855"), "is not a pull request of QubesOS/r"),
    *[(dict(CARRY, carried_from=SLUG + n), "is not a pull request")
      for n in ("#855x", "#855\n", "#0", "#\u0668\u0665\u0665")],
    ({"carried_from": CARRIED_FROM}, "as full commit IDs"),
    *[({"carried_commits": falsy}, "is not a pull request") for falsy in ([], {}, "", 0, False)],
    ({"carried_from": ""}, "is not a pull request"),
    *[(dict(CARRY, carried_commits=c), "as full commit IDs") for c in (
        {"a" * 12: "b" * 40}, ["a" * 40], {"a" * 40: "b" * 41}, {"a" * 40: int("1" * 40)}, {"a" * 41: "b" * 40})],
    (dict(CARRY, carried_commits={"a" * 40: "b" * 40, "c" * 40: "b" * 40}), "to the same original"),
]


def iso(delta_hours=0):
    t = datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(hours=delta_hours)
    return t.strftime("%Y-%m-%dT%H:%M:%SZ")


def sha(text):
    return hashlib.sha256(text.encode()).hexdigest()


def sh(*argv, cwd=None, env=None):
    return subprocess.run(argv, cwd=cwd, env=dict(os.environ, **(env or {})), check=True,
                          capture_output=True, text=True).stdout.strip()


def commit(repo, msg, who=US):
    with open(os.path.join(repo, msg.split()[0] + ".txt"), "w") as f:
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
       "Post Apply Test <t@example.invalid>", "ed25519", "sign", "0", env=env)
    fpr = [ln.split(":")[9] for ln in sh("gpg", "--with-colons", "--list-keys", env=env).splitlines()
           if ln.startswith("fpr")][0]
    yield home, fpr
    subprocess.run(["gpgconf", "--kill", "all"], env=dict(os.environ, GNUPGHOME=home))
    shutil.rmtree(home, ignore_errors=True)


class FakeGitHub:
    """REST and GraphQL stand-in; PR heads and commit signatures come from the bare fork repository."""

    def __init__(self, upstream, fork):
        self.upstream, self.fork = upstream, fork
        self.fork_exists, self.fork_wait = True, 0
        self.issues, self.comments, self.reviews = {}, [], []
        self.fail, self.graphql, self.requests, self.auth = {}, [], [], set()
        self.unverified = self.crlf = False
        self.next_id = 9000
        self.other_forks = {}

    def stored(self, text):
        return text.replace("\n", "\r\n") if self.crlf else text

    def add_issue(self, slug, n, pr=False, user="marmarek", **kw):
        d = {"number": n, "title": OLD_TITLE, "body": "old body", "state": "open",
             "user": {"login": user, "type": "User"},
             "html_url": "https://github.com/%s/%s/%d" % (slug, "pull" if pr else "issues", n)}
        if pr:
            d["pull_request"] = {"url": "x"}
        d.update(kw)
        self.issues[(slug, n)] = d
        return d

    def add_comment(self, slug, n, at, user="marmarek", body="a comment", review=False, typ="User", reply_to=None):
        self.next_id += 1
        c = {"id": self.next_id, "slug": slug, "number": n, "review": review, "user": {"login": user, "type": typ},
             "created_at": at, "updated_at": at, "body": body, "in_reply_to_id": reply_to,
             "html_url": "https://github.com/%s/issues/%d#issuecomment-%d" % (slug, n, self.next_id)}
        self.comments.append(c)
        return c

    def fork_repo(self):
        return {"full_name": "%s/r" % ME, "fork": True, "parent": {"full_name": SLUG}, "source": {"full_name": SLUG},
                "clone_url": "file://" + self.fork}

    def page(self, h, path, query, items):
        n = int(query.get("page", ["1"])[0])
        more = len(items) > n * 2
        query = dict(query, page=[str(n + 1)])
        link = '<http://%s:%d%s?%s>; rel="next"' % (*h.server.server_address, path,
                                                   urllib.parse.urlencode(query, doseq=True))
        return 200, items[(n - 1) * 2:n * 2], link if more else None

    def new_number(self, slug):
        return 1 + max([n for s, n in self.issues if s == slug] or [100])

    def handle(self, h, body):
        u = urllib.parse.urlparse(h.path)
        p, m, q = u.path, h.command, urllib.parse.parse_qs(u.query)
        auth = h.headers.get("Authorization")
        self.auth.add(auth)
        self.requests.append((m, p))
        if (m, p) in self.fail:
            return self.fail[(m, p)], {"message": "boom", "echo": auth}, None
        if p == "/graphql":
            self.graphql_payload = body
            inp = body["variables"]["input"]
            self.graphql.append(inp)
            if inp.get("repositoryId") != "R_kgDOAeTFYg" or self.fail.get("graphql"):
                return 200, {"errors": [{"message": "denied for " + auth}]}, None
            d = self.add_issue("QubesOS/qubes-issues", self.new_number("QubesOS/qubes-issues"), user=ME,
                               title=inp["title"], body=self.stored(inp["body"]))
            return 200, {"data": {"createIssue": {"issue": {"number": d["number"], "url": d["html_url"]}}}}, None
        if p == "/repos/%s/r" % ME:
            if self.fork_exists and self.fork_wait == 0:
                return 200, self.fork_repo(), None
            self.fork_wait -= 1 if self.fork_exists else 0
            return 404, {"message": "Not Found"}, None
        if p == "/repos/%s/forks" % SLUG and m == "POST":
            self.fork_exists = True
            return 202, self.fork_repo(), None
        mt = re.fullmatch(r"/repos/%s/r/commits/(\w+)" % ME, p)
        if mt:
            good = not self.unverified and sh("git", "-C", self.fork, "log", "-1", "--format=%G?", mt.group(1)) == "G"
            return 200, {"commit": {"verification": {"verified": good, "reason": "valid" if good else "unsigned"}}}, None
        mt = re.fullmatch(r"/repos/([\w.-]+/[\w.-]+)(/.*)?", p)
        if not mt:
            return 404, {"message": "Not Found"}, None
        slug, rest = mt.group(1), mt.group(2) or ""
        if rest == "" and slug in self.other_forks:
            root = {"full_name": self.other_forks[slug]}
            return 200, {"full_name": slug, "fork": True, "parent": root, "source": root, "clone_url": "file://" + self.upstream}, None
        if rest == "":
            return 200, {"full_name": slug, "fork": False, "clone_url": "file://" + self.upstream}, None
        if rest == "/issues" and m == "GET":
            items = [i for (s, _n), i in sorted(self.issues.items()) if s == slug
                     and i["user"]["login"] == q.get("creator", [i["user"]["login"]])[0]]
            return self.page(h, p, q, items)
        if rest == "/issues" and m == "POST":
            d = self.add_issue(slug, self.new_number(slug), user=ME, title=body["title"], body=self.stored(body["body"]))
            return 201, d, None
        if rest == "/pulls" and m == "GET":
            items = [i for (s, _n), i in sorted(self.issues.items()) if s == slug and i.get("head_label") == q["head"][0]]
            return self.page(h, p, q, items)
        if rest == "/pulls" and m == "POST":
            owner, branch = body["head"].split(":", 1)
            head = subprocess.run(["git", "-C", self.fork, "rev-parse", "--verify", "-q", "refs/heads/" + branch],
                                  capture_output=True, text=True).stdout.strip()
            if not head:
                return 422, {"message": "head not found"}, None
            d = self.add_issue(slug, self.new_number(slug), pr=True, user=ME, title=body["title"],
                               body=self.stored(body["body"]),
                               head_label=body["head"], draft=body.get("draft", False),
                               maintainer_can_modify=body.get("maintainer_can_modify", False),
                               head={"ref": branch, "sha": head, "repo": {"full_name": "%s/r" % owner}},
                               base={"ref": body["base"]})
            return 201, d, None
        mt = re.fullmatch(r"/(issues|pulls)/(\d+)", rest)
        if mt and (slug, int(mt.group(2))) in self.issues:
            d = self.issues[(slug, int(mt.group(2)))]
            if m == "PATCH":
                d.update(body)
                if "body" in body:
                    d["body"] = self.stored(body["body"])
            return 200, d, None
        mt = re.fullmatch(r"/(issues|pulls)/(\d+)/(comments|reviews)", rest)
        if mt and m == "GET":
            n, review = int(mt.group(2)), mt.group(1) == "pulls"
            if mt.group(3) == "reviews":
                return self.page(h, p, q, [r for r in self.reviews if (r["slug"], r["number"]) == (slug, n)])
            return self.page(h, p, q, [c for c in self.comments
                                       if (c["slug"], c["number"], c["review"]) == (slug, n, review)])
        if mt and m == "POST" and mt.group(1) == "issues":
            return 201, self.add_comment(slug, int(mt.group(2)), iso(), user=ME, body=self.stored(body["body"])), None
        mt = re.fullmatch(r"/pulls/(\d+)/comments/(\d+)/replies", rest)
        if mt and m == "POST":
            return 201, self.add_comment(slug, int(mt.group(1)), iso(), user=ME, body=self.stored(body["body"]),
                                         review=True,
                                         reply_to=int(mt.group(2))), None
        mt = re.fullmatch(r"/(issues|pulls)/comments/(\d+)", rest)
        if mt:
            want_review = mt.group(1) == "pulls"
            found = [c for c in self.comments if c["id"] == int(mt.group(2)) and c["review"] == want_review]
            if not found:
                return 404, {"message": "Not Found"}, None
            if m == "PATCH" and "body" in (body or {}):
                found[0]["body"] = self.stored(body["body"])
            return 200, found[0], None
        return 404, {"message": "Not Found"}, None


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
    sh("git", "checkout", "-q", "-b", "new-fix", cwd=work)
    commit(work, "first fix commit")
    head = commit(work, "second fix commit")
    tree = sh("git", "rev-parse", "HEAD^{tree}", cwd=work)
    bundle = str(tmp_path / "lane" / "fix.bundle")
    os.makedirs(tmp_path / "lane")
    sh("git", "bundle", "create", "-q", bundle, "main..new-fix", cwd=work)

    queue = tmp_path / "queue"
    for d in ("items", "verdicts", "held", "done", "claimed"):
        (queue / d).mkdir(parents=True)
    (tmp_path / "ghub").write_text("user  " + TOKEN + "\n")
    (tmp_path / "check.args").write_text("")
    checker = tmp_path / "style-check"
    checker.write_text('#!/bin/sh\necho "$@" >> %s\necho "result: 0 failures, 0 warnings"\n' % (tmp_path / "check.args"))
    checker.chmod(0o755)
    logger = tmp_path / "log_action.sh"
    logger.write_text('#!/bin/sh\nprintf -- "- %%s\\n" "$*" >> %s\n' % (tmp_path / "ACTIONS.md"))
    logger.chmod(0o755)

    gh = FakeGitHub(upstream, fork)
    seen = iso(-30)
    gh.add_issue(SLUG, 5, title="Firewall stops on restart [bug:low]")
    gh.add_comment(SLUG, 5, seen)
    gh.add_issue(SLUG, 1, pr=True, title="someone's change")
    review_comment = gh.add_comment(SLUG, 1, seen, review=True, body="why this line?")
    gh.reviews.append({"slug": SLUG, "number": 1, "user": {"login": "marmarek", "type": "User"}, "submitted_at": seen})
    gh.add_issue(SLUG, 7, user=ME)
    gh.add_issue(SLUG, 8, pr=True, user=ME)

    class H(BaseHTTPRequestHandler):
        def log_message(self, *a):
            pass

        def _do(self):
            n = int(self.headers.get("Content-Length") or 0)
            code, payload, link = gh.handle(self, json.loads(self.rfile.read(n)) if n else None)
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
                 "RESUBMIT_SIGNING_KEY": fpr, "RESUBMIT_POLL_DELAY": "0", "POST_APPLY_FORK_TRIES": "3"}.items():
        monkeypatch.setenv(k, v)

    argvs, git_envs = [], []
    real_run = subprocess.run

    def recording_run(argv, *a, **kw):
        if threading.current_thread() is threading.main_thread():
            argvs.append(list(argv))
            if argv[:1] == ["git"]:
                git_envs.append(kw.get("env") or {})
        return real_run(argv, *a, **kw)
    monkeypatch.setattr(subprocess, "run", recording_run)

    ctx = type("Ctx", (), {})()
    ctx.__dict__.update(tmp=tmp_path, queue=queue, gh=gh, fork=fork, work=work, head=head, tree=tree, argvs=argvs,
                        git_envs=git_envs, checker=checker, seen=seen, review_id=review_comment["id"], server=server)

    def write_item(kind, body=None, item_over=None, **verdict_over):
        lane = tmp_path / "lane"
        body = BODIES[kind] if body is None else body
        (lane / "body.md").write_text(body)
        item = {"id": "T-1", "lane": "T", "kind": kind, "planned": [str(lane / "body.md")], "proof": "",
                "not_before": "", "notes": ""}
        verdict = {"decision": "post", "reason": "ok", "checked_at": iso(), "judge_model": "anthropic/claude-fable-5-2",
                   "body_file": str(lane / "body.md"), "body_sha256": sha(body), "grounds_check": "pass"}
        numbered = {"comment": "%s#5", "reply": "%s#1", "issue-edit": "%s#7", "close-with-comment": "%s#8",
                    "pr-withdraw": "%s#8"}
        if kind in numbered:
            target = numbered[kind] % SLUG
            item["target"] = target
            verdict.update(target=target, target_state_seen="open", last_other_activity_seen=seen)
        if kind == "reply":
            item["in_reply_to"] = verdict["in_reply_to"] = ctx.review_id
        if kind == "issue-edit":
            live = gh.issues[(SLUG, 7)]
            item["title"] = NEW_TITLE
            verdict.update(title=NEW_TITLE, old_title_sha256=sha(live["title"]), old_body_sha256=sha(live["body"]))
        if kind == "new-issue":
            issue = dict(target="QubesOS/qubes-issues", title=ISSUE_TITLE, template=pa.BUG_TEMPLATE, proof=ISSUE_PROOF)
            item.update(issue)
            verdict.update(issue, qsb_impact_reviews=[ASTRA_REVIEW, NEON_REVIEW])
        if kind == "new-pr":
            (lane / "title.txt").write_text(PR_TITLE + "\n")
            item.update(target=SLUG + " (new PR against main)", branch="fix/new", base="main", tree_hash=tree,
                        planned=item["planned"] + [bundle, str(lane / "title.txt")])
            verdict.update(target=SLUG, title=PR_TITLE, title_file=str(lane / "title.txt"), head_commit=head,
                           tree_hash=tree)
        item.update(item_over or {})
        verdict.update(verdict_over)
        for d in (item, verdict):
            for k in [k for k, v in d.items() if v is None]:
                del d[k]
        (queue / "items" / "T-1.json").write_text(json.dumps(item))
        (queue / "verdicts" / "T-1.json").write_text(json.dumps(verdict))
    ctx.write_item = write_item
    yield ctx
    server.shutdown()


def held_text(ctx):
    return (ctx.queue / "held" / "T-1.md").read_text()


def changes(ctx):
    return [r for r in ctx.gh.requests if r[0] in ("POST", "PATCH")]


def fork_branch(ctx, branch="fix/new"):
    return subprocess.run(["git", "-C", ctx.fork, "rev-parse", "--verify", "-q", "refs/heads/" + branch],
                          capture_output=True, text=True).stdout.strip()


def style_calls(ctx):
    return [ln.split() for ln in (ctx.tmp / "check.args").read_text().splitlines()]


def assert_released(ctx):
    assert not (ctx.queue / "claimed" / "T-1").exists()
    assert not (ctx.tmp / "scratch" / "T-1").exists()


def assert_nothing_changed(ctx):
    assert not changes(ctx) and not fork_branch(ctx) and not ctx.gh.graphql


def ours(ctx, body):
    return [c for c in ctx.gh.comments if c["user"]["login"] == ME and c["body"] == body]


def test_comment_happy_path(env):
    env.write_item("comment")
    assert pa.main(["T-1"]) == 0
    [c] = ours(env, COMMENT)
    assert (c["number"], c["review"]) == (5, False)
    assert changes(env) == [("POST", "/repos/QubesOS/r/issues/5/comments")]
    assert ("GET", "/repos/QubesOS/r/issues/comments/%d" % c["id"]) in env.gh.requests
    assert style_calls(env)[0][:5] == ["--kind", "comment", "--repo", SLUG, str(env.tmp / "scratch" / "T-1" / "body.md")]
    done = (env.queue / "done" / "T-1.md").read_text()
    assert "- result: " + c["html_url"] in done and sha(COMMENT) in done
    assert c["html_url"] in (env.tmp / "ACTIONS.md").read_text()
    assert_released(env)


def test_reply_goes_into_the_review_thread(env):
    env.write_item("reply")
    assert pa.main(["T-1"]) == 0
    [c] = ours(env, COMMENT)
    assert c["review"] and c["in_reply_to_id"] == env.review_id
    assert changes(env) == [("POST", "/repos/QubesOS/r/pulls/1/comments/%d/replies" % env.review_id)]
    assert ("GET", "/repos/QubesOS/r/pulls/comments/%d" % c["id"]) in env.gh.requests
    assert style_calls(env)[0][:2] == ["--kind", "reply"]


@pytest.mark.parametrize("kind", ["close-with-comment", "pr-withdraw"])
def test_close_posts_the_comment_then_closes_our_pr(env, kind):
    env.write_item(kind, body=COMMENT)
    assert pa.main(["T-1"]) == 0
    [c] = ours(env, COMMENT)
    assert c["number"] == 8
    assert changes(env) == [("POST", "/repos/QubesOS/r/issues/8/comments"), ("PATCH", "/repos/QubesOS/r/issues/8")]
    assert env.gh.issues[(SLUG, 8)]["state"] == "closed" and "state_reason" not in env.gh.issues[(SLUG, 8)]
    assert style_calls(env)[0][:2] == ["--kind", "comment"]
    done = (env.queue / "done" / "T-1.md").read_text()
    assert "and closed https://github.com/QubesOS/r/pull/8" in done and "posted the comment" in done


def test_close_of_our_issue_sets_the_approved_reason(env):
    env.write_item("close-with-comment", body=COMMENT, item_over={"target": SLUG + "#7", "state_reason": "not_planned"},
                   target=SLUG + "#7", state_reason="not_planned")
    assert pa.main(["T-1"]) == 0
    assert env.gh.issues[(SLUG, 7)]["state"] == "closed" and env.gh.issues[(SLUG, 7)]["state_reason"] == "not_planned"


@pytest.mark.parametrize("item_over, over, reason", [
    ({"target": SLUG + "#5", "state_reason": "completed"}, {"target": SLUG + "#5", "state_reason": "completed"},
     "we close only our own PRs and issues"),
    ({"state_reason": "completed"}, {"state_reason": "completed"}, "a PR is closed without a state_reason"),
])
def test_close_holds_before_any_change(env, item_over, over, reason):
    env.write_item("close-with-comment", body=COMMENT, item_over=item_over, **over)
    assert pa.main(["T-1"]) == 1
    assert reason in held_text(env)
    assert not changes(env) and env.gh.issues[(SLUG, 8)]["state"] == "open"


@pytest.mark.parametrize("item_over, over, msg", [
    ({"after": ["T-0"]}, {}, "waits until T-0 is posted"),
    ({"state_reason": "duplicate"}, {"state_reason": "duplicate"}, "state_reason must be one of"),
    ({"state_reason": "not_planned"}, {}, "differs from the verdict's"),
    ({}, {"target_state_seen": "closed"}, "must have seen the target open"),
])
def test_close_refusals_write_nothing(env, capsys, item_over, over, msg):
    env.write_item("close-with-comment", body=COMMENT, item_over=item_over, **over)
    assert pa.main(["T-1"]) == 2
    assert msg in capsys.readouterr().err
    assert not changes(env) and not list((env.queue / "held").iterdir()) and not list((env.queue / "done").iterdir())


def test_close_after_its_first_item_is_posted(env):
    (env.queue / "done" / "T-0.md").write_text("posted\n")
    env.write_item("close-with-comment", body=COMMENT, item_over={"after": ["T-0"]})
    assert pa.main(["T-1"]) == 0
    assert env.gh.issues[(SLUG, 8)]["state"] == "closed"


@pytest.mark.parametrize("number, check_kind", [(7, "issue"), (8, "pr-body")])
def test_issue_edit_sets_title_and_body(env, number, check_kind):
    live = env.gh.issues[(SLUG, number)]
    env.write_item("issue-edit", item_over={"target": "%s#%d" % (SLUG, number)}, target="%s#%d" % (SLUG, number),
                   old_title_sha256=sha(live["title"]), old_body_sha256=sha(live["body"]))
    assert pa.main(["T-1"]) == 0
    assert (live["title"], live["body"]) == (NEW_TITLE, PR_BODY)
    assert changes(env) == [("PATCH", "/repos/QubesOS/r/issues/%d" % number)]
    assert style_calls(env)[0][:6] == ["--kind", check_kind, "--repo", SLUG, "--title", "core:"]
    assert "--sec" in style_calls(env)[0]


def test_issue_edit_body_only_keeps_the_title(env):
    env.write_item("issue-edit", item_over={"title": None}, title=OLD_TITLE)
    assert pa.main(["T-1"]) == 0
    live = env.gh.issues[(SLUG, 7)]
    assert (live["title"], live["body"]) == (OLD_TITLE, PR_BODY)


def test_comment_edit_issue_comment(env):
    old_c = env.gh.add_comment(SLUG, 5, iso(-40), user=ME, body="old issue comment\n")
    env.write_item("comment-edit", body=COMMENT,
                   item_over={"target": "%s#5" % SLUG, "comment_id": old_c["id"]},
                   target="%s#5" % SLUG, target_state_seen="open", last_other_activity_seen=env.seen,
                   comment_id=old_c["id"], old_body_sha256=sha(old_c["body"]))
    assert pa.main(["T-1"]) == 0
    assert old_c["body"] == COMMENT
    assert changes(env) == [("PATCH", "/repos/QubesOS/r/issues/comments/%d" % old_c["id"])]


def test_comment_edit_pull_review_comment(env):
    old_c = env.gh.add_comment(SLUG, 1, iso(-40), user=ME, body="old review comment\n", review=True)
    env.write_item("comment-edit", body=COMMENT,
                   item_over={"target": "%s#1" % SLUG,
                              "target_url": "https://github.com/%s/pull/1#discussion_r%d" % (SLUG, old_c["id"]),
                              "comment_id": old_c["id"], "comment_type": "pull-review-comment"},
                   target="%s#1" % SLUG, target_state_seen="open", last_other_activity_seen=env.seen,
                   comment_id=old_c["id"], old_body_sha256=sha(old_c["body"]))
    assert pa.main(["T-1"]) == 0
    assert old_c["body"] == COMMENT
    assert changes(env) == [("PATCH", "/repos/QubesOS/r/pulls/comments/%d" % old_c["id"])]


def test_comment_edit_pull_review_comment_mismatch_holds(env):
    old_c = env.gh.add_comment(SLUG, 1, iso(-40), user=ME, body="live body changed\n", review=True)
    env.write_item("comment-edit", body=COMMENT,
                   item_over={"target": "%s#1" % SLUG, "comment_id": old_c["id"],
                              "comment_type": "pull-review-comment"},
                   target="%s#1" % SLUG, target_state_seen="open", last_other_activity_seen=env.seen,
                   comment_id=old_c["id"], old_body_sha256=sha("stale body\n"))
    assert pa.main(["T-1"]) == 1
    assert "old_body_sha256 differs" in held_text(env)
    assert old_c["body"] == "live body changed\n"
    assert not changes(env)


def write_comment_edit(env, comment, number, item_over=None, **over):
    """Queue an approved edit of `comment` for thread #number; '{id}' in an override becomes the comment's ID."""
    def filled(d):
        return {k: v.format(id=comment["id"]) if isinstance(v, str) else v for k, v in (d or {}).items()}
    target = "%s#%d" % (SLUG, number)
    env.write_item("comment-edit", body=COMMENT,
                   item_over=dict({"target": target, "comment_id": comment["id"]}, **filled(item_over)),
                   **dict({"target": target, "target_state_seen": "open", "last_other_activity_seen": env.seen,
                           "comment_id": comment["id"], "old_body_sha256": sha(comment["body"])}, **filled(over)))


def comment_bodies(env):
    return {c["id"]: c["body"] for c in env.gh.comments}


@pytest.mark.parametrize("on, review, item_over, over", [
    (5, False, {"comment_type": "issue-comment"}, {"comment_type": "issue-comment"}),
    (1, True, {"comment_type": "pull-review-comment", "target_url": REPO_URL + "/pull/1#discussion_r{id}"},
     {"comment_type": "pull-review-comment"}),
    (5, False, {"comment_id": None}, {}),
    (5, False, {"comment_id": None, "target": REPO_URL + "/issues/5#issuecomment-{id}"}, {"comment_id": None}),
    (1, True, {"comment_id": None, "target": REPO_URL + "/pull/1#discussion_r{id}"}, {"comment_id": None}),
])
def test_comment_edit_each_accepted_shape(env, on, review, item_over, over):
    comment = env.gh.add_comment(SLUG, on, iso(-40), user=ME, body="our comment on #%d\n" % on, review=review)
    write_comment_edit(env, comment, on, item_over, **over)
    assert pa.main(["T-1"]) == 0
    assert comment["body"] == COMMENT
    assert changes(env) == [("PATCH", "/repos/%s/%s/comments/%d" % (SLUG, "pulls" if review else "issues",
                                                                     comment["id"]))]


@pytest.mark.parametrize("on, review, number, comment_type, reason", [
    (7, False, 5, None, "comment {id} is not on issue QubesOS/r#5"),
    (7, False, 5, "issue-comment", "comment {id} is not on issue QubesOS/r#5"),
    (8, True, 1, "pull-review-comment", "review comment {id} is not on pull request QubesOS/r#1"),
    (8, True, 5, "pull-review-comment", "review comment {id} is not on issue QubesOS/r#5"),
    (1, False, 1, "pull-review-comment", "review comment {id} is not on pull request QubesOS/r#1"),
])
def test_comment_edit_outside_the_approved_thread_holds(env, on, review, number, comment_type, reason):
    comment = env.gh.add_comment(SLUG, on, iso(-40), user=ME, body="our comment on #%d\n" % on, review=review)
    before = comment_bodies(env)
    write_comment_edit(env, comment, number, {"comment_type": comment_type}, comment_type=comment_type)
    assert pa.main(["T-1"]) == 1
    assert reason.format(id=comment["id"]) in held_text(env)
    assert comment_bodies(env) == before
    assert not changes(env)
    assert_released(env)


@pytest.mark.parametrize("item_over, over, msg", [
    ({"comment_id": 1}, {}, "contradictory comment IDs"),
    ({"target": REPO_URL + "/issues/5#issuecomment-1"}, {}, "contradictory comment IDs"),
    ({"comment_id": None, "target": REPO_URL + "/issues/5#issuecomment-{id}",
      "target_url": REPO_URL + "/issues/5#issuecomment-1"}, {"comment_id": None}, "contradictory comment IDs"),
    ({"comment_type": "pull-review-comment"}, {"comment_type": "issue-comment"}, "contradictory comment types"),
    ({"target_url": REPO_URL + "/issues/5#discussion_r{id}"}, {"comment_type": "issue-comment"},
     "contradictory comment types"),
    ({}, {"comment_type": "review"}, "verdict comment_type 'review' is not issue-comment or pull-review-comment"),
    ({"comment_id": True}, {"comment_id": None}, "needs an integer comment_id"),
])
def test_comment_edit_contradictions_refuse(env, capsys, item_over, over, msg):
    comment = env.gh.add_comment(SLUG, 5, iso(-40), user=ME, body="our comment on #5\n")
    before = comment_bodies(env)
    write_comment_edit(env, comment, 5, item_over, **over)
    assert pa.main(["T-1"]) == 2
    assert msg in capsys.readouterr().err
    assert comment_bodies(env) == before
    assert not env.gh.requests
    assert not os.listdir(env.queue / "held") and not os.listdir(env.queue / "done")
    assert_released(env)


BUG_TYPE = "IT_kwDOAJvXVc4AEsbi"
QUBES_ISSUE_CASES = [
    ("bug:low", pa.MINOR_TEMPLATE, BUG_TYPE),
    ("bug:mid", pa.BUG_TEMPLATE, BUG_TYPE),
    ("bug:high", pa.BUG_TEMPLATE, BUG_TYPE),
    ("sec:low", pa.MINOR_TEMPLATE, BUG_TYPE),
    ("sec:mid", pa.BUG_TEMPLATE, BUG_TYPE),
    ("sec:high", pa.BUG_TEMPLATE, BUG_TYPE),
    ("perf:low", pa.MINOR_TEMPLATE, BUG_TYPE),
    ("perf:mid", pa.BUG_TEMPLATE, BUG_TYPE),
    ("perf:high", pa.BUG_TEMPLATE, BUG_TYPE),
    ("feat:low", pa.FEATURE_TEMPLATE, None),
    ("feat:mid", pa.FEATURE_TEMPLATE, None),
    ("feat:high", pa.FEATURE_TEMPLATE, None),
]


@pytest.mark.parametrize("case", QUBES_ISSUE_CASES, ids=[c[0] for c in QUBES_ISSUE_CASES])
def test_new_issue_on_qubes_issues_uses_create_issue(env, capsys, case):
    tag, template, _ = case
    title = "Restore fails on a long name [%s]" % tag
    env.write_item("new-issue", item_over={"title": title, "template": template}, title=title, template=template)
    if tag.startswith("sec:"):
        assert pa.main(["T-1"]) == 0
        issue = check_qubes_issue_transport(env, title, case)
        assert_issue_done(env, issue)
    else:
        assert "single-line [sec:priority] title" in issue_refusal(env, capsys)


def test_disposables_issue_with_ben_mention_posts(env):
    title = "Preloaded disposables keep old tags [sec:mid]"
    body = ISSUE_BODY.replace("1. x", "1. x (cc @ben-grande)", 1)
    env.write_item("new-issue", body=body, item_over={"title": title}, title=title)
    assert pa.main(["T-1"]) == 0
    assert [i["title"] for (s, _n), i in env.gh.issues.items() if s == "QubesOS/qubes-issues"] == [title]


def test_new_issue_elsewhere_uses_rest_without_disclosure(env):
    body = ISSUE_BODY.replace("\nWritten with AI assistance.\n", "\n")
    env.write_item("new-issue", body=body, item_over={"target": "someone/tool", "template": None},
                   target="someone/tool", template=None)
    assert pa.main(["T-1"]) == 0
    assert changes(env) == [("POST", "/repos/someone/tool/issues")] and not env.gh.graphql
    assert [i["body"] for (s, _n), i in env.gh.issues.items() if s == "someone/tool"] == [body]


def check_pr_commits(env):
    head = fork_branch(env)
    assert head and head != env.head
    assert sh("git", "-C", env.fork, "rev-parse", head + "^{tree}") == env.tree
    log = sh("git", "-C", env.fork, "log", "--format=%G?|%an|%ae|%ad|%s%x1e", "--date=raw", "-2", head)
    assert [r.strip() for r in log.split("\x1e") if r.strip()] == \
        ["G|%s|%s|1700000000 +0100|%s" % (US[0], US[1], s) for s in ("second fix commit", "first fix commit")]
    assert sh("git", "-C", env.fork, "rev-parse", head + "~2") == sh("git", "-C", env.fork, "rev-parse", "main")
    return head


def test_new_pr_happy_path(env):
    env.write_item("new-pr")
    assert pa.main(["T-1"]) == 0
    head = check_pr_commits(env)
    [pr] = [i for i in env.gh.issues.values() if i.get("head_label")]
    assert (pr["title"], pr["body"], pr["base"]["ref"], pr["head_label"], pr["maintainer_can_modify"], pr["draft"]) == \
        (PR_TITLE, PR_BODY, "main", ME + ":fix/new", True, False)
    assert ("POST", "/repos/QubesOS/r/forks") not in env.gh.requests
    push = [a for a in env.argvs if a[:1] == ["git"] and "push" in a]
    assert len(push) == 1 and "--force-with-lease=refs/heads/fix/new:" in push[0]
    assert style_calls(env)[0][:7] == ["--kind", "pr-body", "--repo", SLUG, "--title", "firewall:", "limit"]
    assert "--sec" in style_calls(env)[0]
    done = (env.queue / "done" / "T-1.md").read_text()
    assert pr["html_url"] in done and head in done
    assert_released(env)


def test_new_pr_into_a_maintainers_fork_of_the_same_project(env):
    env.gh.other_forks = {"ben/r": SLUG}
    sh("git", "-C", env.gh.upstream, "branch", "cache", "main")
    env.write_item("new-pr", item_over={"target": "ben/r (new PR against his branch)", "base": "cache"}, target="ben/r")
    assert pa.main(["T-1"]) == 0
    [pr] = [i for (s, _n), i in env.gh.issues.items() if s == "ben/r" and i.get("head_label")]
    assert (pr["base"]["ref"], pr["head_label"]) == ("cache", ME + ":fix/new")
    assert ("POST", "/repos/ben/r/forks") not in env.gh.requests


def test_new_pr_into_an_unrelated_repository_holds(env):
    env.write_item("new-pr", item_over={"target": "other/r (new PR)"}, target="other/r")
    assert pa.main(["T-1"]) == 1
    assert "is not a fork of other/r" in held_text(env)
    assert not [i for (s, _n), i in env.gh.issues.items() if s == "other/r" and i.get("head_label")]


def test_new_pr_creates_the_fork_and_waits_for_it(env):
    env.gh.fork_exists, env.gh.fork_wait = False, 1
    env.write_item("new-pr")
    assert pa.main(["T-1"]) == 0
    assert ("POST", "/repos/QubesOS/r/forks") in env.gh.requests
    check_pr_commits(env)


def test_new_pr_draft_flag(env):
    env.write_item("new-pr", item_over={"draft": True}, draft=True)
    assert pa.main(["T-1"]) == 0
    assert [i["draft"] for i in env.gh.issues.values() if i.get("head_label")] == [True]


@pytest.mark.parametrize("kind", list(BODIES))
def test_dry_run_changes_nothing(env, kind, capsys):
    env.gh.fork_exists = False
    env.write_item(kind)
    assert pa.main(["T-1", "--dry-run"]) == 0
    assert "dry run passed" in capsys.readouterr().out
    assert_nothing_changed(env)
    assert not os.listdir(env.queue / "done") and not os.listdir(env.queue / "held")
    assert not (env.tmp / "ACTIONS.md").exists()
    assert_released(env)


@pytest.mark.parametrize("kind, setup, reason", [
    ("comment", lambda c: c.gh.add_comment(SLUG, 5, iso(-29), user=ME, body=COMMENT), "already exists"),
    ("reply", lambda c: c.gh.add_comment(SLUG, 1, iso(-29), user=ME, body=COMMENT, review=True), "already exists"),
    ("new-issue", lambda c: c.gh.add_issue("QubesOS/qubes-issues", 3, user=ME, title=ISSUE_TITLE, state="closed"),
     "we already have an issue with this title"),
    ("new-pr", lambda c: c.gh.add_issue(SLUG, 30, pr=True, user=ME, title=PR_TITLE, state="closed"),
     "we already have a PR with this title"),
    ("new-pr", lambda c: c.gh.add_issue(SLUG, 31, pr=True, user=ME, title="other", head_label=ME + ":fix/new"),
     "a PR from faycalbaklouti:fix/new already exists"),
])
def test_duplicate_guards_hold_without_posting(env, kind, setup, reason):
    for n in range(4):
        env.gh.add_issue(SLUG, 40 + n, user=ME, title="filler %d" % n)
        env.gh.add_issue("QubesOS/qubes-issues", 40 + n, user=ME, title="filler %d" % n)
    setup(env)
    env.write_item(kind)
    assert pa.main(["T-1"]) == 1
    assert reason in held_text(env)
    assert_nothing_changed(env)
    assert_released(env)


def test_branch_already_on_the_fork_holds(env):
    sh("git", "push", "-q", env.fork, "main:refs/heads/fix/new", cwd=env.work)
    before = fork_branch(env)
    env.write_item("new-pr")
    assert pa.main(["T-1"]) == 1
    assert "branch fix/new already exists on faycalbaklouti/r" in held_text(env)
    assert fork_branch(env) == before and not changes(env)


@pytest.mark.parametrize("kind, item_over, over, msg", [
    ("comment", {}, {"body_sha256": "0" * 64}, "body_file sha256"),
    ("new-pr", {}, {"title": "firewall: something else [sec:low]"}, "differs from the verdict's title"),
    ("new-pr", {}, {"tree_hash": "1" * 40}, "verdict tree_hash"),
    ("new-pr", {}, {"head_commit": "2" * 40, "tree_hash": None}, "new-pr verdict without tree_hash"),
    ("comment", {"planned": []}, {}, "is not one of the item's planned files"),
])
def test_hash_and_file_mismatches_refuse(env, capsys, kind, item_over, over, msg):
    env.write_item(kind, item_over=item_over, **over)
    assert pa.main(["T-1"]) == 2
    assert msg in capsys.readouterr().err
    assert not os.listdir(env.queue / "held") and not os.listdir(env.queue / "done")
    assert not env.gh.requests
    assert_released(env)


@pytest.mark.parametrize("over, msg", [
    ({"head_commit": "2" * 40}, "none is the verdict's head_commit"),
])
def test_bundle_mismatch_holds(env, over, msg):
    env.write_item("new-pr", item_over={"tree_hash": None}, **over)
    assert pa.main(["T-1"]) == 1
    assert msg in held_text(env)
    assert_nothing_changed(env)


def test_bundle_tree_differs_from_verdict_holds(env):
    env.write_item("new-pr", item_over={"tree_hash": None}, tree_hash="3" * 40)
    assert pa.main(["T-1"]) == 1
    assert "bundle head tree differs" in held_text(env)
    assert_nothing_changed(env)


def ben_pr(env):
    """Push two commits by Ben, signed with the scratch key as his, on top of main as pull request 855 of upstream."""
    w = env.work
    sh("git", "checkout", "-q", "-b", "ben", "main", cwd=w)
    env.originals = []
    for msg in ("libvirt device node cache", "pci device cache"):
        with open(os.path.join(w, msg.split()[0] + ".txt"), "w") as f:
            f.write(msg + "\n")
        sh("git", "add", "-A", cwd=w)
        sh("git", "commit", "-q", "-S" + os.environ["RESUBMIT_SIGNING_KEY"], "-m", msg, "-m", "Body line.", cwd=w,
           env=BEN_ENV)
        env.originals.append(sh("git", "rev-parse", "HEAD", cwd=w))
    push_pr(env)


def push_pr(env):
    sh("git", "push", "-q", "-f", env.gh.upstream, "ben:refs/pull/855/head", cwd=env.work)


def copy_of(w, original, *commit_args):
    """Commit what is staged as our copy of original, with its message and author (git commit -C)."""
    sh("git", "commit", "-q", "--allow-empty", "-C", original, *commit_args, cwd=w, env=US_COMMITTER)
    return sh("git", "rev-parse", "HEAD", cwd=w)


def rebundle(env, build):
    """Rebundle the new PR as our first fix, the copies that build(work) commits and returns, then our second fix."""
    w = env.work
    sh("git", "checkout", "-q", "-b", "carry", "main", cwd=w)
    commit(w, "first fix commit")
    copies = build(w)
    env.head = commit(w, "second fix commit")
    env.tree = sh("git", "rev-parse", "HEAD^{tree}", cwd=w)
    sh("git", "bundle", "create", "-q", str(env.tmp / "lane" / "fix.bundle"), "main..carry", cwd=w)
    return copies


def carry_bundle(env, *commit_args, change=None):
    """Rebundle with Ben's two commits rebased by us and return the copies; commit_args and change, new content for
    the file that Ben's first commit adds, make the first copy differ from its original."""
    def build(w):
        sh("git", "cherry-pick", "--no-commit", env.originals[0], cwd=w)
        if change is not None:
            with open(os.path.join(w, "libvirt.txt"), "w", newline="") as f:
                f.write(change)
            sh("git", "add", "-A", cwd=w)
        copies = [copy_of(w, env.originals[0], *commit_args)]
        sh("git", "cherry-pick", "--no-commit", env.originals[1], cwd=w)
        return copies + [copy_of(w, env.originals[1])]
    return rebundle(env, build)


def write_carried(env, carried, source=CARRIED_FROM):
    """Queue the new PR for the bundle in the lane, naming carried (copy: original) from source; None names none."""
    over = {"carried_commits": carried, "carried_from": source if carried else None}
    env.write_item("new-pr", item_over=dict(over, tree_hash=env.tree), head_commit=env.head, tree_hash=env.tree, **over)


def test_listed_foreign_commits_are_signed_by_us_with_their_authors_kept(env):
    ben_pr(env)
    write_carried(env, dict(zip(carry_bundle(env), env.originals)))
    assert pa.main(["T-1"]) == 0
    head = fork_branch(env)
    assert sh("git", "-C", env.fork, "rev-parse", head + "^{tree}") == env.tree
    assert sh("git", "-C", env.fork, "rev-parse", head + "~4") == sh("git", "-C", env.fork, "rev-parse", "main")
    log = sh("git", "-C", env.fork, "log", "--format=%G?|%an|%ae|%ad|%cn|%ce|%s", "--date=raw", "-4", head)
    rows = [(US, "second fix commit"), (BEN, "pci device cache"), (BEN, "libvirt device node cache"),
            (US, "first fix commit")]
    assert log.splitlines() == ["G|%s|%s|1700000000 +0100|%s|%s|%s" % (*who, *US, s) for who, s in rows]
    carried = sh("git", "-C", env.fork, "rev-parse", head + "~2", head + "~1").split()
    done = (env.queue / "done" / "T-1.md").read_text()
    assert [ln for ln in done.splitlines() if all(x in ln for x in [CARRIED_FROM, *carried, *env.originals])]


@pytest.mark.parametrize("listed", [0, 1])
def test_unlisted_foreign_commit_still_holds(env, listed):
    ben_pr(env)
    copies = carry_bundle(env)
    write_carried(env, dict(zip(copies[:listed], env.originals)) or None)
    assert pa.main(["T-1"]) == 1
    assert ("commit %s is authored by Ben Grande <ben@example.invalid>, not by us; not signing it" % copies[listed]
            in held_text(env))
    assert_nothing_changed(env)


PATCH_DIFFERS = "(git patch-id --verbatim differs)"


@pytest.mark.parametrize("commit_args, change, reasons", [
    (["--author=B. Grande <ben@example.invalid>"], None, ["has author B. Grande"]),
    (["--author=Ben Grande <email>"], None, ["has author", "<email>"]),
    (["--date=1700000060 +0100"], None, ["has author", "1700000060 +0100"]),
    (["--trailer", "Signed-off-by: %s <%s>" % BEN], None, ["has another commit message than its original"]),
    ([], "libvirt device node cache, changed on the way\n", [PATCH_DIFFERS]),
    ([], "libvirt  device node cache\n", [PATCH_DIFFERS]),
    ([], "\tlibvirt device node cache\n", [PATCH_DIFFERS]),
    ([], "libvirt device node cache\r\n", [PATCH_DIFFERS]),
    ([], "libvirt device node cache", [PATCH_DIFFERS]),
], ids=["name", "email", "date", "signed-off-by", "content", "spacing", "indent", "crlf", "final-newline"])
def test_carried_commit_unlike_its_original_holds(env, commit_args, change, reasons):
    ben_pr(env)
    write_carried(env, dict(zip(carry_bundle(env, *commit_args, change=change), env.originals)))
    assert pa.main(["T-1"]) == 1
    assert [r for r in reasons if r not in held_text(env)] == []
    assert_nothing_changed(env)


@pytest.mark.parametrize("tail, reason", [("merge", "has 2 parents; only a one-parent commit is carried"),
                                          ("empty", "makes no change; only a change is carried")])
def test_carried_commit_without_a_change_of_its_own_holds(env, tail, reason):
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
    assert pa.main(["T-1"]) == 1
    assert reason in held_text(env)
    assert_nothing_changed(env)


def test_carried_commit_already_on_the_base_branch_holds(env):
    w, dev = env.work, ("Upstream Dev", "dev@example.invalid")
    sh("git", "checkout", "-q", "main", cwd=w)
    reverted = commit(w, "feature commit", who=dev)
    sh("git", "revert", "--no-edit", reverted, cwd=w,
       env=dict(US_COMMITTER, GIT_AUTHOR_NAME=dev[0], GIT_AUTHOR_EMAIL=dev[1]))
    sh("git", "push", "-q", env.gh.upstream, "main", cwd=w)
    ben_pr(env)

    def build(w):
        sh("git", "cherry-pick", "--no-commit", reverted, cwd=w)
        return [copy_of(w, reverted)]
    write_carried(env, dict.fromkeys(rebundle(env, build), reverted))
    assert pa.main(["T-1"]) == 1
    assert "the original %s of carried commit" % reverted in held_text(env)
    assert "is already on main" in held_text(env)
    assert_nothing_changed(env)


@pytest.mark.parametrize("rebundle_first, listed, source, reason", [
    (False, [("orig1", "orig1")], CARRIED_FROM, "is not one of the 2 commits between main and the bundle head"),
    (False, [("head", "head")], CARRIED_FROM, "is authored by us"),
    (True, [("copy1", "orig1"), ("copy2", "orig2")], SLUG + "#856", "cannot fetch QubesOS/r#856"),
    (True, [("copy1", "copy1"), ("copy2", "orig2")], CARRIED_FROM, "is not in QubesOS/r#855"),
])
def test_wrongly_listed_carried_commit_holds(env, rebundle_first, listed, source, reason):
    ben_pr(env)
    named = {"orig1": env.originals[0], "orig2": env.originals[1], "head": env.head}
    if rebundle_first:
        named.update(zip(("copy1", "copy2"), carry_bundle(env)))
    write_carried(env, {named[c]: named[o] for c, o in listed}, source)
    assert pa.main(["T-1"]) == 1
    assert reason in held_text(env)
    assert_nothing_changed(env)


def test_dry_run_checks_the_carried_commits(env, capsys):
    ben_pr(env)
    write_carried(env, dict(zip(carry_bundle(env, change="libvirt  device node cache\n"), env.originals)))
    assert pa.main(["T-1", "--dry-run"]) == 1
    assert "does not make the same change as its original" in capsys.readouterr().err
    assert_nothing_changed(env)


def test_push_failure_after_carrying_says_nothing_is_live(env):
    ben_pr(env)
    write_carried(env, dict(zip(carry_bundle(env), env.originals)))
    hook = os.path.join(env.fork, "hooks", "pre-receive")
    with open(hook, "w") as f:
        f.write("#!/bin/sh\necho refused by the test hook >&2\nexit 1\n")
    os.chmod(hook, 0o755)
    assert pa.main(["T-1"]) == 1
    text = held_text(env)
    assert "refused by the test hook" in text and "Some changes are already live" not in text


def test_carried_commit_with_a_bad_signature_holds_before_the_push(env, monkeypatch):
    ben_pr(env)
    write_carried(env, dict(zip(carry_bundle(env), env.originals)))
    wrapper = env.tmp / "gpg-signs-other-bytes-for-ben"
    wrapper.write_text('#!/bin/sh\nt=$(mktemp)\ncat > "$t"\ncase " $* " in *" -bsau "*)\n'
                       '    grep -q "^author Ben Grande" "$t" && echo "other bytes" > "$t";;\nesac\n'
                       'gpg "$@" < "$t"\nrc=$?\nrm -f "$t"\nexit $rc\n')
    wrapper.chmod(0o755)
    monkeypatch.setenv("GIT_CONFIG_COUNT", "1")
    monkeypatch.setenv("GIT_CONFIG_KEY_0", "gpg.program")
    monkeypatch.setenv("GIT_CONFIG_VALUE_0", str(wrapper))
    assert pa.main(["T-1"]) == 1
    assert "verify-commit" in held_text(env)
    assert_nothing_changed(env)


@pytest.mark.parametrize("source, code", [(CARRIED_FROM, 0), (SLUG + "#856", 1)])
def test_pr_ref_fetch_gets_the_token_only_through_the_environment(env, capsys, source, code):
    ben_pr(env)
    write_carried(env, dict(zip(carry_bundle(env), env.originals)), source)
    before = len(env.argvs), len(env.git_envs)
    assert pa.main(["T-1"]) == code
    git = [a for a in env.argvs[before[0]:] if a[:1] == ["git"]]
    spec = "+refs/pull/%s/head:refs/carried/head" % source.split("#")[1]
    [fetch] = [e for a, e in zip(git, env.git_envs[before[1]:]) if spec in a]
    basic = base64.b64encode(("x-access-token:" + TOKEN).encode()).decode()
    assert fetch["GIT_CONFIG_VALUE_0"] == "Authorization: Basic " + basic
    secrets_absent(env, capsys)


@pytest.mark.parametrize("kind, setup, over, reason", [
    ("comment", lambda c: c.gh.issues[(SLUG, 5)].update(state="closed"), {}, "the target is closed"),
    ("comment", lambda c: c.gh.add_comment(SLUG, 5, iso(-20)), {}, "newer than last_other_activity_seen"),
    ("reply", lambda c: c.gh.reviews.append({"slug": SLUG, "number": 1, "submitted_at": iso(-20),
                                              "user": {"login": "ben-grande", "type": "User"}}), {},
     "newer than last_other_activity_seen"),
    ("issue-edit", lambda c: c.gh.issues[(SLUG, 7)].update(body="edited by hand"), {}, "old_body_sha256 differs"),
    ("issue-edit", lambda c: c.gh.issues[(SLUG, 7)].update(title="retitled [sec:low]"), {}, "old_title_sha256 differs"),
    ("issue-edit", lambda c: c.gh.issues[(SLUG, 7)].update(user={"login": "marmarek"}), {}, "not by faycalbaklouti"),
])
def test_stale_target_state_holds(env, kind, setup, over, reason):
    env.recent = iso(-0.5)
    if over.get("last_other_activity_seen") == "RECENT":
        over = dict(over, last_other_activity_seen=env.recent)
    env.write_item(kind, **over)
    setup(env)
    assert pa.main(["T-1"]) == 1
    assert reason in held_text(env)
    assert_nothing_changed(env)
    assert_released(env)


def test_recent_activity_already_seen_does_not_hold(env):
    recent = iso(-0.2)
    env.gh.add_comment(SLUG, 5, recent)
    env.write_item("comment", last_other_activity_seen=recent)
    assert pa.main(["T-1"]) == 0


@pytest.mark.parametrize("kind", ["comment", "new-issue", "new-pr", "issue-edit"])
def test_style_fail_holds_before_any_change(env, kind):
    env.checker.write_text('#!/bin/sh\necho "FAIL dash: em or en dash at line 3"\necho "result: 1 failures"\nexit 1\n')
    env.write_item(kind)
    assert pa.main(["T-1"]) == 1
    assert "FAIL dash" in held_text(env)
    assert_nothing_changed(env)


@pytest.mark.parametrize("title, template", [
    ("Restore fails on a long name [bug:low]", pa.BUG_TEMPLATE),
    ("Let restore skip devices [feat:low]", pa.BUG_TEMPLATE),
    (ISSUE_TITLE, pa.MINOR_TEMPLATE),
    ("Restore is slow [perf:mid]", pa.FEATURE_TEMPLATE),
])
def test_qubes_issues_template_rule(env, capsys, title, template):
    env.write_item("new-issue", item_over={"title": title, "template": template}, title=title, template=template)
    assert pa.main(["T-1"]) == 2
    assert "template" in capsys.readouterr().err
    assert not env.gh.requests


def test_template_outside_qubes_issues_refused(env, capsys):
    env.write_item("new-issue", item_over={"target": "someone/tool"}, target="someone/tool")
    assert pa.main(["T-1"]) == 2
    assert "templates apply only" in capsys.readouterr().err


@pytest.mark.parametrize("kind, body, over, reason", [
    ("new-issue", ISSUE_BODY.replace("Models used:", "Models:"), {}, "Models used:"),
    ("new-issue", ISSUE_BODY, {"title": "Preloaded disposables keep old tags [sec:mid]"}, "@ben-grande"),
    ("new-pr", PR_BODY.replace("Written with AI assistance.\n", ""), {}, "the last line is neither"),
    ("comment", COMMENT.replace("Written with AI assistance", "Thanks"), {}, "does not start with"),
    ("comment", COMMENT.replace("covered", "covered (PROOF_URL)"), {}, "placeholder (PROOF_URL)"),
    ("comment", COMMENT.replace("covered", "covered (STUBDOM_PR_URL)"), {}, "placeholder (STUBDOM_PR_URL)"),
    ("new-issue", ISSUE_BODY.replace("### Additional information", "### Additional information\n\nSee UPSTREAM_ARCHIVE_URL."), {}, "placeholder (UPSTREAM_ARCHIVE_URL)"),
    ("issue-edit", PR_BODY, {"title": "core: clearer title"}, "[kind:priority]"),
])
def test_mechanical_text_checks_hold(env, kind, body, over, reason):
    item_over = {"title": over["title"]} if "title" in over else {}
    env.write_item(kind, body=body, item_over=item_over, **over)
    assert pa.main(["T-1"]) == 1
    assert reason in held_text(env)
    assert_nothing_changed(env)


@pytest.mark.parametrize("kind, item_over, over, msg", [
    ("comment", {}, {"decision": "hold"}, "decision is 'hold'"),
    ("comment", {"kind": "mail"}, {}, "mail items stay with the mail judge"),
    ("comment", {"kind": "retitle"}, {}, "kind 'retitle' is not one"),
    ("comment", {}, {"judge_model": "ai-gateway/gemini/gemini-4-neon"}, "not a Claude model"),
    ("new-pr", {}, {"grounds_check": None}, "grounds_check: pass"),
    ("comment", {"kind_priority": "sec:low"}, {"grounds_check": "fail"}, "grounds_check: pass"),
    ("comment", {"target": "QubesOS/r#6"}, {}, "does not match the item's target"),
    ("new-pr", {}, {"target": "QubesOS/r#1"}, "is not owner/repo"),
    ("reply", {"in_reply_to": 1}, {}, "in_reply_to"),
    ("new-pr", {"branch": "-x"}, {}, "not a plain branch name"),
    ("issue-edit", {}, {"old_body_sha256": None}, "without old_body_sha256"),
    ("comment", {}, {"target_state_seen": None}, "target_state_seen"),
    ("new-pr", CARRY, {}, "item carried_commits"),
    ("new-pr", CARRY, dict(CARRY, carried_from=SLUG + "#856"), "item carried_from"),
    *[("new-pr", c, c, msg) for c, msg in CARRY_REFUSALS],
])
def test_step1_refusals_write_nothing(env, capsys, kind, item_over, over, msg):
    env.write_item(kind, item_over=item_over, **over)
    assert pa.main(["T-1"]) == 2
    assert msg in capsys.readouterr().err
    assert not os.listdir(env.queue / "held") and not os.listdir(env.queue / "done")
    assert not env.gh.requests
    assert_released(env)


@pytest.mark.parametrize("marker", ["held/T-1.md", "done/T-1.md", "claimed/T-1"])
def test_not_claimed_when_marker_exists(env, marker):
    env.write_item("comment")
    target = env.queue / marker
    target.mkdir() if marker.startswith("claimed") else target.write_text("x")
    assert pa.main(["T-1"]) == 2
    assert target.exists() and not env.gh.requests


def test_unverified_commit_after_push_holds_without_a_pr(env):
    env.gh.unverified = True
    env.write_item("new-pr")
    assert pa.main(["T-1"]) == 1
    text = held_text(env)
    assert "does not show commit" in text and "Some changes are already live" in text and "pushed " in text
    assert fork_branch(env) and not [i for i in env.gh.issues.values() if i.get("head_label")]


@pytest.mark.parametrize("kind", list(BODIES))
def test_body_read_back_mismatch_holds_and_says_what_is_live(env, kind):
    env.gh.crlf = True
    env.write_item(kind)
    assert pa.main(["T-1"]) == 1
    text = held_text(env)
    assert "the body read back differs from the approved body" in text
    assert "Some changes are already live" in text
    assert not (env.tmp / "ACTIONS.md").exists()


def secrets_absent(env, capsys):
    out = capsys.readouterr()
    files = [p.read_text() for d in ("held", "done") for p in (env.queue / d).iterdir()]
    actions = (env.tmp / "ACTIONS.md").read_text() if (env.tmp / "ACTIONS.md").exists() else ""
    for blob in [out.out, out.err, actions] + files + [" ".join(a) for a in env.argvs]:
        assert TOKEN not in blob
    return files


@pytest.mark.parametrize("kind, failing", [
    ("comment", ("POST", "/repos/QubesOS/r/issues/5/comments")),
    ("new-issue", "graphql"),
    ("new-pr", ("POST", "/repos/QubesOS/r/pulls")),
])
def test_token_never_in_argv_logs_or_errors(env, capsys, kind, failing):
    env.gh.fail[failing] = 500
    env.write_item(kind)
    assert pa.main(["T-1"]) == 1
    [held] = secrets_absent(env, capsys)
    assert "***" in held
    assert "Bearer " + TOKEN in env.gh.auth


def test_pr_open_failure_after_push_holds_and_a_rerun_does_nothing(env, capsys):
    env.gh.fail[("POST", "/repos/QubesOS/r/pulls")] = 500
    env.write_item("new-pr")
    assert pa.main(["T-1"]) == 1
    text = held_text(env)
    assert "Some changes are already live" in text and "pushed " in text and "HTTP 500" in text
    pushed = fork_branch(env)
    assert pushed
    env.gh.fail.clear()
    assert pa.main(["T-1"]) == 2
    assert fork_branch(env) == pushed and not [i for i in env.gh.issues.values() if i.get("head_label")]
    assert len([a for a in env.argvs if a[:1] == ["git"] and "push" in a]) == 1


def test_token_reaches_git_only_through_the_environment(env, capsys):
    env.write_item("new-pr")
    assert pa.main(["T-1"]) == 0
    net = [e for e in env.git_envs if "GIT_CONFIG_VALUE_0" in e]
    assert net and all(e["GIT_CONFIG_VALUE_0"].startswith("Authorization: Basic ") and
                       TOKEN not in e["GIT_CONFIG_VALUE_0"] for e in net)
    secrets_absent(env, capsys)


ASTRA_REVIEW = {"model": "openai/gpt-6.3-astra", "decision": "confirmed", "proof": ISSUE_PROOF}
NEON_REVIEW = dict(ASTRA_REVIEW, model="ai-gateway/gemini/gemini-4-neon")
CARBON_REVIEW = dict(ASTRA_REVIEW, model="ai-gateway/gemini/gemini-4-carbon")
OTHER_REVISION = ISSUE_PROOF.replace("a" * 40, "b" * 40)
OTHER_FOLDER = ISSUE_PROOF.replace("Test_1.0-x", "Other")
MIXED_CASE = "qUbEsOs/QuBeS-IsSuEs"


def issue_refusal(env, capsys, *options):
    assert pa.main(["T-1", *options]) == 2
    output = capsys.readouterr()
    assert output.err.startswith("refused: ") and not output.out
    assert not env.gh.requests and not env.gh.graphql
    assert not os.listdir(env.queue / "held") and not os.listdir(env.queue / "done")
    assert not style_calls(env) and not (env.tmp / "ACTIONS.md").exists()
    assert_released(env)
    return output.err


def assert_issue_done(env, issue):
    done = (env.queue / "done" / "T-1.md").read_text()
    assert "- result: " + issue["html_url"] in done and sha(issue["body"]) in done
    assert not os.listdir(env.queue / "held")
    assert_released(env)


def check_qubes_issue_transport(env, title, case):
    tag, template, type_id = case
    [inp] = env.gh.graphql
    want = {"repositoryId": "R_kgDOAeTFYg", "title": title, "body": ISSUE_BODY, "issueTemplate": template}
    if type_id:
        want["issueTypeId"] = type_id
    assert inp == want
    query = "mutation($input: CreateIssueInput!) { createIssue(input: $input) { issue { number url } } }"
    assert env.gh.graphql_payload == {"query": query, "variables": {"input": want}}
    assert not [r for r in changes(env) if r[1] != "/graphql"]
    created = [i for (s, _n), i in env.gh.issues.items() if s == "QubesOS/qubes-issues"]
    assert [i["title"] for i in created] == [title]
    assert created[0]["body"] == ISSUE_BODY
    path = "/repos/QubesOS/qubes-issues/issues/%d" % created[0]["number"]
    assert env.gh.requests[-2:] == [("POST", "/graphql"), ("GET", path)]
    assert style_calls(env)[0][:6] == ["--kind", "issue", "--repo", "QubesOS/qubes-issues", "--title", title.split()[0]]
    assert ("--sec" in style_calls(env)[0]) == tag.startswith("sec:")
    return created[0]


@pytest.mark.parametrize("case", QUBES_ISSUE_CASES, ids=[c[0] for c in QUBES_ISSUE_CASES])
def test_qubes_issue_template_transport(env, case):
    # Exercise the transport independently of eligibility, on this fixture's server only.
    tag, template, _ = case
    poster = pa.Poster(pa.Config(), "transport", False)
    assert poster.cfg.api == "http://127.0.0.1:%d" % env.server.server_address[1]
    poster.token, poster.owner, poster.slug = TOKEN, "QubesOS", "QubesOS/qubes-issues"
    poster.kind, poster.item, poster.sec = "new-issue", {}, tag.startswith("sec:")
    poster.title = "Restore fails on a long name [%s]" % tag
    poster.body, poster.body_bytes = ISSUE_BODY, ISSUE_BODY.encode()
    poster.template = pa.qubes_issues_template(*tag.split(":"))
    assert poster.template == template
    os.makedirs(poster.scratch)
    poster.step3_text()
    poster.publish_new_issue()
    issue = check_qubes_issue_transport(env, poster.title, case)
    assert poster.result_url == issue["html_url"]


def test_qubes_issue_refuses_legacy_record(env, capsys):
    env.write_item("new-issue", body=ISSUE_BODY.replace(ISSUE_PROOF + "\n\n", ""), item_over={"proof": ""},
                   proof=None, qsb_impact_reviews=None)
    assert "proof permalink" in issue_refusal(env, capsys)


def test_qubes_issue_refuses_incomplete_dry_run(env, capsys):
    env.write_item("new-issue", item_over={"target": MIXED_CASE}, target=MIXED_CASE, qsb_impact_reviews=None)
    assert "qsb_impact_reviews" in issue_refusal(env, capsys, "--dry-run")


def test_qubes_issue_refuses_git_alias(env, capsys):
    fields = {"target": MIXED_CASE + ".GiT", "template": None}
    env.write_item("new-issue", item_over=fields, **fields)
    assert ".git suffix" in issue_refusal(env, capsys)


@pytest.mark.parametrize("case", [
    ({"target": ["bad"]}, {}, "targets"),
    ({}, {"target": {"bad": 1}}, "targets"),
    ({"planned": [[]]}, {}, "planned"),
    ({}, {"body_file": ["bad"]}, "file names"),
    ({"title": [ISSUE_TITLE]}, {"title": [ISSUE_TITLE]}, "title"),
    *[({"title": title}, {"title": title}, "single-line") for title in (ISSUE_TITLE + "\n", "x\r" + ISSUE_TITLE)],
    ({"title": "Example [bug:mid]", "kind_priority": "sec:mid"}, {"title": "Example [bug:mid]"}, "single-line"),
    ({"kind_priority": "sec:low"}, {}, "kind_priority"),
    ({"tag": "[bug:mid]"}, {}, "item tag"),
    ({"kind_priority": False}, {}, "kind_priority"),
    ({"tag": []}, {}, "item tag"),
    ({"proof": None}, {}, "proof permalink"),
    ({"proof": []}, {"proof": []}, "proof permalink"),
    ({"proof": OTHER_FOLDER}, {}, "proof permalink"),
    ({}, {"proof": None}, "proof permalink"),
    ({}, {"proof": {}}, "proof permalink"),
    ({}, {"proof": OTHER_REVISION}, "proof permalink"),
    ({"qsb_impact_reviews": [ASTRA_REVIEW, NEON_REVIEW]}, {"qsb_impact_reviews": None}, "qsb_impact_reviews"),
])
def test_qubes_issue_refuses_inconsistent_fields(env, capsys, case):
    item, verdict, reason = case
    env.write_item("new-issue", item_over=item, **verdict)
    assert reason in issue_refusal(env, capsys)


@pytest.mark.parametrize("proof", [
    ISSUE_PROOF.replace("https:", "http:"), ISSUE_PROOF.replace("github.com", "example.invalid"),
    *[ISSUE_PROOF.replace("a" * 40, rev) for rev in ("main", "a" * 39, "a" * 41, "A" * 40, "g" * 40)],
    *[ISSUE_PROOF.replace("Test_1.0-x", folder) for folder in ("", ".", "..", "a/b", "caf\u00e9")],
    ISSUE_PROOF.replace("README.md", "trace.txt"), ISSUE_PROOF + "?raw=1", ISSUE_PROOF + "#log",
])
def test_qubes_issue_refuses_noncanonical_proof(env, capsys, proof):
    reviews = [dict(row, proof=proof) for row in (ASTRA_REVIEW, NEON_REVIEW)]
    env.write_item("new-issue", body=ISSUE_BODY.replace(ISSUE_PROOF, proof), item_over={"proof": proof},
                   proof=proof, qsb_impact_reviews=reviews)
    assert "proof permalink" in issue_refusal(env, capsys)


@pytest.mark.parametrize("link", [
    "", OTHER_REVISION, OTHER_FOLDER, "prefix" + ISSUE_PROOF, "https://example.invalid/?url=" + ISSUE_PROOF,
    ISSUE_PROOF + ".bak", ISSUE_PROOF + "/more", ISSUE_PROOF + "?raw=1", ISSUE_PROOF + "#log",
    "[proof](%s#log)" % ISSUE_PROOF, "<%s?raw=1>" % ISSUE_PROOF,
    ISSUE_PROOF + "\n[another](%s)" % OTHER_FOLDER, "<%s> %s" % (OTHER_REVISION, ISSUE_PROOF),
    ISSUE_PROOF + "\n" + ISSUE_PROOF.replace("a" * 40, "main"),
])
def test_qubes_issue_refuses_missing_or_ambiguous_body_link(env, capsys, link):
    env.write_item("new-issue", body=ISSUE_BODY.replace(ISSUE_PROOF, link))
    assert "approved body" in issue_refusal(env, capsys)


@pytest.mark.parametrize("form", [
    "![proof](%s)", "![proof](<%s>)", "![proof]( %s )", "before](%s)", "[](%s)",
], ids=["image", "angle-image", "padded-image", "dangling", "empty-label"])
def test_qubes_issue_refuses_nonlink_proof(env, capsys, form):
    env.write_item("new-issue", body=ISSUE_BODY.replace(ISSUE_PROOF, form % ISSUE_PROOF))
    assert "approved body" in issue_refusal(env, capsys)


RAW_REPORT = OTHER_FOLDER.replace("github.com", "raw.githubusercontent.com").replace("/blob/", "/")


@pytest.mark.parametrize("other", [
    '[old](%s "prior")' % OTHER_REVISION,
    "[old](%s (source))" % OTHER_FOLDER,
    "[old](  %s)" % OTHER_REVISION,
    "[old](%s  )" % OTHER_FOLDER,
    "See (%s)." % OTHER_REVISION,
    "[old](%s)" % OTHER_FOLDER.replace("a" * 40, "release/4.3"),
    ISSUE_PROOF.replace("a" * 40, "refs/heads/main"),
    OTHER_FOLDER.replace("Other", "old/subfolder"),
    OTHER_REVISION.replace("github.com", "GitHub.COM"),
    OTHER_FOLDER.replace("faycalbaklouti", "FaycalBaklouti"),
    OTHER_REVISION.replace("qubes-os-security-lab", "Qubes-OS-Security-Lab"),
    OTHER_FOLDER.replace("https:", "http:"),
    OTHER_REVISION.replace("/blob/", "/raw/"),
    OTHER_FOLDER.replace("/blob/", "/tree/"),
    RAW_REPORT,
], ids=["quoted-title", "parenthesized-title", "leading-pad", "trailing-pad", "in-prose", "branch-path",
        "full-ref", "nested-folder", "host-case", "owner-case", "repo-case", "http", "raw", "tree", "raw-host"])
def test_qubes_issue_refuses_conflicting_readme(env, capsys, other):
    env.write_item("new-issue", body=ISSUE_BODY.replace(ISSUE_PROOF, ISSUE_PROOF + "\n" + other))
    assert "approved body" in issue_refusal(env, capsys)


def test_qubes_issue_accepts_alternate_supporting_links(env):
    links = "%s\n[script](%s) [trace](%s) [source](%s)" % (
        ISSUE_PROOF, OTHER_REVISION.replace("/blob/", "/raw/").replace("README.md", "check.py"),
        RAW_REPORT.replace("README.md", "trace.txt"), RAW_REPORT.replace("faycalbaklouti", "example"))
    body = ISSUE_BODY.replace(ISSUE_PROOF, links)
    env.write_item("new-issue", body=body)
    assert pa.main(["T-1"]) == 0
    assert changes(env) == [("POST", "/graphql")]
    assert env.gh.graphql[0]["body"] == body


@pytest.mark.parametrize("reviews", [
    None, {}, "confirmed", [], [ASTRA_REVIEW], [NEON_REVIEW, CARBON_REVIEW], [ASTRA_REVIEW, ASTRA_REVIEW],
    [ASTRA_REVIEW, NEON_REVIEW, NEON_REVIEW], [ASTRA_REVIEW, NEON_REVIEW, []],
    *[[ASTRA_REVIEW, {k: v for k, v in NEON_REVIEW.items() if k != missing}] for missing in NEON_REVIEW],
    *[[ASTRA_REVIEW, NEON_REVIEW, dict(CARBON_REVIEW, **change)] for change in (
        {"model": []}, {"model": {}}, {"model": "other/model"}, {"model": CARBON_REVIEW["model"] + ":high"},
        {"decision": "rejected"}, {"decision": "unconfirmed"}, {"decision": True}, {"decision": []},
        {"proof": OTHER_REVISION}, {"proof": OTHER_FOLDER}, {"proof": {}})],
])
def test_qubes_issue_refuses_invalid_reviews(env, capsys, reviews):
    env.write_item("new-issue", qsb_impact_reviews=reviews)
    assert "qsb_impact_reviews" in issue_refusal(env, capsys)


def test_qubes_issue_still_needs_security_grounds(env, capsys):
    env.write_item("new-issue", grounds_check="not_checked")
    assert "grounds_check: pass" in issue_refusal(env, capsys)


def test_qubes_issue_mixed_case_uses_create_issue(env, capsys):
    env.write_item("new-issue", item_over={"target": MIXED_CASE}, target=MIXED_CASE)
    assert pa.main(["T-1", "--dry-run"]) == 0
    assert "through createIssue" in capsys.readouterr().out
    assert env.gh.requests == [("GET", "/repos/%s/issues" % MIXED_CASE)]
    assert not os.listdir(env.queue / "held") and not os.listdir(env.queue / "done")
    assert_released(env)


@pytest.mark.parametrize("case", [
    ("[proof](%s)." % ISSUE_PROOF, [CARBON_REVIEW, ASTRA_REVIEW], "sec:mid", "[sec:mid]"),
    ("<%s>," % ISSUE_PROOF, [NEON_REVIEW, ASTRA_REVIEW, CARBON_REVIEW], "[sec:mid]", "sec:mid"),
    (ISSUE_PROOF + ".", [ASTRA_REVIEW, NEON_REVIEW], "", ""),
])
def test_qubes_issue_accepts_bound_reviews_and_supporting_links(env, case):
    link, reviews, kind_priority, tag = case
    links = "%s\n[script](%s)\n[trace](%s)\n[upstream](%s)" % (
        link, OTHER_FOLDER.replace("README.md", "check.py"), OTHER_REVISION.replace("README.md", "trace.txt"),
        ISSUE_PROOF.replace("faycalbaklouti/qubes-os-security-lab", "example/project"))
    body = ISSUE_BODY.replace(ISSUE_PROOF, links)
    env.write_item("new-issue", body=body, item_over={"kind_priority": kind_priority, "tag": tag},
                   qsb_impact_reviews=reviews)
    assert pa.main(["T-1"]) == 0
    assert changes(env) == [("POST", "/graphql")]
    [issue] = [i for (s, _n), i in env.gh.issues.items() if s == "QubesOS/qubes-issues"]
    assert issue["body"] == body
    assert_issue_done(env, issue)


@pytest.mark.parametrize("target", ["QubesOS/r", "someone/qubes-issues.git"])
def test_other_issue_needs_no_impact_record(env, target):
    fields = {"target": target, "title": "Example [bug:mid]", "template": None}
    env.write_item("new-issue", body=ISSUE_BODY.replace(ISSUE_PROOF + "\n\n", ""), item_over=dict(fields, proof=""),
                   proof=None, qsb_impact_reviews=None, **fields)
    assert pa.main(["T-1"]) == 0
    assert changes(env) == [("POST", "/repos/%s/issues" % target)] and not env.gh.graphql


def test_qubes_issue_correction_needs_no_impact_record(env):
    issue = env.gh.add_issue("QubesOS/qubes-issues", 7, user=ME)
    fields = {"target": "QubesOS/qubes-issues#7", "title": "Corrected example [bug:mid]"}
    body = "Correction.\n\n" + MODELS + "\nWritten with AI assistance.\n"
    env.write_item("issue-edit", body=body, item_over=fields, old_title_sha256=sha(issue["title"]),
                   old_body_sha256=sha(issue["body"]), **fields)
    assert pa.main(["T-1"]) == 0
    assert changes(env) == [("PATCH", "/repos/QubesOS/qubes-issues/issues/7")]
    assert (issue["title"], issue["body"]) == (fields["title"], body)


def test_qubes_issue_not_planned_needs_no_impact_record(env):
    issue = env.gh.add_issue("QubesOS/qubes-issues", 7, user=ME)
    fields = {"target": "QubesOS/qubes-issues#7", "state_reason": "not_planned"}
    env.write_item("close-with-comment", body=COMMENT, item_over=fields, **fields)
    assert pa.main(["T-1"]) == 0
    path = "/repos/QubesOS/qubes-issues/issues/7"
    assert changes(env) == [("POST", path + "/comments"), ("PATCH", path)]
    assert (issue["state"], issue["state_reason"]) == ("closed", "not_planned")
