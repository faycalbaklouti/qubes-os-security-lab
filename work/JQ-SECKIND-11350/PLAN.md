# JQ-SECKIND-11350 plan: tag correction and security grounds for three items

Items: QubesOS/qubes-issues#11350 (issue), QubesOS/qubes-builder-archlinux#83 (build fix), QubesOS/qubes-core-agent-linux#712 (fix for installed templates).

## Problem
All three carry `[bug:high]`, but the issue shows a security impact under the Qubes threat model: the pacman master secret key that affected Arch templates trust is in the public template RPM, so package signatures no longer protect the template from whoever serves its packages. Maintainers labelled the issue `security` and `P: major`; an earlier judge of ours tagged it `bug` because community templates get no QSB, which confuses support status with impact.

## Fixed by the brief
- Titles: change only the tag, `[bug:high]` -> `[sec:high]`. Priority stays high (`P: major`); an issue and its fix PRs share the tag.
- Bodies: insert one "Security grounds:" paragraph (2-3 sentences, the D4.1 slots) in the first lines; change no existing sentence. No human quoted any body sentence (11 comments on the issue checked, none on #83, only codecov on #712).
- Placement: issue: end of `### Brief summary`, before `### Steps to reproduce`. PRs: a new paragraph right after paragraph 1 (D2.1 item 2).
- No new comments, no other edits.

## Options for the inserted text
A. The sweep's drafted paragraphs as they are ("anyone who copies the master secret key from the public Arch template RPM and intercepts mirror traffic, or any AppVM sharing that template, can sign packages pacman accepts under SigLevel = Required. All 8 published R4.2, R4.3 and devel Arch templates since f077e5e are affected. Shown: ...").
B. One D4.1 paragraph per item with the same grounds and an item-specific "Shown" that points to a result visible in that item or on the page it links.
C. Retitle only, no insertion.

## Trade-offs
- A is ready-made but: it names interception of mirror traffic, which HTTPS stops (the issue says HTTPS is the only protection left), instead of the party HTTPS does not stop, whoever controls the mirror; "any AppVM sharing that template" can sign but has no path to deliver a package to another qube, and gains nothing the public RPM does not give; "All 8 published ... templates" is not on #11350 or its proof (the issue says "Other published builds were not checked"), so it fails D6 row 9a on #11350 and #83; on #83 "QubesOS/qubes-issues#11350 installed a package" makes an issue the agent (S3); signing is not the boundary effect, installation in the template is.
- B costs 60-75 visible words per item (D3.4 allows up to 70 for grounds) and repeats `f077e5e` next to each item's existing cause sentence (T6), which the precondition slot needs.
- C is the smallest edit but fails AGENTS.md rule 7b ("the first lines must say on what grounds") and the user's request of 14 Dec; the PR bodies name no attacker or boundary at all.

## Choice and maintainers' preference (evidence)
B.
- andrewdavidwong labelled #11350 `security` and `P: major` (issue timeline, 2026-12-09 10:23 UTC): kind sec, priority high.
- marmarek, https://github.com/QubesOS/qubes-issues/issues/11350#issuecomment-7585578905 : "community templates are not covered by security support, so there will be no QSB for this one. But (if correct) this definitely want fixing." So no QSB claim, no support claim; the kind follows the impact.
- Antiz96 (Arch Linux maintainer), https://github.com/QubesOS/qubes-issues/issues/11350#issuecomment-7583397382 and #issuecomment-7584528188 : the shared, ultimately trusted key "can theoretically be abused by a malicious actor to distribute / inject malicious packages signed from this key"; confirms the `f077e5e` regression; said the AI prose hid what the report was about. So: plain attacker and effect, no jargon.
- marmarek in our status room, 14 Dec 09:45 UTC: "unfiltered LLM output". So the fewest sentences, nothing rewritten.

## Draft text for B (round 2 judges the final wording)
#11350, end of Brief summary:
> Security grounds: anyone who controls a mirror that the template updates from can sign a package with the key copied from the public RPM, and pacman installs it as root in the template and so in every qube based on it. Every community Arch template built since `f077e5e` has the key. Shown: on Qubes OS 4.3.2, pacman in the published R4.3 template installed a package signed with the copied key.

#83, after paragraph 1:
> Security grounds: anyone who controls a mirror that an Arch template updates from can sign a package with the key copied from the public template RPM, and pacman installs it as root in the template and so in every qube based on it. Every Arch template built since `f077e5e` has the key. Shown: the stock build (`02f6d3b`) leaves the key in the image (below), and QubesOS/qubes-issues#11350 shows pacman in the published R4.3 template installing a package signed with it.

#712, after paragraph 1 (this body says "AppVM", so the text does too, W9):
> Security grounds: anyone who controls a mirror that the template updates from can sign a package with the key copied from the public template RPM, and pacman installs it as root in the template and so in every AppVM based on it. Installed Arch templates built since `f077e5e` keep the key until they are re-keyed. Shown: on Qubes OS 4.3.2, a signature that one AppVM made with the key verified in a sibling AppVM (table below), and QubesOS/qubes-issues#11350 shows pacman installing a package signed with it.

## Claim-to-evidence map (D6 row 9a): see CONTEXT.md

## Questions for the critics
1. Is "anyone who controls a mirror that the template updates from" the right attacker, or should A's AppVM case stay?
2. Is "Every community Arch template built since `f077e5e` has the key" supported on #11350, whose release section says other builds were not checked (its cause sentence covers every build since `f077e5e`)?
3. Is the boundary clause "as root in the template and so in every qube based on it" (Qubes template design, not a test result) acceptable under D6 row 9a?

## Decision after round 2 (critics: GPT 6.3 Astra, Gemini 4 Neon, Fable 5.2; all chose B)
B, with the round 2 changes (answers in COUNCIL/JQ-SECKIND-11350/round-2/RESPONSES.md). Added evidence: QSB-122 (qubes-secpack QSBs/qsb-122-2026.txt) line 48 "An attacker who controls an update mirror", lines 83-84 (HTTPS by default rules out the man-in-the-middle path), lines 98-100 (a compromised template compromises all qubes based on it); `template_archlinux/04_install_qubes.sh` line 30 (default mirror https://mirrors.kernel.org/); `arch-chroot-lite` lines 22-24 and README lines 35-40. Texts for round 3:

11350:
> Security grounds: an attacker who controls an update mirror can compromise the template and every qube based on it, because pacman accepts packages signed with the key copied from the public template RPM. Only systems with a community Arch Linux template built since `f077e5e` are affected. Shown: on Qubes OS 4.3.2, pacman in the published R4.3 template installed a package from a test repository signed with the copied key (`SigLevel = Required`).

83:
> Security grounds: an attacker who controls an update mirror can compromise the template and every qube based on it, because pacman accepts packages signed with the key copied from the public template RPM. Only systems with a community Arch Linux template built since `f077e5e` are affected. Shown: the build scripts at stock `02f6d3b` left the pacman master secret key on disk after `09_cleanup.sh` (below), and in QubesOS/qubes-issues#11350 pacman in the published R4.3 template installed a package from a test repository signed with that template's key.

712:
> Security grounds: an attacker who controls an update mirror can compromise the template and every qube based on it, because pacman accepts packages signed with the key copied from the public template RPM. Only systems with a community Arch template built since `qubes-builder-archlinux` `f077e5e` are affected. Shown: in QubesOS/qubes-issues#11350, pacman in the published R4.3 template installed a package from a test repository signed with the copied key, and in the test below, `pacman-key -v` in one AppVM accepted a signature that a sibling AppVM made with the key read from the template's disk.

## Decision after round 3 (Gemini 4 Neon and Fable 5.2: no blocking point; GPT 6.3 Astra: 2, both accepted)
Texts for round 4 (answers in COUNCIL/JQ-SECKIND-11350/round-3/RESPONSES.md):

11350:
> Security grounds: an attacker who controls one of the template's update mirrors can [compromise the template and every qube based on it](https://github.com/QubesOS/qubes-builder-archlinux/blob/02f6d3b47785f9bb79a0ccab7f2cb507cc016f39/template_archlinux/arch-chroot-lite#L22-L24), because pacman accepts packages signed with the key copied from the public template RPM. Only systems with a community Arch Linux template built since [`f077e5e`](https://github.com/QubesOS/qubes-builder-archlinux/commit/f077e5ea333915223cfb546d13b72785774976bd) (January 2021), or a qube created from one, are affected. Shown: on Qubes OS 4.3.2, pacman in the published R4.3 template installed, from a test repository with `SigLevel = Required`, a package signed with the copied key.

83:
> Security grounds: an attacker who controls one of the template's update mirrors can [compromise the template and every qube based on it](https://github.com/QubesOS/qubes-builder-archlinux/blob/02f6d3b47785f9bb79a0ccab7f2cb507cc016f39/template_archlinux/arch-chroot-lite#L22-L24), because pacman accepts packages signed with the key copied from the public template RPM. Only systems with a community Arch Linux template built since [`f077e5e`](https://github.com/QubesOS/qubes-builder-archlinux/commit/f077e5ea333915223cfb546d13b72785774976bd) (January 2021), or a qube created from one, are affected. Shown: in QubesOS/qubes-issues#11350, pacman in the published R4.3 template installed, from a test repository with `SigLevel = Required`, a package signed with the copied key.

712:
> Security grounds: an attacker who controls one of the template's update mirrors can [compromise the template and every qube based on it](https://github.com/QubesOS/qubes-builder-archlinux/blob/02f6d3b47785f9bb79a0ccab7f2cb507cc016f39/template_archlinux/arch-chroot-lite#L22-L24), because pacman accepts packages signed with the key copied from the public template RPM. Only systems with a community Arch template built since `qubes-builder-archlinux` [`f077e5e`](https://github.com/QubesOS/qubes-builder-archlinux/commit/f077e5ea333915223cfb546d13b72785774976bd) (January 2021), or a qube created from one, are affected. Shown: in QubesOS/qubes-issues#11350, pacman in the published R4.3 template installed, from a test repository with `SigLevel = Required`, a package signed with the copied key.

## Decision after round 4 (GPT 6.3 Astra and Fable 5.2: no blocking point; Gemini 4 Neon: 2, both accepted)
Texts for round 5 (answers in COUNCIL/JQ-SECKIND-11350/round-4/RESPONSES.md):

11350:
> Security grounds: an attacker who controls one of the template's update mirrors can [compromise the template and every qube based on it](https://github.com/QubesOS/qubes-builder-archlinux/blob/02f6d3b47785f9bb79a0ccab7f2cb507cc016f39/template_archlinux/arch-chroot-lite#L22-L24), because pacman accepts packages signed with the key copied from the public template RPM. A system is affected only if it has a community Arch Linux template built since [`f077e5e`](https://github.com/QubesOS/qubes-builder-archlinux/commit/f077e5ea333915223cfb546d13b72785774976bd) (January 2021), or a clone or standalone made from one. Shown: from a test repository with `SigLevel = Required`, pacman in the published R4.3 template on Qubes OS 4.3.2 installed a package signed with the copied key.

83:
> Security grounds: an attacker who controls one of the template's update mirrors can [compromise the template and every qube based on it](https://github.com/QubesOS/qubes-builder-archlinux/blob/02f6d3b47785f9bb79a0ccab7f2cb507cc016f39/template_archlinux/arch-chroot-lite#L22-L24), because pacman accepts packages signed with the key copied from the public template RPM. A system is affected only if it has a community Arch Linux template built since [`f077e5e`](https://github.com/QubesOS/qubes-builder-archlinux/commit/f077e5ea333915223cfb546d13b72785774976bd) (January 2021), or a clone or standalone made from one. Shown: from a test repository with `SigLevel = Required`, pacman in the published R4.3 template on Qubes OS 4.3.2 installed a package signed with the copied key (QubesOS/qubes-issues#11350).

712:
> Security grounds: an attacker who controls one of the template's update mirrors can [compromise the template and every qube based on it](https://github.com/QubesOS/qubes-builder-archlinux/blob/02f6d3b47785f9bb79a0ccab7f2cb507cc016f39/template_archlinux/arch-chroot-lite#L22-L24), because pacman accepts packages signed with the key copied from the public template RPM. A system is affected only if it has a community Arch template built since `qubes-builder-archlinux` [`f077e5e`](https://github.com/QubesOS/qubes-builder-archlinux/commit/f077e5ea333915223cfb546d13b72785774976bd) (January 2021), or a clone or StandaloneVM made from one. Shown: from a test repository with `SigLevel = Required`, pacman in the published R4.3 template on Qubes OS 4.3.2 installed a package signed with the copied key (QubesOS/qubes-issues#11350).

## Final (round 5 clean: GPT 6.3 Astra, Gemini 4 Neon, Fable 5.2, all "ready", 0 blocking)
Posted texts = the round 5 artifacts byte for byte (COUNCIL/JQ-SECKIND-11350/round-5/inputs/INSERT-*.md, without the trailing newline). Titles: only the tag changes. Rounds: 1 failed on the host (not counted), 2 plan, 3-5 prose.
