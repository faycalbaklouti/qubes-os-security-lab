# Council DOCS-PROOF-XEN-N1-SOL, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author openai/gpt-6.2-sol

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: ai-gateway/gemini/gemini-4-neon | 0 cuts applied, 0 not found | - | - | 190 s |
| reader docs.patch: ai-gateway/gemini/gemini-4-neon | ok | 0 | lead restated | 144 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOF-XEN-N1-SOL/round-2/cut-docs.patch` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This adds a proof page and six log files documenting a Xen x86 HVM save/restore bug where `hvm_save_mtrr_msr()` overwrites variable MTRR slots 1 through 7 with slot 0's values. It summarizes the before-and-after XTF save/restore tests across stock debug, patched debug, and patched release Xen builds, along with the test environment and limits.

2. After an x86 HVM guest is saved and restored, variable MTRR slots 1 through 7 lose their original values and receive slot 0's base and mask instead, so the guest can resume with wrong memory cache settings. A `xen-hvmctx` dump also shows the wrong values before save because it uses the same save path. This affects x86 HVM guests on Xen versions since 4.12.0 (commit `343eb57023c7`), with stable branches 4.17 through 4.22 checked in source only.

3. This patch adds `proofs/xenproject__xen__hvm-mtrr-save-slot0/README.md` and six accompanying E2E and serial log files under `proofs/xenproject__xen__hvm-mtrr-save-slot0/xen-hvm-mtrr-save-1/`. The README explains the bug, summarizes the save/restore test results and test environment, folds a debug guest MSR excerpt and a model-disclosure table, and notes that the tested Xen fix saves each variable MTRR slot's own base and mask rather than slot 0's.

4. Not stated. (Neither the choice of proof-page structure/evidence nor why the underlying Xen fix takes that approach beyond correcting the loop indexing is discussed.)

5. Before merging, I would check or ask:
   - Where are the actual patch, XTF test source/config, and exact reproduction commands? The README mentions "The tested fix", an XTF guest, and `xl save "$D" /tmp/mtrr.chk`, and the logs reference `/tmp/mtrr.cfg` and `/tmp/st.cfg`, yet neither the fix diff nor the XTF test/reproducer script is included or linked here, nor is any upstream report or tracker advisory linked.
   - Why are all six `.log` files encoded as `GIT binary patch` in this diff? The three `*-e2e.log` files are plain ASCII text (and the serial logs contain ANSI escape sequences), so I would check why git treated them as binary (for instance `.gitattributes` or `git diff --binary`) and whether raw ANSI control codes belong in the serial logs.
   - Why is the patched release build (`debug=n`) missing guest console output? The README says the logs do not capture a post-restore guest verdict for that build, and in `patched-debugn-e2e.log` and `serial-mtrr-debugn.log` there are no `(d1)`/`(d2)` lines at all—I would want confirmation whether that is because `debug=n` suppresses guest console/hypercall output or whether the guest never printed, and why the README does not state why it is missing.
   - Why did the QMP connection reset (`Domain 3:error on QMP socket: Connection reset by peer`) happen during the patched debug selftest run, and was it confirmed unrelated to the patch (for example normal teardown race on domain exit)?
   - Can the `xen` commit `fd1959f8f6f5` claimed in the README be verified from the logs? `Latest ChangeSet:` is blank in all three serial logs and `xen_version` only prints `4.23-unstable`.
   - Do the logs leak any internal lab identifiers that should be scrubbed, such as the control-domain hostname `xke2e` and guest banner `XK-e2e`?
   - Should this proof page also be linked from a top-level index or advisory in the repository?

6. - "A stock `xen-hvmctx` dump already shows the wrong values before the save because it uses the same save code." (Skimmed: useful as an aside, but secondary to the guest save/restore result.)
   - "The tests booted Xen 4.23-unstable from `staging` at `fd1959f8f6f5`, built with GCC 13.3.0. Xen ran inside KVM with an Ubuntu 24.04 control domain and Linux `6.8.0-147-generic`. KSM was on in the outer host and off in the control domain." (Skimmed as boilerplate environment metadata unless checking a discrepancy.)
   - "Written with AI assistance: AI ran the original tests, checked the saved logs, and wrote and reviewed this page without recorded human verification." (Skimmed as standard disclosure footer.)

7. There is no collapsed section titled "Testing and verification" in this patch; the only collapsed sections are `Debug guest reads: slot 1 lost on stock Xen, preserved with the fix` and `Models used`, while the test summary and environment are already visible in the main body under `## Save/restore test` and `## Test environment`. I would open the `Debug guest reads` fold to verify the exact pre-save and post-restore MSR values and check that they match the attached log files, and I would skip `Models used` unless doing a provenance audit.
