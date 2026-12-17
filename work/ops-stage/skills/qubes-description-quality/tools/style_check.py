#!/usr/bin/env python3
"""Mechanical style check for texts and patches sent to Qubes OS projects.

usage: style_check.py --kind pr-body|issue|comment|reply|mail|commit-msg
                      [--repo OWNER/NAME] [--title TITLE] [--sec]
                      [--no-linguistics] FILE
       style_check.py --kind shape --git DIR [--base REF] [--repo OWNER/NAME]
                      [--body FILE] [--last-review ISO | --pr OWNER/NAME#N]
                      [--push-time ISO] [--speed-requested] [--tests-requested]

FILE may be - for stdin. FAIL lines break an objective rule of the
qubes-description-quality and qubes-code-quality skills and block posting.
WARN lines need one sentence in the lane note (fixed, or why not). INFO lines
are reference data: the visible word count is printed beside the repository's
typical sizes and never fails. Exit 0 without FAIL, 1 with FAIL, 2 when the
check could not run.
"""
import argparse
import datetime
import ipaddress
import json
import os
import re
import subprocess
import sys
import urllib.error
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import dupdetect  # noqa: E402

PROSE_KINDS = ("pr-body", "issue", "comment", "reply", "mail")
DISCLOSURE = "Written with AI assistance."
DISCLOSURE_OWNERS = {"qubesos", "whonix", "kicksecure"}
TITLE_TAG = re.compile(r"\[(bug|sec|perf|feat):(low|mid|high)\]$")
ANY_TAG = re.compile(r"\[(bug|sec|perf|feat):(low|mid|high)\]")
MODEL_RE = re.compile(
    r"\b(?:claude|anthropic|gemini|openai|chatgpt|gpt[- ]?[3456][\w.]*|kimi|moonshot|deepseek|qwen|mistral|grok|copilot|"
    r"llama[- ]?[234][\w.]*|(?:opus|sonnet|haiku|fable)[- ]?[3456][\w.]*)\b", re.I)
CODE_CHANGE_RE = re.compile(
    r"\b(?:commits?|patch(?:es)?|code change|code by|wrote the (?:fix|fixes|patch|patches|code|commit|commits|\w+ commits?))\b", re.I)
REVIEW_WORD_RE = re.compile(r"\b(?:review(?:ed|s|er|ers)?|critiqu(?:ed|es)|shape[- ]review(?:ed)?)\b", re.I)


def model_families(text):
    fams = set()
    for m in MODEL_RE.finditer(text):
        w = m.group(0).lower()
        if any(k in w for k in ("claude", "anthropic", "opus", "sonnet", "haiku", "fable")):
            fams.add("anthropic")
        elif any(k in w for k in ("gpt", "openai", "chatgpt")):
            fams.add("openai")
        elif "gemini" in w:
            fams.add("google")
        elif any(k in w for k in ("kimi", "moonshot")):
            fams.add("moonshot")
        else:
            fams.add(w.split()[0].split("-")[0])
    return fams
MODELS_LINE = re.compile(r"^Models used: .+\.$")
BODY_DISCLOSURE = re.compile(r"^Written with AI assistance: \S.*[.)]$")
STEP_RE = re.compile(r"\b(?:finding|reproduction|verification|patch|code|review|reviews|text|prose|testing|tests|"
                     r"analysis|critique|council)\b[^,.]* by \S", re.I)
PLACEHOLDER = re.compile(r"<(?:model|models|steps and models|repo|title)>")
COMMENT_DISCLOSURE = re.compile(r"^Written with AI assistance \((.+)\)\.$")
TOOL_COAUTHOR = re.compile(r"sisyphus|\[bot\]|\bbot\b|noreply@anthropic|openai|copilot|cursor|devin|aider|codex|"
                           r"\bai\b|assistant|agent", re.I)
FOLD_RE = re.compile(r"<details\b[^>]*>.*?</details\s*>", re.S | re.I)
FENCE_RE = re.compile(r"^(```|~~~)[^\n]*\n.*?^\1[ \t]*$", re.S | re.M)
HTML_COMMENT = re.compile(r"<!--.*?-->", re.S)
TIMING = re.compile(r"\b(?:tim(?:e|es|ing)|latency|ms|milliseconds?|seconds?|memory|RSS|MiB|GiB|MB|GB|benchmark\w*|"
                    r"performance|throughput|slow\w*|fast\w*)\b", re.I)
INTERNAL = [
    ("lab qube name", re.compile(r"\be2e-[a-z0-9]+-[\w-]+")),
    ("lane or audit ID", re.compile(r"\b(?:EXP|JQ|STYLE|DUP|REV|PROSE|QUALITY|COUNCIL|PROOF|LANE)-"
                                    r"[A-Za-z0-9][\w-]*")),
    ("audit ID", re.compile(r"\bW\d+-\d+-\d+\b|\bM\d+-\d{2}\b")),
    ("run ID", re.compile(r"\b[A-Z][A-Z0-9]*(?:-[A-Z0-9]+)*-20\d{6}\b")),
    ("lab host name", re.compile(r"\b(?:aws\d?|e2e\d|perf\dbm|<local-dispvm>|qdb-test|qperf|lab\d-dom0)\b", re.I)),
    ("AWS instance ID", re.compile(r"\bi-0[0-9a-f]{8,17}\b")),
    ("internal path", re.compile(r"/srv/qubes-lab|/srv/lanes|/tmp/opencode|/home/user/(?:aws2?|ghub|matrix-org-tok|vultr|ovh\d|perf2/|sec/|AGENTS\.md|\.omo/|\.config/opencode/)")),
    ("our tool name", re.compile(r"\b(?:council|style_check|shape_check|gate_push|publish_and_push|ops_sync|"
                                 r"matrix_bot|add_traces|log_action|hsend)\.(?:py|sh)\b")),
    ("process vocabulary", re.compile(r"\b(?:lane (?:dir|note|ID|brief)s?|lanes?\b(?= (?:ran|found|wrote))|judge queue|"
                                      r"JUDGE-QUEUE|the judge|orchestrator|three-arm|break review|shape review)\b",
                                      re.I)),
]
TIMING_ONLY = [("'nested lab'", re.compile(r"\bnested(?:[- ]\S+){0,4}[- ]labs?\b", re.I)), ("KSM", re.compile(r"\bKSM\b"))]
IPV4 = re.compile(r"(?<![\w.\-/])(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})(?![\w.\-/~+])")
VERSION_CONTEXT = re.compile(r"(?:version|release|rpm|deb|package|pkg|spec|tag|xen|linux|kernel|gcc|clang|python|qubes|fedora|debian|ubuntu|arch|systemd|libvirt|qemu|openssl|gnupg|gpg|lvm|dnf|oid|v)\W{0,4}$", re.I)
PUBLIC_RESOLVERS = {"<public-ip>", "<public-ip>", "<public-ip>", "<public-ip>", "<public-ip>"}
EMOJI = re.compile("[\U0001F300-\U0001FAFF\u2600-\u27BF\u2B50\u2B06\u2B07\u2934\u2935]")
BOLD_LABEL = re.compile(r"^\s*(?:[-*+]|\d+\.) \*\*[^*\n]+(?::\*\*|\*\*:)", re.M)
BUG_HEADINGS = ["Qubes OS release", "Brief summary", "Steps to reproduce", "Expected behavior", "Actual behavior",
                "Additional information"]
FEATURE_HEADINGS = ["The problem you're addressing (if any)", "The solution you'd like",
                    "The value to a user and who that user might be", "Completion criteria checklist"]
SEC_ELEMENTS = [
    ("attacker", re.compile(r"\b(?:attacker\w*|malicious|compromised|untrusted|hostile|adversar\w*)\b", re.I)),
    ("what they control", re.compile(r"\b(?:control\w*|running|sending|writing|crafting|supplying|passing|issuing|"
                                     r"can (?:send|write|run|set|craft|choose|modify|inject|call|create|supply|"
                                     r"provide|read|hide|spoof|bypass|escape|trigger|block|cause|get|make|force|"
                                     r"point|redirect|overwrite|execute|escalate|forge|impersonate)|"
                                     r"who (?:runs|owns|has|can)|with (?:root|code execution|access)|able to|"
                                     r"has access|whatever\b[^.\n]{0,40}\b(?:sends?|writes?|returns?|supplies?))\b",
                                     re.I)),
    ("boundary", re.compile(r"\b(?:dom0|other qubes?|another qube|net ?qubes?|sys-[\w-]+|hypervisor|xen|isolation|"
                            r"boundary|across|outside (?:its|the) qube|gui ?vm|admin ?vm|admin api|qrexec|template|"
                            r"disposable|backup|the host)\b", re.I)),
    ("what was shown", re.compile(r"\b(?:shown|showed|demonstrated|reproduced|observed|verified|tested|confirmed|"
                                  r"in the runs? below|in the trace|leaked|arrived|accepted a)\b", re.I)),
]
TEXT_TYPE = {"pr-body": "pr_description", "issue": "issue_body", "comment": "issue_comment", "reply": "pr_reply",
             "mail": None}
LIMIT_SIZE, LIMIT_TEST_RATIO, LIMIT_TEST_LINES, LIMIT_TEST_LINES_FAIL = 30, 3.0, 60, 120
PRIVATE_RE = re.compile(r"(?<!self)\._[a-z]\w*")


class Report:
    def __init__(self):
        self.lines = []

    def add(self, level, check, detail):
        self.lines.append((level, check, detail))

    def fails(self):
        return [x for x in self.lines if x[0] == "FAIL"]

    def emit(self):
        for level, check, detail in self.lines:
            print("%-4s %s: %s" % (level, check, detail))
        warns = sum(1 for x in self.lines if x[0] == "WARN")
        print("result: %d failures, %d warnings" % (len(self.fails()), warns))
        return 1 if self.fails() else 0


class Repo:
    def __init__(self, spec):
        spec = spec or ""
        self.given = bool(spec)
        owner, _, name = spec.rpartition("/")
        self.owner = owner or "QubesOS"
        self.name = name or None
        data = json.load(open(os.path.join(HERE, "repo_style.json"), encoding="utf-8"))
        self.overall = data["overall"]
        self.data = data["repos"].get(self.name, {}) if self.owner.lower() == "qubesos" else {}

    @property
    def slug(self):
        return "%s/%s" % (self.owner, self.name) if self.name else self.owner

    @property
    def qubes(self):
        return self.owner.lower() == "qubesos"

    @property
    def needs_disclosure(self):
        return self.owner.lower() in DISCLOSURE_OWNERS


def line_of(text, pos):
    return text.count("\n", 0, pos) + 1


def prose_only(text):
    text = HTML_COMMENT.sub("", text)
    text = FOLD_RE.sub("", text)
    return FENCE_RE.sub("", text)


def visible_words(text):
    t = prose_only(text)
    t = re.sub(r"\]\([^)]+\)", "]", t)
    t = re.sub(r"https?://\S+", "URL", t)
    return len(re.findall(r"\b\w[\w'-]*\b", t))


def sentences(text):
    return [s for s in re.split(r"(?<=[.!?])\s+|\n", text) if s.strip()]


def section(text, heading):
    m = re.search(r"^###\s*%s\s*$(.*?)(?=^###\s|\Z)" % re.escape(heading), text, flags=re.M | re.S)
    return m.group(1).strip() if m else None


def paragraphs(text):
    out = []
    for p in re.split(r"\n\s*\n", prose_only(text)):
        p = p.strip()
        if p and not p.startswith("#") and not p.startswith(">"):
            out.append(p)
    return out


def check_details(text, rep):
    opens = len(re.findall(r"<details\b[^>]*>", text, re.I))
    closes = len(re.findall(r"</details\s*>", text, re.I))
    if opens != closes:
        rep.add("FAIL", "details", "%d <details> but %d </details>" % (opens, closes))
    for m in FOLD_RE.finditer(text):
        inner = m.group(0)[m.group(0).find(">") + 1:]
        s = re.match(r"\s*<summary\b[^>]*>(.*?)</summary\s*>", inner, re.S | re.I)
        if not s or not s.group(1).strip():
            rep.add("FAIL", "details", "the fold at line %d has no <summary> naming what it proves"
                    % line_of(text, m.start()))


def nonempty_lines(text):
    return [(i, ln.rstrip()) for i, ln in enumerate(text.split("\n"), 1) if ln.strip()]


def check_trailer(text, kind, repo, rep):
    lines = nonempty_lines(text)
    if not lines:
        rep.add("FAIL", "empty", "the text is empty")
        return
    last_no, last = lines[-1]
    for m in PLACEHOLDER.finditer(text):
        rep.add("FAIL", "placeholder", "unfilled %s at line %d" % (m.group(0), line_of(text, m.start())))
    if kind in ("pr-body", "issue"):
        models = [(i, ln) for i, ln in lines if ln.startswith("Models used:")]
        if BODY_DISCLOSURE.match(last):
            # The user's 15 Dec form: one sentence on what the AI did and what was checked by hand, models on the proof page.
            if models:
                rep.add("WARN", "models-line", "the per-step model list belongs on the proof page, not in the body")
            # On a PR the sentence also names the models (user, 16 Dec: "it's still useful to say which models on the PRs")
            # and at least one reviewer from another model family (user, 17 Dec).
            if kind == "pr-body":
                if not MODEL_RE.search(last):
                    rep.add("FAIL", "disclosure", "on a PR the closing sentence also names the models that wrote and reviewed it, "
                            "from the proof page's per-step table")
                elif len(model_families(last)) < 2 or not REVIEW_WORD_RE.search(last):
                    rep.add("FAIL", "disclosure", "on a PR the closing sentence must name at least one reviewer from another "
                            "model family than the author's (user, 17 Dec)")
        elif not models:
            rep.add("FAIL", "disclosure", "end with one sentence 'Written with AI assistance: <what the AI did and what "
                    "was checked by hand>.' (the model for each step goes on the proof page)")
        else:
            i, ml = models[-1]
            if not (MODELS_LINE.match(ml) and STEP_RE.search(ml) and MODEL_RE.search(ml)):
                rep.add("FAIL", "models-line", "line %d must read 'Models used: <step> by <model>, ...' with real "
                        "model names and end with a period" % i)
            expected_last = DISCLOSURE if repo.needs_disclosure else None
            before = [ln for _n, ln in lines if ln != DISCLOSURE]
            if before and before[-1] != ml:
                rep.add("FAIL", "models-line", "the model line must come last, right before the disclosure line")
            if expected_last is None and last != ml and last != DISCLOSURE:
                rep.add("FAIL", "models-line", "the model line must be the last line")
        if repo.needs_disclosure and last != DISCLOSURE and not BODY_DISCLOSURE.match(last):
            rep.add("FAIL", "disclosure", "the last line must be 'Written with AI assistance: <one sentence>.' on %s" % repo.slug)
    elif kind in ("comment", "reply"):
        m = COMMENT_DISCLOSURE.match(last)
        if repo.needs_disclosure and not m:
            hint = " (a comment names the steps and models in parentheses)" if last == DISCLOSURE else ""
            rep.add("FAIL", "disclosure", "the last line must be 'Written with AI assistance (<steps and models>).' "
                    "on %s%s" % (repo.slug, hint))
        elif m and not MODEL_RE.search(m.group(1)):
            rep.add("FAIL", "disclosure", "the parentheses at line %d name no model" % last_no)
        elif m and CODE_CHANGE_RE.search(m.group(1)) and (len(model_families(m.group(1))) < 2 or not REVIEW_WORD_RE.search(m.group(1))):
            rep.add("FAIL", "disclosure", "a comment announcing a code change at line %d must also name its cross-family review, "
                    "not only text trimming (user, 17 Dec)" % last_no)
    elif kind == "mail":
        if not re.search(r"^Assisted-by:|AI assistance|Models used:", text, re.M | re.I):
            rep.add("WARN", "disclosure", "no AI disclosure (an Assisted-by: line or a sentence naming the models)")


def is_disclosure_line(ln):
    return ln.startswith("Models used:") or ln.startswith("Assisted-by:") or COMMENT_DISCLOSURE.match(ln) \
        or ln == DISCLOSURE or BODY_DISCLOSURE.match(ln)


def mask_non_prose(text):
    def keep_newlines(m):
        return "\n" * m.group(0).count("\n")
    text = HTML_COMMENT.sub(keep_newlines, text)
    text = FOLD_RE.sub(keep_newlines, text)
    return FENCE_RE.sub(keep_newlines, text)


def check_model_names(text, rep):
    for i, ln in enumerate(mask_non_prose(text).split("\n"), 1):
        stripped = ln.strip()
        if is_disclosure_line(stripped) or stripped.startswith(">"):
            continue
        for m in MODEL_RE.finditer(ln):
            rep.add("FAIL", "model-name", "'%s' at line %d: model names go only in the model line and the "
                    "disclosure" % (m.group(0), i))


def public_ipv4(text):
    for m in IPV4.finditer(text):
        ip = m.group(0)
        if any(int(x) > 255 for x in m.groups()) or ip in PUBLIC_RESOLVERS:
            continue
        if VERSION_CONTEXT.search(text[max(0, m.start() - 24):m.start()]):
            continue
        addr = ipaddress.ip_address(ip)
        if addr.is_global and not addr.is_multicast:
            yield m


def denylist():
    path = os.environ.get("STYLE_CHECK_DENYLIST")
    if not path or not os.path.exists(path):
        return []
    with open(path, encoding="utf-8") as f:
        return [ln.strip() for ln in f if ln.strip() and not ln.startswith("#")]


def check_internal(text, rep, title=None):
    for label, pat in INTERNAL:
        for m in pat.finditer(text):
            rep.add("FAIL", "internal", "%s '%s' at line %d" % (label, m.group(0), line_of(text, m.start())))
    doc_timing_re = re.compile(r"\b(?:timing|latency|benchmark\w*|performance|throughput|qmemman|memory|RSS|dedup\w*|side[- ]channel)\b", re.I)
    doc_timing = bool(title and (re.search(r"\[perf:(?:low|mid|high)\]$", title.strip()) or doc_timing_re.search(title))) \
        or bool(doc_timing_re.search(prose_only(text)))
    for sent in sentences(text):
        for label, pat in TIMING_ONLY:
            if pat.search(sent) and not TIMING.search(sent) and not (label == "KSM" and doc_timing):
                rep.add("FAIL", "internal", "%s outside a timing or memory claim: '%s'" % (label, sent.strip()[:70]))
    for m in public_ipv4(text):
        rep.add("FAIL", "internal", "public IP address '%s' at line %d" % (m.group(0), line_of(text, m.start())))
    lowered = text.lower()
    for n, entry in enumerate(denylist(), 1):
        if entry.lower() in lowered:
            rep.add("FAIL", "internal", "matches private denylist entry %d" % n)


def check_markup(text, kind, repo, rep):
    prose = prose_only(text)
    headings = [(line_of(prose, m.start()), len(m.group(1)), m.group(2).strip())
                for m in re.finditer(r"^(#{1,6})\s+(.*)$", prose, flags=re.M)]
    if kind == "pr-body" and headings:
        level = "FAIL" if repo.qubes else "WARN"
        rep.add(level, "headings", "%d heading(s) outside folds and code (first: '%s'); a PR body is plain "
                "paragraphs" % (len(headings), headings[0][2][:40]))
    if kind == "issue" and repo.slug.lower() == "qubesos/qubes-issues":
        names = [h for _l, _lvl, h in headings]
        levels = [lvl for _l, lvl, _h in headings]
        if names not in (BUG_HEADINGS, FEATURE_HEADINGS) or any(lvl != 3 for lvl in levels):
            extra = [h for h in names if h not in BUG_HEADINGS + FEATURE_HEADINGS]
            bad_lvl = any(lvl != 3 for lvl in levels)
            detail = "; not in the template: %s" % ", ".join(extra[:3]) if extra else (
                "; use ### (level-3) headings" if bad_lvl else "")
            rep.add("FAIL", "template", "qubes-issues bodies use exactly the template headings%s" % detail)
    if kind in ("comment", "reply", "mail") and headings:
        rep.add("WARN", "headings", "headings in a %s" % kind)
    for m in BOLD_LABEL.finditer(prose):
        rep.add("FAIL", "bold-label", "bold-label list item at line %d" % line_of(prose, m.start()))
    for m in re.finditer("\u2014| \u2013 ", prose):
        rep.add("FAIL", "dash", "em or en dash at line %d (end the sentence or use a comma)" % line_of(prose, m.start()))
    for m in EMOJI.finditer(prose):
        rep.add("FAIL", "emoji", "'%s' at line %d" % (m.group(0), line_of(prose, m.start())))
    if kind == "mail" and re.search(r"<(?:details|summary|br|p|div)\b", text, re.I):
        rep.add("WARN", "plain-text", "HTML in a mail; lists take plain text only")


def check_title(title, kind, rep):
    if title is None:
        if kind in ("pr-body", "issue"):
            rep.add("INFO", "title", "no --title given; title checks skipped")
        return None
    title = title.strip()
    m = TITLE_TAG.search(title)
    if not m:
        rep.add("FAIL", "title", "the title must end with [bug|sec|perf|feat:low|mid|high]")
    base = TITLE_TAG.sub("", title).strip()
    if kind == "issue" and re.match(r"^(?!DoS:)[\w.\-/]+(?: [\w.\-/]+)?: ", base):
        rep.add("WARN", "title", "issue titles carry no component prefix; maintainers set the C: label")
    rep.add("INFO", "title", "%d characters before the tag" % len(base))
    return m.group(1) if m else None


def first_block(text, kind):
    if kind == "issue":
        summary = section(text, "Brief summary")
        if summary is not None:
            return summary
    paras = paragraphs(text)
    return "\n\n".join(paras[:2] if kind == "pr-body" else paras[:1])


def check_sec(text, kind, rep):
    block = first_block(text, kind)
    missing = [name for name, pat in SEC_ELEMENTS if not pat.search(block)]
    if missing:
        rep.add("FAIL", "security-grounds", "a sec item states attacker, what they control, boundary and what was "
                "shown in its first lines; missing: %s" % ", ".join(missing))


def check_lead(text, kind, rep):
    block = first_block(text, kind)
    lead = sentences(block)[0] if sentences(block) else ""
    if re.search(r"`|\w\(\)|\w/\w+\.\w+", lead):
        rep.add("WARN", "lead", "the first sentence names code: '%s'" % lead[:70])


def words_info(text, kind, repo, rep):
    n = visible_words(text)
    if kind == "pr-body":
        pr = repo.data.get("pr") or {}
        ref = pr.get("reference_typical_long") or repo.overall["pr"]["reference_typical_long"]
        stats = pr.get("nonempty_med_p75_p90") or repo.overall["pr"]["nonempty_med_p75_p90"]
        src = repo.slug if pr else "the project (no repository data)"
        # A repository with too few merged PRs has no reference numbers (None); the line is information only.
        if None in tuple(stats) + tuple(ref):
            rep.add("INFO", "words", "%d visible words; no length reference for %s (information, never a gate)" % (n, src))
            return
        rep.add("INFO", "words", "%d visible words; %s non-empty merged PRs: median %d, p75 %d, p90 %d; reference "
                "%d typical, %d long (information, never a gate)" % ((n, src) + tuple(stats) + tuple(ref)))
    elif kind == "issue":
        rep.add("INFO", "words", "%d visible words; human bug reports: median 144, p75 225 (information, never a "
                "gate)" % n)
    else:
        rep.add("INFO", "words", "%d visible words; replies maintainers approved: median 13 words (information, "
                "never a gate)" % n)


def run_linguistics(rep, text, kind="markdown", text_type=None, subject=None, line_offset=0, all_levels=False):
    try:
        import detectors
        found = detectors.commit_subject(subject) if subject is not None else \
            detectors.detect_all(text, kind=kind, text_type=text_type)
    except (ImportError, OSError) as err:
        rep.add("FAIL", "linguistics", "detectors skipped (%s), so the text is unchecked; run the check where spaCy is "
                "installed (aws2, or ledger/style_check_remote.sh here) or install it with: pip install 'spacy>=3.7,<3.9' && "
                "python -m spacy download en_core_web_sm" % str(err).split("\n")[0][:80])
        return
    source = subject if subject is not None else text
    for w in found:
        quote = " ".join(w.quote.split())
        quote = quote if len(quote) <= 70 else quote[:67] + "..."
        hint = " -> %s" % w.rewrite if w.rewrite else ""
        sev = "WARN" if (w.level == "high" or all_levels) else "INFO"
        rep.add(sev, "%s %s" % (w.code, w.check), "[%s] line %d: \"%s\"%s"
                % (w.level, line_of(source, w.start) + line_offset, quote, hint))


def check_pr_testing_separation(text, rep):
    """Warn if PR testing/verification prose sits in bare visible text instead of the bold Testing spoiler (D2.6)."""
    for para in paragraphs(text):
        stripped = para.strip()
        if not stripped or is_disclosure_line(stripped):
            continue
        if re.match(r"^(?:(?:I\s+)?(?:tested|verified|reproduced)\b|(?:Built as shipped|Regression check|Verification|Proof|Record)\b)",
                    stripped, re.I) or "/proofs/" in stripped or re.search(r"\bRecord:\s*https?://", stripped):
            rep.add("WARN", "testing-visible",
                    "move testing and verification details out of bare visible text into a bold "
                    "<details><summary><strong>Testing and verification</strong></summary> spoiler above "
                    "the raw trace folds (D2.6): '%s'" % stripped[:70])


def check_prose(text, kind, repo, title, sec, linguistics, rep, all_linguistics=False):
    if not repo.given:
        rep.add("INFO", "repo", "no --repo given; checked as a QubesOS repository without repository data")
    check_details(text, rep)
    check_trailer(text, kind, repo, rep)
    check_model_names(text, rep)
    check_internal(text, rep, title=title)
    check_markup(text, kind, repo, rep)
    if kind == "pr-body":
        check_pr_testing_separation(text, rep)
    if kind == "pr-body" and repo.qubes and repo.slug.lower() != "qubesos/qubes-issues":
        for m in re.finditer(r"\b(?:fix(?:e[sd])?|close[sd]?|resolve[sd]?|related to)\s*:?\s+#\d+", prose_only(text), flags=re.I):
            rep.add("FAIL", "issue-ref", "'%s' points at this repository; write QubesOS/qubes-issues#N" % m.group(0))
    if kind == "mail" and re.search(r"^Signed-off-by:", text, re.M):
        rep.add("FAIL", "signed-off-by", "anonymous patches go out without Signed-off-by (C7.1)")
    tag_kind = check_title(title, kind, rep)
    if kind in ("pr-body", "issue"):
        if sec or tag_kind == "sec":
            check_sec(text, kind, rep)
        check_lead(text, kind, rep)
    words_info(text, kind, repo, rep)
    if linguistics:
        run_linguistics(rep, text, text_type=TEXT_TYPE.get(kind), all_levels=all_linguistics)


def subject_prefix(subject):
    m = re.match(r"^([\w.\-/]+(?: [\w.\-/]+)?): (\S)", subject)
    return (m.group(1), m.group(2)) if m else (None, None)


def check_commit(text, repo, linguistics, rep, all_linguistics=False):
    lines = text.rstrip("\n").split("\n")
    subject = lines[0].strip() if lines else ""
    if not subject:
        rep.add("FAIL", "subject", "empty subject line")
        return
    commit = repo.data.get("commit") or {}
    limit = commit.get("subject_limit", repo.overall["commit"]["subject_limit"])
    if len(subject) > limit:
        rep.add("FAIL", "subject", "%d characters, above %d for %s" % (len(subject), limit, repo.slug))
    if subject.endswith(".") and not subject.endswith("..."):
        rep.add("FAIL", "subject", "no final period")
    if ANY_TAG.search(subject):
        rep.add("FAIL", "subject", "the [kind:priority] tag goes on titles, never in a commit subject")
    if len(lines) > 1 and lines[1].strip():
        rep.add("FAIL", "subject", "the second line must be blank")
    prefix, after = subject_prefix(subject)
    if prefix and commit:
        if commit["prefix_pct"] < 15:
            rep.add("WARN", "prefix", "%s prefixes %d%% of subjects; most are plain sentences"
                    % (repo.slug, commit["prefix_pct"]))
        elif commit["common_prefixes"] and prefix not in commit["common_prefixes"]:
            rep.add("WARN", "prefix", "'%s:' is not among this repository's prefixes: %s"
                    % (prefix, ", ".join(commit["common_prefixes"][:6])))
        lower = commit.get("lower_after_prefix_pct")
        if lower is not None and lower >= 70 and after.isupper():
            rep.add("WARN", "prefix", "after a prefix the summary starts lowercase here (%d%%)" % lower)
    elif not prefix and subject[0].islower():
        rep.add("WARN", "subject", "an unprefixed subject is a capitalized sentence")
    body = "\n".join(lines[2:])
    for m in re.finditer(r"^Co-authored-by:\s*(.+)$", body, flags=re.M | re.I):
        if TOOL_COAUTHOR.search(m.group(1)) or MODEL_RE.search(m.group(1)):
            rep.add("FAIL", "trailer", "Co-authored-by names a tool or model: '%s'" % m.group(1)[:60])
    if repo.qubes and repo.slug.lower() != "qubesos/qubes-issues":
        for m in re.finditer(r"\b(?:fix(?:e[sd])?|close[sd]?|resolve[sd]?)\s*:?\s+#\d+", text, flags=re.I):
            rep.add("FAIL", "issue-ref", "'%s' points at this repository; write QubesOS/qubes-issues#N" % m.group(0))
        for m in re.finditer(r"^(?:Fixes|Closes):\s+\S+", body, flags=re.M):
            rep.add("WARN", "issue-ref", "'%s': the builder's issue notifier counts only 'Fixes ' or 'Closes ' "
                    "followed by a space" % m.group(0)[:50])
    for m in re.finditer(r"^Resolve[sd]?\b", body, flags=re.M | re.I):
        rep.add("WARN", "issue-ref", "write 'Fixes QubesOS/qubes-issues#N' instead of '%s'" % m.group(0))
    for i, ln in enumerate(lines[2:], 3):
        if len(ln) > 72 and not re.search(r"https?://|^\s{4}|^\S+:\s", ln):
            rep.add("WARN", "wrap", "line %d has %d characters; wrap the body at 72" % (i, len(ln)))
    check_model_names(text, rep)
    check_internal(text, rep)
    for m in PLACEHOLDER.finditer(text):
        rep.add("FAIL", "placeholder", "unfilled %s" % m.group(0))
    rep.add("INFO", "subject", "%d characters; %s subjects: median %s, p90 %s" % (
        len(subject), repo.slug, *(commit.get("subject_med_p90") or repo.overall["commit"]["subject_med_p90"])))
    if linguistics:
        run_linguistics(rep, None, subject=subject, all_levels=all_linguistics)
        if body.strip():
            run_linguistics(rep, body, kind="commit", text_type="commit_body", line_offset=2, all_levels=all_linguistics)


def git(cwd, *args):
    return subprocess.run(["git", *args], cwd=cwd, capture_output=True, text=True, check=True).stdout


def load_branch(gitdir, base):
    mb = git(gitdir, "merge-base", base, "HEAD").strip()
    files, head = [], {}
    for row in git(gitdir, "diff", "--numstat", "--no-renames", mb, "HEAD").splitlines():
        add, dele, path = row.split("\t", 2)
        if add == "-":
            continue
        patch = git(gitdir, "diff", "--no-color", "--no-renames", "-U3", mb, "HEAD", "--", path)
        patch = patch[patch.find("\n@@") + 1:] if "\n@@" in patch else ""
        exists = subprocess.run(["git", "cat-file", "-e", "HEAD:" + path], cwd=gitdir,
                                capture_output=True).returncode == 0
        files.append({"filename": path, "additions": int(add), "deletions": int(dele), "patch": patch,
                      "status": "modified" if exists else "removed"})
        if exists and dupdetect.is_code(path):
            text = git(gitdir, "show", "HEAD:" + path)
            if len(text) <= 400_000:
                head[path] = text
    return files, head, git(gitdir, "rev-parse", "HEAD^{tree}").strip()


def parse_time(stamp):
    t = datetime.datetime.fromisoformat(stamp.replace("Z", "+00:00"))
    return t if t.tzinfo else t.replace(tzinfo=datetime.timezone.utc)


def github(path):
    req = urllib.request.Request("https://api.github.com" + path, headers={
        "Accept": "application/vnd.github+json", "User-Agent": "style-check-readonly"})
    token = os.environ.get("GITHUB_TOKEN")
    if token:
        req.add_header("Authorization", "Bearer " + token)
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.loads(r.read())


def last_review_from_pr(spec):
    repo, num = spec.split("#")
    author = github("/repos/%s/pulls/%s" % (repo, num))["user"]["login"]
    bots = {"qubesos-bot", "codecov"}
    def human(login):
        return login != author and not login.endswith("[bot]") and login.lower() not in bots
    times = [parse_time(r["submitted_at"]) for r in github("/repos/%s/pulls/%s/reviews?per_page=100" % (repo, num))
             if r.get("submitted_at") and human(r["user"]["login"])]
    times += [parse_time(c["created_at"]) for c in github("/repos/%s/issues/%s/comments?per_page=100" % (repo, num))
              if c.get("created_at") and human(c["user"]["login"])]
    return max(times) if times else None


def check_shape(args, repo, rep):
    files, head, tree = load_branch(args.git, args.base)
    rep.add("INFO", "tree", "%s (record this hash with the shape review; push only this tree)" % tree)
    k4 = dupdetect.measure(files, head, 4)
    k1 = dupdetect.measure(files, head, 1, min_chars=30)
    prod_files = [f for f in files if dupdetect.is_code(f["filename"]) and not dupdetect.is_test(f["filename"])]
    test_files = [f for f in files if dupdetect.is_code(f["filename"]) and dupdetect.is_test(f["filename"])]
    size = sum(f["additions"] + f["deletions"] for f in prod_files)
    rep.add("WARN" if size > LIMIT_SIZE else "INFO", "size", "%d changed non-test code lines (above %d needs a "
            "written reason, C3.1)" % (size, LIMIT_SIZE))
    prod, test = k4["prod"]["sig_added"], k4["test"]["sig_added"]
    ratio = test / prod if prod else 0.0
    if ratio > LIMIT_TEST_RATIO and test > LIMIT_TEST_LINES:
        sev = "WARN" if (args.tests_requested or test <= LIMIT_TEST_LINES_FAIL) else "FAIL"
        rep.add(sev, "test-ratio", "%d test code lines for %d non-test lines "
                "(%.1f; WARN above %d, FAIL above %d lines at ratio > %.1f, C4.3)"
                % (test, prod, ratio, LIMIT_TEST_LINES, LIMIT_TEST_LINES_FAIL, LIMIT_TEST_RATIO))
    else:
        rep.add("INFO", "test-ratio", "%d test code lines for %d non-test lines" % (test, prod))
    for b in [b for b in k4["blocks"] if b["kind"] == "prod"][:4]:
        rep.add("WARN", "prod-copy", "%s:%d-%d also at %s (one place per idea, C3.7)"
                % (b["file"], b["start"], b["end"], ", ".join(b["also_at"][:2])))
    for b in [b for b in k4["blocks"] if b["kind"] == "test" and b["code_lines"] >= 5
              and len(b["also_at"]) >= 2][:4]:
        rep.add("WARN", "test-copy", "%s:%d-%d written %d times; use the module's fixture or one helper (C4.3)"
                % (b["file"], b["start"], b["end"], len(b["also_at"]) + 1))
    for b in [b for b in k1["blocks"] if b["kind"] == "prod" and len(b["also_at"]) >= 2][:4]:
        rep.add("WARN", "same-stmt", "%s:%d `%s` written 3 or more times (C3.7)"
                % (b["file"], b["start"], b["first_line"][:50]))
    removed = sum(f["deletions"] for f in test_files)
    if removed:
        rep.add("WARN", "old-tests", "%d lines removed from existing test files; say why in one sentence" % removed)
    private = sum(1 for f in test_files for run in dupdetect.added_runs(f["patch"], dupdetect.ext_of(f["filename"]))
                  for _ln, t in run if PRIVATE_RE.search(t))
    if private > 5:
        rep.add("WARN", "private", "%d added test lines use _private names; test behaviour instead" % private)
    last = parse_time(args.last_review) if args.last_review else (last_review_from_pr(args.pr) if args.pr else None)
    if last:
        push = parse_time(args.push_time) if args.push_time else datetime.datetime.now(datetime.timezone.utc)
        gap = (push - last).total_seconds() / 3600.0
        rep.add("INFO", "review-gap", "%.1f h after the last review by another person (no fixed wait, C6.2)" % gap)
    else:
        rep.add("INFO", "review-gap", "no review to wait for (pass --last-review or --pr for a revision)")
    if args.body:
        body = read_text(args.body)
        if re.search(r"^#{1,6}\s", prose_only(body), flags=re.M):
            rep.add("FAIL" if repo.qubes else "WARN", "headings", "the description has headings outside folds")
        check_lead(body, "pr-body", rep)
        words_info(body, "pr-body", repo, rep)


def read_text(path):
    raw = sys.stdin.read() if path == "-" else open(path, encoding="utf-8").read()
    return raw.replace("\r\n", "\n").replace("\r", "\n")


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--kind", required=True, choices=PROSE_KINDS + ("commit-msg", "shape"))
    ap.add_argument("--repo", help="OWNER/NAME, for example QubesOS/qubes-core-admin")
    ap.add_argument("--title")
    ap.add_argument("--sec", action="store_true", help="check security grounds without a [sec:...] title")
    ap.add_argument("--no-linguistics", action="store_true")
    ap.add_argument("--all-linguistics", action="store_true", help="report low-level linguistic prompts as WARN")
    ap.add_argument("--git", help="checkout for --kind shape")
    ap.add_argument("--base", default="origin/main")
    ap.add_argument("--body", help="draft description for --kind shape")
    ap.add_argument("--last-review", help="ISO time of the last review by another person")
    ap.add_argument("--pr", help="OWNER/NAME#N to read the last review from GitHub")
    ap.add_argument("--push-time", help="ISO time of the push (default: now)")
    ap.add_argument("--speed-requested", action="store_true", help="accepted for older callers; no effect since fixed waits were dropped")
    ap.add_argument("--tests-requested", action="store_true")
    ap.add_argument("file", nargs="?")
    args = ap.parse_args(argv)
    rep, repo = Report(), Repo(args.repo)
    try:
        if args.kind == "shape":
            if not args.git:
                ap.error("--kind shape needs --git DIR")
            check_shape(args, repo, rep)
        else:
            if not args.file:
                ap.error("FILE is required for --kind %s" % args.kind)
            text = read_text(args.file)
            if args.kind == "commit-msg":
                check_commit(text, repo, not args.no_linguistics, rep, all_linguistics=args.all_linguistics)
            else:
                check_prose(text, args.kind, repo, args.title, args.sec, not args.no_linguistics, rep, all_linguistics=args.all_linguistics)
    except (subprocess.CalledProcessError, urllib.error.URLError, OSError, ValueError, KeyError) as err:
        print("ERROR could not run: %s" % str(err).strip()[:200])
        return 2
    return rep.emit()


if __name__ == "__main__":
    sys.exit(main())
