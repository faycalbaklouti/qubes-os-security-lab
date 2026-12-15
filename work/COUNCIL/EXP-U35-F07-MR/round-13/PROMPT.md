You are a strict, independent reviewer for virgl/virglrenderer. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 13. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/EXP-U35-F07-MR/round-13/inputs/mr-title.txt
- artifact: /srv/lanes/council/EXP-U35-F07-MR/round-13/inputs/mr-body.md
- context: /srv/lanes/council/EXP-U35-F07-MR/round-13/inputs/0001-drm-amdgpu-Validate-blob-size-of-GEM-buffers.patch
- context: /srv/lanes/council/EXP-U35-F07-MR/round-13/inputs/README.md
- context: /srv/lanes/council/EXP-U35-F07-MR/round-13/inputs/RESULTS-r9.md
- context: /srv/lanes/council/EXP-U35-F07-MR/round-13/inputs/RESPONSES-prose-round-12.md
- context: /srv/lanes/council/EXP-U35-F07-MR/round-13/inputs/run-harness.sh
- context: /srv/lanes/council/EXP-U35-F07-MR/round-13/inputs/strace-patched-undersize-map-fixed.txt
- context: /srv/lanes/council/EXP-U35-F07-MR/round-13/inputs/run-ci.sh
- context: /srv/lanes/council/EXP-U35-F07-MR/round-13/inputs/qemu-v11.0.0-virtio-gpu-virgl.c
- context: /srv/lanes/council/EXP-U35-F07-MR/round-13/inputs/PLAN.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U35-F07-MR/round-13/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U35-F07-MR/round-13/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U35-F07-MR/round-13/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U35-F07-MR/round-13/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Round 13 confirms the fixes of prose round 12, which was clean (3 valid critiques, 0 blocking points), for the merge request text of commit ff1e0496 (tree 16a0432c, which the shape round of the patch council passed). The visible text before the folds is unchanged since round 11. RESPONSES-prose-round-12.md lists every point and its outcome. The only changes to the body are in comments and command lines inside the folds, written by the script that formats the run output: the fold 1 comment now says that six trees are built and that draft-no-free is used only by the leak check (check it against the attached run-harness.sh, lines 8-10 and 87); the fold 2 comment now says that strace -f writes a call on two lines when calls from two threads overlap (check it against the attached raw strace file, lines 183-186); and the six fold 3 command lines of the clang jobs now show LLVM_VERSION=19 next to CC=clang-19, as the attached run-ci.sh exports both (lines 20-22). Judge whether these changes are right and whether they introduced an error. Raise a new point only if it is a factual error or something a virglrenderer maintainer would ask about, and say which side the maintainers would take, with evidence. Three things are fixed and not up for removal: the sentence that no Qubes OS release ships this code, the sentence on why the commit has no Signed-off-by, and the Draft state. The proof link holds the token TRACKER_SHA on purpose. The folds are complete run output with host identity removed, as the standing rules require. The Models used line is one line by rule, so its long-sentence warning is expected.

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
