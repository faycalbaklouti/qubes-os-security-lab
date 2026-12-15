You are a strict, independent reviewer for xen-project/win-pv-drivers. Judge a mailing-list mail (patch, cover letter or reply) the way that repository's maintainers would before it reaches them. Round 4. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/EXP-U33-F01/round-4/inputs/mail-r4.txt
- context: /srv/lanes/council/EXP-U33-F01/round-4/inputs/VERDICTS.md
- context: /srv/lanes/council/EXP-U33-F01/round-4/inputs/02-shipped-driver.log
- context: /srv/lanes/council/EXP-U33-F01/round-4/inputs/04-reference-build.log
- context: /srv/lanes/council/EXP-U33-F01/round-4/inputs/05-reference-build-other-disks.log
- context: /srv/lanes/council/EXP-U33-F01/round-4/inputs/07-length-check-and-sg-bound.log
- context: /srv/lanes/council/EXP-U33-F01/round-4/inputs/08-sg-bound-only.log
- context: /srv/lanes/council/EXP-U33-F01/round-4/inputs/09-resize-shipped-driver.log
- context: /srv/lanes/council/EXP-U33-F01/round-4/inputs/10-resize-reference-build.log
- context: /srv/lanes/council/EXP-U33-F01/round-4/inputs/11-reference-build-driver-verifier-run-1.log
- context: /srv/lanes/council/EXP-U33-F01/round-4/inputs/12-reference-build-driver-verifier-run-2.log
- context: /srv/lanes/council/EXP-U33-F01/round-4/inputs/msg00075.txt
- context: /srv/lanes/council/EXP-U33-F01/round-4/inputs/README-driver-verifier.md
- context: /srv/lanes/council/EXP-U33-F01/round-4/inputs/README-main.md
- context: /srv/lanes/council/EXP-U33-F01/round-4/inputs/reference-change.diff
- context: /srv/lanes/council/EXP-U33-F01/round-4/inputs/reg_resize.sh
- context: /srv/lanes/council/EXP-U33-F01/round-4/inputs/SUPPORT-excerpt.txt
- context: /srv/lanes/council/EXP-U33-F01/round-4/inputs/RESPONSES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U33-F01/round-4/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U33-F01/round-4/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U33-F01/round-4/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U33-F01/round-4/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: This is the plain-text bug report for win-pv-devel@lists.xenproject.org (mail-r4.txt; the headers are at the top, From is set by the sender, and PROOF_URL becomes the link to the published proof folder whose README is README-main.md). It replaces the round-3 text; RESPONSES.md answers every round-3 point. Xen Project maintainers accept no patch without a real-name Signed-off-by and asked for bug reports with a description and a reproducer instead, so the mail carries no diff. Judge it as the xenvbd maintainers (Owen Smith, Tu Dinh) would: are the problem, the reproduction and the described fix correct against xenvbd master df4cd2c55715 and the logs, is anything overstated, and what would they cut? This is the last regular round, so mark as BLOCKING only what would make the mail wrong or misleading for these maintainers.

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
