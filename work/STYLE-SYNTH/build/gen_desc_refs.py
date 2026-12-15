#!/usr/bin/env python3
import re

import gen_guides as g

OUT = g.ROOT + "/out/skills/qubes-description-quality/references"
REF_NOTE = ("Sizes and counts here say where the project's own texts sit. They are reference data for judging a "
            "draft in linguistic terms (SKILL.md D0), never a pass or fail line (the user, 14 Dec 2026).")

COMMON = [
    (r"\s*\(`data/[^`)]*`(?:, `data/[^`)]*`)*\)", ""),
    (r"`data/[^`]*`", "the study data"),
    (r"\bSTYLE-DATA-20261214\b", "the PR and issue data of 14 Dec 2026"),
    (r"`maintainer_author_check\.csv`", "the per-author check"),
]

PRS = [
    (r"It is the reference for `qubes-description-quality`; `PROPOSED-CHANGES\.md` turns it into rule text, and "
     r"the study data holds every table and the scripts \(method and limits in section 9\)\.",
     "It is the reference for `qubes-description-quality` D2 and D5 (method and limits in section 9). " + REF_NOTE),
    (r"Repositories with at least 15 non-empty norm bodies, the ones that get their own budget; all 146 are in "
     r"the study data\.",
     "Repositories with at least 15 non-empty norm bodies; `tools/repo_style.json` has all 146 and "
     "`tools/style_check.py` prints the row of the repository it checks."),
    (r"The budget is the repository's author-balanced p75 and p90 plus 30 words for the two lines only we add "
     r"\(a verification sentence and the disclosure\), at least 60/100 and at most 150/200 \(`PROPOSED-CHANGES\.md`, "
     r"D2\.2\)\.",
     "The reference size is the repository's author-balanced p75 and p90 plus 30 words for the lines only we add "
     "(the verification sentence, the model line and the disclosure), at least 60/100 and at most 150/200; "
     "repositories not listed use 70/100. A draft past the second number gets a second D0 pass, not a cut "
     "for its own sake."),
    (r"\| Budget target/limit \|", "| Reference typical/long |"),
    (r" Accounts flagged for undisclosed AI use: [^\n]*", ""),
]

ISSUES = [
    (r"It is meant as `references/issues-qubes\.md` of the `qubes-description-quality` skill\. Exact replacement "
     r"text for D3 and D4 is in `PROPOSED-CHANGES\.md`\.",
     "It is the reference for `qubes-description-quality` D3 and D4. " + REF_NOTE),
    (r"Definitions and raw counts are in the study data\.", ""),
    (r"one plain sentence, under 70 characters before the `\[kind:priority\]` tag",
     "one plain sentence (human titles have a median of 63 characters) before the `[kind:priority]` tag"),
    (r"Brief summary: at most 3 sentences and 50 words \(aim for 35\), saying what the user sees\.",
     "Brief summary: one to three sentences saying what the user sees (fast-fixed human summaries: median 33 "
     "words, p75 50)."),
    (r"Actual: one or two sentences \(30 words\) plus up to 6 verbatim output lines in a code block",
     "Actual: one or two sentences plus the few verbatim output lines that show it, in a code block"),
    (r"Additional information: optional, at most 60 words\. It holds",
     "Additional information: optional and short (human median 33 words). It holds"),
]

DOCS = [
    (r" Bots and our own account are excluded\. the study data means [^\n]*", " Bots and our own account are excluded."),
    (r"We ran the same commands on `main` at `43dfee9c` \(Sphinx 8\.1\.3\): exit 0, `build succeeded\.`, no warnings"
     r"\s*\(the study data\)\.", "The same commands on `main` at `43dfee9c` (Sphinx 8.1.3) exit 0 with no warnings."),
    (r"`sphinx-lint` is a local aid only: `main` itself gives 122 findings, mostly trailing whitespace "
     r"\(the study data\)\.", "`sphinx-lint` is a local aid only: `main` itself gives 122 findings, mostly trailing "
     "whitespace."),
]

SEC = [
    (r"\(73 from 2020-2026 parsed into the study data\)", "(73 from 2020-2026 parsed by section)"),
    (r", 34 review comments on qubes-secpack PRs including QSB drafts \(the study data\)",
     ", 34 review comments on qubes-secpack PRs including QSB drafts"),
    (r" the study data means [^\n]*", ""),
]

LING = [
    (r"Sources: PR bodies, reviews, replies and issues in the PR and issue data of 14 Dec 2026",
     "Sources: PR bodies, reviews, replies and issues of the 162 QubesOS repositories (14 Dec 2026)"),
    (r" Every figure is in the study data; the definitions are in the study data\.", ""),
    (r"\(the per-author check\)", "(checked per author)"),
    (r"`detectors/precision/PRECISION\.md` reports what remains",
     "the detectors' README (`tools/detectors/README.md`) reports what remains"),
]


def convert(src, dst, title, rules):
    text = open(src, encoding="utf-8").read()
    for pat, rep in COMMON + rules:
        text = re.sub(pat, rep, text)
    if title:
        text = re.sub(r"\A# [^\n]*", "# " + title, text)
    text = re.sub(r"[ \t]+\n", "\n", text)
    text = re.sub(r"\n{3,}", "\n\n", text)
    with open(dst, "w", encoding="utf-8") as f:
        f.write(text)
    left = re.findall(r"PROPOSED-CHANGES|STYLE-[A-Z]|`data/|/srv/|data/README", text)
    print(dst.rsplit("/", 1)[1], text.count("\n"), "lines; leftovers:", left)


def main():
    import os
    os.makedirs(OUT, exist_ok=True)
    convert(g.IN + "/STYLE-PROSE-PRS/PRS.md", OUT + "/prs-qubes.md",
            "Pull requests, commits and review replies: how Qubes OS writes them", PRS)
    convert(g.IN + "/STYLE-PROSE-ISSUES/ISSUES.md", OUT + "/issues-qubes.md",
            "Issues on QubesOS/qubes-issues: how the project writes them", ISSUES)
    convert(g.IN + "/STYLE-PROSE-DOCS-SEC/DOCS.md", OUT + "/doc-style.md", None, DOCS)
    convert(g.IN + "/STYLE-PROSE-DOCS-SEC/SECURITY-WRITING.md", OUT + "/security-writing.md", None, SEC)
    convert(g.IN + "/STYLE-PROSE-LINGUISTICS/LINGUISTICS.md", OUT + "/linguistics.md",
            "Linguistic profile: how Qubes maintainers write, and where our texts differ", LING)


if __name__ == "__main__":
    main()
