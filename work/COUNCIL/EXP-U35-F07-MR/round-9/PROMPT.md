You are a strict, independent reviewer for virgl/virglrenderer. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 9. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/EXP-U35-F07-MR/round-9/inputs/mr-title.txt
- artifact: /srv/lanes/council/EXP-U35-F07-MR/round-9/inputs/mr-body.md
- context: /srv/lanes/council/EXP-U35-F07-MR/round-9/inputs/0001-drm-amdgpu-Validate-blob-size-of-GEM-buffers.patch
- context: /srv/lanes/council/EXP-U35-F07-MR/round-9/inputs/README.md
- context: /srv/lanes/council/EXP-U35-F07-MR/round-9/inputs/RESULTS-r9.md
- context: /srv/lanes/council/EXP-U35-F07-MR/round-9/inputs/RESPONSES-prose-round-8.md
- context: /srv/lanes/council/EXP-U35-F07-MR/round-9/inputs/qemu-v11.0.0-virtio-gpu-virgl.c
- context: /srv/lanes/council/EXP-U35-F07-MR/round-9/inputs/run-harness.sh
- context: /srv/lanes/council/EXP-U35-F07-MR/round-9/inputs/run-ci.sh
- context: /srv/lanes/council/EXP-U35-F07-MR/round-9/inputs/VERDICTS.md
- context: /srv/lanes/council/EXP-U35-F07-MR/round-9/inputs/PLAN.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U35-F07-MR/round-9/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U35-F07-MR/round-9/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U35-F07-MR/round-9/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/EXP-U35-F07-MR/round-9/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Round 9 judges the merge request text for commit ff1e0496 (tree 16a0432c, which shape round 10 passed) after round 8. Round 8 was incomplete: only Gemini 4 Neon answered, and RESPONSES-prose-round-8.md says how each of its points was applied. The changed sentences are the QEMU mapping path (checked against the attached QEMU v11.0.0 hw/display/virtio-gpu-virgl.c), the LeakSanitizer scope (the attached run-harness.sh runs the leak check on two rejected cases and one control), the CI sentence (the attached run-ci.sh shows which jobs build the amdgpu renderer), the link text, the one-sentence limitation and the plain review label in the Models used line. Three things are fixed and not up for removal, so judge only their form and place: the sentence that no Qubes OS release ships this code, the sentence on why the commit has no Signed-off-by, and the Draft state (nobody tested it on an AMD GPU). The proof link holds the token TRACKER_SHA on purpose: the judge replaces it with the tracker commit that publishes the proof folder. The three folds are complete run output with host identity removed, as the standing rules require. The Models used line is one line by rule, so its long-sentence warning is expected.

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
