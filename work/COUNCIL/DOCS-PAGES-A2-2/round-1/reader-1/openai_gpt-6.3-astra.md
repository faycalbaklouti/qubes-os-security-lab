1. This is a guide to the test programs behind the Qubes OS security audit. It explains which tests run offline, which need an isolated Qubes lab, and how to interpret the results before and after a fix.

2. People trying to reproduce the audit from a fresh clone will find hard-coded lab paths and some missing scripts. Anyone running the live tests on a working system risks crashing a NetVM. The page doesn't say what was wrong with the previous README.

3. The disclosure says the page was rewritten. What changed from the previous version is not stated.

4. The ranking puts the most serious findings first, and the safety instructions identify tests that need isolation. Why this particular rewrite was needed is not stated.

5. I'd check three apparent inconsistencies before merging:
   - Section 4 retracts two findings as intended behavior but still says all five tests should fail after the fix. Which assertions should actually change?
   - Section 7 says there's no live capture of the patched QubesDB package. Does the later Trace 44 cover that same fix?
   - The introduction promises before-and-after checks for every finding. Does that claim hold given the invalid fourth-pass baseline, missing scripts and withdrawn patches?

6. I would have skimmed these sentences:

   > For each folder, the fold below the table links the advisory under `../advisories/`, the recorded console trace under `../traces/` and the historical third-pass patch slots under `../patches/third-pass/`.

   > Covers 7 `TestSplitGpg2Invariants` tests (including 500-iteration `inquire_command_D_CIPHERTEXT` fuzzing, QSB-124 check, `OPTION` filtering, `estream_unescape` hex nibble bug, `allow_keygen` `nocomp` curve bypass, and `setkeydesc` overlong-UID `AssertionError`) and 8 `TestQubesCtapInvariants` tests (CBOR duplicate keys, indefinite-length/trailing bytes, QSB-120 cross-service enforcement, `ClientPIN` `SET_PIN`/`CHANGE_PIN` & CBOR key 7/8 vs 9/10 mismatch, `_modify_info` `_raw_ok` bypass & `KeyError`, and CTAP1/CTAP2 `elif` disable-file bug).

   > All fourth-pass Ring -1 Xen, QEMU stubdomain, Ring-0 Linux (`xen-netback`, `xen-netfront`, `xen-blkfront`, USB/IP `vhci_hcd`, `gntalloc`, `gntdev`, `evtchn`, `events_base`, `privcmd`), and userspace C (`xenstored`, `qubes-guid`, `pacat-simple-vchan`, `libxenvchan`, `vchan-socket-proxy`) ASan/UBSan/TSan regression harnesses are in `fourth-pass/`:

   > Advisories 46, 47 and 50 and the post-saturation patch READMEs (`p3-qemu-902`, `p4-gui-x11`, `p5-ipc-userspace`, `pass2-unified`) name lab test scripts (for example `p4-gui-x11/tests/s03_map_unmap_or_race.py`, `verify-opus-p4/tests/vop4_race.py`, `verify-carbon-p4/tests/icccm_map_sequence_test.py`, `verify-carbon-p3/run_full_qa_matrix.py`, `verify-opus-p3/tests/ide_regress.py`, `verify-fable-p5/tests/`, `verify-carbon-p5/suite*`, `scripts/tests/qr/p503_policy.py`, `scripts/tests/u2f/u2f_checks.py`, `scripts/tests/qdb/qdb_repro.c`).

7. There's no “Testing and verification” section to open. I'd open “Advisory, trace, patch and execution mode by folder” to check which results came from live systems and which came from standalone models.
