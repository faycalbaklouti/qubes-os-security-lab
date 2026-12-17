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
