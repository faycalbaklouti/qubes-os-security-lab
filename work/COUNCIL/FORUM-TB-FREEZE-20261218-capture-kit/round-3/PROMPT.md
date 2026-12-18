You are a strict, independent reviewer for faycalbaklouti/qubes-os-security-lab. Judge a patch (diff and commit message) meant for the repository the way that repository's maintainers would before it reaches them. Round 3. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/FORUM-TB-FREEZE-20261218-capture-kit/round-3/inputs/since-round-2.diff
- artifact: /srv/lanes/council/FORUM-TB-FREEZE-20261218-capture-kit/round-3/inputs/capture-kit.diff
- artifact: /srv/lanes/council/FORUM-TB-FREEZE-20261218-capture-kit/round-3/inputs/tb-freeze-capture.sh
- artifact: /srv/lanes/council/FORUM-TB-FREEZE-20261218-capture-kit/round-3/inputs/tbf_symbolize.py
- artifact: /srv/lanes/council/FORUM-TB-FREEZE-20261218-capture-kit/round-3/inputs/kit_test.py
- artifact: /srv/lanes/council/FORUM-TB-FREEZE-20261218-capture-kit/round-3/inputs/kit-test-output.txt
- artifact: /srv/lanes/council/FORUM-TB-FREEZE-20261218-capture-kit/round-3/inputs/kit-test-on-round-2-version.txt
- artifact: /srv/lanes/council/FORUM-TB-FREEZE-20261218-capture-kit/round-3/inputs/healthy-kit-run.txt
- artifact: /srv/lanes/council/FORUM-TB-FREEZE-20261218-capture-kit/round-3/inputs/healthy-downloads.txt
- artifact: /srv/lanes/council/FORUM-TB-FREEZE-20261218-capture-kit/round-3/inputs/healthy-report.txt
- artifact: /srv/lanes/council/FORUM-TB-FREEZE-20261218-capture-kit/round-3/inputs/healthy-report-symbolized.txt
- artifact: /srv/lanes/council/FORUM-TB-FREEZE-20261218-capture-kit/round-3/inputs/spin-detect.json
- artifact: /srv/lanes/council/FORUM-TB-FREEZE-20261218-capture-kit/round-3/inputs/spin-kit-run.txt
- artifact: /srv/lanes/council/FORUM-TB-FREEZE-20261218-capture-kit/round-3/inputs/spin-downloads.txt
- artifact: /srv/lanes/council/FORUM-TB-FREEZE-20261218-capture-kit/round-3/inputs/spin-report.txt
- artifact: /srv/lanes/council/FORUM-TB-FREEZE-20261218-capture-kit/round-3/inputs/spin-report-symbolized.txt
- context: /srv/lanes/council/FORUM-TB-FREEZE-20261218-capture-kit/round-3/inputs/CONTEXT-r3.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/FORUM-TB-FREEZE-20261218-capture-kit/round-3/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/FORUM-TB-FREEZE-20261218-capture-kit/round-3/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/FORUM-TB-FREEZE-20261218-capture-kit/round-3/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/FORUM-TB-FREEZE-20261218-capture-kit/round-3/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: This is the last round. Round 2's seven blocking points are answered in the context file. Are they resolved in these final files, and is anything left that would put private data in a report that the user posts publicly, leave the raw profile behind, or crash the capture?

Do this:
1. List every decision the artifact makes: for code, where the change goes, how it is done, what it reuses or duplicates, what it leaves out, how it is tested; for text, what it says first, what it includes, folds, links or leaves out.
2. For each decision, say whether this repository's maintainers would agree, citing the norms file, a maintainer comment or a merged PR. Where a better option exists, name it. A maintainer's preference counts only with a link.
3. Check the style of the code or the prose against the norms and the skills. Judge prose in linguistic terms at word, sentence and text level (the D0 checks W1-W12, S1-S11 and T1-T7 of qubes-description-quality), never by counting words; quote each construction you object to with its check code and the rewrite. For PR bodies, block if "how it was tested" / verification narration is mixed into bare visible text instead of placed in a bold `<details><summary><strong>Testing and verification</strong></summary>` spoiler above the lower-priority plain trace folds (D2.6, 15 Dec rule).
4. Name each trade-off and which side the maintainers would choose.
5. If the artifact offers options, choose the one the maintainers would prefer, and say why.

Answer with exactly these sections and nothing else:
BLOCKING:
- <point> | <why, with the evidence> | <the change that resolves it>
(write "BLOCKING: none" if nothing blocks submission)
NON-BLOCKING:
- <point> | <change>
CHOICE: <the option you choose and why, or n/a>
VERDICT: <blocks submission | ready after the non-blocking changes | ready>

Be concrete. Don't praise, don't restate the artifact, and don't rewrite it beyond short replacement lines.
