#!/usr/bin/env python3
"""End-of-task shape check for one pull request (read-only GETs).

usage: shape_check.py <token-file> <owner/repo> <number> [flags]
       shape_check.py <token-file> <fork owner/repo> <base...head>
                      [--review-pr OWNER/REPO#N] [--body FILE] [flags]
flags: --speed-requested  the maintainer asked for a fast revision
       --tests-requested  the maintainer asked for more tests
       (quote their sentence in the note; each turns one FAIL into a WARN)

The first form checks an open PR as it is. The second checks a branch before
it is pushed to a PR or opened as one: <base...head> is what GitHub's compare
view takes, for example QubesOS:main...fix/some-branch in our fork. For a
revision pass --review-pr so the reviews and the description come from the
PR; for a new PR pass --body with the draft description.

It prints one line per check, so a lane or judge cannot pass the gate by
remembering the rules; the numbers decide.
  FAIL  blocks the submission until fixed
  WARN  needs one written sentence per item in the lane note (fix or reason)
Exit code: 0 no FAIL, 1 at least one FAIL, 2 the check could not run (GitHub
or network error). Exit 2 is not a verdict: run it again.

Checks and limits (INSTRUCTIONS.md says where each one comes from; the split
between FAIL and WARN follows the calibration on 30 PRs in REPORT.md):
  size        WARN  changed non-test code lines above 30
  test-ratio  FAIL  more than 3 added test code lines per added non-test code
                    line (only when the tests exceed 60 code lines, and not
                    for a change that touches tests only)
  prod-copy   WARN  a block of 4+ code lines that occurs twice in non-test code
  test-copy   WARN  a block of 5+ test code lines that occurs 3 or more times
  same-stmt   WARN  one statement of 30+ characters written 3 or more times in
                    non-test code
  old-tests   WARN  lines removed from existing test files
  private     WARN  more than 5 added test lines reach into _private names
  review-gap  FAIL  less than 24 h between the last review by another person
                    and the push: the head commit's date for an open PR, the
                    time of this run for a branch that is not pushed yet
  words       FAIL  description above 250 visible words, or headings outside
                    folds and code blocks
  lead        WARN  the description's first sentence names code (backticks,
                    a call or a path) instead of the user-visible problem
"""
import datetime
import re
import sys

import dupdetect
import measure_prs

LIMIT_SIZE = 30
LIMIT_TEST_RATIO = 3.0
LIMIT_WORDS = 250
LIMIT_REVIEW_GAP_H = 24
PRIVATE_RE = re.compile(r"(?<!self)\._[a-z]\w*")


def visible_words(text):
    text = re.sub(r"<details\b[^>]*>.*?</details>", "", text, flags=re.S | re.I)
    text = re.sub(r"```.*?```", "", text, flags=re.S)
    text = re.sub(r"\]\([^)]+\)", "]", text)
    text = re.sub(r"https?://\S+", "URL", text)
    return len(re.findall(r"\b\w[\w'-]*\b", text))


def when(stamp):
    return datetime.datetime.strptime(stamp, "%Y-%m-%dT%H:%M:%SZ")


def check(get, repo, num, speed_requested=False, review_pr=None, body_text=None,
          tests_requested=False):
    pr, files, head, _code, _skipped = measure_prs.load_pr(get, repo, num)
    if "__error__" in pr:
        raise RuntimeError("GitHub answered %s" % pr["__error__"])
    branch_mode = bool(pr.get("branch_mode"))
    source = (repo, int(num)) if not branch_mode else review_pr
    source_pr = pr
    if branch_mode and review_pr:
        source_pr, _ = get("/repos/%s/pulls/%d" % review_pr)
        if "__error__" in source_pr:
            raise RuntimeError("GitHub answered %s for the review PR" % source_pr["__error__"])
    out = []
    k4 = dupdetect.measure(files, head, 4)
    k1 = dupdetect.measure(files, head, 1, min_chars=30)
    prod_files = [f for f in files if dupdetect.is_code(f["filename"])
                  and not dupdetect.is_test(f["filename"])]
    test_files = [f for f in files if dupdetect.is_code(f["filename"])
                  and dupdetect.is_test(f["filename"])]
    size = sum(f["additions"] + f["deletions"] for f in prod_files)
    out.append(("WARN" if size > LIMIT_SIZE else "ok", "size",
                "%d changed non-test code lines (limit %d without a written reason)"
                % (size, LIMIT_SIZE)))
    prod, test = k4["prod"]["sig_added"], k4["test"]["sig_added"]
    ratio = test / prod if prod else 0.0
    over_ratio = ratio > LIMIT_TEST_RATIO and test > 60
    out.append((("WARN" if tests_requested else "FAIL") if over_ratio else "ok", "test-ratio",
                "%d test code lines for %d non-test code lines (%.1f, limit %.1f)"
                % (test, prod, ratio, LIMIT_TEST_RATIO)))
    copies = [b for b in k4["blocks"] if b["kind"] == "prod"]
    out.append(("WARN" if copies else "ok", "prod-copy", "; ".join(
        "%s:%d-%d also at %s" % (b["file"], b["start"], b["end"], ", ".join(b["also_at"][:2]))
        for b in copies[:4]) or "no copied block in non-test code"))
    tcopies = [b for b in k4["blocks"] if b["kind"] == "test" and b["code_lines"] >= 5
               and len(b["also_at"]) >= 2]
    out.append(("WARN" if tcopies else "ok", "test-copy", "; ".join(
        "%s:%d-%d (%d lines, %d places)" % (b["file"], b["start"], b["end"], b["code_lines"],
                                           len(b["also_at"]) + 1)
        for b in tcopies[:4]) or "no test block written three times"))
    stmts = [b for b in k1["blocks"] if b["kind"] == "prod" and len(b["also_at"]) >= 2]
    out.append(("WARN" if stmts else "ok", "same-stmt", "; ".join(
        "%s:%d `%s`" % (b["file"], b["start"], b["first_line"][:50]) for b in stmts[:4])
        or "no statement written three times in non-test code"))
    removed = sum(f["deletions"] for f in test_files)
    out.append(("WARN" if removed else "ok", "old-tests",
                "%d lines removed from existing test files; say why in one sentence" % removed
                if removed else "existing tests untouched"))
    private = 0
    for f in test_files:
        for run in dupdetect.added_runs(f.get("patch"), dupdetect.ext_of(f["filename"])):
            private += sum(1 for _ln, text in run if PRIVATE_RE.search(text))
    out.append(("WARN" if private > 5 else "ok", "private",
                "%d added test lines use _private names (test behaviour instead)" % private))
    others, head_time = [], None
    if source:
        reviews = measure_prs.get_all(get, "/repos/%s/pulls/%d/reviews" % source)
        author = source_pr["user"]["login"]
        others = [when(r["submitted_at"]) for r in reviews
                  if r.get("submitted_at") and r["user"]["login"] != author
                  and not r["user"]["login"].endswith("[bot]")]
    if branch_mode:
        head_time = datetime.datetime.now(datetime.timezone.utc).replace(tzinfo=None)
    else:
        commits = measure_prs.get_all(get, "/repos/%s/pulls/%d/commits" % source)
        head_time = when(commits[-1]["commit"]["committer"]["date"]) if commits else None
    before = [t for t in others if head_time and t <= head_time]
    if before:
        gap = (head_time - max(before)).total_seconds() / 3600.0
        too_soon = gap < LIMIT_REVIEW_GAP_H
        out.append((("WARN" if speed_requested else "FAIL") if too_soon else "ok",
                    "review-gap",
                    "%s %.1f h after the last review by another person (limit %d h)"
                    % ("this push would come" if branch_mode else "head commit made",
                       gap, LIMIT_REVIEW_GAP_H)))
    else:
        out.append(("ok", "review-gap", "no review by another person before the head commit"
                    if source else "new PR: no earlier review to wait for"))
    body = body_text if body_text is not None else (source_pr.get("body") or "")
    if not body.strip():
        out.append(("FAIL", "words", "no description to check: pass --body FILE or --review-pr"))
        return out
    words = visible_words(body)
    prose = re.sub(r"<details\b[^>]*>.*?</details>", "", body, flags=re.S | re.I)
    prose = re.sub(r"```.*?```", "", prose, flags=re.S)
    headings = len(re.findall(r"^#+ ", prose, flags=re.M))
    out.append(("FAIL" if words > LIMIT_WORDS or headings else "ok", "words",
                "%d visible words (limit %d), %d headings outside folds and code blocks (limit 0)"
                % (words, LIMIT_WORDS, headings)))
    lead = re.split(r"(?<=[.!?])\s", prose.strip(), maxsplit=1)[0]
    names_code = bool(re.search(r"`|\w\(\)|\w/\w+\.\w+", lead))
    out.append(("WARN" if names_code else "ok", "lead",
                "first sentence names code: %s" % lead[:70] if names_code
                else "first sentence states the problem without code names"))
    return out


def option(args, name):
    return args[args.index(name) + 1] if name in args and args.index(name) + 1 < len(args) else None


def main():
    token = open(sys.argv[1]).read().strip()
    rest = sys.argv[4:]
    review_pr = None
    if option(rest, "--review-pr"):
        review_repo, review_num = option(rest, "--review-pr").split("#")
        review_pr = (review_repo, int(review_num))
    body_file = option(rest, "--body")
    try:
        results = check(measure_prs.make_get(token), sys.argv[2],
                        sys.argv[3] if "..." in sys.argv[3] else int(sys.argv[3]),
                        speed_requested="--speed-requested" in rest, review_pr=review_pr,
                        body_text=open(body_file).read() if body_file else None,
                        tests_requested="--tests-requested" in rest)
    except Exception as err:
        print("ERROR could not run: %s" % err)
        sys.exit(2)
    for level, name, detail in results:
        print("%-4s %-11s %s" % (level, name, detail))
    sys.exit(1 if any(level == "FAIL" for level, _n, _d in results) else 0)


if __name__ == "__main__":
    main()
