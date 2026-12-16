# qubes-app-linux-usb-proxy#65: what the attachment cache misses, and a review of the cache commits

Answers to ben-grande's questions on [QubesOS/qubes-app-linux-usb-proxy#65](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/65), 16 Dec 2026. Commit fbe494a, "Query attachments from cache", was reverted on `main` as 9d4e53d on 15 Dec. These checks use 4591e95, the last commit that had it, and a branch that restores it with two fixes. That branch is now the content of #65, so this page is also its proof.

## Results

**`domain-delete` needs no handling.** qubesd removes only a halted qube. The domain collection in qubes-core-admin refuses to delete a running qube, and only then fires `domain-delete`. So `domain-shutdown` has already run, and it clears the cache on both sides. A scratch test that shuts down and then deletes the backend, or the frontend, leaves nothing listed as attached ([shutdown-then-delete.log](shutdown-then-delete.log)).

**What the cache code misses.** Attached devices are listed from the cache, and three things go wrong:

| Case | On 4591e95 (cache) | Test |
|---|---|---|
| detach of an attached device | refused: `Device sys-usb:1-1 not connected to VM front-vm` (the listed Port has the frontend as backend) | `test_031_detach_from_backend` |
| attach that fails (qube without qubes-usb-proxy) | device still listed as attached to that qube | `test_032_failed_attach_not_listed` |
| detach that fails | device no longer listed with its backend, though it is still attached | `test_033_failed_detach_still_listed` |

The attach and detach handlers update the cache before the qrexec call and never undo that when the call fails. Before fbe494a the next QubesDB change corrected this, because listing read QubesDB.

**ben's other commits here:** the black commit a9dc337 has an identical Python AST before and after. The usb.ids parser change c607f41 builds the same table from usb.ids 2024.03.18, with 3423 vendors and 20464 devices both ways ([usb-ids-parse-compare.log](usb-ids-parse-compare.log)). No problem was found in a0f4b05, which caches the parsed hwdata table.

## Unit tests

[unit-arms.log](unit-arms.log) has the repository's dom0 unit tests, run on a build host with Python 3.12.3 and the current qubes-core-admin and qubes-core-qrexec on the module path. No qube is involved.

| Tree | Result |
|---|---|
| 4591e95 + the three tests | 031 error, 032 and 033 fail |
| branch head (cache + both fixes + tests) | 18/18 pass |
| head with the undo-on-failure fix reverted | 032 and 033 fail |
| head with the backend fix reverted | 031 and 033 fail |
| each branch commit on its own; `main` 9d4e53d | 15/15 pass |

The CI's mypy command finds no issues on `main` 9d4e53d or on the branch head ([mypy.log](mypy.log)).

## End to end (bare-metal Qubes OS 4.3.2)

Xen 4.19.6 with `qubes-core-dom0-4.3.53`. Two throwaway AppVMs from the Fedora 44 template run the 4.3.6 VM package. The backend has a USB mass-storage gadget made with `dummy_hcd` and configfs ([e2e/gadget.sh](e2e/gadget.sh)), and the other qube is the frontend. The dom0 packages were built from the repository's spec in a `fedora:41` container. [e2e/run-v3.sh](e2e/run-v3.sh) runs four cases per package, and [e2e/all-v3.sh](e2e/all-v3.sh) swaps the packages under the lab lock.

| dom0 package | A. attach, detach | B. detach after qubesd restart | C. failed attach | D. failed detach, then detach |
|---|---|---|---|---|
| stock 4.3.6 | works | works | not listed | still listed; detach works |
| first commit only (76f979f) | detach refused, stick stays | detach refused | listed as attached | detach refused both times |
| branch head (59d32b4) | works | works | not listed | still listed; detach works |

Logs: [e2e/v3-stock.txt](e2e/v3-stock.txt), [e2e/v3-cacheonly.txt](e2e/v3-cacheonly.txt), [e2e/v3-head2.txt](e2e/v3-head2.txt). An earlier head, fd734a3, rolled back a failed detach through a second cache lookup and gave the same results ([e2e/v3-head.txt](e2e/v3-head.txt)). Afterwards the stock 4.3.6 package was back in place with `rpm -V` clean, and both qubes were removed after each run ([e2e/restore.txt](e2e/restore.txt), [e2e/restore2.txt](e2e/restore2.txt)). Its signature was checked before the swap ([e2e/stock-sig.txt](e2e/stock-sig.txt)).

Not covered: only one backend and one device were used, and no GUI widget was clicked. A failed attach was forced by moving `qubes.USBAttach` away in the frontend. A failed detach was forced by a `qubes.USBDetach` that exits 1.

## Files

- [branch-patches/](branch-patches/): the four commits of the branch (a revert of 9d4e53d that brings fbe494a back unchanged, the backend fix, the undo-on-failure fix, the tests). Branch tree 3007858.

The runs and logs on this page name the commits as they were before the branch was rebuilt: 76f979f, d6a5723, 55f67c5 and 59d32b4. The rebuilt commits have the same four trees (e8a8f17, 226df63, fa74a88, 3007858), so every result above applies to them unchanged.
- [parse_cmp.py](parse_cmp.py), [test_delete_scratch.py](test_delete_scratch.py): the scratch checks behind the two logs above.

Written with AI assistance: Claude Opus 5.5 did every step on this page, and nothing was checked by hand.

<!-- models: QubesOS/qubes-app-linux-usb-proxy#65 -->
## Models used for each step of QubesOS/qubes-app-linux-usb-proxy#65

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | frontend in the listed Port (QubesOS/qubes-issues#11379): unknown (RESUBMIT-ATTRIB/attribution.json, no record ties it to a session); the two failure-path problems (failed attach and failed detach not undone): Claude Opus 5.5 (this lane, 16 Dec) |
| verification | Claude Opus 5.5 (this lane: unit-test arms on a build host, mypy, end-to-end runs on bare-metal Qubes OS 4.3.2 with stock, cache-only and head packages) |
| code | commit 1 is `git revert 9d4e53d`, which brings ben-grande's fbe494a back unchanged (human code; the revert commit and its message by Claude Opus 5.5, this lane); the two fixes and the tests: Claude Opus 5.5 (this lane, transcript attempt-2/out.jsonl, every assistant message claude-opus-5-5); the earlier PR head a6c13960 (Gemini 4 Carbon per DEEP-ATTRIB) is replaced, none of its lines ship |
| review | original submission: Claude Opus 5.5 (JQ5-B2B), GPT 6.3 Astra: shape rounds 1-2 on the code (round 2 ship, tree 30078581), 16 Dec, GPT 6.3 Astra: plan rounds 1-3 on code and text (round 3 clean), 16 Dec, GPT 6.3 Astra: prose rounds 1-3 on the body and title (cuts and reader, all clean; round 3 after the rebuild), 16 Dec |
| text | Claude Fable 5.1 (prose_writer.py, WRITER-OUT model=claude-fable-5-1); revisions for plan rounds 1-3, the trace folds, the title, the disclosure sentence and the rebuild wording by Claude Opus 5.5 (this lane); cut-only edits by GPT 6.3 Astra (prose rounds 1-3) |
| kind judgement | [bug:mid] kept from the original (original judgement unknown); re-checked by Claude Opus 5.5 and by GPT 6.3 Astra in plan round 1 (functional bug, no security impact) |
<!-- /models: QubesOS/qubes-app-linux-usb-proxy#65 -->
