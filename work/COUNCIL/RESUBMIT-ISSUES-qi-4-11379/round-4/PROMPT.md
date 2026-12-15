You are a strict, independent reviewer for QubesOS/qubes-issues. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 4. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/RESUBMIT-ISSUES-qi-4-11379/round-4/inputs/body.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-4-11379/round-4/inputs/PLAN.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-4-11379/round-4/inputs/title.current.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-4-11379/round-4/inputs/SOURCES.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-4-11379/round-4/inputs/issue.json
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-4-11379/round-4/inputs/attr.json
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-4-11379/round-4/inputs/pr.json
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-4-11379/round-4/inputs/style-check.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-4-11379/round-4/inputs/r2-usbproxy-revert-9d4e53d7.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-4-11379/round-4/inputs/r2-permalink-65-README.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-4-11379/round-4/inputs/r2-permalink-65-usb-before-main.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-4-11379/round-4/inputs/r2-permalink-65-usb-shipped.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-4-11379/round-4/inputs/r4-usbproxy-merge-4591e95c.txt
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-4-11379/round-4/inputs/RESPONSES.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-4-11379/round-4/inputs/RESPONSES.md
- context: /srv/lanes/council/RESUBMIT-ISSUES-qi-4-11379/round-4/inputs/RESPONSES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-4-11379/round-4/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-4-11379/round-4/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-4-11379/round-4/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-ISSUES-qi-4-11379/round-4/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Round 4 (the last regular round) of an in-place rewrite of the body of our own open issue QubesOS/qubes-issues#11379 to the rules of 14 Dec 2026 (qubes-description-quality D0, D3, D4 and D6, and clear-human-communication). The title and its kind tag stay as they are: the brief allows a title change only with a kind change, and none was confirmed. RESPONSES.md of rounds 1 to 3 answer every point and say what changed; PLAN.md ends with the round-4 decision. context/r4-usbproxy-merge-4591e95c.txt holds the merge commit that the text links for the 10 Dec date. The fold shows selected lines of the raw logs with the qube names mapped to the step names, as it says. Check each number and claim against the page or file it links (the context files hold copies of the linked permalinks and the proof folder), and check that the steps produce the lines shown in Actual. PROOF_URL is a placeholder that the publisher replaces with the tracker permalink of the proof folder. The Models used line names the earlier steps from attr.json and the critics with a valid review in earlier rounds of this council; this round's critics can only be added after it ends, so their absence isn't a defect: if this round is otherwise clean, the next round adds them and changes nothing else.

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
