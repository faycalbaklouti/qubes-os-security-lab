# RESPONSES to plan round 2 (critic GPT 6.3 Astra), EXP-U71-ver-fred-pv-ibpb-entry

Written by Claude Opus 5.5 in the writer lane EXP-U71-F02-MAIL-REV, 17 Dec 2026. Evidence: EVIDENCE-code.md (xen.git
staging 5ff7769) and EVIDENCE-route.md in the lane's draft folder, and the files named below. Round 3 is the last
round of this item, so it is the result round on the exact bytes, as the council skill orders (plan, decide, write,
result round): `--kind mail` on the revised mail. The corrected proof README has its own round under the item
EXP-U71-ver-fred-pv-ibpb-entry-proof.

## BLOCKING

1. The default case omits the build condition, and the proof README contradicts the revised report. ACCEPTED, both
   parts.
   - Text: "In a build with both PV and HVM support, which is the default, it then turns IBPB on context switch off, as
     the option does." Evidence: spec_ctrl.c:1113-1116 sets the defaults only with CONFIG_PV and CONFIG_HVM, and
     1138-1139 needs both. Both options are on by default outside the PV shim: `config PV` is `def_bool y`
     (xen/arch/x86/Kconfig:70-71), `menuconfig HVM` is `default !PV_SHIM` (xen/arch/x86/hvm/Kconfig:1-4). The Qubes
     OS config sets both (qubes-vmm-xen 9b0525df4bcc, `config` lines 22 and 25: CONFIG_PV=y, CONFIG_HVM=y). The
     option path needs no build condition: `spec-ctrl=ibpb-entry` sets both flags itself (spec_ctrl.c:247-248), and
     nothing clears them later except the early exit for CPUs without IBPB (1058-1062). The mail says "on any CPU
     that has IBPB" for that path. That also covers the critic's "IBPB-capable".
   - Proof README: corrected in a new revision, in the lane's proof-for-publish/xen__x86-fred-pv-ibpb-entry/ on the
     lab host. It is the published folder with only README.md and its SHA256SUMS line changed; the other 36 files
     are byte-identical and the file list is the same. The "loses nothing on AMD" and "a default install isn't
     affected" sentences are gone. The Defaults section now gives both outcomes with the line numbers and the build
     condition. One visible sentence says that the earlier version, tracker commit 676ae588e037, said the default
     options lose nothing on AMD, and that this holds only on CPUs that report the listed bits. History is kept: the
     publisher adds a commit, and the old permalink stays valid. The mail links the new revision through PROOF_URL,
     which the publisher fills with its permalink; the judge checks that fill by hash. The README also takes the
     mail's other round-2 fixes (points 3, 6, 7, 8 and 9), and its own council round reviews it.

2. "Public since 03:40 UTC on 17 December" without a publication record. ACCEPTED in part. The mail now gives the
   date only: "The bug, its tests and its logs have been public since 17 December on the proof page below." There is a
   record for that date, and even for the time (EVIDENCE-route.md). The tracker clone on the lab host, whose origin is
   the GitHub repository, logged "refs/remotes/origin/main@{2026-12-17T03:40:27+00:00}: fetch -q origin main:
   fast-forward" to 676ae588e. The fetch before, at 03:33:47Z, didn't have it. The page also loads logged out (HTTP
   200), and the raw README hash equals the item's. The exact time is still left out, because the mail links the
   corrected revision, which is published later than 03:40. The recipient, the no-embargo sentence and the link stay
   as the critic asked.

3. "The boot log is the same in both modes" isn't true of the whole log. ACCEPTED: "With spec-ctrl=ibpb-entry, both
   modes print the same two mitigation lines:". The README already said "the same mitigation lines".

4. style-check with `--title` fails on the untagged subject. Answered with evidence, and the checker gap is recorded
   as a separate follow-up for the orchestrator (SUMMARY.md); the subject stays untagged, as the critic also says.
   - The tag rule covers issue and PR titles only: AGENTS.md rule 7b ("every issue and PR we open ends its title
     with a compact tag") and qubes-description-quality D3.3 ("on every issue and PR title in every project"). A mail
     subject to a security team is neither.
   - check_title() in style_check.py (lines 360-372) has no mail branch, so `--title` on a mail fails on any subject
     without a tag. The checks for this kind are `--kind mail --repo xen-project/xen` and, for a sec item, `--sec`:
     0 failures and 0 warnings on the revised bytes.
   - Xen's own subject form is `<component>: <what>` (Xen AGENTS.md 3.4, docs/process/sending-patches.pandoc).
   - The same applicability decision stands for the other Xen reports. EXP-U56-F01-WRITER-A2 decided it in its plan
     round 1. The judges JQ-MAIL-XEN-ROUTE-20261217 and JQ-MAIL-XEN-U71-20261217 ran the mail check without
     `--title` (gate 5). The ERETU report went to security@xenproject.org at 14:20Z on 17 Dec with the untagged
     subject "x86/fred: #PF on ERETU can leak other domains' fault addresses to PV guests".
   - The tag [sec:low] stays in the queue item (kind_priority), where the pipeline reads it.

## NON-BLOCKING

5. Round 1(a) resolved; keep the Intel qualification, the AMD reasoning and the absence of a leak. ACCEPTED, kept.
6. "I've shown that the IBPBs are missing" sounds broader than the measurements. ACCEPTED: "In an emulator with an
   Intel CPU model, I counted no IBPB on PV entry, and the boot log and the code show IBPB on context switch off. I
   haven't shown a leak."
7. The Intel sentence generalizes the emulated configuration. ACCEPTED: "On Intel, FRED is opt-in and tech preview.
   On the emulated Intel CPU, the skip also dropped the MSR_SPEC_CTRL switching that Xen uses for PV guests by
   default, as the table below shows." The VERW stays in the cause paragraph and in the untested-scope paragraph,
   which says only source and disassembly show it; the critic's wording put it with the measurement, which counted
   no VERW.
8. Label the unstarred rows as default settings. ACCEPTED: the footnote reads "(*) booted with spec-ctrl=ibpb-entry,
   the other rows with the default options", and the README rows say "default options". The 2,004 against 2,005 the
   critic noticed is the default run against the ibpb-entry run; the table takes MSR_SPEC_CTRL from the default runs.
9. "That IBPB on context switch is off comes from the boot log and the code" (S2, S3). ACCEPTED: "The boot log and the
   code show that IBPB on context switch is off, but I didn't measure it." Same change in the README.
10. The fix paragraph presents an untested implementation as settled. ACCEPTED: "I think a fix needs the FRED entry
    and exit paths to run the PV speculation actions that the IDT paths run." The macros follow as an example, then
    "I haven't written or tested such a change." The interim measure is "I suggest". Still no patch and no code line.
11. Keep the version order, the separate default change, the short Qubes scope, the workaround limits, the distinction
    from the ERETU report, and the disclosure. ACCEPTED, kept.

## CHOICE

B, revised, as the critic chose, with the corrections above.
