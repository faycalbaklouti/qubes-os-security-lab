#!/usr/bin/env python3
"""Normalize the family lanes' per-repository guides into one format.

Reads the lane guides copied under in/, the header facts in meta.py and the
inventory, and writes references/repos/<repo>.md for every repository in the
inventory except the four docs repositories (written by hand), plus a JSON
index that gen_index.py turns into references/repos.md.
"""
import collections
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(__file__))
import meta  # noqa: E402

ROOT = "/srv/lanes/STYLE-SYNTH"
IN = ROOT + "/in"
OUT = ROOT + "/out/skills/qubes-code-quality/references"
LANES = {
    "STYLE-BUILD-CI": "build-ci", "STYLE-INSTALLER": "installer", "STYLE-SALT": "management",
    "STYLE-AGENT-DOM0": "agent-dom0", "STYLE-APPS": "apps", "STYLE-DESKTOP-UI": "desktop-ui",
    "STYLE-CORE-ADMIN": "core-admin", "STYLE-WINDOWS": "windows", "STYLE-QREXEC-IPC": "qrexec-ipc",
    "STYLE-GUI": "gui", "STYLE-PACKAGING-SYSTEM": "packaging-system",
    "STYLE-PACKAGING-USERLAND": "packaging-userland", "STYLE-TOOLS-MISC": "tools-misc",
}
CANON = ["What it is", "Code style", "Tests and CI", "Packaging", "Commits", "PR descriptions",
         "What reviewers ask for", "Avoid", "Sources"]
EXT_LANG = [(r"\.py\b", "Python"), (r"\.[ch]\b", "C"), (r"\.(cpp|cc|hpp)\b", "C++"), (r"\.rs\b", "Rust"),
            (r"\.mli?\b", "OCaml"), (r"\.(sh|bash)\b", "Shell"), (r"\.ps1\b", "PowerShell"),
            (r"\.sls\b", "Salt"), (r"\.p[lm]\b", "Perl"), (r"\.rb\b", "Ruby"), (r"\.js\b", "JavaScript"),
            (r"\.go\b", "Go"), (r"\.cs\b", "C#")]
LANE_DATA = re.compile(r"`(?:prs/[\w.+-]+\.jsonl|data/(?:commits?|pr|prs|commit|style|merges|trailers|new-defs|"
                       r"review|maintainer|verified|repo|stats|window|subjects|bodies|authors)[\w./+-]*)`")


def sections(text):
    lines = text.rstrip("\n").split("\n")
    title, pre, secs, cur = lines[0], [], [], None
    for line in lines[1:]:
        if line.startswith("## "):
            cur = [line[3:].strip(), []]
            secs.append(cur)
        elif cur is None:
            pre.append(line)
        else:
            cur[1].append(line)
    return title, pre, secs


def canon_name(raw):
    name = re.sub(r"^\d+\.?\s*", "", raw).strip()
    name = re.sub(r"\s*\(exact commands\)$", "", name)
    for c in CANON:
        if name.lower().startswith(c.lower()):
            return c
    raise ValueError("unknown section %r" % raw)


def clean_sources(body):
    out = []
    for line in body:
        if re.match(r"^- (Data|Commit data|PR data|Derived|Statistics|Stats)\b", line):
            continue
        if LANE_DATA.search(line) and line.lstrip().startswith("-"):
            stripped = LANE_DATA.sub("", line)
            if len(re.sub(r"[\s,;:()`-]|and", "", stripped)) < 25:
                continue
            line = stripped
        out.append(line)
    while out and not out[-1].strip():
        out.pop()
    return out


def fix_refs(text, fam):
    text = re.sub(r"\[`?(?:\.\./)?FAMILY\.md`?\]\((?:\.\./)?FAMILY\.md\)",
                  "[the family guide](../families/%s.md)" % fam, text)
    text = text.replace("(../FAMILY.md)", "(../families/%s.md)" % fam)
    text = re.sub(r"`(?:\.\./)?FAMILY\.md`", "the [family guide](../families/%s.md)" % fam, text)
    text = re.sub(r"\[([^\]]*)\]\(\.\./shared/template-content\.md\)",
                  r"[\1](../families/build-ci.md#template-content)", text)
    text = re.sub(r"`?\.\./shared/template-content\.md`?|`?shared/template-content\.md`?",
                  "[the template-content notes](../families/build-ci.md#template-content)", text)
    text = re.sub(r"\[([^\]]*)\]\(\.?/?_desktop-environments-shared\.md\)",
                  r"[\1](../families/desktop-ui.md#desktop-environments)", text)
    text = re.sub(r"`?(?:repos/)?_desktop-environments-shared\.md`?",
                  "[the desktop-environment notes](../families/desktop-ui.md#desktop-environments)", text)
    text = re.sub(r"\]\((?:\./)?(qubes-[\w.-]+|openqa-tests-qubesos|panic_report)\.md\)", r"](\1.md)", text)
    text = re.sub(r"\bFAMILY\.md\b", "the family guide", text)
    text = re.sub(r"`prs/[\w.+-]+\.jsonl`", "the PR export", text)
    return text


def languages(name, text):
    first = next((x["language"] for x in INV if x["name"] == name), None)
    counts = collections.Counter()
    for pat, lang in EXT_LANG:
        counts[lang] = len(re.findall(pat, text))
    langs = []
    if first and first not in ("Makefile", "Brainfuck", "Roff"):
        langs.append(first)
    for lang, c in counts.most_common():
        if c >= 3 and lang not in langs:
            langs.append(lang)
    if first == "Makefile" or not langs:
        langs.append("packaging (spec, Debian, Makefile)")
    return ", ".join(langs[:3])


def header(name, fam, facts, langs):
    rows = [("Family", "`%s` ([family guide](../families/%s.md))" % (fam, fam)), ("Languages", langs),
            ("Test", facts["test"]), ("Lint", facts["lint"]), ("Reuse", facts["reuse"]),
            ("Fixtures", facts["fixtures"])]
    out = ["# %s" % name, "", "| | |", "|---|---|"]
    out += ["| %s | %s |" % (k, v.replace("|", "\\|")) for k, v in rows]
    return out


LIMIT_WORDING = [
    (re.compile(r"\(target (\d+) words, limit (\d+)\)"),
     r"(typical size about \1 words, long past \2; a reference, not a gate)"),
    (re.compile(r"target (\d+) visible words, limit (\d+)"),
     r"typical size about \1 visible words, long past \2 (a reference, not a gate)"),
]

TRIMS = {
    "qubes-core-admin": [
        (r"Local runs:\n```\n.*?```\n",
         "Locally, clone qubes-core-qrexec beside the checkout (`run-tests` adds it to `PYTHONPATH`); "
         "arguments to `./run-tests` go to pytest.\n"),
        (r"500 commits by people since 2024-12-14: [^\n]*\n\n", ""),
        (r"- Excluded from norms: [^\n]*\n", ""),
        (r"Imports and typing\n- (.*?)\n- (.*?)\n", r"Imports and typing: \1 \2\n"),
        (r"## 8\. Avoid\n\n.*?\n\n## 9", "## 8. Avoid\n\n"
         "- Built-in exceptions on API paths (the client gets no error reply); using an `untrusted_*` value "
         "before it is validated, or acting before `fire_event_for_permission`.\n"
         "- Reformatting untouched lines or switching the file's string-format style inside a fix; editing "
         "`version` or `%changelog`; a release4.3 PR nobody asked for.\n"
         "- A `component:` prefix on every subject, subjects over 60 characters, bodies that retell the "
         "investigation; merge commits, `fixup!` commits, or a rewritten maintainer commit.\n"
         "- Micro-optimisations, extra passes over data, and a second place that computes what an existing "
         "function already does ([#999](https://github.com/QubesOS/qubes-core-admin/pull/999)).\n"
         "- Headings and bullet lists in a PR body; long bodies (AI-assisted median 104 words vs 37).\n\n## 9"),
    ],
    "qubes-core-admin-client": [
        (r"Local runs:\n```\n.*?```\n",
         "Locally: `pip3 install --group=dev .` (or the distro packages), then the commands above; "
         "`make -C doc man` runs the same doc build as the packages.\n"),
        (r"238 commits by people since 2024-12-14: [^\n]*\n\n", ""),
        (r"- Excluded from norms: [^\n]*\n", ""),
    ],
}
EXAMPLES_LIST = re.compile(r"^Examples:\n((?:- [^\n]+\n){2,4})", flags=re.M)
REF_DEF = re.compile(r"^\[([^\]\n]+)\]: (\S+)\s*$", flags=re.M)


def inline_reference_links(text):
    defs = dict(REF_DEF.findall(text))
    if not defs:
        return text
    text = REF_DEF.sub("", text)
    for label, url in defs.items():
        text = re.sub(r"\[%s\](?![(\[])" % re.escape(label), "[%s](%s)" % (label, url), text)
    return text


def condense(name, text, limit=120):
    for pat, rep in LIMIT_WORDING:
        text = pat.sub(rep, text)
    text = inline_reference_links(text)
    for pat, rep in TRIMS.get(name, []):
        text = re.sub(pat, rep, text, flags=re.S)
    if text.count("\n") > limit:
        text = EXAMPLES_LIST.sub(
            lambda m: "Examples: " + " ".join(x[2:] for x in m.group(1).strip().split("\n")) + "\n", text)
    return re.sub(r"\n{3,}", "\n\n", text)


def facts_for(name, fam):
    if name in meta.META:
        return meta.META[name]
    return meta.fill_packaging(name, fam)


def build(name, lane, fam, path):
    title, pre, secs = sections(open(path, encoding="utf-8").read())
    named = collections.OrderedDict()
    for raw, body in secs:
        named[canon_name(raw)] = body
    missing = [c for c in CANON if c not in named]
    if missing:
        raise ValueError("%s lacks %s" % (name, missing))
    named["Sources"] = clean_sources(named["Sources"])
    text_for_lang = "\n".join(sum((named[c] for c in CANON[:3]), []))
    facts = facts_for(name, fam)
    lines = header(name, fam, facts, languages(name, text_for_lang))
    pre = [x for x in pre if x.strip()]
    if pre:
        lines += [""] + pre
    for i, c in enumerate(CANON, 1):
        body = named[c]
        while body and not body[0].strip():
            body = body[1:]
        while body and not body[-1].strip():
            body = body[:-1]
        lines += ["", "## %d. %s" % (i, c), ""] + body
    text = fix_refs("\n".join(lines) + "\n", fam)
    return condense(name, text), facts


INV = json.load(open(IN + "/STYLE-DATA-20261214/inventory.json"))


def main():
    os.makedirs(OUT + "/repos", exist_ok=True)
    index, lengths = [], []
    for lane, fam in LANES.items():
        d = "%s/%s/repos" % (IN, lane)
        for fn in sorted(os.listdir(d)):
            if not fn.endswith(".md") or fn.startswith("_"):
                continue
            name = fn[:-3]
            text, facts = build(name, lane, fam, os.path.join(d, fn))
            with open("%s/repos/%s.md" % (OUT, name), "w", encoding="utf-8") as f:
                f.write(text)
            n = text.count("\n")
            lengths.append((n, name))
            langs = re.search(r"^\| Languages \| (.*) \|$", text, flags=re.M).group(1)
            index.append(dict(repo=name, family=fam, languages=langs, test=facts["test"], lint=facts["lint"]))
    json.dump(index, open(ROOT + "/work/build/index.json", "w"), indent=1)
    lengths.sort(reverse=True)
    print("written", len(index))
    print("over 120:", [x for x in lengths if x[0] > 120])
    print("longest:", lengths[:8])


if __name__ == "__main__":
    main()
