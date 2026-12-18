#!/usr/bin/env python3
"""Publish one approved new submission from the judge queue.

usage: post_apply.py <item-id> [--dry-run]

Mechanical only, for the kinds comment, reply, issue-edit, new-issue, new-pr and close-with-comment (one comment, then
the close of our own PR or issue; pr-withdraw is the same kind). It checks that the verdict
approves exactly files the item lists, that the live target still matches what the pre-judge saw and that no
submission of ours already covers it, then makes exactly the approved change and reads it back. It reuses the
claim, queue, API, redaction, git and style-check helpers of resubmit_apply.py, which must sit next to it.
See README.md.

Exit status: 0 posted (or dry run passed), 1 held (held/<id>.md written),
2 not claimed or refused (nothing written, safe to retry later), 3 bad usage.
"""
import argparse
import datetime
import json
import os
import re
import shutil
import sys
import time

from resubmit_apply import (ID_RE, ME, REPLY_DISCLOSURE, TITLE_TAG, Applier, Config, Hold, Refused, disclosure_problems,
                            is_bot, parse_time, sha256, utcnow)

KINDS = ("comment", "reply", "comment-edit", "issue-edit", "new-issue", "new-pr", "close-with-comment")
COMMENT_KINDS = ("comment", "reply", "comment-edit", "close-with-comment")
# The anchor of a comment's GitHub URL, and the comment_type it stands for.
COMMENT_ANCHORS = {"issuecomment-": "issue-comment", "discussion_r": "pull-review-comment"}
ISSUE_CLOSE_REASONS = ("completed", "not_planned")
DISCLOSURE_OWNERS = {"qubesos", "whonix", "kicksecure"}
QUBES_ISSUES = "qubesos/qubes-issues"
QUBES_ISSUES_REPOSITORY_ID = "R_kgDOAeTFYg"
BUG_ISSUE_TYPE_ID = "IT_kwDOAJvXVc4AEsbi"
BUG_TEMPLATE = "Bug report (Markdown template)"
MINOR_TEMPLATE = "Minor bug report (Markdown template)"
FEATURE_TEMPLATE = "Feature request (Markdown template)"
# Proof links, and links to companion PRs or list archives that a lane leaves for after another post (16 Dec, #1029 and #11420).
PLACEHOLDER = re.compile(r"\b(?:TRACKER_SHA|TRACKER_PROOF_URL|PROOF_URL)\b|<PROOF>|\b[A-Z][A-Z0-9]*(?:_[A-Z0-9]+)*_(?:PR|ARCHIVE)_URL\b")
# ben-grande asked (status room, 14 Dec 21:22 UTC) to be mentioned on new qubes-issues issues about these topics.
BEN_TOPICS = re.compile(r"\b(?:disposables?|dispvms?|preload(?:ed|s|ing)?|deferred[- ]templates?)\b", re.I)
BRANCH_RE = re.compile(r"^(?![-/.])(?!.*\.\.)(?!.*//)[A-Za-z0-9._/-]+(?<![/.])$")
CREATE_ISSUE = ("mutation($input: CreateIssueInput!) { createIssue(input: $input) { issue { number url } } }")


def qubes_issues_template(tag_kind, priority):
    if tag_kind == "feat":
        return FEATURE_TEMPLATE
    # The Minor template applies P: minor, and every :low report except a feature request takes it (user, 18 Dec).
    if priority == "low":
        return MINOR_TEMPLATE
    return BUG_TEMPLATE


class Poster(Applier):
    def __init__(self, cfg, item_id, dry_run):
        super().__init__(cfg, item_id, dry_run)
        self.fork_tries = int(os.environ.get("POST_APPLY_FORK_TRIES", "40"))
        self.number = self.result_url = self.new_head = self.fork = None
        self.is_pr = False

    def approved_file(self, key, sha_key=None):
        path = self.verdict.get(key)
        if path not in self.planned:
            raise Refused("verdict %s %r is not one of the item's planned files" % (key, path))
        try:
            data = self.qread(path)
        except Hold as err:
            raise Refused("cannot read %s: %s" % (key, err))
        if sha_key and sha256(data) != self.verdict.get(sha_key):
            raise Refused("%s sha256 %s differs from the verdict's %s" % (key, sha256(data), self.verdict.get(sha_key)))
        return data

    def step1_inputs(self):
        try:
            self.item = it = json.loads(self.qread(self.qpath("items", self.id + ".json")))
            self.verdict = v = json.loads(self.qread(self.qpath("verdicts", self.id + ".json")))
        except (Hold, ValueError) as err:
            raise Refused("cannot read the item or its verdict: %s" % err)
        self.kind = it.get("kind")
        if self.kind == "body-edit":
            self.kind = "issue-edit"
        if self.kind == "pr-withdraw":
            self.kind = "close-with-comment"
        if self.kind == "mail":
            raise Refused("mail items stay with the mail judge")
        if self.kind not in KINDS:
            raise Refused("kind %r is not one this tool applies (%s)" % (self.kind, ", ".join(KINDS)))
        if v.get("decision") != "post":
            raise Refused("verdict decision is %r: %s" % (v.get("decision"), v.get("reason", "")))
        for key in ("reason", "checked_at", "judge_model", "target", "body_file", "body_sha256"):
            if not v.get(key):
                raise Refused("verdict without %s" % key)
        try:
            parse_time(v["checked_at"])
        except ValueError:
            raise Refused("verdict checked_at %r is not an ISO time" % v["checked_at"])
        if "claude" not in v["judge_model"].lower():
            raise Refused("verdict judge_model %r is not a Claude model; a judge on a fallback model may not "
                          "approve posting" % v["judge_model"])

        numbered = self.kind in ("comment", "reply", "comment-edit", "issue-edit", "close-with-comment")
        m = re.fullmatch(r"([\w.-]+)/([\w.-]+)(#\d+)?", v["target"])
        if not m or bool(m.group(3)) != numbered:
            raise Refused("verdict target %r is not owner/repo%s" % (v["target"], "#N" if numbered else ""))
        item_target = re.split(r"#(?:issuecomment-|discussion_r)", it.get("target") or "", maxsplit=1)[0]
        if item_target.startswith("https://github.com/"):
            p = item_target[len("https://github.com/"):].split("/")
            if len(p) >= 4 and p[2] in ("issues", "pull"):
                item_target = "%s/%s#%s" % (p[0], p[1], p[3])
        if item_target != v["target"] and not item_target.startswith(v["target"] + " "):
            raise Refused("verdict target %r does not match the item's target %r" % (v["target"], it.get("target")))
        self.owner, self.repo_name = m.group(1), m.group(2)
        self.slug = "%s/%s" % (self.owner, self.repo_name)
        self.number = int(m.group(3)[1:]) if numbered else None

        self.comment_id = None
        self.comment_api_path = None
        if self.kind == "comment-edit":
            # The verdict, the item and the anchors in the item's URLs must all name the same comment and kind.
            ids, types = [], []
            for src, d in (("verdict", v), ("item", it)):
                if d.get("comment_id") is not None:
                    ids.append(("%s comment_id" % src, d["comment_id"]))
                if d.get("comment_type") is not None:
                    types.append(("%s comment_type" % src, d["comment_type"]))
            for key in ("target", "target_url"):
                for anchor, n in re.findall(r"#(issuecomment-|discussion_r)(\d+)", str(it.get(key) or "")):
                    ids.append(("item %s" % key, int(n)))
                    types.append(("item %s" % key, COMMENT_ANCHORS[anchor]))
            if not ids or any(isinstance(x, bool) or not isinstance(x, int) or x <= 0 for _, x in ids):
                raise Refused("comment-edit needs an integer comment_id")
            for src, t in types:
                if t not in COMMENT_ANCHORS.values():
                    raise Refused("%s %r is not %s" % (src, t, " or ".join(COMMENT_ANCHORS.values())))
            for what, named in (("comment IDs", ids), ("comment types", types)):
                if len({x for _, x in named}) > 1:
                    raise Refused("comment-edit has contradictory %s: %s"
                                  % (what, ", ".join("%s %s" % pair for pair in named)))
            if not v.get("old_body_sha256"):
                raise Refused("comment-edit verdict without old_body_sha256")
            self.comment_id = ids[0][1]
            # Items that name no type and no anchor edit an issue comment.
            self.comment_is_review = bool(types) and types[0][1] == "pull-review-comment"
            self.comment_api_path = "/repos/%s/%s/comments/%d" % (
                self.slug, "pulls" if self.comment_is_review else "issues", self.comment_id)

        self.planned = set(it.get("planned") or [])
        self.body_bytes = self.approved_file("body_file", "body_sha256")
        self.body = self.body_bytes.decode("utf-8")
        titles = [it["title"]] if it.get("title") else []
        if v.get("title_file"):
            titles.append(self.approved_file("title_file").decode("utf-8").strip())
        if any(t != v.get("title") for t in titles):
            raise Refused("the item's title %r differs from the verdict's title %r" % (titles, v.get("title")))
        self.new_title = v["title"] if titles else None
        if self.kind in ("new-issue", "new-pr") and self.new_title is None:
            raise Refused("%s needs its title in the item's title or in a title_file from planned" % self.kind)
        if self.kind == "issue-edit":
            for key in ("title", "old_title_sha256", "old_body_sha256"):
                if not v.get(key):
                    raise Refused("issue-edit verdict without %s" % key)
        if numbered and v.get("target_state_seen") not in ("open", "closed"):
            raise Refused("verdict target_state_seen must be open or closed, not %r" % v.get("target_state_seen"))
        self.title = v.get("title")
        if self.kind == "close-with-comment":
            self.step1_close()

        self.in_reply_to = it.get("in_reply_to")
        if self.in_reply_to != v.get("in_reply_to"):
            raise Refused("item in_reply_to %r differs from the verdict's %r" % (self.in_reply_to,
                                                                               v.get("in_reply_to")))
        if self.in_reply_to is not None and (self.kind != "reply" or not isinstance(self.in_reply_to, int)):
            raise Refused("in_reply_to must be a review comment id on a reply item")

        tag = TITLE_TAG.search(self.title or "")
        self.sec = bool(tag and tag.group(1) == "sec") or str(it.get("kind_priority", "")).startswith("sec") \
            or "[sec:" in str(it.get("tag", ""))
        if self.sec and v.get("grounds_check") != "pass":
            raise Refused("security item without grounds_check: pass in the verdict")

        self.template = None
        if self.kind == "new-issue" and self.slug.lower() == QUBES_ISSUES:
            if not tag:
                raise Refused("title %r does not end with [kind:priority]" % self.title)
            want = qubes_issues_template(tag.group(1), tag.group(2))
            if it.get("template") != want or v.get("template") != want:
                raise Refused("a %s title on QubesOS/qubes-issues takes the %r template; item has %r, verdict %r"
                              % (tag.group(0), want, it.get("template"), v.get("template")))
            self.template = want
        elif it.get("template") or v.get("template"):
            raise Refused("templates apply only to new issues on QubesOS/qubes-issues")

        if self.kind == "new-pr":
            self.step1_new_pr()

    def step1_close(self):
        it, v = self.item, self.verdict
        if v["target_state_seen"] != "open":
            raise Refused("a close-with-comment verdict must have seen the target open")
        self.state_reason = it.get("state_reason")
        if self.state_reason != v.get("state_reason"):
            raise Refused("item state_reason %r differs from the verdict's %r" % (self.state_reason, v.get("state_reason")))
        if self.state_reason is not None and self.state_reason not in ISSUE_CLOSE_REASONS:
            raise Refused("state_reason must be one of %s, or absent for a PR" % ", ".join(ISSUE_CLOSE_REASONS))
        # An item that links another's comment (or closes an issue after its PR) waits until that one is posted.
        for other in it.get("after") or []:
            if not ID_RE.match(str(other)):
                raise Refused("after names a bad item id %r" % other)
            try:
                self.qread(self.qpath("done", other + ".md"))
            except Hold:
                raise Refused("waits until %s is posted" % other)

    def step1_new_pr(self):
        it, v = self.item, self.verdict
        self.branch, self.base_branch = it.get("branch"), it.get("base")
        if not self.branch or not self.base_branch:
            raise Refused("new-pr item without branch or base")
        if not BRANCH_RE.match(self.branch):
            raise Refused("branch name %r is not a plain branch name" % self.branch)
        for key in ("head_commit", "tree_hash"):
            if not v.get(key):
                raise Refused("new-pr verdict without %s" % key)
            if it.get(key) and it[key] != v[key]:
                raise Refused("verdict %s %s differs from the item's %s" % (key, v[key], it[key]))
        self.draft = bool(it.get("draft"))
        if self.draft != bool(v.get("draft")):
            raise Refused("item draft %r differs from the verdict's %r" % (it.get("draft"), v.get("draft")))
        bundles = [p for p in it.get("planned", []) if p.endswith(".bundle")]
        if len(bundles) != 1:
            raise Refused("new-pr item needs exactly one .bundle in planned, has %d" % len(bundles))
        self.bundle_path = bundles[0]
        # Someone else's commits that the bundle carries rebased, each mapped to its original in carried_from, a pull
        # request of the target (17 Dec: ben-grande asked for two of his #855 commits in our core-admin PR).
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

    def api_optional(self, path):
        try:
            return self.api("GET", path)[0]
        except Hold as err:
            if ": HTTP 404 " in str(err):
                return None
            raise

    def activity(self):
        base = "/repos/%s" % self.slug
        self.comments = self.api_list("%s/issues/%d/comments" % (base, self.number))
        self.review_comments, reviews = [], []
        if self.is_pr:
            self.review_comments = self.api_list("%s/pulls/%d/comments" % (base, self.number))
            reviews = self.api_list("%s/pulls/%d/reviews" % (base, self.number))
        events = [(c["user"], max(c["created_at"], c.get("updated_at") or c["created_at"]))
                  for c in self.comments + self.review_comments]
        events += [(r["user"], r["submitted_at"]) for r in reviews if r.get("submitted_at")]
        return [(parse_time(t), is_bot(user)) for user, t in events
                if user and user.get("login") != ME]

    def step2_numbered(self):
        v = self.verdict
        self.target, _ = self.api("GET", "/repos/%s/issues/%d" % (self.slug, self.number))
        self.is_pr = "pull_request" in self.target
        if self.target.get("state") != v["target_state_seen"]:
            raise Hold("the target is %s, the pre-judge saw it %s" % (self.target.get("state"),
                                                                      v["target_state_seen"]))
        activity = self.activity()
        # Bots (codecov, qubesos-bot) edit their CI summary comments after every run; only people's activity can be unseen.
        newest = max((t for t, bot in activity if not bot), default=None)
        seen = v.get("last_other_activity_seen") or ""
        if newest and (not seen or newest > parse_time(seen)):
            raise Hold("activity by someone else at %s is newer than last_other_activity_seen %r"
                       % (newest.isoformat(), seen))
        if self.kind == "close-with-comment":
            if (self.target.get("user") or {}).get("login") != ME:
                raise Hold("the target was opened by %s; we close only our own PRs and issues"
                           % (self.target.get("user") or {}).get("login"))
            if self.is_pr != (self.state_reason is None):
                raise Hold("a PR is closed without a state_reason and an issue with one; the target is %s, state_reason %r"
                           % ("a PR" if self.is_pr else "an issue", self.state_reason))
        if self.kind == "issue-edit":
            live_title, live_body = self.target.get("title") or "", self.target.get("body") or ""
            if (self.target.get("user") or {}).get("login") != ME:
                raise Hold("the target was opened by %s, not by %s" % ((self.target.get("user") or {}).get("login"),
                                                                       ME))
            if sha256(live_title.encode("utf-8")) != v["old_title_sha256"]:
                raise Hold("the live title changed since the pre-judge read it (old_title_sha256 differs)")
            if sha256(live_body.encode("utf-8")) != v["old_body_sha256"]:
                raise Hold("the live body changed since the pre-judge read it (old_body_sha256 differs)")
            final = self.new_title if self.new_title is not None else live_title
            if final != self.title:
                raise Hold("the final title %r differs from the verdict's %r" % (final, self.title))
        elif self.kind == "comment-edit":
            # The comment endpoints reach any comment in the repository; the thread's own list shows it is on this one.
            if not any(c.get("id") == self.comment_id
                       for c in (self.review_comments if self.comment_is_review else self.comments)):
                raise Hold("%s %d is not on %s %s#%d" % ("review comment" if self.comment_is_review else "comment",
                                                         self.comment_id, "pull request" if self.is_pr else "issue",
                                                         self.slug, self.number))
            c_obj, _ = self.api("GET", self.comment_api_path)
            if (c_obj.get("user") or {}).get("login") != ME:
                raise Hold("comment %d was posted by %s, not by %s" % (self.comment_id,
                                                                       (c_obj.get("user") or {}).get("login"), ME))
            live_cbody = c_obj.get("body") or ""
            if sha256(live_cbody.encode("utf-8")) != v["old_body_sha256"]:
                raise Hold("comment %d changed since the pre-judge read it (old_body_sha256 differs)" % self.comment_id)
            self.edit_comment_obj = c_obj
        else:
            if self.in_reply_to is not None and not any(c.get("id") == self.in_reply_to
                                                        for c in self.review_comments):
                raise Hold("review comment %d is not on this pull request" % self.in_reply_to)
            same = [c for c in self.comments + self.review_comments
                    if (c.get("user") or {}).get("login") == ME and c.get("body") == self.body]
            if same:
                raise Hold("a comment by %s with exactly the approved body already exists (%s); not posting it again"
                           % (ME, same[0].get("html_url")))

    def ours_with_title(self, want_pr):
        listed = self.api_list("/repos/%s/issues?state=all&creator=%s" % (self.slug, ME))
        return [i for i in listed if ("pull_request" in i) == want_pr and i.get("title") == self.title
                and (i.get("user") or {}).get("login") == ME]

    def branch_on_fork(self):
        p = self.git("ls-remote", "--heads", self.fork["clone_url"], "refs/heads/" + self.branch,
                     check=False, net=True)
        if p.returncode != 0:
            raise Hold("git ls-remote on the fork failed: %s" % self.redact(p.stderr.decode(errors="replace"))[-500:])
        return p.stdout.decode().strip()

    def check_fork(self, fork):
        parent = (fork.get("parent") or {}).get("full_name", "")
        if fork.get("fork") and parent.lower() == self.slug.lower():
            return fork
        # A PR into a maintainer's own fork (16 Dec: ben-grande's branch for core-admin#855) comes from our fork of the project;
        # GitHub opens it when both forks have the same root.
        target = self.api_optional("/repos/%s" % self.slug) or {}
        root = (target.get("source") or {}).get("full_name", "").lower()
        if fork.get("fork") and target.get("fork") and root and (fork.get("source") or {}).get("full_name", "").lower() == root:
            return fork
        raise Hold("%s exists but is not a fork of %s (parent %r)" % (fork.get("full_name"), self.slug, parent))

    def step2_new(self):
        same = self.ours_with_title(want_pr=self.kind == "new-pr")
        if same:
            raise Hold("we already have %s with this title: %s" % ("a PR" if self.kind == "new-pr" else "an issue",
                                                                  same[0].get("html_url")))
        if self.kind != "new-pr":
            return
        self.upstream, _ = self.api("GET", "/repos/%s" % self.slug)
        prs = self.api_list("/repos/%s/pulls?state=all&head=%s:%s" % (self.slug, ME, self.branch))
        if prs:
            raise Hold("a PR from %s:%s already exists: %s" % (ME, self.branch, prs[0].get("html_url")))
        fork = self.api_optional("/repos/%s/%s" % (ME, self.repo_name))
        self.fork = fork and self.check_fork(fork)
        self.repo = os.path.join(self.scratch, "repo")
        self.run(["git", "init", "-q", self.repo])
        if self.fork and self.branch_on_fork():
            raise Hold("branch %s already exists on %s" % (self.branch, self.fork["full_name"]))

    def step3_text(self):
        if self.kind in COMMENT_KINDS:
            check_kind, extra = (self.kind if self.kind in ("comment", "reply") else "comment"), []
        else:
            check_kind = "pr-body" if self.kind == "new-pr" or self.is_pr else "issue"
            extra = ["--title", self.title] + (["--sec"] if self.sec else [])
        self.style_output = self.style_check(check_kind, "body.md", self.body_bytes, *extra)
        last = self.body.rstrip("\n").split("\n")[-1]
        disclose = self.owner.lower() in DISCLOSURE_OWNERS
        problems = []
        if PLACEHOLDER.search(self.body):
            problems.append("the body still has a placeholder (%s)" % PLACEHOLDER.search(self.body).group(0))
        if self.item.get("fill_links"):
            problems.append("its links to %s aren't filled yet" % ", ".join(sorted(self.item["fill_links"].values())))
        if self.kind in COMMENT_KINDS:
            if disclose and not last.startswith(REPLY_DISCLOSURE):
                problems.append("the last line does not start with '%s'" % REPLY_DISCLOSURE)
        else:
            problems += disclosure_problems(self.body, disclose)
            if not TITLE_TAG.search(self.title):
                problems.append("the title does not end with [kind:priority]")
            if (self.kind == "new-issue" and self.slug.lower() == QUBES_ISSUES and BEN_TOPICS.search(self.title)
                    and "@ben-grande" not in self.body):
                problems.append("a qubes-issues issue about disposables or deferred templates must mention @ben-grande "
                                "(his request in the status room, 14 Dec)")
        if problems:
            raise Hold("text check: " + "; ".join(problems))

    def rebuild(self):
        bundle = os.path.join(self.scratch, "item.bundle")
        with open(bundle, "wb") as f:
            f.write(self.qread(self.bundle_path))
        heads = [ln.split() for ln in self.git("bundle", "list-heads", bundle).splitlines()]
        picked = [h for h in heads if h[0] == self.verdict["head_commit"]]
        if len(picked) != 1:
            raise Hold("bundle heads %s: none is the verdict's head_commit %s" % (heads, self.verdict["head_commit"]))
        base_ref = "refs/remotes/upstream/base"
        fetch = self.fetch_with_depth(self.upstream["clone_url"], self.base_branch, base_ref)
        for depth in (50, 500, 5000, 0):
            if depth == 0 and self.git("rev-parse", "--is-shallow-repository") != "true":
                break
            fetch(depth)
            if self.git("bundle", "verify", "-q", bundle, check=False).returncode == 0:
                self.git("fetch", "-q", bundle, "+%s:refs/bundle/head" % picked[0][1])
                if self.git("merge-base", base_ref, "refs/bundle/head", check=False).returncode == 0:
                    break
        self.git("bundle", "verify", "-q", bundle)
        commits = self.git("rev-list", "--reverse", "%s..refs/bundle/head" % base_ref).split()
        if not commits:
            raise Hold("no commits between %s and the bundle head" % self.base_branch)
        if self.git("merge-base", "--is-ancestor", commits[0] + "^", base_ref, check=False).returncode != 0:
            raise Hold("the bundle's base commit is not on %s" % self.base_branch)
        if self.git("rev-parse", "refs/bundle/head^{tree}") != self.verdict["tree_hash"]:
            raise Hold("bundle head tree differs from the verdict's %s" % self.verdict["tree_hash"])
        if self.carried:
            self.check_carried(commits, base_ref)
        mapping = {}
        for old in commits:
            fields = self.git("log", "-1", "--date=raw", "--format=%P%x00%an%x00%ae%x00%ad", old).split("\x00")
            parents, an, ae, ad = fields[0].split(), fields[1], fields[2], fields[3]
            if len(parents) != 1:
                raise Hold("commit %s has %d parents; only linear history is rebuilt" % (old, len(parents)))
            if ae != self.cfg.email and old not in self.carried:
                raise Hold("commit %s is authored by %s <%s>, not by us; not signing it" % (old, an, ae))
            message = self.run(["git", "-C", self.repo, "cat-file", "commit", old]).stdout.split(b"\n\n", 1)[1]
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
        # Before the rebuilt step: apply() reads a last step starting "rebuilt " as nothing live yet.
        carried = [c for c in commits if c in self.carried]
        if carried:
            self.done_steps.append("carried %d commit(s) by others from %s, authors kept, signed by us as committer: %s"
                                   % (len(carried), self.verdict["carried_from"], ", ".join(
                                       "%s (original %s)" % (mapping[c], self.carried[c]) for c in carried)))
        self.done_steps.append("rebuilt %d signed commit(s) locally, head %s, tree %s"
                               % (len(self.new_commits), self.new_head, self.verdict["tree_hash"]))

    def check_carried(self, commits, base_ref):
        """Hold unless each carried commit is someone else's commit of the range with the author, author date, message
        and exact patch of its original: a one-parent commit of the pull request carried_from that isn't on base_ref."""
        source = self.verdict["carried_from"]
        for copy in self.carried:
            if copy not in commits:
                raise Hold("carried commit %s is not one of the %d commits between %s and the bundle head"
                           % (copy, len(commits), self.base_branch))
            if self.git("log", "-1", "--format=%ae", copy) == self.cfg.email:
                raise Hold("carried commit %s is authored by us; only someone else's commit is carried" % copy)
        p = self.git("fetch", "-q", "--no-tags", self.upstream["clone_url"], "+%s:refs/carried/head" % self.carried_ref,
                     check=False, net=True)
        if p.returncode != 0:
            raise Hold("cannot fetch %s (%s of %s): %s" % (source, self.carried_ref, self.slug,
                                                          self.redact(p.stderr.decode(errors="replace"))[-500:]))
        for copy, original in self.carried.items():
            if self.git("merge-base", "--is-ancestor", original, "refs/carried/head", check=False).returncode != 0:
                raise Hold("the original %s of carried commit %s is not in %s" % (original, copy, source))
            if self.git("merge-base", "--is-ancestor", original, base_ref, check=False).returncode == 0:
                raise Hold("the original %s of carried commit %s is already on %s" % (original, copy, self.base_branch))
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

    def ensure_fork(self):
        if self.fork:
            return
        self.api("POST", "/repos/%s/forks" % self.slug, {"default_branch_only": True})
        self.done_steps.append("asked GitHub to create the fork %s/%s" % (ME, self.repo_name))
        for _ in range(self.fork_tries):
            fork = self.api_optional("/repos/%s/%s" % (ME, self.repo_name))
            if fork:
                self.fork = self.check_fork(fork)
                return
            time.sleep(self.cfg.poll_delay)
        raise Hold("the fork %s/%s did not appear" % (ME, self.repo_name))

    def publish_new_pr(self):
        self.ensure_fork()
        if self.branch_on_fork():
            raise Hold("branch %s already exists on %s" % (self.branch, self.fork["full_name"]))
        self.git("push", "-q", "--force-with-lease=refs/heads/%s:" % self.branch, self.fork["clone_url"],
                 "%s:refs/heads/%s" % (self.new_head, self.branch), net=True)
        self.done_steps.append("pushed %s to %s branch %s" % (self.new_head, self.fork["full_name"], self.branch))
        for c in self.new_commits:
            ver = self.api("GET", "/repos/%s/commits/%s" % (self.fork["full_name"], c))[0]["commit"]["verification"]
            if not ver.get("verified"):
                raise Hold("GitHub does not show commit %s as verified (%s); no PR opened" % (c, ver.get("reason")))
        pr, _ = self.api("POST", "/repos/%s/pulls" % self.slug, {
            "title": self.title, "body": self.body, "head": "%s:%s" % (ME, self.branch), "base": self.base_branch,
            "maintainer_can_modify": True, "draft": self.draft})
        self.number, self.result_url = pr["number"], pr["html_url"]
        self.done_steps.append("opened %s" % self.result_url)
        back, _ = self.api("GET", "/repos/%s/pulls/%d" % (self.slug, self.number))
        got = (back.get("title"), back["base"]["ref"], back["head"]["ref"], back["head"]["sha"],
               (back["head"].get("repo") or {}).get("full_name"), back.get("maintainer_can_modify"),
               bool(back.get("draft")))
        want = (self.title, self.base_branch, self.branch, self.new_head, self.fork["full_name"], True, self.draft)
        if got != want:
            raise Hold("the PR read back as %r, expected %r" % (got, want))
        self.check_body(back)
        return "opened %s (head %s, tree %s)" % (self.result_url, self.new_head[:12], self.verdict["tree_hash"][:12])

    def check_body(self, back):
        if (back.get("body") or "").encode("utf-8") != self.body_bytes:
            raise Hold("the body read back differs from the approved body")

    def publish_new_issue(self):
        if self.template:
            fields = {"repositoryId": QUBES_ISSUES_REPOSITORY_ID, "title": self.title, "body": self.body,
                      "issueTemplate": self.template}
            if self.template != FEATURE_TEMPLATE:
                fields["issueTypeId"] = BUG_ISSUE_TYPE_ID
            payload, _ = self.api("POST", "/graphql", {"query": CREATE_ISSUE, "variables": {"input": fields}})
            if payload.get("errors") or not ((payload.get("data") or {}).get("createIssue") or {}).get("issue"):
                raise Hold("GraphQL createIssue failed: %s" % self.redact(payload.get("errors"))[:500])
            created = payload["data"]["createIssue"]["issue"]
            self.number, self.result_url = created["number"], created["url"]
        else:
            created, _ = self.api("POST", "/repos/%s/issues" % self.slug, {"title": self.title, "body": self.body})
            self.number, self.result_url = created["number"], created["html_url"]
        self.done_steps.append("opened %s" % self.result_url)
        back, _ = self.api("GET", "/repos/%s/issues/%d" % (self.slug, self.number))
        if back.get("title") != self.title or "pull_request" in back or (back.get("user") or {}).get("login") != ME:
            raise Hold("the issue read back as %r by %r, expected our issue %r"
                       % (back.get("title"), (back.get("user") or {}).get("login"), self.title))
        self.check_body(back)
        return "opened %s%s" % (self.result_url, " with the %s" % self.template if self.template else "")

    def publish_comment(self):
        if self.in_reply_to is not None:
            posted, _ = self.api("POST", "/repos/%s/pulls/%d/comments/%d/replies"
                                 % (self.slug, self.number, self.in_reply_to), {"body": self.body})
            path = "/repos/%s/pulls/comments/%d"
        else:
            posted, _ = self.api("POST", "/repos/%s/issues/%d/comments" % (self.slug, self.number),
                                 {"body": self.body})
            path = "/repos/%s/issues/comments/%d"
        self.result_url = posted["html_url"]
        self.done_steps.append("posted %s" % self.result_url)
        self.check_body(self.api("GET", path % (self.slug, posted["id"]))[0])
        return "posted the %s %s" % ("comment" if self.kind == "close-with-comment" else self.kind, self.result_url)

    def publish_close(self):
        posted = self.publish_comment()
        payload = {"state": "closed"}
        if self.state_reason is not None:
            payload["state_reason"] = self.state_reason
        path = "/repos/%s/issues/%d" % (self.slug, self.number)
        self.api("PATCH", path, payload)
        self.done_steps.append("closed %s%s" % (self.target.get("html_url"),
                                                " as %s" % self.state_reason if self.state_reason else ""))
        back, _ = self.api("GET", path)
        if back.get("state") != "closed" or (self.state_reason and back.get("state_reason") != self.state_reason):
            raise Hold("the target read back as %s (%s), expected closed (%s)" % (back.get("state"), back.get("state_reason"),
                                                                             self.state_reason))
        return "%s and closed %s%s" % (posted, self.target.get("html_url"),
                                       " as %s" % self.state_reason if self.state_reason else "")

    def publish_comment_edit(self):
        path = self.comment_api_path
        posted, _ = self.api("PATCH", path, {"body": self.body})
        self.result_url = posted.get("html_url") or self.edit_comment_obj.get("html_url")
        self.done_steps.append("PATCHed comment %d" % self.comment_id)
        self.check_body(self.api("GET", path)[0])
        return "edited comment %s" % self.result_url

    def publish_issue_edit(self):
        payload = {"body": self.body}
        if self.new_title is not None:
            payload["title"] = self.new_title
        path = "/repos/%s/issues/%d" % (self.slug, self.number)
        self.api("PATCH", path, payload)
        self.result_url = self.target.get("html_url")
        self.done_steps.append("PATCHed %s" % ", ".join(sorted(payload)))
        back, _ = self.api("GET", path)
        self.check_body(back)
        if back.get("title") != self.title:
            raise Hold("the title read back is %r, not %r" % (back.get("title"), self.title))
        return "set the body%s of %s" % (" and title" if self.new_title is not None else "", self.result_url)

    def plan(self):
        if self.kind == "new-pr":
            return ("%spush %s to %s:%s and open a %sPR against %s"
                    % ("" if self.fork else "create the fork %s/%s, " % (ME, self.repo_name), self.new_head, ME,
                       self.branch, "draft " if self.draft else "", self.base_branch))
        if self.kind == "new-issue":
            return "open the issue%s" % (" through createIssue with the %s" % self.template if self.template else "")
        if self.kind == "issue-edit":
            return "PATCH the body%s" % (" and title" if self.new_title is not None else "")
        if self.kind == "comment-edit":
            return "PATCH comment %d in place" % self.comment_id
        if self.kind == "close-with-comment":
            return "post one comment, then close %s #%d%s" % ("PR" if self.is_pr else "issue", self.number,
                                                              " as %s" % self.state_reason if self.state_reason else "")
        return "post one %s%s" % (self.kind, " in review thread %d" % self.in_reply_to if self.in_reply_to else "")

    def log_change(self, what):
        self.run([self.cfg.log_action, "%s (post_apply, verdict %s.json)" % (what, self.id)])
        self.done_steps.append("logged with log_action.sh")

    def record(self, outcome, detail):
        lines = ["# %s: %s" % (self.id, outcome), "",
                 "- time: %s" % utcnow().strftime("%Y-%m-%dT%H:%M:%SZ"),
                 "- tool: post_apply.py%s" % (" --dry-run" if self.dry else ""),
                 "- verdict: %s" % self.qpath("verdicts", self.id + ".json")]
        if getattr(self, "kind", None):
            lines.append("- kind: %s" % self.kind)
        if getattr(self, "slug", None):
            lines.append("- target: https://github.com/%s%s" % (self.slug, "/issues/%d" % self.number
                                                                if self.number else ""))
        if self.result_url:
            lines.append("- result: %s" % self.result_url)
        if getattr(self, "title", None):
            lines.append("- title: %s" % self.title)
        if getattr(self, "body_bytes", None) is not None:
            lines.append("- body sha256: %s" % sha256(self.body_bytes))
        if self.new_head:
            lines.append("- new head: %s" % self.new_head)
        lines += ["", detail, "", "Already done:"] + ["- " + s for s in self.done_steps or ["nothing"]]
        if getattr(self, "style_output", None):
            lines += ["", "style-check output:", "", *("    " + ln for ln in self.style_output.splitlines())]
        return self.redact("\n".join(lines) + "\n")

    def apply(self):
        self.step1_inputs()
        os.makedirs(self.scratch, exist_ok=True)
        if self.number is not None:
            self.step2_numbered()
        else:
            self.step2_new()
        self.step3_text()
        if self.kind == "new-pr":
            self.rebuild()
        if self.dry:
            return self.record("dry run passed", "Stopped before any change. Would %s." % self.plan())
        publish = {"new-pr": self.publish_new_pr, "new-issue": self.publish_new_issue,
                   "issue-edit": self.publish_issue_edit, "comment-edit": self.publish_comment_edit,
                   "close-with-comment": self.publish_close}.get(
                       self.kind, self.publish_comment)
        try:
            what = publish()
        except Exception as err:
            if not self.done_steps or self.done_steps[-1].startswith("rebuilt "):
                raise
            raise Hold("%s\n\nSome changes are already live (see Already done). Do not re-run this item; finish or "
                       "undo them by hand." % (err if isinstance(err, Hold) else "%s: %s" % (type(err).__name__, err)))
        self.log_change(what)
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
    a = Poster(cfg, args.item_id, args.dry_run)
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
