# JQ-SECKIND-11350: kind correction [bug:high] -> [sec:high] for QubesOS/qubes-issues#11350 and its two fix PRs

Done 2026-12-14 14:45 UTC by judge JQ-SECKIND-11350 (senpi child st_01a274aa, Claude Opus 5.5).

All three items were edited in place through the GitHub API: the title tag changed from `[bug:high]` to `[sec:high]`, and one "Security grounds:" paragraph was inserted in each body's first lines. No other text changed, no comment was posted, and nothing went to Matrix. Each edit was preceded by a stop-on-change check against the 13:24 UTC snapshot and verified by read-back (title and body identical to the intended text; diff +2 lines, -0).

| Item | Title before | Title after | Inserted |
|---|---|---|---|
| https://github.com/QubesOS/qubes-issues/issues/11350 | `Arch Linux template: pacman master secret key is in the published template image [bug:high]` | `Arch Linux template: pacman master secret key is in the published template image [sec:high]` | end of Brief summary |
| https://github.com/QubesOS/qubes-builder-archlinux/pull/83 | `arch-chroot-lite: keep pacman master key out of the image [bug:high]` | `arch-chroot-lite: keep pacman master key out of the image [sec:high]` | after paragraph 1 |
| https://github.com/QubesOS/qubes-core-agent-linux/pull/712 | `archlinux: remediate leaked pacman master key on upgrade [bug:high]` | `archlinux: remediate leaked pacman master key on upgrade [sec:high]` | after paragraph 1 |

## Inserted texts

qubes-issues#11350:
~~~~markdown
Security grounds: an attacker who controls one of the template's update mirrors can [compromise the template and every qube based on it](https://github.com/QubesOS/qubes-builder-archlinux/blob/02f6d3b47785f9bb79a0ccab7f2cb507cc016f39/template_archlinux/arch-chroot-lite#L22-L24), because pacman accepts packages signed with the key copied from the public template RPM. A system is affected only if it has a community Arch Linux template built since [`f077e5e`](https://github.com/QubesOS/qubes-builder-archlinux/commit/f077e5ea333915223cfb546d13b72785774976bd) (January 2021), or a clone or standalone made from one. Shown: from a test repository with `SigLevel = Required`, pacman in the published R4.3 template on Qubes OS 4.3.2 installed a package signed with the copied key.
~~~~

qubes-builder-archlinux#83:
~~~~markdown
Security grounds: an attacker who controls one of the template's update mirrors can [compromise the template and every qube based on it](https://github.com/QubesOS/qubes-builder-archlinux/blob/02f6d3b47785f9bb79a0ccab7f2cb507cc016f39/template_archlinux/arch-chroot-lite#L22-L24), because pacman accepts packages signed with the key copied from the public template RPM. A system is affected only if it has a community Arch Linux template built since [`f077e5e`](https://github.com/QubesOS/qubes-builder-archlinux/commit/f077e5ea333915223cfb546d13b72785774976bd) (January 2021), or a clone or standalone made from one. Shown: from a test repository with `SigLevel = Required`, pacman in the published R4.3 template on Qubes OS 4.3.2 installed a package signed with the copied key (QubesOS/qubes-issues#11350).
~~~~

qubes-core-agent-linux#712:
~~~~markdown
Security grounds: an attacker who controls one of the template's update mirrors can [compromise the template and every qube based on it](https://github.com/QubesOS/qubes-builder-archlinux/blob/02f6d3b47785f9bb79a0ccab7f2cb507cc016f39/template_archlinux/arch-chroot-lite#L22-L24), because pacman accepts packages signed with the key copied from the public template RPM. A system is affected only if it has a community Arch template built since `qubes-builder-archlinux` [`f077e5e`](https://github.com/QubesOS/qubes-builder-archlinux/commit/f077e5ea333915223cfb546d13b72785774976bd) (January 2021), or a clone or StandaloneVM made from one. Shown: from a test repository with `SigLevel = Required`, pacman in the published R4.3 template on Qubes OS 4.3.2 installed a package signed with the copied key (QubesOS/qubes-issues#11350).
~~~~

## Council
Round 5 clean (GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2: all "ready", 0 blocking). Rounds: 1 plan (incomplete, host-wide critic stop, not counted), 2 plan (8 blocking, answered), 3 prose (2, answered), 4 prose (2, answered), 5 prose (clean). Records: aws:/srv/qubes-lab/runs/completion-20261212/COUNCIL/JQ-SECKIND-11350/round-1..5 (SUMMARY.md and RESPONSES.md in each); PLAN.md here. Critic transcripts on aws2 show each critic ran on its own model only.

## Queue
Claimed and done: JUDGE-QUEUE/claimed/<id>/ and JUDGE-QUEUE/done/<id>.md for SEC-KIND-SWEEP-20261214-QubesOS-qubes-issues-11350, SEC-KIND-SWEEP-20261214-QubesOS-qubes-builder-archlinux-83, SEC-KIND-SWEEP-20261214-QubesOS-qubes-core-agent-linux-712. Action log: three lines in ACTIONS.md at 14:45 UTC.

## Follow-ups (not done here: the brief limits this edit to the tag and one inserted paragraph)
1. `Models used:` line on all three bodies (user rule of 14 Dec; ~/AGENTS.md: existing items get it in the rework, from the lane and council records). This edit's own part: text by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Fable 5.2.
2. #712 paragraph 1 still frames the threat as an AppVM signing for sibling AppVMs, next to the grounds that name the mirror; align it in the rework (and use the glossary terms there). After the insertion, `f077e5e` appears in two adjacent paragraphs of #712; keep it in the grounds and drop it from paragraph 2.
3. #11350: "Other published builds were not checked" is stale against #712's container runs over all 8 published RPMs; Additional information doesn't link #712; the title keeps a component prefix past 70 characters (this edit changed only the tag).
4. #83 and #712 bodies use headings and bullet lists against their repositories' norms. #83's Verification says "full R4.3 template builds" while its proof says the full RPM build was not re-run; #712's "14 container scenarios covering all 8 published template RPMs" is not on #712's proof page (D6 row 9a). Both PR commits still carry `Co-authored-by: sisyphus-dev-ai`.
5. Council tool: the host-wide critic stop at 13:25:58-13:26:00 UTC on aws2 (three councils, no OOM or kill in the journal) has no known cause yet.

## Files here
PLAN.md (plan and decision records), CONTEXT*.md (constraints and claim-to-evidence maps per round), BODIES-CURRENT.md (pre-edit titles and bodies), BODIES-NEW.md (intended titles and bodies), PROOFS.md (linked proof pages), RESPONSES-round-2..4.md (copies given to later rounds), INSERT-*.md (the judged texts), READBACK-*.json (post-edit read-back and diff), STATUS (written last).
