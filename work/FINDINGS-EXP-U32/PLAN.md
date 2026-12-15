# Plan: publish the EXP-U32 audit (PCI SD readers, hot-add, FireWire) in the tracker

Base: tracker f54a159d1a4490aec9cfdd25e8f1f281e6188816. Writer: Claude Fable 5.2 (this lane). Nothing here is sent upstream.

## Problem
The audit has one security finding (an SD card route to our open qubes-issues#11407), one hardening finding, one
reliability bug and several clean checks. None of it is in the tracker. The verifier corrected two sub-claims of the
finder (Anti Evil Maid, attacker scope) and downgraded where finding 02 goes.

## What every claim was checked against
Raw logs of both lanes (read in full or by section), the upstream clones on the lab host (pciback classes, kernel
config, AEM check, udev rules, unified spec), Linux v6.18 and dracut 103 sources fetched at their tags, the hourly
GitHub snapshot (#11407, #255), and the public pages of #2055, #2454, #9653, #6620, #9748, #4353.

## Decisions
1. Pages: one advisory (finding 01), one audit notes page (findings 02 and 03, corrected sub-claims, clean checks),
   four proof folders (one per finding, one for the hot-add check).
2. Advisory folder: 02-outside-threat-model-worth-fixing, number 66, MEDIUM. Reason: the tracker's front page lists
   the root cause (#11407) among hardening-class problems that need a prepared disk; the strict bar of folder 01
   (common installs, realistic exploit) is not met: emulated reader only, the card was not written from a qube, and
   the physical route is outside the Qubes model. Options weighed: folder 01 (rejected, bar not met), no advisory and
   only the audit page (rejected: the task asks for one advisory page per security finding).
3. Finding 01's proof folder name collides with one that lane EXP-U32-11407-FABLE prepares for its issue edit
   (proofs/QubesOS__qubes-issues__11407-sd-card/). Options: (a) a second folder under another name (a duplicate);
   (b) no folder here and a link to theirs (dangling until it is published); (c) the same folder name with the same
   raw files, and my README. Chosen: (c). My scrub of the originals gives their files byte for byte, except one line
   where their copy still carried a lane name. Other pages link only that folder's README.md, so either README works.
4. The udev-rule boot arm goes into finding 02's folder (it tests the rule). The verifier's draft-option arm is
   already recorded in a log of the shared folder; the README says it tested an earlier draft.
5. Scrub: lab paths, host names, lane names and the test qube name are replaced (same map as the other lane); other
   lab qubes in the baseline listing become lab-qube-N; nothing else changes.
6. Screenshots: the console screens that show the result are embedded; the idle-desktop dumps are published as files
   only (they back the "no prompt" statement) and one is embedded.
7. Council: prose rounds on the Markdown part of the diff (the raw logs are evidence, not prose), with an evidence
   index as context so critics can check claims against the logs.
8. Binaries: PNGs are Git LFS files in the tracker, so docs.patch carries pointers; the real files are delivered in
   proof-for-publish/ next to it.


## Decisions of round 5 (15 December, Claude Opus 5.5, the writer gate's model for this session)

9. Audit notes path: `docs/audits/sd-card-readers-pcie-hot-add-and-firewire-in-dom0-2026-12-14.md` instead of the
   brief's `docs/audits/exp-u32-2026-12-14.md`. Options: keep the brief's path (an internal audit ID in a public
   path, flagged by three critics in rounds 3 and 4), or a descriptive name. Chosen: descriptive. Evidence: the user's
   rule against internal audit IDs in public text, D6 row 8, the tracker's other audit pages (`community-devuan-
   template-audit.md`, `mirage-firewall-openbsd-flip-audit.md`), the rule that tracker files are never renamed
   later, and nothing linking the old path yet. SUMMARY.md gives the documentation lanes the path.
10. Script copies: the published copies came from an 11:42 UTC snapshot; the arms from 11:48 UTC on ran later versions.
    Options: leave them and add a note, or publish the versions that ran the later arms and name the earlier forms the
    stock runs used. Chosen: the second, because the proof READMEs say the scripts are the ones that drove the runs.
11. The 120-partition card was rebuilt by hand after mkcards.sh built a blank image; the rebuild command and the
    run's command line are published from the session record, with the observation of the blank image.
12. The dom0 journal of the second pass's no-hostonly boot with the #255 draft's option is added to the published
    SD card boot record, because the advisory's fix state cites that boot.
13. Council: round 4 ended incomplete (two valid critiques, six blocking points) when the lane session stopped;
    round 5 is the arbiter round of qubes-submission-council step 5, with --question asking which side the
    maintainers would take on any point that still blocks.


## Decisions of round 9 (15 December, Claude Opus 5.5, the writer gate's model for this session)

14. Fix state: the round-8 text described QubesOS/qubes-core-admin-linux#255 from the 09:56 UTC snapshot, but the pull
    request was revised at 11:09 UTC (one commit 42fdf229: the hostonly copy plus a boot hook for no-hostonly images that
    reads the LUKS devices from the kernel command line). Options: keep the dated 09:56 state (accurate for its time
    but stale on the day it is published), or describe the 13:08 UTC snapshot. Chosen: the current state, with what each
    test covered: run 1 tested the earlier hostonly-only version 696df560, run 2 an earlier draft (rd.qubes.lvm_device=),
    and the current hook only a second disk (its own record, 255-no-hostonly). Evidence: the snapshot JSON and diff, the
    record in the tracker, the hashes in files/ and in the pull request's trace.
15. Emergency-shell boot: the advisory said "while the card was still being detected", the boot proof "before the card
    was detected". Neither is shown by the logs (the serial console doesn't show the prompt). The journal shows the first
    LVM scan listing dm-0 and mmcblk0 together, and the verifier's note says the unlock came before mmcblk0 settled.
    Chosen: "the passphrase was typed before LVM had scanned the card" on both pages, and "whether LVM scanned the card
    before the disk was unlocked" in the audit notes.
16. Council: round 9 is one more confirmation round, because the delivered text must be the one a clean round judged.

## Decisions of round 10 (15 December, Claude Opus 5.5)

17. Emergency-shell boot (GPT 6.3 Astra, blocking in round 9): "depended on" stated a cause the logs don't show, and
    "the passphrase was typed before LVM had scanned the card" was an inference from the scan. Options: keep the
    inference with "probably", or state only what the journal shows. Chosen: the observation on all three pages ("the
    disk was already unlocked when LVM first scanned the card, and that boot stopped in the emergency shell"), and the
    same basis ("Before the disk was unlocked") for the verify section's quote from run 1.
18. Mentions of "the fix below" and "the PR" that describe the boot tests now name the earlier version that ran, so no
    sentence attributes a card result to the commit of 15 December. The hook's condition is stated where the pages
    describe it (Astra, non-blocking).
