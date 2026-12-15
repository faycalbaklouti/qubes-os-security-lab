You are a strict, independent reviewer for faycalbaklouti/qubes-os-security-lab. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 6. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/FINDINGS-EXP-U47/round-6/inputs/prose.patch
- context: /srv/lanes/council/FINDINGS-EXP-U47/round-6/inputs/EVIDENCE.md
- context: /srv/lanes/council/FINDINGS-EXP-U47/round-6/inputs/FACTS.md
- context: /srv/lanes/council/FINDINGS-EXP-U47/round-6/inputs/RESPONSES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/FINDINGS-EXP-U47/round-6/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/FINDINGS-EXP-U47/round-6/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/FINDINGS-EXP-U47/round-6/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/FINDINGS-EXP-U47/round-6/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: These are pages for our own public audit tracker (three proof READMEs and one audit notes page), not upstream PRs or issues. Round 6 is the arbiter round after four rounds (round 5 got no review: every critic call returned a 502 gateway error): rounds 3 and 4 each had only one valid critic (Gemini 4 Neon, then GPT 6.3 Astra), and the author answered every point in round-4/RESPONSES.md (context) and /srv/lanes/council/FINDINGS-EXP-U47/round-3/RESPONSES.md. For each point, say which side this repository's maintainers would take, and whether the current pages in prose.patch still need a change before publication. The only point the author rejected is round 4, GPT 6.3 Astra non-blocking 3 (keep the sentence that says why nothing was sent upstream). FACTS.md (context) holds the decisive log lines, with file and line, for every claim these rounds touched: check claims against it first and open the cited files only where it doesn't settle a point, so the review fits in its time limit.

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
