# Xen HVM save/restore proof page

An x86 HVM guest can resume with the wrong memory cache settings after a save and restore. This is a functional Xen bug: the control domain initiates the save, and the observed effect stays within the restored guest. The tests did not run on Qubes OS.

## Paths and scope

Use the six logs under `proofs/xen__staging-rfc-e2e-2026-12-12/xen-hvm-mtrr-save-1/` at tracker commit `7aa9765817721365bdbc62be77855b9d8e049244`. Add `proofs/xenproject__xen__hvm-mtrr-save-slot0/README.md` and put the logs in its `xen-hvm-mtrr-save-1/` subdirectory:

- `stock-debugy-e2e.log`, `patched-debugy-e2e.log`, `patched-debugn-e2e.log`
- `serial-stock-debugy.log`, `serial-mtrr-debugy.log`, `serial-mtrr-debugn.log`

These are console logs, not LFS files. Verify each copy against the published Git blob. Check the README and the original bytes for lab infrastructure identifiers, non-loopback IPs, and secrets. The older test guest and inner control domain labels are already part of the public logs. Keep those bytes unchanged and do not repeat either label in prose. Do not add Xen source, an index edit, or an upstream submission.

Options:

1. Add a standalone page and six exact log copies. This adds six paths for about 237 KB of logs, but Git reuses the existing blobs. Keep the new page and its eventual mail link free of the old path.
2. Write a page with links back to the old logs. This avoids adding paths, but the date-bearing directory trips the unmodified style checker. The reader would also have to leave the page to locate the N1 files among eight other findings.
3. Rename or edit the shared folder. Renaming changes published paths, while editing the old report mixes single-finding evidence with unrelated runs.

Choose option 1. Workspace `AGENTS.md` section 4 governs the tracker and preserves published paths. The clear-human-communication skill favors one problem per change and a short result with the full evidence one link away. The review's `DOCS.md` sections 1–2 cite [avoiding duplication](https://github.com/QubesOS/qubes-doc/pull/1676) and [linking detail from concise text](https://github.com/QubesOS/qubes-doc/pull/1712). Here new paths solve a verified checker failure without duplicating any blobs.

## Page

Title: “Xen HVM save/restore loses variable MTRRs”. State the guest symptom first. Name `hvm_save_mtrr_msr()` in `xen/arch/x86/hvm/mtrr.c` as the cause and describe the fix in words: save each slot's own base and mask.

State the two actual save and restore commands. In the debug guest, slot 1 held its own base and mask before save. Stock restores slot 0's values to slots 1 through 7. Patched debug preserves all eight values. Patched release has matching `xen-hvmctx` dumps only, with no recorded post-restore guest verdict. State that the stock dump uses the faulty save path. Keep these distinctions in the visible prose and put only the verbatim debug excerpts in one `<details>` fold, with a blank line after its summary. Link each local log.

Report Xen 4.23-unstable at `fd1959f8f6f5`, GCC 13.3.0, nested KVM, Ubuntu 24.04 and Linux `6.8.0-147-generic`, with KSM on in the outer host and off in the control domain. Do not claim bare-metal, migration, or shipped Qubes package testing. Place the per-step model table under a second fold named “Models used”, before the final AI disclosure sentence. Mark the models for the original finding and fix as unrecorded.

## Checks

Run the unmodified `style-check --kind issue` to zero failures and answer any warnings. Confirm the old and new URL paths against the mail checker. Run `render_md.py --check` and inspect desktop and phone in both themes with each fold closed and open. Apply the combined patch to a disposable base index and compare the actual resulting blobs with the originals. Obtain Gemini council review of the exact patch.

Skills loaded on 2026-12-22 UTC: clear-human-communication, qubes-code-quality, qubes-description-quality, qubes-submission-council. Guide read: `qubes-code-quality/references/repos/xen.md` at 13:28 UTC. No source edits.

## Round 4

The final sentence should name the historical live-test model, this page's writer and its cross-family reviewer. Leaving the names only in the table omits the disclosure requested by round 3; repeating the whole table in the final sentence makes it harder to read. Keep the table and name only those three roles in the sentence. The round-four grant covers this change only. Preserve the log copies and all other page text, rerun the checks, and review the exact regenerated patch as prose.
