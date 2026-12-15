"""Per-PR, per-commit and per-comment features for the QubesOS prose study.

Input: STYLE-DATA-20261214/prs/<repo>.jsonl (one PR per line).
Roles are decided from the data itself:
  maintainer  - merged a PR in the data, or has MEMBER/OWNER/COLLABORATOR
                association on any QubesOS repo in the data, plus ben-grande
                (Qubes team developer whose org membership is private, so
                GitHub shows him as CONTRIBUTOR)
  regular     - other human with >= 2 merged PRs in the data (AI-disclosed PRs excluded)
  occasional  - other human
  bot, ours (faycalbaklouti), ai_account (hippalectryon-0), ghost (deleted user)
A PR counts as AI-assisted when its body or commit messages carry an AI disclosure,
or when its author is an AI account or was told by a maintainer, on any PR in the
data, that AI use looked undisclosed.
"""
import collections
import datetime
import glob
import json
import os
import re
import statistics

BOT_RX = re.compile(r"(\[bot\]$|-bot$|^dependabot|^github-actions|^renovate|^qubesos-bot$)", re.I)
OURS = {"faycalbaklouti"}
AI_ACCOUNTS = {"hippalectryon-0", "benma-agent"}
EXTRA_MAINTAINERS = {"ben-grande"}
PRIV = ("MEMBER", "OWNER", "COLLABORATOR")

AI_RX = re.compile(
    r"(written with ai assistance|ai[- ]assist|assisted by (an )?(ai|llm|claude|chatgpt|copilot|gemini)"
    r"|generated (with|by) (ai|claude|chatgpt|copilot|an? llm|gemini|codex|\[claude)"
    r"|co-authored-by:\s*(claude|copilot|chatgpt|openai|gemini|cursor|codex|sisyphus)"
    r"|\bclaude\b|\bchatgpt\b|\bcopilot\b|\bllms?\b|llm-assisted|\bgpt-?[345]|\bgemini\b|\U0001F916"
    r"|large language model|ai[- ]generated|with the help of (an )?ai|\bai tools?\b|using-ai-in-contributions)",
    re.I,
)

FLAG_RX = re.compile(
    r"(missing (ai|llm) disclosure|ai disclosure|disclosure is missing|was this (done|generated|written) (by|with) (an )?(llm|ai)"
    r"|have you used an? (llm|ai)|if this is llm-generated|llm-generated|not with ai|don'?t write (them|it) with ai|please disclose"
    r"|instead of making ai|your llm|chatbot|arguing with the machine|ai[- ]generated)",
    re.I,
)
AI_FLAGGED = set()

WORD_RX = re.compile(r"\b\w[\w'-]*\b")


def strip_comments(t):
    return re.sub(r"<!--.*?-->", "", (t or "").replace("\r", ""), flags=re.S)


def visible_text(t):
    """The skill's D6 counter, plus HTML comments removed (they don't render)."""
    t = strip_comments(t)
    t = re.sub(r"<details\b[^>]*>.*?</details>", "", t, flags=re.S | re.I)
    t = re.sub(r"```.*?```", "", t, flags=re.S)
    t = re.sub(r"~~~.*?~~~", "", t, flags=re.S)
    t = re.sub(r"\]\([^)]+\)", "]", t)
    t = re.sub(r"https?://\S+", "URL", t)
    return t


def nwords(t):
    return len(WORD_RX.findall(t or ""))


def text_without_quotes(t):
    t = strip_comments(t)
    return "\n".join(l for l in t.split("\n") if not l.lstrip().startswith(">"))


def ts(s):
    return datetime.datetime.strptime(s, "%Y-%m-%dT%H:%M:%SZ") if s else None


ISSUE_URL_RX = re.compile(r"github\.com/qubesos/qubes-issues/issues/(\d+)", re.I)
ISSUE_SHORT_RX = re.compile(r"qubesos/qubes-issues#(\d+)", re.I)
KW_FIX_RX = re.compile(r"(?im)^\W*(fix(es|ed)?|close[sd]?|resolve[sd]?)\b\s*:?\s*\S")
KW_REL_RX = re.compile(r"(?im)^\W*(related( to)?|see( also)?|ref(erences?)?|part of|for|requires?|depends( on)?|after|follow[- ]up( to)?)\b\s*:?\s*\S")
TEST_WORD_RX = re.compile(
    r"\b(tested|testing|i test|test(s)? (pass|fail)|verified|reproduc\w*|works (for me|fine|now|again)|openqa|unit tests?|"
    r"manual(ly)? test\w*|tried (it|this)|before( the)? (change|fix|patch)|after( the)? (change|fix|patch))\b",
    re.I,
)
UNTESTED_RX = re.compile(r"\b(untested|not tested|haven'?t tested|didn'?t test|not yet (been )?tested|compile[- ]tested only|build[- ]tested only)\b", re.I)
LOG_LINK_RX = re.compile(r"(openqa\.qubes-os\.org|gist\.github|pastebin|paste\.|/actions/runs/|gitlab\.com/.*/(pipelines|jobs)|asciinema|/raw/)", re.I)
IMG_RX = re.compile(r"(!\[[^\]]*\]\([^)]+\)|<img\b|\.(png|jpe?g|gif|webp)\b)", re.I)
VIDEO_RX = re.compile(r"(\.(webm|mp4|mov)\b|^\s*https://github\.com/user-attachments/assets/[0-9a-f-]+\s*$)", re.I | re.M)


def structure(t):
    raw = strip_comments(t)
    no_code = re.sub(r"```.*?```", "", raw, flags=re.S)
    lines = no_code.split("\n")
    heads = [l.strip() for l in lines if re.match(r"^\s{0,3}#{1,6}\s+\S", l)]
    bold_heads = [l.strip() for l in lines if re.match(r"^\s*\*\*[^*]{2,60}\*\*:?\s*$", l)]
    bullets = sum(1 for l in lines if re.match(r"^\s*[-*+]\s+(?!\[[ xX]\])\S", l))
    numbered = sum(1 for l in lines if re.match(r"^\s*\d{1,2}[.)]\s+\S", l))
    checks = sum(1 for l in lines if re.match(r"^\s*[-*+]\s+\[[ xX]\]", l))
    table = any(re.match(r"^\s*\|?\s*:?-{3,}:?\s*\|", l) for l in lines)
    bold_label_bullets = sum(1 for l in lines if re.match(r"^\s*[-*+]\s+\*\*[^*]+:?\*\*:?", l))
    return {
        "headings": heads,
        "n_headings": len(heads),
        "n_bold_heads": len(bold_heads),
        "n_bullets": bullets,
        "n_numbered": numbered,
        "n_checkboxes": checks,
        "has_table": table,
        "n_bold_label_bullets": bold_label_bullets,
        "n_code_blocks": len(re.findall(r"```", raw)) // 2,
        "n_details": len(re.findall(r"<details\b", raw, re.I)),
        "n_images": len(IMG_RX.findall(raw)),
        "n_videos": len(VIDEO_RX.findall(raw)),
        "n_links": len(re.findall(r"https?://", raw)),
        "em_dashes": raw.count("\u2014"),
    }


def test_presentation(t):
    raw = strip_comments(t)
    vis = visible_text(raw)
    folded = bool(re.search(r"<details\b", raw, re.I))
    has_code = "```" in raw or bool(re.search(r"(?m)^( {4}|\t)\S", raw))
    tw = TEST_WORD_RX.search(raw)
    untested = UNTESTED_RX.search(raw)
    linked = bool(LOG_LINK_RX.search(raw))
    if folded and (tw or has_code):
        return "folded"
    if has_code and tw:
        return "inline-output"
    if linked and tw:
        return "linked"
    if untested:
        return "says-untested"
    if tw:
        return "sentence"
    return "none"


def issue_refs(t):
    raw = strip_comments(t)
    nums = set(ISSUE_URL_RX.findall(raw)) | set(ISSUE_SHORT_RX.findall(raw))
    lines = [l.strip() for l in raw.split("\n") if l.strip()]
    kw_fix = bool(KW_FIX_RX.search(raw))
    kw_rel = bool(KW_REL_RX.search(raw))
    forms = set()
    for l in lines:
        ll = l.lower()
        if not (ISSUE_URL_RX.search(l) or ISSUE_SHORT_RX.search(l)):
            continue
        style = "url" if ISSUE_URL_RX.search(l) else "short"
        m = re.match(r"^\W*([a-z][a-z ]{1,14}?)\s*(:)?\s*(https?://|qubesos/)", ll)
        if m:
            forms.add(f"{m.group(1).strip()}{':' if m.group(2) else ''} {style}")
        elif re.match(r"^\W*(https?://|qubesos/)", ll):
            forms.add(f"bare {style}")
        else:
            forms.add(f"in-sentence {style}")
    pos = None
    if nums and lines:
        first = ISSUE_URL_RX.search(lines[0]) or ISSUE_SHORT_RX.search(lines[0])
        last = any(ISSUE_URL_RX.search(l) or ISSUE_SHORT_RX.search(l) for l in lines[-2:])
        pos = "first-line" if first else ("end" if last else "middle")
    return {"issues": sorted(nums), "kw_fix": kw_fix, "kw_rel": kw_rel, "forms": sorted(forms), "pos": pos}


def load(data_dir):
    prs = []
    for f in sorted(glob.glob(os.path.join(data_dir, "*.jsonl"))):
        repo = os.path.basename(f)[:-6]
        done = os.path.exists(os.path.join(data_dir, repo + ".done"))
        for line in open(f):
            line = line.strip()
            if line:
                d = json.loads(line)
                d["repo"] = repo
                d["_done"] = done
                prs.append(d)
    return prs


def all_comments(p):
    out = []
    for r in p.get("reviews") or []:
        out.append({"kind": "review", "by": r.get("by"), "assoc": r.get("assoc"), "body": r.get("body") or "", "at": r.get("at"), "state": r.get("state")})
    for th in p.get("threads") or []:
        for i, c in enumerate(th.get("comments") or []):
            out.append({"kind": "thread", "by": c.get("by"), "assoc": c.get("assoc"), "body": c.get("body") or "", "at": c.get("at"), "path": th.get("path"), "thread_pos": i})
    for c in p.get("comments") or []:
        out.append({"kind": "comment", "by": c.get("by"), "assoc": c.get("assoc"), "body": c.get("body") or "", "at": c.get("at")})
    out.sort(key=lambda c: c.get("at") or "")
    return out


def is_ai(p):
    if p["author"] in AI_ACCOUNTS or p["author"] in AI_FLAGGED:
        return True
    blob = (p.get("body") or "") + "\n" + "\n".join((c.get("subject") or "") + "\n" + (c.get("body") or "") for c in p.get("commits") or [])
    return bool(AI_RX.search(blob))


def flagged_accounts(prs, maint):
    out = set()
    for p in prs:
        for c in all_comments(p):
            if c["by"] in maint and c["by"] != p["author"] and FLAG_RX.search(text_without_quotes(re.sub(r"```.*?```", " ", c["body"] or "", flags=re.S))):
                out.add(p["author"])
    return out - OURS


def roles(prs):
    maint = set(EXTRA_MAINTAINERS)
    for p in prs:
        if p.get("merged") and p.get("merged_by"):
            maint.add(p["merged_by"])
        actors = [(p["author"], p.get("assoc"))]
        actors += [(c["by"], c.get("assoc")) for c in all_comments(p)]
        for a, s in actors:
            if s in PRIV:
                maint.add(a)
    maint = {m for m in maint if m and not BOT_RX.search(m) and m not in OURS and m not in AI_ACCOUNTS and m != "ghost"}
    AI_FLAGGED.clear()
    AI_FLAGGED.update(flagged_accounts(prs, maint))
    counts = collections.Counter(p["author"] for p in prs if p.get("merged") and not is_ai(p))
    role = {}
    for p in prs:
        a = p["author"]
        if a in role:
            continue
        if BOT_RX.search(a or ""):
            role[a] = "bot"
        elif a in OURS:
            role[a] = "ours"
        elif a in AI_ACCOUNTS:
            role[a] = "ai_account"
        elif a == "ghost":
            role[a] = "ghost"
        elif a in maint:
            role[a] = "maintainer"
        elif counts[a] >= 2:
            role[a] = "regular"
        else:
            role[a] = "occasional"
    return maint, role


def quantiles(xs):
    xs = sorted(xs)
    if not xs:
        return (None, None, None)

    def q(f):
        k = (len(xs) - 1) * f
        lo = int(k)
        hi = min(lo + 1, len(xs) - 1)
        return round(xs[lo] + (xs[hi] - xs[lo]) * (k - lo))

    return (q(0.5), q(0.75), q(0.9))


def features(p, role, maint):
    body = p.get("body") or ""
    vis = visible_text(body)
    f = {
        "repo": p["repo"],
        "number": p["number"],
        "url": p["url"],
        "title": p["title"],
        "state": p["state"],
        "merged": bool(p.get("merged")),
        "author": p["author"],
        "role": role.get(p["author"], "occasional"),
        "ai": is_ai(p),
        "flagged": p["author"] in AI_FLAGGED,
        "empty": nwords(strip_comments(body)) == 0,
        "vis_words": nwords(vis),
        "all_words": nwords(strip_comments(body)),
        "chars": len(body),
        "test": test_presentation(body),
        "untested_note": bool(UNTESTED_RX.search(body)),
        "created": p.get("created"),
        "merged_at": p.get("merged_at"),
        "additions": p.get("additions"),
        "deletions": p.get("deletions"),
        "commit_count": p.get("commit_count"),
        "labels": p.get("labels") or [],
        "ends_ai_line": strip_comments(body).strip().endswith("Written with AI assistance."),
    }
    f.update(structure(body))
    f.update(issue_refs(body))
    cm = all_comments(p)
    others = [c for c in cm if c["by"] in maint and c["by"] != p["author"]]
    f["maint_comments"] = len([c for c in others if c["body"].strip()])
    f["changes_requested"] = sum(1 for c in others if c.get("state") == "CHANGES_REQUESTED")
    f["approved"] = any(c.get("state") == "APPROVED" for c in others)
    first = min((c["at"] for c in others if c.get("at")), default=None)
    f["first_maint_h"] = round((ts(first) - ts(p["created"])).total_seconds() / 3600, 1) if first and p.get("created") else None
    f["merge_days"] = round((ts(p["merged_at"]) - ts(p["created"])).total_seconds() / 86400, 2) if p.get("merged_at") and p.get("created") else None
    t = p["title"] or ""
    f["title_len"] = len(t)
    f["title_prefix"] = bool(re.match(r"^[\w./+-]+(?: [\w./+-]+)?: \S", t))
    f["title_period"] = t.rstrip().endswith(".")
    f["title_tag"] = bool(re.search(r"\[(bug|sec|perf|feat):(low|mid|high)\]\s*$", t))
    c0 = (p.get("commits") or [{}])[0]
    cb = re.sub(r"\s+", " ", (c0.get("body") or "")).strip()
    bb = re.sub(r"\s+", " ", strip_comments(body)).strip()
    f["body_is_commit_body"] = bool(cb) and (bb == cb or (len(cb) > 40 and cb[:200] in bb))
    return f


COMMIT_TRAILER_RX = re.compile(r"^([A-Z][A-Za-z-]+(?:-[a-z]+)*):\s*\S", re.M)
QI_FIX_LINE_RX = re.compile(r"(?im)^\s*(fix(es|ed)?|close[sd]?|resolve[sd]?|related( to)?|see|for|ref)\b:?\s*(https://github\.com/)?qubesos/qubes-issues(#|/issues/)\d+")
PAST_RX = re.compile(r"^(added|fixed|removed|updated|changed|implemented|improved|moved|renamed|made|replaced|refactored|converted|dropped|introduced|enabled|disabled|cleaned|corrected|adjusted|bumped|reverted)\b", re.I)
GERUND_RX = re.compile(r"^(adding|fixing|removing|updating|changing|implementing|improving|moving|renaming|making|replacing|refactoring)\b", re.I)


def commit_features(p, role):
    pr_ai = is_ai(p)
    out = []
    for c in p.get("commits") or []:
        s = (c.get("subject") or "").strip()
        b = (c.get("body") or "").replace("\r", "").strip()
        if s.lower().startswith("merge ") or s.lower().startswith("merge branch") or s.startswith("Merge pull request"):
            continue
        core = re.sub(r"^[\w./+-]+(?: [\w./+-]+)?: ", "", s)
        lines = [l for l in b.split("\n")]
        trailers = COMMIT_TRAILER_RX.findall(b)
        out.append({
            "repo": p["repo"],
            "pr": p["number"],
            "url": p["url"],
            "author": p["author"],
            "role": role.get(p["author"], "occasional"),
            "subject": s,
            "subject_len": len(s),
            "prefix": core != s,
            "prefix_word": s.split(":")[0] if core != s else None,
            "lower_start": bool(core[:1].islower()),
            "past": bool(PAST_RX.match(core)),
            "gerund": bool(GERUND_RX.match(core)),
            "period": s.endswith("."),
            "body_lines": len([l for l in lines if l.strip()]) if b else 0,
            "body_words": nwords(b),
            "max_line": max((len(l) for l in lines), default=0) if b else 0,
            "trailers": trailers,
            "qi_ref_line": bool(QI_FIX_LINE_RX.search(b)) or bool(re.search(r"(?im)^\s*qubesos/qubes-issues#\d+\s*$", b)),
            "signed_off": "Signed-off-by:" in b,
            "bullets": len(re.findall(r"(?m)^\s*[-*]\s+\S", b)),
            "ai": pr_ai,
        })
    return out
