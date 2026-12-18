#!/usr/bin/env python3
"""Apply a pre-judge verdict to one of our open pull requests.

usage: resubmit_apply.py <item-id> [--dry-run]

Mechanical only: it checks that the live PR still matches what the pre-judge
saw, then pushes exactly the approved tree as signed commits, sets exactly
the approved title and body, and posts the approved reply comment if the item
has one. See README.md for the checks and the files it
reads and writes.

Exit status: 0 applied (or dry run passed), 1 held (held/<id>.md written),
2 not claimed or refused (nothing written, safe to retry later), 3 bad usage.
"""
import argparse
import base64
import datetime
import hashlib
import json
import os
import re
import shlex
import shutil
import subprocess
import sys
import time
import urllib.error
import urllib.request

ME = "faycalbaklouti"
TITLE_TAG = re.compile(r"\[(bug|sec|perf|feat):(low|mid|high)\]$")
DISCLOSURE = "Written with AI assistance."
REPLY_DISCLOSURE = "Written with AI assistance"
# The user's 15 Dec disclosure: a body ends with one sentence on what the AI did and what was checked by hand, and the
# proof page lists the model for each step. The older Models line followed by DISCLOSURE stays accepted.
BODY_DISCLOSURE = re.compile(r"^Written with AI assistance: \S.*[.)]$")


def disclosure_problems(body, disclose):
    last = body.rstrip("\n").split("\n")[-1]
    if BODY_DISCLOSURE.match(last):
        return []
    problems = []
    if not re.search(r"^Models used:", body, re.M):
        problems.append("no disclosure: neither a last line 'Written with AI assistance: <one sentence>.' nor a line "
                        "starting 'Models used:'")
    if disclose and last != DISCLOSURE:
        problems.append("the last line is neither 'Written with AI assistance: <one sentence>.' nor '%s'" % DISCLOSURE)
    return problems
KINDS = ("pr-revision", "pr-keep", "pr-body-edit")
ID_RE = re.compile(r"^[A-Za-z0-9._-]+$")


class Config:
    def __init__(self, env=os.environ):
        home = os.path.expanduser("~")
        self.queue_host = env.get("RESUBMIT_QUEUE_HOST", "aws")
        self.queue = env.get("RESUBMIT_QUEUE_ROOT", "/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE")
        self.api = env.get("RESUBMIT_GITHUB_API", "https://api.github.com").rstrip("/")
        self.token_file = env.get("RESUBMIT_TOKEN_FILE", "/home/user/ghub")
        self.style_check = env.get("RESUBMIT_STYLE_CHECK",
                                   home + "/.omo/agent/skills/qubes-description-quality/tools/style-check")
        self.log_action = env.get("RESUBMIT_LOG_ACTION", "/tmp/opencode/completion-20261212/log_action.sh")
        self.scratch = env.get("RESUBMIT_SCRATCH", "/home/user/sec/tmp-apply")
        self.key = env.get("RESUBMIT_SIGNING_KEY", "C639016166787AC6")
        self.name = env.get("RESUBMIT_GIT_NAME", ME)
        self.email = env.get("RESUBMIT_GIT_EMAIL", "133955468+faycalbaklouti@users.noreply.github.com")
        self.poll_tries = int(env.get("RESUBMIT_POLL_TRIES", "10"))
        self.poll_delay = float(env.get("RESUBMIT_POLL_DELAY", "3"))


class Refused(Exception):
    """A step 1 condition is not met: release the claim, write nothing."""


class Hold(Exception):
    """The item must not be posted as it is: write held/<id>.md."""


def utcnow():
    return datetime.datetime.now(datetime.timezone.utc)


# CI accounts that post or edit result summaries. Some are User accounts on GitHub, so the Bot type alone misses them.
CI_ACCOUNTS = {"qubesos-bot", "codecov-commenter"}


def is_bot(user):
    login = (user or {}).get("login") or ""
    return (user or {}).get("type") == "Bot" or login in CI_ACCOUNTS or login.endswith("[bot]")


def parse_time(s):
    # Judges sometimes add a note after the time ("2026-12-14T16:53:26+00:00 (DemiMarie, ...)"): only the time counts.
    m = re.match(r"\s*(\d{4}-\d\d-\d\dT\d\d:\d\d(?::\d\d(?:\.\d+)?)?(?:Z|[+-]\d\d:\d\d)?)(?:\s|$)", s)
    return datetime.datetime.fromisoformat((m.group(1) if m else s).replace("Z", "+00:00"))


def sha256(data):
    return hashlib.sha256(data).hexdigest()


class Applier:
    def __init__(self, cfg, item_id, dry_run):
        self.cfg, self.id, self.dry = cfg, item_id, dry_run
        self.token = None
        self.done_steps = []
        self.reply_bytes = self.comment_url = None
        self.scratch = os.path.join(cfg.scratch, item_id)

    def redact(self, text):
        text = str(text)
        if self.token:
            text = text.replace(self.token, "***")
            text = text.replace(base64.b64encode(("x-access-token:" + self.token).encode()).decode(), "***")
        return text

    def run(self, argv, check=True, input=None, env=None):
        full_env = dict(os.environ, **(env or {}))
        p = subprocess.run(argv, input=input, capture_output=True, env=full_env)
        if check and p.returncode != 0:
            raise Hold("command failed (%d): %s\n%s" % (p.returncode, " ".join(argv[:4]),
                                                        self.redact(p.stderr.decode(errors="replace"))[-1500:]))
        return p

    def git(self, *args, check=True, net=False, env=None):
        e = dict(env or {})
        if net:
            e.update(self.git_auth_env())
        p = self.run(["git", "-C", self.repo, *args], check=check, env=e)
        return p.stdout.decode(errors="replace").strip() if check else p

    def git_auth_env(self):
        # The token reaches git through the environment, never argv or a URL.
        basic = base64.b64encode(("x-access-token:" + self.token).encode()).decode()
        return {"GIT_TERMINAL_PROMPT": "0", "GIT_CONFIG_COUNT": "2",
                "GIT_CONFIG_KEY_0": "http.https://github.com/.extraheader",
                "GIT_CONFIG_VALUE_0": "Authorization: Basic " + basic,
                "GIT_CONFIG_KEY_1": "credential.helper", "GIT_CONFIG_VALUE_1": ""}

    def qsh(self, script, input=None, check=True):
        argv = ["sh", "-c", script] if not self.cfg.queue_host else \
            ["ssh", "-o", "BatchMode=yes", self.cfg.queue_host, script]
        p = self.run(argv, input=input, check=False)
        if check and p.returncode != 0:
            raise Hold("queue host command failed (%d): %s" % (p.returncode,
                                                              self.redact(p.stderr.decode(errors="replace"))[-500:]))
        return p

    def qpath(self, *parts):
        return "/".join([self.cfg.queue, *parts])

    def qread(self, path):
        return self.qsh("cat %s" % shlex.quote(path)).stdout

    def qwrite(self, path, text):
        tmp = path + ".tmp"
        self.qsh("cat > %s && mv %s %s" % (shlex.quote(tmp), shlex.quote(tmp), shlex.quote(path)),
                 input=self.redact(text).encode())

    def claim(self):
        q = lambda *p: shlex.quote(self.qpath(*p))
        script = ("if [ -e %s ]; then echo held; elif [ -e %s ]; then echo done; "
                  "elif mkdir %s 2>/dev/null; then echo claimed; else echo taken; fi"
                  % (q("held", self.id + ".md"), q("done", self.id + ".md"), q("claimed", self.id)))
        out = self.qsh(script, check=False).stdout.decode().strip()
        if out != "claimed":
            raise Refused("not claimed: %s" % (out or "queue host unreachable"))

    def release(self):
        self.qsh("rmdir %s" % shlex.quote(self.qpath("claimed", self.id)), check=False)

    def api(self, method, path, body=None):
        url = path if path.startswith("http") else self.cfg.api + path
        data = json.dumps(body).encode() if body is not None else None
        req = urllib.request.Request(url, data=data, method=method, headers={
            "Authorization": "Bearer " + self.token, "Accept": "application/vnd.github+json",
            "X-GitHub-Api-Version": "2022-11-28", "User-Agent": "resubmit-apply",
            "Content-Type": "application/json"})
        try:
            with urllib.request.urlopen(req, timeout=60) as r:
                payload = json.loads(r.read() or b"null")
                link = r.headers.get("Link", "")
        except urllib.error.HTTPError as err:
            raise Hold("GitHub %s %s: HTTP %d %s" % (method, url, err.code,
                                                   self.redact(err.read().decode(errors="replace"))[:300]))
        except urllib.error.URLError as err:
            raise Hold("GitHub %s %s: %s" % (method, url, self.redact(err.reason)))
        return payload, link

    def api_list(self, path):
        out, url = [], path + ("&" if "?" in path else "?") + "per_page=100"
        while url:
            page, link = self.api("GET", url)
            out.extend(page)
            m = re.search(r'<([^>]+)>;\s*rel="next"', link)
            url = m.group(1) if m else None
        return out

    def step1_inputs(self):
        try:
            self.item = json.loads(self.qread(self.qpath("items", self.id + ".json")))
            self.verdict = json.loads(self.qread(self.qpath("verdicts", self.id + ".json")))
        except Hold as err:
            raise Refused("cannot read the item or its verdict: %s" % err)
        it, v = self.item, self.verdict
        self.kind = it.get("kind")
        if self.kind not in KINDS:
            raise Refused("kind %r is not one this tool applies (%s)" % (self.kind, ", ".join(KINDS)))
        if v.get("decision") != "post":
            raise Refused("verdict decision is %r: %s" % (v.get("decision"), v.get("reason", "")))
        self.step1_judge_model()
        m = re.fullmatch(r"([\w.-]+)/([\w.-]+)#(\d+)", it.get("target", ""))
        if not m:
            raise Refused("target %r is not owner/repo#N" % it.get("target"))
        self.owner, self.repo_name, self.number = m.group(1), m.group(2), int(m.group(3))
        self.slug = "%s/%s" % (self.owner, self.repo_name)
        if not it.get("body_file"):
            raise Refused("the item has no body_file yet")
        self.body_bytes = self.qread(it["body_file"])
        if sha256(self.body_bytes) != v.get("body_sha256"):
            raise Refused("body sha256 %s differs from the verdict's %s" % (sha256(self.body_bytes),
                                                                           v.get("body_sha256")))
        self.body = self.body_bytes.decode("utf-8")
        if bool(it.get("reply_file")) != bool(v.get("reply_sha256")):
            raise Refused("reply_file and reply_sha256 must come together (item reply_file %r, verdict reply_sha256 %r)"
                          % (it.get("reply_file"), v.get("reply_sha256")))
        if it.get("reply_file"):
            self.reply_bytes = self.qread(it["reply_file"])
            if sha256(self.reply_bytes) != v["reply_sha256"]:
                raise Refused("reply sha256 %s differs from the verdict's %s" % (sha256(self.reply_bytes),
                                                                                v["reply_sha256"]))
            self.reply = self.reply_bytes.decode("utf-8")
        self.new_title = self.qread(it["title_file"]).decode("utf-8").strip() if it.get("title_file") else None
        if self.new_title is not None and self.new_title != v.get("title"):
            raise Refused("title file %r differs from the verdict's title %r" % (self.new_title, v.get("title")))
        if self.kind == "pr-revision":
            for key in ("branch", "base", "tree_hash"):
                if not it.get(key):
                    raise Refused("pr-revision item without %s" % key)
            if v.get("tree_hash") != it["tree_hash"]:
                raise Refused("verdict tree %s differs from the item's %s" % (v.get("tree_hash"), it["tree_hash"]))
            bundles = [p for p in it.get("planned", []) if p.endswith(".bundle")]
            if len(bundles) != 1:
                raise Refused("pr-revision item needs exactly one .bundle in planned, has %d" % len(bundles))
            self.bundle_path = bundles[0]
            self.step1_carried()
        for key in ("pr_head_seen", "title"):
            if not v.get(key):
                raise Refused("verdict without %s" % key)

    def step1_judge_model(self):
        jm = self.verdict.get("judge_model")
        if not jm:
            raise Refused("verdict without judge_model")
        if not isinstance(jm, str) or "claude" not in jm.lower():
            raise Refused("verdict judge_model %r is not a Claude model; a judge on a fallback model may not "
                          "approve posting" % (jm,))

    def step1_carried(self):
        # Someone else's commits that the bundle carries rebased, each mapped to its original in carried_from, a pull
        # request of the target (17 Dec: ben-grande asked for two of his #855 commits in our core-admin PR).
        it, v = self.item, self.verdict
        for key in ("carried_commits", "carried_from"):
            if it.get(key) != v.get(key):
                raise Refused("item %s %r differs from the verdict's %r" % (key, it.get(key), v.get(key)))
        carried, source = v.get("carried_commits"), v.get("carried_from")
        self.carried = {}
        if carried is not None or source is not None:
            m = re.fullmatch(r"([\w.-]+/[\w.-]+)#([1-9][0-9]*)", source) if isinstance(source, str) else None
            if not m or m.group(1).lower() != self.slug.lower():
                raise Refused("carried_from %r is not a pull request of %s" % (source, self.slug))
            if not isinstance(carried, dict) or not carried or not all(
                    isinstance(c, str) and re.fullmatch(r"[0-9a-f]{40}", c) for pair in carried.items() for c in pair):
                raise Refused("carried_commits must map each carried commit to its original, as full commit IDs")
            if len(set(carried.values())) != len(carried):
                raise Refused("carried_commits maps two carried commits to the same original")
            self.carried, self.carried_ref = carried, "refs/pull/%s/head" % m.group(2)

    def other_activity(self, pr_path):
        """(time, is_bot) of every comment, inline comment and review by anyone but us."""
        base = "/repos/%s" % self.slug
        events = []
        self.issue_comments = self.api_list("%s/issues/%d/comments" % (base, self.number))
        for c in self.issue_comments + self.api_list("%s/pulls/%d/comments" % (base, self.number)):
            events.append((c["user"], max(c["created_at"], c.get("updated_at") or c["created_at"])))
        for r in self.api_list("%s/reviews" % pr_path):
            if r.get("submitted_at"):
                events.append((r["user"], r["submitted_at"]))
        return [(parse_time(t), is_bot(user)) for user, t in events
                if user and user.get("login") != ME]

    def step2_live(self):
        pr_path = "/repos/%s/pulls/%d" % (self.slug, self.number)
        self.pr, _ = self.api("GET", pr_path)
        pr, v = self.pr, self.verdict
        if pr.get("state") != "open" and not (
            self.kind == "pr-body-edit" and self.item.get("allow_closed") is True
            and pr.get("state") == "closed" and not pr.get("merged")
        ):
            raise Hold("the PR is %s" % pr.get("state"))
        if pr["head"]["sha"] != v["pr_head_seen"]:
            raise Hold("PR head is %s, the pre-judge saw %s" % (pr["head"]["sha"], v["pr_head_seen"]))
        if self.kind == "pr-revision":
            approvers = sorted({r["user"]["login"] for r in self.api_list("%s/reviews" % pr_path)
                                if r.get("state") == "APPROVED" and r.get("commit_id") == pr["head"]["sha"]
                                and r["user"]["login"] != ME})
            if approvers:
                raise Hold("approved on its current head by %s: a revision push would void the approval"
                           % ", ".join(approvers))
        activity = self.other_activity(pr_path)
        # Bots (codecov, qubesos-bot) edit their CI summary comments after every run; only people's activity can be unseen.
        newest = max((t for t, bot in activity if not bot), default=None)
        seen = v.get("last_other_activity_seen") or ""
        if newest and (not seen or newest > parse_time(seen)):
            raise Hold("activity by someone else at %s is newer than last_other_activity_seen %r"
                       % (newest.isoformat(), seen))
        self.title = self.new_title if self.new_title is not None else pr["title"]
        if self.title != v["title"]:
            raise Hold("live title %r differs from the verdict's %r" % (self.title, v["title"]))
        if self.reply_bytes is not None:
            same = [c for c in self.issue_comments
                    if (c.get("user") or {}).get("login") == ME and c.get("body") == self.reply]
            if same:
                raise Hold("a comment by %s with exactly the approved reply already exists (%s); not posting it again"
                           % (ME, same[0].get("html_url")))
        if self.kind == "pr-revision":
            if pr["base"]["ref"] != self.item["base"] or pr["head"]["ref"] != self.item["branch"]:
                raise Hold("PR is %s <- %s, the item says %s <- %s" % (pr["base"]["ref"], pr["head"]["ref"],
                                                                     self.item["base"], self.item["branch"]))
            if not pr["head"].get("repo"):
                raise Hold("the PR's head repository is gone")

    def style_check(self, kind, name, data, *extra):
        path = os.path.join(self.scratch, name)
        with open(path, "wb") as f:
            f.write(data)
        p = self.run([self.cfg.style_check, "--kind", kind, "--repo", self.slug, *extra, path], check=False)
        output = p.stdout.decode(errors="replace")
        if p.returncode != 0 or any(ln.startswith("FAIL") for ln in output.splitlines()):
            raise Hold("style-check --kind %s exit %d:\n%s%s" % (kind, p.returncode, output,
                                                                p.stderr.decode(errors="replace")[-500:]))
        return output

    def step3_text(self):
        self.style_output = self.style_check("pr-body", "body.md", self.body_bytes, "--title", self.title)
        if self.reply_bytes is not None:
            self.reply_style_output = self.style_check("reply", "reply.md", self.reply_bytes)
        problems = disclosure_problems(self.body, self.owner.lower() == "qubesos")
        if self.reply_bytes is not None and self.owner.lower() == "qubesos" and \
                not self.reply.rstrip("\n").split("\n")[-1].startswith(REPLY_DISCLOSURE):
            problems.append("the reply's last line does not start with '%s'" % REPLY_DISCLOSURE)
        if not TITLE_TAG.search(self.title):
            problems.append("the title does not end with [kind:priority]")
        if problems:
            raise Hold("text check: " + "; ".join(problems))

    def fetch_with_depth(self, url, ref, local):
        spec = "+refs/heads/%s:%s" % (ref, local)
        return lambda depth: self.git("fetch", "-q", *(["--depth=%d" % depth] if depth else ["--unshallow"]),
                                      url, spec, net=True)

    def step4_rebuild(self):
        pr, it = self.pr, self.item
        self.repo = os.path.join(self.scratch, "repo")
        self.run(["git", "init", "-q", self.repo])
        bundle = os.path.join(self.scratch, "item.bundle")
        with open(bundle, "wb") as f:
            f.write(self.qread(self.bundle_path))
        self.fork_url = pr["head"]["repo"]["clone_url"]
        base_ref, fork_ref = "refs/remotes/upstream/base", "refs/remotes/fork/head"
        fetchers = [self.fetch_with_depth(pr["base"]["repo"]["clone_url"], pr["base"]["ref"], base_ref),
                    self.fetch_with_depth(self.fork_url, pr["head"]["ref"], fork_ref)]
        heads = [ln.split() for ln in self.git("bundle", "list-heads", bundle).splitlines()]
        want = it.get("head_commit")
        picked = [h for h in heads if h[0] == want] if want else heads
        if len(picked) != 1:
            raise Hold("bundle heads %s: cannot pick the one for head_commit %s" % (heads, want))
        for depth in (50, 500, 5000, 0):
            if depth == 0 and self.git("rev-parse", "--is-shallow-repository") != "true":
                break
            for fetch in fetchers:
                fetch(depth)
            if self.git("bundle", "verify", "-q", bundle, check=False).returncode == 0:
                self.git("fetch", "-q", bundle, "+%s:refs/bundle/head" % picked[0][1])
                if self.git("merge-base", base_ref, "refs/bundle/head", check=False).returncode == 0:
                    break
        self.git("bundle", "verify", "-q", bundle)
        if self.git("merge-base", base_ref, "refs/bundle/head", check=False).returncode != 0:
            raise Hold("the bundle head shares no history with %s" % pr["base"]["ref"])
        if self.git("rev-parse", fork_ref) != self.verdict["pr_head_seen"]:
            raise Hold("the fork branch moved since the PR was read")
        tree = self.git("rev-parse", "refs/bundle/head^{tree}")
        if tree != self.verdict["tree_hash"]:
            raise Hold("bundle head tree %s differs from the verdict's %s" % (tree, self.verdict["tree_hash"]))
        commits = self.git("rev-list", "--reverse", "%s..refs/bundle/head" % base_ref).split()
        if not commits:
            raise Hold("no commits between %s and the bundle head" % pr["base"]["ref"])
        if self.carried:
            self.check_carried(commits, base_ref, pr["base"]["repo"]["clone_url"], pr["base"]["ref"])
        mapping = {}
        for old in commits:
            fields = self.git("log", "-1", "--date=raw", "--format=%P%x00%an%x00%ae%x00%ad", old).split("\x00")
            parents, an, ae, ad = fields[0].split(), fields[1], fields[2], fields[3]
            if len(parents) != 1:
                raise Hold("commit %s has %d parents; only linear history is rebuilt" % (old, len(parents)))
            if ae != self.cfg.email and old not in self.carried:
                raise Hold("commit %s is authored by %s <%s>, not by us; not re-signing it" % (old, an, ae))
            raw = self.run(["git", "-C", self.repo, "cat-file", "commit", old]).stdout
            message = raw.split(b"\n\n", 1)[1]
            p = self.run(["git", "-C", self.repo, "commit-tree", old + "^{tree}",
                          "-p", mapping.get(parents[0], parents[0]), "-S" + self.cfg.key],
                         input=message, env={"GIT_AUTHOR_NAME": an, "GIT_AUTHOR_EMAIL": ae, "GIT_AUTHOR_DATE": ad,
                                             "GIT_COMMITTER_NAME": self.cfg.name,
                                             "GIT_COMMITTER_EMAIL": self.cfg.email})
            mapping[old] = p.stdout.decode().strip()
        self.new_commits = [mapping[c] for c in commits]
        self.new_head = self.new_commits[-1]
        if self.git("rev-parse", self.new_head + "^{tree}") != self.verdict["tree_hash"]:
            raise Hold("rebuilt head tree differs from the verdict's")
        for c in self.new_commits:
            self.git("verify-commit", c)
            status, key = self.git("log", "-1", "--format=%G?%n%GF %GK %GP", c).split("\n", 1)
            if status not in ("G", "U") or self.cfg.key.upper() not in key.upper():
                raise Hold("commit %s: signature status %s by %r, expected a good signature by %s"
                           % (c, status, key, self.cfg.key))
        self.note_carried(mapping)
        self.done_steps.append("rebuilt %d signed commit(s) locally, head %s, tree %s"
                               % (len(self.new_commits), self.new_head, self.verdict["tree_hash"]))

    def check_carried(self, commits, base_ref, base_url, base_branch):
        """Hold unless each carried commit is someone else's commit of the range with the author, author date, message
        and exact patch of its original: a one-parent commit of the pull request carried_from that isn't on base_ref.
        base_ref holds base_branch of base_url, the repository the pull request is fetched from."""
        source = self.verdict["carried_from"]
        for copy in self.carried:
            if copy not in commits:
                raise Hold("carried commit %s is not one of the %d commits between %s and the bundle head"
                           % (copy, len(commits), base_branch))
            if self.git("log", "-1", "--format=%ae", copy) == self.cfg.email:
                raise Hold("carried commit %s is authored by us; only someone else's commit is carried" % copy)
        p = self.git("fetch", "-q", "--no-tags", base_url, "+%s:refs/carried/head" % self.carried_ref,
                     check=False, net=True)
        if p.returncode != 0:
            raise Hold("cannot fetch %s (%s of %s): %s" % (source, self.carried_ref, self.slug,
                                                          self.redact(p.stderr.decode(errors="replace"))[-500:]))
        for copy, original in self.carried.items():
            if self.git("merge-base", "--is-ancestor", original, "refs/carried/head", check=False).returncode != 0:
                raise Hold("the original %s of carried commit %s is not in %s" % (original, copy, source))
            if self.git("merge-base", "--is-ancestor", original, base_ref, check=False).returncode == 0:
                raise Hold("the original %s of carried commit %s is already on %s" % (original, copy, base_branch))
            parents = self.git("log", "-1", "--format=%P", original).split()
            if len(parents) != 1:
                raise Hold("the original %s of carried commit %s has %d parents; only a one-parent commit is carried"
                           % (original, copy, len(parents)))
            authors = [self.run(["git", "-C", self.repo, "log", "-1", "--date=raw", "--format=%an%x00%ae%x00%ad", c])
                       .stdout.decode(errors="replace").rstrip("\n").split("\x00") for c in (copy, original)]
            if authors[0] != authors[1]:
                raise Hold("carried commit %s has author %s <%s> %s, its original %s has %s <%s> %s"
                           % (copy, *authors[0], original, *authors[1]))
            messages = [self.run(["git", "-C", self.repo, "cat-file", "commit", c]).stdout.split(b"\n\n", 1)[1]
                        for c in (copy, original)]
            if messages[0] != messages[1]:
                raise Hold("carried commit %s has another commit message than its original %s" % (copy, original))
            patches = []
            for c in (copy, original):
                diff = self.run(["git", "-C", self.repo, "diff-tree", "-p", "--full-index", c]).stdout
                patches.append(self.run(["git", "-C", self.repo, "patch-id", "--verbatim"],
                                        input=diff).stdout.split()[:1])
            if not patches[0]:
                raise Hold("carried commit %s makes no change; only a change is carried" % copy)
            if patches[0] != patches[1]:
                raise Hold("carried commit %s does not make the same change as its original %s "
                           "(git patch-id --verbatim differs)" % (copy, original))

    def note_carried(self, mapping):
        """Name the carried commits of a rebuild in done_steps; mapping maps each old commit to its rebuilt one."""
        carried = [c for c in mapping if c in self.carried]
        if carried:
            self.done_steps.append("carried %d commit(s) by others from %s, authors kept, signed by us as committer: %s"
                                   % (len(carried), self.verdict["carried_from"], ", ".join(
                                       "%s (original %s)" % (mapping[c], self.carried[c]) for c in carried)))

    def step4_push(self):
        branch = self.pr["head"]["ref"]
        self.git("push", "-q", "--force-with-lease=refs/heads/%s:%s" % (branch, self.verdict["pr_head_seen"]),
                 self.fork_url, "%s:refs/heads/%s" % (self.new_head, branch), net=True)
        self.done_steps.append("pushed %s to %s branch %s (lease %s)" % (self.new_head, self.fork_url, branch,
                                                                        self.verdict["pr_head_seen"]))
        pr_path = "/repos/%s/pulls/%d" % (self.slug, self.number)
        for _ in range(self.cfg.poll_tries):
            head = self.api("GET", pr_path)[0]["head"]["sha"]
            if head == self.new_head:
                break
            time.sleep(self.cfg.poll_delay)
        else:
            raise Hold("after the push the PR head is %s, not %s" % (head, self.new_head))
        head_repo = self.pr["head"]["repo"]["full_name"]
        for c in self.new_commits:
            ver = self.api("GET", "/repos/%s/commits/%s" % (head_repo, c))[0]["commit"]["verification"]
            if not ver.get("verified"):
                raise Hold("GitHub does not show commit %s as verified (%s)" % (c, ver.get("reason")))

    def step5_patch(self):
        pr_path = "/repos/%s/pulls/%d" % (self.slug, self.number)
        payload = {"body": self.body}
        if self.new_title is not None:
            payload["title"] = self.new_title
        self.api("PATCH", pr_path, payload)
        self.done_steps.append("PATCHed %s" % ", ".join(sorted(payload)))
        back, _ = self.api("GET", pr_path)
        if (back.get("body") or "").encode("utf-8") != self.body_bytes:
            raise Hold("the body read back differs from the approved body")
        if back.get("title") != self.title:
            raise Hold("the title read back is %r, not %r" % (back.get("title"), self.title))

    def step6_reply(self):
        posted, _ = self.api("POST", "/repos/%s/issues/%d/comments" % (self.slug, self.number), {"body": self.reply})
        self.comment_url = posted["html_url"]
        self.done_steps.append("posted the reply as %s" % self.comment_url)
        back, _ = self.api("GET", "/repos/%s/issues/comments/%d" % (self.slug, posted["id"]))
        if (back.get("body") or "").encode("utf-8") != self.reply_bytes:
            raise Hold("the reply read back differs from the approved reply")

    def reply_failed(self, err):
        if self.comment_url:
            return ("The reply was posted as %s, but checking it failed: %s. Check that comment by hand; do not post "
                    "the reply again and do not push again." % (self.comment_url, err))
        live = "the pushed commits and the body" if self.kind == "pr-revision" else "the body"
        if self.new_title is not None:
            live += " and title"
        return ("Already live on the PR: %s. Only the reply is missing. Post the approved reply_file %s "
                "(sha256 %s) by hand as one comment on the PR. Do not re-run this item and do not push again. "
                "Error: %s" % (live, self.item["reply_file"], sha256(self.reply_bytes), err))

    def log_action(self, what):
        self.run([self.cfg.log_action, "https://github.com/%s/pull/%d: %s (resubmit_apply, verdict %s.json)"
                  % (self.slug, self.number, what, self.id)])
        self.done_steps.append("logged with log_action.sh: %s" % what)

    def record(self, outcome, detail):
        lines = ["# %s: %s" % (self.id, outcome), "",
                 "- time: %s" % utcnow().strftime("%Y-%m-%dT%H:%M:%SZ"),
                 "- tool: resubmit_apply.py%s" % (" --dry-run" if self.dry else ""),
                 "- verdict: %s" % self.qpath("verdicts", self.id + ".json")]
        if getattr(self, "slug", None):
            lines.append("- PR: https://github.com/%s/pull/%d" % (self.slug, self.number))
        if getattr(self, "body_bytes", None) is not None:
            lines.append("- body sha256: %s" % sha256(self.body_bytes))
        if self.reply_bytes is not None:
            lines.append("- reply sha256: %s" % sha256(self.reply_bytes))
        if getattr(self, "new_head", None):
            lines.append("- new head: %s" % self.new_head)
        if self.comment_url:
            lines.append("- reply comment: %s" % self.comment_url)
        lines += ["", detail, "", "Already done:"] + ["- " + s for s in self.done_steps or ["nothing"]]
        for label, attr in (("style-check output", "style_output"), ("style-check output (reply)", "reply_style_output")):
            if getattr(self, attr, None):
                lines += ["", label + ":", "", *("    " + ln for ln in getattr(self, attr).splitlines())]
        return self.redact("\n".join(lines) + "\n")

    def apply(self):
        self.step1_inputs()
        os.makedirs(self.scratch, exist_ok=True)
        self.step2_live()
        self.step3_text()
        if self.kind == "pr-revision":
            self.step4_rebuild()
        if self.dry:
            return self.record("dry run passed", "Stopped before any push, PATCH or comment. Would PATCH: body%s%s."
                               % (" and title" if self.new_title is not None else "",
                                  "; would post the reply as one comment" if self.reply_bytes is not None else ""))
        if self.kind == "pr-revision":
            self.step4_push()
        self.step5_patch()
        what = "set the body" + (" and title" if self.new_title is not None else "")
        if self.kind == "pr-revision":
            what = "pushed signed %s (tree %s) and %s" % (self.new_head[:12], self.verdict["tree_hash"][:12], what)
        self.log_action(what)
        if self.reply_bytes is not None:
            try:
                self.step6_reply()
            except Exception as err:
                raise Hold(self.reply_failed(err if isinstance(err, Hold) else "%s: %s" % (type(err).__name__, err)))
            self.log_action("posted the reply %s" % self.comment_url)
            what += "; posted the reply %s" % self.comment_url
        return self.record("posted", what)


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("item_id")
    ap.add_argument("--dry-run", action="store_true")
    args = ap.parse_args(argv)
    if not ID_RE.match(args.item_id):
        print("bad item id %r" % args.item_id, file=sys.stderr)
        return 3
    cfg = Config()
    a = Applier(cfg, args.item_id, args.dry_run)
    with open(cfg.token_file) as f:
        a.token = f.read().split()[-1]
    try:
        a.claim()
    except (Refused, Hold) as err:
        print(a.redact(err), file=sys.stderr)
        return 2
    try:
        note = a.apply()
        if not a.dry:
            a.qwrite(a.qpath("done", a.id + ".md"), note)
        print(note)
        return 0
    except Refused as err:
        print("refused: " + a.redact(err), file=sys.stderr)
        return 2
    except Exception as err:
        reason = err if isinstance(err, Hold) else "%s: %s" % (type(err).__name__, err)
        note = a.record("held", "Reason: %s" % reason)
        if not a.dry:
            try:
                a.qwrite(a.qpath("held", a.id + ".md"), note)
            except Exception as werr:
                print("could not write the held marker: " + a.redact(werr), file=sys.stderr)
        print(note, file=sys.stderr)
        return 1
    finally:
        a.release()
        shutil.rmtree(a.scratch, ignore_errors=True)


if __name__ == "__main__":
    sys.exit(main())
