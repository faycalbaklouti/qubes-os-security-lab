# REV-255-FABLE: final revision of QubesOS/qubes-core-admin-linux#255 (dracut and the LVM devices file)

Lane REV-255-FABLE, 14 and 15 Dec 2026. Nothing was pushed or posted. The queue item `JUDGE-QUEUE/items/REV-255-UKI-revision.json` is updated in place for a judge (kind `pr-revision`, `not_before` empty). The orchestrator's hold `JUDGE-QUEUE/held/REV-255-UKI-revision.md` can be released: the item now names this lane's commit and texts, and every council round is answered.

Why this is a security item: a malicious qube with write access to a second internal disk, or another OS on that disk, can write an unencrypted volume group named `qubes_dom0` there. LVM in dom0's initramfs activates it before the passphrase is typed, and after the unlock the system on that disk runs as dom0 with the LUKS container open. Precondition: not a default setup, and the disk is in the machine at the next boot. Shown on Qubes OS 4.3.2 in KVM with the package installed in dom0 (results below). Tag `[sec:mid]`, the same as QubesOS/qubes-issues#11407.

| | |
|---|---|
| Keep 7f5491d4 (lane REV-255-UKI)? | No. Rewritten as one commit that replaces 696df560 |
| Commit, unsigned | `e725f8333e7b2a3f1fd77c417260a69b5ffb1278`, tree `f35a6e23e7554513029fef6bdf44459b9eaecf7e`, parent f2120f69 (the parent of 696df560; `main` is now 2532b67d, one commit in `vmupdate/` only, and the commit is not rebased), 2 files, 32 insertions |
| Written by | code, tests, commit message, reply and visible PR text: Claude Fable 5.2 ("Who wrote what" below) |
| Proof | 18 of 18 dom0 runs and 26 of 26 direct boots as expected; `proof-for-publish/QubesOS__qubes-core-admin-linux__255-no-hostonly/` (not published yet: `push.md` step 1) |
| Council | last rounds clean: shape round 11 (tree f35a6e23), PR text round 14, reply round 16. Arbiter round 10 chose the push with the question, two critics to one; GPT 6.3 Astra's dissent is on record |
| Queue item | `JUDGE-QUEUE/items/REV-255-UKI-revision.json`, updated in place; push steps in `push.md` |

## Keep or rewrite, and why

marmarek, 13 Dec, on #255: "This might work as a temporary solution, but for the signed UKI build the no-hostonly mode should also be fully functional. I guess that means providing list of devices for LVM via cmdline."

REV-255-UKI's commit 7f5491d4 added a new option, `rd.qubes.lvm_device=<IDTYPE>:<PART>:<IDNAME>`, a hook that reads it and a `cmdline()` generator, 87 lines on top of 696df560. I didn't keep it:

- Nothing in Qubes writes that option. The signed UKI would stay unprotected until the installer, an upgrade step or GRUB changed in other repositories.
- On a default install the option repeats what `rd.luks.uuid=` already says.
- The 44-line generator has no caller.

The commit I wrote instead replaces 696df560 and has 32 added lines:

- Hostonly images: one dracut call, `inst_multiple -H -o /etc/lvm/devices/system.devices`. The image is byte-identical to the one 696df560 builds.
- No-hostonly images, such as the one in the signed UKI: a 26-line cmdline hook that writes the devices file at boot from the LUKS options the command line already has (`rd.luks.uuid=`, `rd.luks.name=` and the forms without `rd.`). The installer and GRUB stay as they are; the UKI only needs a rebuild.

Every critic chose this design in every round. Its cost is one open design question, which the reply and the PR text put to marmarek: with LUKS options, LVM in a no-hostonly image uses only those LUKS devices, so dom0 no longer boots if its root LV needs any other PV.

## Tests (tree f35a6e23; no code line changed since they ran)

Package built from the commit on top of `release4.3` (4.3.26), installed in dom0 of Qubes OS 4.3.2 in a KVM virtual machine, `rpm -V` clean after every swap, stock package restored at the end. Second disk: an unencrypted `qubes_dom0` volume group written on the KVM host.

| Boot of the installed dom0 | 4.3.26 | this commit | reverted |
|---|---|---|---|
| hostonly initramfs | second disk | own disk | second disk |
| no-hostonly initramfs of the UKI, through GRUB | second disk | own disk | second disk |
| unsigned UKI, from the UEFI shell | second disk | own disk | not run in dom0; second disk in the direct boots |

- dom0 runs: 18 of 18 as expected (`logs/lab/lab-summary.txt`). Normal boots M0-M6, qube `work` starts after the patched boots of each kind, qube `work-pool2` runs with its private volume on a second LVM pool (R1 hostonly, R2 no-hostonly).
- Direct boots of the same images with Xen and the kernel of that dom0: 26 of 26 as expected (`logs/boots/boots-summary.txt`): three arms for both kinds of initramfs and the UKI, LUKS1, `rd.luks.name=` alone and with a UUID, `luks.uuid=`, a root VG on two LUKS devices, an unencrypted disk without LUKS options, Btrfs on LUKS.
- The limitation, boot L1: root LV on the unencrypted PV of a VG that also has a LUKS PV. No root within 200 s with the commit; 4.3.26 boots it (L1b).
- CI commands on the tree: black, pylint 10.00, mypy, 45 tests passed (`logs/30-ci-checks.txt`).
- Checked for this revision's texts: the package doesn't rebuild the initramfs, so existing installs get the hostonly copy with the next kernel update or `dracut -f`. A fresh install has the devices file before the installer builds the initramfs (installer source and install log, `logs/34-installer-devices-file.txt`; not run with the patched package).
- Not tested: the signed UKI started by GRUB with Secure Boot on, real hardware, md or partition PVs, an install from an ISO with this package.
- KSM was on in the KVM hosts; the tests check which root filesystem boots, which KSM doesn't affect.

Details: `test-results.md`. Texts earlier said 27 direct boots; the log has 26, and every text now says 26.

## Council record

Folder on the lab host: `/srv/qubes-lab/runs/completion-20261212/COUNCIL/REV-255-FABLE/`; plan `PLAN.md` (judged text of round 1: `PLAN-round1.md`).

Every round ran with `--author anthropic/claude-fable-5-2`. Critics in every round: openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon and anthropic/claude-opus-5-5; ai-gateway/gemini/gemini-4-carbon also in rounds 1 and 9. Every round has its `SUMMARY.md` and a `RESPONSES.md` that answers each point.

| Round | Kind | Result | After the round |
|---|---|---|---|
| 1 | plan | blocking, 8 points | answered; the choice is the last section of `PLAN.md` |
| 2 | patch | blocking, 8 | answered, code revised (tree f35a6e23) |
| 3 | reply | blocking, 9 | answered, reply rewritten |
| 4 | patch | blocking, 1 | GPT 6.3 Astra: dom0 doesn't boot if its root LV needs a PV outside the named LUKS devices; kept as the question to marmarek |
| 5 | shape | clean | tree f35a6e23 |
| 6 | patch | blocking, 1 | the same point |
| 7 | reply | blocking, 3 | answered, reply revised |
| 8 | PR text (`prose`) | blocking, 8 | answered, text revised |
| 9 | PR text | blocking, 3 | answered, text revised |
| 10 | patch, arbiter | 1 blocking point (GPT 6.3 Astra: hold the code) | push with the question, two critics to one |
| 11 | shape | clean | commit e725f833, tree f35a6e23 (`round-11/TREE.txt`) |
| 12 | reply | blocking, 3 | answered, reply revised |
| 13 | PR text | blocking, 3 | answered, text revised |
| 14 | PR text | clean | final `pr-body.md` (sha256 0790742a) and `pr-title.txt` |
| 15 | reply | clean | three sentences narrowed, so judged again |
| 16 | reply | clean | final `reply.md` (sha256 b11ab69a), no change |

The reply had five rounds, one more than the council skill plans for: round 15 was already clean, and round 16 judged only the three sentences changed after it (`round-15/RESPONSES.md`). `round-16/RESPONSES.md` also records the delivery order (see "For the orchestrator").

## The reply (reply.md)

Judged clean in round 16, sha256 b11ab69ad57a05728ae4234da5f0f2703df05878c503cf3bbceccc1297de2030, written by Claude Fable 5.2:

```
I added a cmdline hook for no-hostonly images that writes the LVM devices file at boot when the kernel command line names LUKS devices. The hook takes the list of devices from the LUKS options already there (`rd.luks.uuid=` on a default install), not from a new option, so the installer and GRUB need no change.

LVM in a no-hostonly image then uses only the listed LUKS devices. So dom0 will no longer boot if its root LV needs a PV outside that list, for example an unencrypted PV in the root VG. If the command line names no LUKS devices, the hook writes no file and LVM scans as before. Are the LUKS devices enough for the signed UKI, or should the hook also read an explicit list of devices from the kernel command line?

Written with AI assistance (patch and reply by Claude Fable 5.2, tests by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5).
```

## Who wrote what

Model of each assistant message, from the transcripts on aws2 (`/srv/lanes/REV-255-FABLE/attempt-1/out.jsonl` to `attempt-7/out.jsonl`, and `out.jsonl` for attempt 8). The counts include messages sent through the `ai-gateway-anthropic` route, which serves the same Claude models:

| Attempt | Time (UTC) | Model | What it did |
|---|---|---|---|
| 1 | 14 Dec 12:56-17:02 | anthropic/claude-fable-5-2, 257 messages | plan, council rounds 1-3, all code (tree f35a6e23 from 16:41), RPMs, every test run |
| 1 | 14 Dec 17:02:13 | ai-gateway/gemini/gemini-4-neon, 1 message (fallback after provider timeouts) | `bash_output` and one read-only eval (ls, cat, ssh tail). It wrote nothing |
| 2 | 14 Dec 17:03-17:17 | claude-fable-5-2, 25 messages | reads; powered the idle lab VM off |
| 2 | 14 Dec 17:19-18:45 | claude-opus-5-5, 131 messages (refusal fallback after the provider blocked a Fable turn) | answers to rounds 2 and 3, a commit-message revision, drafts of the reply and the PR text, the folds, the first proof README, `test-results.md`, rounds 4 and 5 |
| 3 | 14 Dec 19:11-21:56 | claude-fable-5-2, 290 messages; claude-opus-5-5, 1 | the rewrites and texts listed below, council rounds 6-14, the cleanup |
| 3 | 14 Dec 21:54 | openai/gpt-6.3-astra, 9 messages (refusal fallback after a provider block) | wrote one line, STATUS `blocked: credit fallback again at 2026-12-14T21:54:10Z`, replaced by this attempt's STATUS |
| 4 | 14 Dec 21:57-22:13 | claude-fable-5-2, 58 messages; claude-opus-5-5, 1 | transcript scans in `tmp/` only; ended on provider errors |
| 5, 6 | 15 Dec 03:08-03:11 and 08:13-08:16 | claude-fable-5-2, 20 messages each | ended on provider errors; wrote nothing |
| 7 | 15 Dec 09:33-10:09 | claude-fable-5-2, 69 messages | answers to rounds 11, 12 and 15, the final wording of `reply.md`, council rounds 15 and 16, `push.md` in the executor's order, `bin/make-queue-item.py`; ended on provider errors before the item was copied |
| 8 | 15 Dec from 10:16 | claude-opus-5-5 (the writer gate's choice while Fable 5.2 access is constrained) | listed below; no submitted file changed |

- No file was written during the Gemini span (17:02:13Z until the writer guard stopped the attempt at 17:02:55Z), so nothing had to be redone for that reason.
- Rewritten by Fable in attempt 3, with the Opus versions kept in `superseded/opus-attempt2/`: the commit message, `reply.md`, the visible PR text (`pr-body-visible.md`), the last section of `PLAN.md`.
- Written by Fable in attempt 3: the answers to rounds 4 to 10, 13 and 14, `push.md`, the first version of the queue item, `logs/34-installer-devices-file.txt`, the proof README (rewritten at 20:35Z over Opus's draft of attempt 2), and this summary's sections on the decision, the tests, the files and the cleanup. In attempt 7: the answers to rounds 11, 12 and 15, the final wording of `reply.md`, `bin/make-queue-item.py` and the executor's order in `push.md`.
- Written by Opus 5.5 in attempt 8: `round-16/RESPONSES.md`; the model record and the delivery-order note in `bin/make-queue-item.py`; the queue item (built by that script); two sentences of the proof README's first paragraph (security grounds, see "For the orchestrator"); in this summary the status line, the council table, the reply section, this model record, the checks and the notes for the orchestrator; STATUS. `bin/make-delivery.py` rebuilt `push.md` with the new thread read, and the patch and the bundle came out byte-identical. The commit, `pr-title.txt`, `pr-body.md` and `reply.md` are unchanged since their last council rounds.
- Kept from Opus after a check of every figure against the logs: `test-results.md`, `logs/checks/environment.txt` in the proof folder, the scrubbed proof folder, the folds of the PR body (log slices; Fable edited their labels), `round-2/RESPONSES.md` and `round-3/RESPONSES.md`. Corrected there: 26 direct boots instead of 27, the commit ID, the note that rpmbuild rewrites the hook's shebang, the reviewer list, the UKI naming, the two deployment facts above.
- Critics: openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon and anthropic/claude-opus-5-5 in every round; ai-gateway/gemini/gemini-4-carbon also in rounds 1 and 9. Two other families than the author's reviewed every artifact; Opus also drafted texts in attempt 2, so its critiques of the texts count as a third opinion only.

Disclosure lines in the texts follow this record. PR body and proof README: `Models used: finding by Claude Fable 5.2, verification by Gemini 4 Carbon, Claude Fable 5.2 and Claude Opus 5.5, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.` Reply: `Written with AI assistance (patch and reply by Claude Fable 5.2, tests by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5).` Finding and first verification come from the attribution record of #255 (`in/attribution-255.txt`).

## Files in this folder

| Path | Content |
|---|---|
| `PLAN.md`, `PLAN-round1.md`, `CONTEXT.md`, `NOTES.md` | plan with options and the maintainers' preference, facts with sources, author's notes for the code checks |
| `0001-dracut-use-an-LVM-devices-file-in-the-initramfs.patch`, `rev255-fable.bundle`, `commit-message.txt` | the commit |
| `push.md`, `pr-title.txt`, `pr-body.md`, `reply.md` | what the judge pushes and posts; `pr-body-visible.md` is the body without folds and trailer |
| `judge-item-REV-255-UKI-revision.json` | the queue item, as copied to `JUDGE-QUEUE/items/REV-255-UKI-revision.json` |
| `pr-body-next-edit.md` | non-blocking wording points of the PR text rounds, for the next edit of the description; not part of this push |
| `test-results.md`, `logs/`, `tests/`, `bin/`, `lab/`, `build/` | results, raw logs, scripts, the test RPMs |
| `proof-for-publish/QubesOS__qubes-core-admin-linux__255-no-hostonly/` | proof folder for the tracker: README, patch, scrubbed logs and scripts (150 files, 3.4 MB, no binaries) |
| `council-logs/`, `superseded/`, `in/` | council run logs and set-aside runs, earlier versions, inputs read at the start |

Proof folder to publish: `proof-for-publish/QubesOS__qubes-core-admin-linux__255-no-hostonly/`. Its README permalink replaces `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/da82577fa12362fecd5dca24744dbca2d5114b70/proofs/QubesOS__qubes-core-admin-linux__255-no-hostonly/README.md` in `pr-body.md` (push.md, steps 1 and 3).

## Checks

- `style-check`, run again in attempt 8 on the exact files: `--kind commit-msg` 0 failures, 0 warnings; `--kind reply` 0 failures, 0 warnings; `--kind pr-body` with the title from `pr-title.txt` 0 failures, 1 warning (S6 on the `Models used:` line; D2.1 fixes that line as one sentence); `--kind issue` on the proof README, also with `--sec`, 0 failures, the same one warning.
- `style-check --kind shape --base f2120f69 --last-review 2026-12-13T20:45:39Z`: tree f35a6e23, 0 failures, 1 warning, `size: 32 changed non-test code lines (above 30 needs a written reason, C3.1)`. Reason: a no-hostonly image can't carry a host file, so the list has to be built at boot, and a dracut hook is its own file.
- Packaged files: `module-setup.sh` in the test RPM is byte-identical to the commit's; the hook differs only in its first line, which rpmbuild rewrites to `#!/usr/bin/bash --`.
- `push.md` step 2 run in attempt 8 up to the signing step, in a scratch clone that had only `main` (cloned with `--no-local`, so the commit had to come from the bundle): bundle verified, and the commit ID, tree, parent, identity, unsigned state and missing trailer all check out.
- `bin/make-queue-item.py` checked that `pr-title.txt` and `pr-body.md` equal the inputs of round 14, `reply.md` the input of round 16 and the patch the input of shape round 11, that round 11 recorded tree f35a6e23, and that every round has its `RESPONSES.md`. All passed.
- Thread read anonymously at 2026-12-15T10:22Z: PR open, head 696df560, one comment (marmarek, 2026-12-13T20:45:39Z), no review, assignee marmarek, title still the old one; `main` is 2532b67d.

## Cleanup

Done on 2026-12-14T20:17Z, log in `logs/90-cleanup.txt`:

- Private lab VM (qubes `work` and `work-pool2` lived only inside it): powered off at 17:13Z; its disks and the run folder on the KVM host are removed, no QEMU process left.
- Direct-boot folder on the second KVM host (test disks, images, UKIs): removed; no loop device or mapping left.
- Scratch folder in the shared 4.3.2 dom0 that built the images: removed. No package was ever swapped there; `rpm -V qubes-core-dom0-linux dracut` is clean before and after, and no qube, policy file or `/boot` file of this lane exists.
- Temporary files of the PR re-read on the lab host and on aws2: removed. No build container left.
- On aws2 the lane folder `/srv/lanes/REV-255-FABLE` stays, with the transcripts a judge needs for the model record.
- Checked again in attempt 8 (15 Dec): no QEMU process or run folder of this lane on aws3, aws4 or e2e1; no `rev255` scratch folder, qube or lock of this lane on the shared dom0s (aws3-lab-dom0, aws4-lab-dom0, e2e1-lab2-dom0, e2e1-lab3-dom0, dom0) or on perf2bm and perf3bm. The scratch clone of the push check is removed.

## For the orchestrator

- The hold `JUDGE-QUEUE/held/REV-255-UKI-revision.md` can be released. It waited for this lane to rewrite the item with Fable's code and texts; the item now names commit e725f833 and this folder's texts, and the last council rounds are clean. I didn't touch the hold.
- Delivery order: `push.md` and `resubmit_apply.py` post the reply right after the push and the title and body edit, and the pipeline is looked at afterwards. Round 10's answer to Gemini 4 Neon had the reply after the pipeline; Fable changed `push.md` to the executor's order in attempt 7, and `round-16/RESPONSES.md` records it. Nothing in the reply depends on the pipeline. A judge who prefers the round-10 order can follow `push.md` by hand.
- Proof README: in attempt 8, Opus 5.5 changed two sentences of its first paragraph. `style-check --kind issue --sec` failed `security-grounds` there ("missing: what they control, what was shown"); the earlier record of 0 failures came from a run without `--sec`. The paragraph now ends: "A malicious qube that can write to that disk can prepare it, and so can another OS on the disk. The tests below showed the second disk's root filesystem coming up, with that disk prepared on the KVM host and not in a qube." No fact changed.
- QubesOS/qubes-issues#11407 was edited by another lane's item on 14 Dec at 23:40Z; its title is now "dom0 boots an untrusted root file system from a second disk or SD card [sec:mid]" (read 15 Dec). Its fix sentence claims only the hostonly copy, which this revision keeps.
- `pr-body-next-edit.md` lists the non-blocking wording points of the PR text rounds for the next edit of the description. They are not in this push, so the posted body is the judged one.
- The old PR text said the devices file "is created by LVM on the first boot after install, so the initramfs written by the installer doesn't have it". No record supports that, and the installer's source and log say the opposite (`logs/34-installer-devices-file.txt`). The new text drops the sentence.
- Checked and found fine, by source: LVM searches other devices for a missing entry's PVID only for `devname` entries, or for any entry after a hostname or product-UUID mismatch (`device_ids_search()`, lvm2 2.03.25). A hostonly image carries `/etc/hostname`, and the hook's entries carry no PVID, so neither path adopts another disk.
- If marmarek wants an explicit option for more PVs, that is a small follow-up to the hook; REV-255-UKI's option parsing is a starting point.
