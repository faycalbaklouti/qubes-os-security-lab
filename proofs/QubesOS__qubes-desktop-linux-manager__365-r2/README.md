# qubes-desktop-linux-manager#365: a dom0 text copy pastes an old image

A text copy from Global Config or the updater can leave the previous image ready to paste. This happens with the image clipboard from `main`, when the copy comes from the "Copy system information to global clipboard" button or the updater's copy button. The copy helper replaced the text but kept the clipboard metadata of the previous operation, and qubes-guid reads that metadata to decide whether a paste sends text or an image. The change writes the metadata of the dom0 text copy, through the writer qui-clipboard already uses for its own dom0 copy, moved into the shared GTK helpers.

The branch has two commits, the fix and then the test. Its tree is `c99c7c8faf1c623a332c8de0ae0a842b478da6ec`.

## Live run on Qubes OS 4.3.2

Bare-metal Qubes OS 4.3.2 (R4.3), Xen 4.19.6, dom0 kernel 6.18.64. KSM affects memory accounting and timing, not this result, and it is off in this dom0. dom0 ran qubes-gui-daemon built from `main` (4.4.0, from commit 4d8c2519) for the whole run, and two throwaway qubes ran qubes-gui-agent 4.4.2 built from `main`, because the image clipboard exists only there. A dom0 package built from `main` doesn't install on 4.3. So the run installed version 4.3.26 plus the gtk_utils part of the change, built from the repository's spec file (`rpmbuild-bp365.sh`). The qui-clipboard part of the change needs the image clipboard code of `main`, which 4.3.26 doesn't have. The tested gtk_utils.py differs from the final one only in two type hints and an unused constant that were removed after the run.

For each package the run copied a 400x300 image in qube A, pressed Global Config's copy button in dom0 and pasted into qube B (`run.sh`, `l2e_clip.py`).

| | official `4.3.26-1` | `4.3.26` + this change | official again |
|---|---|---|---|
| record after the dom0 copy | still qube A's image copy | `"vmname":"dom0"`, text | still qube A's image copy |
| what qube B receives | `IMAGE 400x300` | the 323-byte text | `IMAGE 400x300` |

The decisive lines of `run.log`:

```
######## stock
     DST clipboard now: IMAGE 400x300 targets=image/png
######## rv3bp365
     .source=dom0 .bin=323B .image=480000B .metadata: { "vmname":"dom0", "xevent_timestamp":504179214, "successful":1, "copy_action":1, "paste_action":0, "malformed_request":0, "oversized_request":0, "cleared":0, "qrexec_clipboard":0, "sent_size":323, "b
     DST clipboard now: TEXT 'Brand: GIGABYTE\nModel: MX33-BS1-V1\n\nCPU: Intel(R) Xeon(R) E-2386G CPU @ 3.50GHz\n' targets=STRING,UTF8_STRING
     DST clipboard now: TEXT 'l2e-qube-text' targets=STRING,UTF8_STRING
     .source=dom0 .bin=323B .image=0B .metadata: { "vmname":"dom0", "xevent_timestamp":504257698, "successful":1, "copy_action":1, "paste_action":0, "malformed_request":0, "oversized_request":0, "cleared":0, "qrexec_clipboard":0, "sent_size":323, "b
     DST clipboard now: TEXT 'Brand: GIGABYTE\nModel: MX33-BS1-V1\n\nCPU: Intel(R) Xeon(R) E-2386G CPU @ 3.50GHz\n' targets=STRING,UTF8_STRING
######## stock-again
     DST clipboard now: IMAGE 400x300 targets=image/png
```

Two regression checks ran with the change. A text copy in qube A, pasted into qube B after the dom0 copy, delivers that text (R1). A second dom0 copy after a text paste pastes the text (R2). qui-clipboard showed its usual notification for the dom0 copy, "Copied 323 bytes to the global clipboard" (`365b-rv3bp365-after-dom0-copy.png`). The run ends with the official packages installed again and `rpm -V` clean, and the throwaway qubes removed.

The screenshots (`365b-*.png`, whole dom0 screen) also show windows, notifications and a leftover confirmation prompt of other test sessions that shared the screen. None of them took part in this test.

## Unit test and CI

`unit-and-ci.txt` holds the runs in the repository's CI image. The fix commit alone passes the existing suite: 446 passed, 1 skipped. With the test commit, 447 passed, 1 skipped. Pylint gives 10.00/10, and mypy and black are clean on both commits. On the code of `main`, the committed test stops in setup, because the path constant it patches doesn't exist there yet. A scratch copy that creates the constant fails at `assert metadata["vmname"] == "dom0"`, because the stale record of the image copy is still there. Both pass on the branch, and the scratch copy fails again with the fix commit reverted.

In the CI image, the dom0 copy and the clear of qui-clipboard write byte-identical records with `main` and with the branch (`clip_equiv.log`).

## Other checks

The branch and HW42's open #361, which also changes the dom0 copy of qui-clipboard, merge without a conflict:

```
$ git merge-tree --write-tree --name-only rv3/365 pr361 >/dev/null && echo NO_CONFLICT_WITH_361
NO_CONFLICT_WITH_361
```

When a copy leaves no fresh record, the watcher of qui-clipboard builds one from the file sizes and treats 65,000 bytes or more as oversized. The line on `main` is `oversized_request = sent_size >= 65000`. With the change it reads the record of the dom0 copy instead, as it does for its own dom0 copy. So a dom0 copy of 65,000 bytes or more no longer shows "size exceeded".

## Not covered

The updater's copy button, which calls the same helper. qui-clipboard's own dom0 copy and clear with the moved writer were checked only in the CI image, because that code exists only on `main`. A dom0 copy of 65,000 bytes or more wasn't tested.

Written with AI assistance: AI models found the bug, wrote the patch and this page, and ran the tests, with nothing checked by hand.

<!-- models: QubesOS/qubes-desktop-linux-manager#365 -->
## Models used for each step of QubesOS/qubes-desktop-linux-manager#365

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB/attribution.json after DEEP-ATTRIB: no session on record for the finding) |
| verification | Claude Opus 5.5 (lane L2-e2e-gui, 12 Dec, proof of the old head); Claude Opus 5.5 (this lane, 16 Dec: live run on bare-metal Qubes OS 4.3.2, CI per commit, arms, qui-clipboard record equivalence check) |
| code | Claude Opus 5.5 (this lane: every line written in this session; the old head's code was Gemini 4 Carbon's per attribution.json and is not reused; the moved writer is NotificationApp.write_metadata() from upstream main, moved unchanged) |
| review | Claude Opus 5.5 (judge JQ4-L2b, 12 Dec, earlier body), GPT 6.3 Astra (this lane's council: round 1 plan blocking, answered by switching to option B; round 2 patch blocking, answered; round 3 shape ship on c99c7c8f; body round 1 clean) |
| text | Claude Opus 5.5 (this lane: FACTS.md, prose_writer.py draft, disclosure sentence); cuts by GPT 6.3 Astra (body round 1); body.md is the last round's cut text byte for byte, nothing restored or changed after the cut; the original body was by Gemini 4 Carbon and Claude Opus 5.5 (attribution.json), not reused |
| kind judgement | unknown (original tag [bug:mid]); kept by Claude Opus 5.5 in this lane, no security claim (the stale image is the user's own earlier copy) |
<!-- /models: QubesOS/qubes-desktop-linux-manager#365 -->
