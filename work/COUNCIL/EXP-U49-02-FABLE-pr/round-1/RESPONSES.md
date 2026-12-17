# Responses, EXP-U49-02-FABLE-pr round 1

Written 2026-12-17 by anthropic/claude-opus-5-5 in lane EXP-U49-02-FABLE-A2. The PR description was written again from a
fresh fact list (aws: /srv/qubes-lab/runs/completion-20261212/EXP-U49-02-FABLE-A2/facts-pr.md), built from the final diff
and the proof logs, not from the round-1 draft. Its council continues under item EXP-U49-02-FABLE-A2-pr (rounds 1-3). The
commit message also changed (wording only, same tree `9ace9833c825f3f210bc1726018041f86e544196`; see the patch item's
round-3 and round-4 RESPONSES.md) and is judged in that council together with the description.

The critic listed as anthropic/claude-fable-5-2 ran as claude-opus-5-5, the draft author's own model and family. Its points
are answered below like the others, but it doesn't count as a review by another family, and it isn't named as a reviewer
of the text.

## openai/gpt-6.3-astra

| Point | Outcome |
|---|---|
| BLOCKING: the verification paragraph claims more than each run measured | Accepted. The Testing and verification spoiler states each observation in its own scope: the kernel-load check covers the listing with the qubes halted (section 1 of each arm log); for the running qubes the runs record listing and import; for the LV that udev hadn't processed the run records the listing only. The three arms are a three-row table. |
| BLOCKING: "Two things change for users" presents the costs as complete | Accepted. The text states the rule (`zpool import` skips every block device the udev mark covers, and devices that udev hasn't processed or can't look up) and its consequences: every loop device and every LV named `vm-*` is skipped; a pool in an image file still imports with `-d <dir>`; without the udev database a scan skips every block device. |
| BLOCKING: the folds lack the commands of the claimed checks, and the build fold has placeholders | Accepted in part. Each fold starts with the command lines as the run script printed them (`# zpool import`, `# zpool import -a`) and quotes only the decisive lines, with `[...]` where lines are left out. The build fold quotes verbatim lines of the CI log with no placeholders. The rest of the request, the complete commands and outputs of every check inside the body, is replaced by the user's 15 Dec decision "Decisive lines only": the full logs and the exact script (`scripts/06-arm.sh`, which holds the cache-file and read-only imports) are on the proof page, linked from the spoiler. |
| Keep the title | Kept: "Skip qube volumes in zpool import [sec:mid]". |
| The opening delays the precondition; drop the "Security grounds:" label | Accepted: the first sentence starts with the compromised qube and the user's action; no label. |
| The reason for a downstream patch is implicit | Accepted in A2-pr round 1's form: the text says that the check uses the existing udev mark instead of a second list of allowed devices, and that lvm2's list broke legitimate setups (QubesOS/qubes-issues#7344). The sentence "Like the lvm2 fix for QSB-078 (qubes-lvm2 2a17e61), the fix lives in the package." was deleted there: the reader skimmed it and took the reason from the sentence after it. |
| The loop-device sentence packs restriction, reason and way out | Accepted: split. |
| The libblkid question opens a separate design decision | Rejected in part, with the reason: libblkid's probe of qube volumes is the parsing of qube-written data in dom0 that the patch leaves, and the maintainer should decide it (Neon and the third critic both chose to keep the question). The question now names the option, the directory scan, and what it changes, which the arm logs show: `zpool import -d /dev` lists `sdc` and `dm-67` where the default search lists `scsi-0QEMU_QEMU_HARDDISK_EXTDISK` and `qubes_dom0/zfsdata` (`logs/20-arm-1-stock.log` section 1). |
| The `rel` bump sentence has an unclear subject | Accepted: the sentence is removed. Maintainers bump `rel` in their own `version X.Y.Z-R` commits (qubes-zfs guide section 4), so it needs no mention. |
| The user's-pools sentence buries the result | Accepted: it moved into the spoiler with a short subject, and the disks are named virtual (QEMU). |
| Inline "(QubesOS/qubes-issues#ISSUE)" duplicates the closing line | Accepted: only the `Fixes` line remains. |
| style-check: lead warning and S6 on the models line | The first sentence now starts with the attacker and names no code, so the lead warning no longer fires. The models line is now the one-sentence disclosure; its S6 WARN is answered in the lane SUMMARY.md. |

## ai-gateway/gemini/gemini-4-neon

| Point | Outcome |
|---|---|
| BLOCKING: no rationale for the repository's first downstream OpenZFS patch | Accepted as for GPT's sixth point: the reason is that the check reuses the mark the Qubes OS udev rules already keep, instead of a second device list like lvm2's, which broke legitimate setups (QubesOS/qubes-issues#7344). The text doesn't argue that OpenZFS imports from any device by design; an earlier version of this answer said it would, and the texts never did. The other designs (a second device list, `ZPOOL_IMPORT_PATH`) stay in PLAN.md and the patch council records, not in the body. |
| BLOCKING: untested scope is missing (root on ZFS, dracut, real hardware) | Accepted: the spoiler says the system was Qubes OS 4.3.2 in a VM with QEMU disks, and that real hardware (NVMe, md, multipath) and root on ZFS weren't tested. |
| "To reach users it needs a `rel` bump" | Accepted: removed. |
| "This needs ..." has an unclear antecedent | Accepted at first. Since A2-pr round 2 the sentence opens with "This requires", the cut critic's wording: its antecedent is the problem in the paragraph before, the reader restated the precondition correctly, and style-check reports it as INFO only. The sentence names the command, `zpool import -a`. |
| The listing alone already exposes the kernel | Accepted: one sentence. |
| Tense and number in sentence 1; the lead warning | Accepted: singular, present tense. The lead WARN no longer fires (the first sentence names no code). |
| "With the carried patch" and failed lookups | Accepted: the sentence states what the patch does, before opening the device, for the three cases, failed lookups included. |
| Multi-clause loop sentence | Accepted: split. |
| Heavy subject in the user's-pools sentence | Accepted. |
| Possessive "Qubes' 2.4.5-1" and the repository name | Accepted: "zfs 2.4.5-1 from current-testing". |
| Fold 4's direction words and the commit hash that signing changes | Accepted: the build fold names the tree hash, which signing doesn't change, and has no "below/above" comments. |
| S6 on the models line | As above. |

## anthropic/claude-fable-5-2 (actual: claude-opus-5-5, the author's family)

| Point | Outcome |
|---|---|
| BLOCKING: no design reason | Accepted (as Neon's first point). |
| BLOCKING: the test system was a VM with emulated disks | Accepted (as Neon's second point). |
| "chose" | Accepted: "chooses". |
| "this way" | Accepted: rewritten. |
| The listing alone exposes dom0 | Accepted. |
| "before it opens them" attaches to the wrong clause | Accepted. |
| Three-clause loop sentence | Accepted: split. |
| libblkid limit sounds routine | Accepted in substance: the limit says that libblkid still probes block devices, qube volumes included. It doesn't say "every device on every run", because libblkid keeps a cache (GPT, patch round 3). |
| The libblkid question doesn't say what replaces libblkid | Accepted: it names the directory scan. |
| `rel` sentence | Accepted: removed. |
| "every qube volume" claims too much | Accepted: "qube volumes". The case where the zvol helper prints 0 after a `zvol_id` failure is the tracker note for EXP-U49-ver finding 01 (bug:low, no natural trigger in 202 zvols); it isn't folded into this PR. |
| "loaded by the kernel" holds only for the halted qubes | Accepted (as GPT's first point). |
| Verification in four sentences | Accepted: a table and a few short sentences in the spoiler. |
| Keep `zpool import` in the first sentence | Kept in the first paragraph: its second sentence names `zpool import -a`, the command the user types, after a first sentence that starts with the attacker (GPT's fifth point). |
| Step markers and thin-pool warnings in the folds | Accepted: the decisive-lines folds leave them out, apart from the section headers that say what each part tests. |
| The models line must match the records | Accepted: built from the transcripts and council records. |

## Choice

All three critics chose option A with libblkid left in place and the question to the maintainer kept. Kept.
