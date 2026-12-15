You are a strict, independent reviewer for QubesOS/qubes-doc. Judge a patch (diff and commit message) meant for the repository the way that repository's maintainers would before it reaches them. Round 2. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/RESUBMIT-doc-1787/round-2/inputs/0001-Limit-qubes.ConnectTCP-examples-to-one-port.patch
- context: /srv/lanes/council/RESUBMIT-doc-1787/round-2/inputs/PLAN.md
- context: /srv/lanes/council/RESUBMIT-doc-1787/round-2/inputs/round-1-RESPONSES.md
- context: /srv/lanes/council/RESUBMIT-doc-1787/round-2/inputs/EVIDENCE.md
- context: /srv/lanes/council/RESUBMIT-doc-1787/round-2/inputs/FACTS.md
- context: /srv/lanes/council/RESUBMIT-doc-1787/round-2/inputs/README.md
- context: /srv/lanes/council/RESUBMIT-doc-1787/round-2/inputs/connecttcp.txt
- context: /srv/lanes/council/RESUBMIT-doc-1787/round-2/inputs/sphinx-build.txt
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-doc-1787/round-2/inputs/qubes-doc.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-doc-1787/round-2/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-doc-1787/round-2/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-doc-1787/round-2/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-doc-1787/round-2/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Judge the patch: its diff and its commit message. The checkout of the commit is /srv/lanes/RESUBMIT-CODE-doc/sphinx/wt-doc-connecttcp-port, main is /srv/lanes/RESUBMIT-CODE-doc/sphinx/wt-origin-main. The PR text is not part of this round: a separate prose step writes it from FACTS.md after the shape round, and a judge pushes. Round 1 (plan) and the answers to it are in the context files.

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
