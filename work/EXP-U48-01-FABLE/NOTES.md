# EXP-U48-01-FABLE lane notes

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-17T03:44:56Z
guide read: qubes-fwupd (references/repos/qubes-fwupd.md; no guide exists for fwupd/fwupd itself) 2026-12-17T03:44:56Z
model: Claude Opus 5.5 (PI_MODEL claude-opus-5-5; family.note says Fable unavailable at start, writer=anthropic/claude-opus-5-5)
resume: earlier run (attempt-1) ended after 21 errored turns; lane dir on aws was empty; no VMs, locks or jobs of this lane were left on perf3bm or perf2bm (checked 2026-12-17T03:44:56Z); aws3/aws4 ssh time out.

## Patch (C0.1, C1.2, C3.1, C3.7)
Branch qubes-metadata-signature on main c1774c693: fix commit then tests commit (format-patch in patches/).
Owner note: owner FwupdReceiveUpdates.handle_metadata_update() (dom0 gate into the trusted metadata dir); helper reused: _p7b_verification() from QubesOS/qubes-fwupd patch 0011; siblings: refresh and update-heads both call the gate, handle_fw_update() untouched; places changed: fwupd_receive_updates.py, contrib/fwupd.spec.in, test/test_qubes_fwupdmgr.py.
One sentence per hunk: import filecmp (compare the openssl output with the file); FWUPD_PKI_P7B (the LVFS CA openssl trusts, as in patch 0011); _jcat_verification docstring (it claimed to verify the PKCS#7 signature, which it doesn't require); _p7b_verification (the check itself); third qvm-run copy (the .p7b the VM already exports); returncode check (fail if the copy fails); call plus why-comment (run the check before the move); spec Requires: openssl (the dom0 package now runs openssl, as Qubes' spec already says).
Size: 67 changed non-test lines (66 in fwupd_receive_updates.py, 1 in the spec), above 30 because the method is patch 0011's and the copy follows the two existing ones; the shorter alternatives (PLAN.md C, D) don't bind a signature to the file.
Duplication counts: see the "on base, on head" lines in the council-r2 log below; the growth is the third copy command and its Popen, plus the method's Popen, clean_cache and raises, all following the file's existing pattern.

## Checks and warning answers (final)
- E2E: perf3bm bare-metal Qubes OS 4.3.2 dom0, LOCK held only for the installed-files swap (04:42:42Z-04:42:59Z); stock files restored (sha256 -c all OK), rpm -V fwupd-qubes-dom0 exit 0, updatevm pref back to default (D None), /var/cache/fwupd/qubes and /boot/updates absent, throwaway qube removed (0 left), /root/e2e/u48f removed; SWAP.log START/SWAP START/SWAP END/END/CLEANUP lines written.
- The first harness pass failed the archive download for every arm ("qvm-run: error: --color-output must be used with --filter-escape-chars", the separate finding EXP-U48-03); the second pass adds that flag as a stated substitution.
- A first attempt at the 2_1_X check ran in the main checkout because the worktree step failed (origin/2_1_X wasn't fetched); the aborted cherry-pick left the branch untouched (head b28e27ba2, tree 86a283b0, verified) and its output was deleted; the redone check (scripts/check-2_1_X.sh) shows a conflict.
- style-check shape: 0 FAIL, WARN size 65 non-test lines (reason above: patch 0011's method plus a third copy in the existing block; the shorter options don't bind a signature to the file).
- style-check pr-body (final text): 0 FAIL, WARN S6 on the disclosure sentence, which the rules require as one sentence.
- style-check issue (proof README): 0 FAIL, WARN models-line (this is the proof page, where the per-step list belongs) and WARN S6 on the Models used line (one line by rule).
- style-check commit-msg (both commits as stored in git): 0 FAIL, 0 WARN.
- Tracker notes, not folded in: clean_cache() on a failed check wipes /boot/updates and the cached archives (existing behaviour of _check_shasum and _jcat_verification); EXP-U48-02 and EXP-U48-03 stay tracker-only (non-security).
