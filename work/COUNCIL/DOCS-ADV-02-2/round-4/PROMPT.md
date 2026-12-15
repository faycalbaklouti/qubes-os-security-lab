You are a strict, independent reviewer for faycalbaklouti/qubes-os-security-lab. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 4. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/DOCS-ADV-02-2/round-4/inputs/docs.patch
- context: /srv/lanes/council/DOCS-ADV-02-2/round-4/inputs/READER-GUIDE.md
- context: /srv/lanes/council/DOCS-ADV-02-2/round-4/inputs/CHECKS.md
- context: /srv/lanes/council/DOCS-ADV-02-2/round-4/inputs/NEW-PAGES.md
- context: /srv/lanes/council/DOCS-ADV-02-2/round-4/inputs/PLAN.md
- context: /srv/lanes/council/DOCS-ADV-02-2/round-4/inputs/RESPONSES.md
- context: /srv/lanes/council/DOCS-ADV-02-2/round-4/inputs/before-45-desktop-light-top.png
- context: /srv/lanes/council/DOCS-ADV-02-2/round-4/inputs/after-45-desktop-light-top.png
- context: /srv/lanes/council/DOCS-ADV-02-2/round-4/inputs/before-40-phone-light-top.png
- context: /srv/lanes/council/DOCS-ADV-02-2/round-4/inputs/after-40-phone-light-top.png
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/DOCS-ADV-02-2/round-4/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/DOCS-ADV-02-2/round-4/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/DOCS-ADV-02-2/round-4/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/DOCS-ADV-02-2/round-4/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: These are user-facing pages of our own public audit tracker, not a PR or an issue for upstream. Judge the new pages (the + side of docs.patch, also collected in NEW-PAGES.md) as a reader of the rendered page on desktop and phone: Is the point clear in the first lines? Do the first lines say plainly whether the findings are security vulnerabilities under the Qubes OS threat model, and why each is still worth fixing? Is every claim supported by the old page (the - side) or by a source the page names? Is any fact, number, command, link or verbatim block dropped or changed? Does the prose pass the D0 checks? Name the page number and quote the exact sentence for every point. Points about facts outrank points about style.

Do this:
1. List every decision the artifact makes: for code, where the change goes, how it is done, what it reuses or duplicates, what it leaves out, how it is tested; for text, what it says first, what it includes, folds, links or leaves out.
2. For each decision, say whether this repository's maintainers would agree, citing the norms file, a maintainer comment or a merged PR. Where a better option exists, name it. A maintainer's preference counts only with a link.
3. Check the style of the code or the prose against the norms and the skills. Judge prose in linguistic terms at word, sentence and text level (the D0 checks W1-W10, S1-S11 and T1-T7 of qubes-description-quality), never by counting words; quote each construction you object to with its check code and the rewrite.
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
