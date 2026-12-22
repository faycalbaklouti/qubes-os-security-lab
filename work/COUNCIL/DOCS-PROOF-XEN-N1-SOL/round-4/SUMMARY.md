# Council DOCS-PROOF-XEN-N1-SOL, round 4 (prose, faycalbaklouti/qubes-os-security-lab), author openai/gpt-6.2-sol

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: ai-gateway/gemini/gemini-4-neon | 0 cuts applied, 0 not found | - | - | 153 s |
| reader docs.patch: ai-gateway/gemini/gemini-4-neon | ok | 0 | lead restated | 137 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOF-XEN-N1-SOL/round-4/cut-docs.patch` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This change adds a proof page and six log files documenting a Xen x86 HVM save/restore bug where `hvm_save_mtrr_msr()` copies variable MTRR slot 0 into every saved slot, overwriting ranges 1 through 7. It summarizes nested-KVM Xen 4.23-unstable tests using an XTF guest saved and restored with `xl` across stock debug, patched debug, and patched release builds. On the debug builds, the guest loses its original MTRRs on stock Xen and preserves all eight ranges with the fix, while the patched release build only checked `xen-hvmctx` dumps without capturing a post-restore guest verdict.

2. For an x86 HVM guest undergoing save and restore (and in `xen-hvmctx` dumps, which call the same save path), Xen saves variable MTRR slot 0's base and mask on every loop iteration in `hvm_save_mtrr_msr()` (`xen/arch/x86/hvm/mtrr.c`), so ranges 1 through 7 lose their original values and the guest can resume with the wrong memory cache settings. The text traces the bug in source to commit `343eb57023c7` (first released in Xen 4.12.0, with stable branches 4.17 through 4.22 checked in source only) and notes that the observed effect stayed within the restored guest. Concrete downstream impact on real guest workloads or Qubes OS users—and whether Qubes OS workflows even trigger HVM save/restore—is not stated.

3. In this repository, the change adds `proofs/xenproject__xen__hvm-mtrr-save-slot0/README.md` along with six log files (`stock-debugy-e2e.log`, `patched-debugy-e2e.log`, `patched-debugn-e2e.log`, `serial-stock-debugy.log`, `serial-mtrr-debugy.log`, and `serial-mtrr-debugn.log`) under `proofs/xenproject__xen__hvm-mtrr-save-slot0/xen-hvm-mtrr-save-1/`. For the underlying Xen fix being tested, the text states only that it saves the base and mask from the corresponding slot; the actual Xen patch, XTF test source, and any repository index or advisory updates are not included or linked.

4. Not stated. The text does not discuss alternative fixes (though the described loop-index fix is self-explanatory) and does not explain why testing used nested KVM on Ubuntu 24.04 with Xen `staging` instead of Qubes OS packages, why no stock release build was run, or why the patched release build omitted a post-restore guest verdict.

5. Before merging, I would check or ask:
   - Why all six `.log` files appear as `GIT binary patch` entries in the diff. Plain text logs shouldn't be binary (likely stray NUL or raw serial control bytes), which stops reviewers from reading them in the GitHub diff to verify the README's claims or check for leaked lab hostnames/IPs/paths, and can stop GitHub from rendering them inline when clicked.
   - Where the actual Xen patch tested on `fd1959f8f6f5`, the XTF test source/config, any upstream Xen report, and any advisory or index link in this repository live. Right now this proof page is standalone and does not let a reader see the exact fix or reproduce the run (even the `xl save "$D" /tmp/mtrr.chk` line uses an undefined variable and omits build flags).
   - What the patched release `xen-hvmctx` dumps actually showed, and why a post-restore guest verdict was not captured for `patched-debugn-e2e.log`. Saying the before and after dumps "matched" does not by itself confirm they contained both distinct ranges rather than matching corrupted values, and there is no stock release baseline.
   - What caused the QMP connection reset recorded in the patched debug log during the XTF selftest, and whether it is a harmless teardown artifact or a regression.
   - Whether all eight slots (including the six disabled ones) were verified in the logs, since the prose claims ranges 1 to 7 were overwritten with slot 0 and all eight were preserved, while the collapsed trace summary mentions only slot 1 being lost and preserved.
   - Whether this finding is classified as a regular bug or a security issue, whether Qubes OS's shipped Xen version is affected in practice, and who authored and reviewed the tested Xen fix (the footer only covers running the tests and writing/reviewing the proof page, with no recorded human verification).

6. Sentences I skimmed or would have skipped:
   - "The tested fix saves the base and mask from the corresponding slot."
   - "The control domain ran `xl save "$D" /tmp/mtrr.chk` and `xl restore /tmp/mtrr.chk`."
   - "The XTF hvm64 selftest passed on all three builds."
   - "Xen ran inside KVM with an Ubuntu 24.04 control domain and Linux `6.8.0-147-generic`."
   - "KSM was on in the outer host and off in the control domain."
   - "Serial logs: [stock debug](xen-hvm-mtrr-save-1/serial-stock-debugy.log), [patched debug](xen-hvm-mtrr-save-1/serial-mtrr-debugy.log), and [patched release](xen-hvm-mtrr-save-1/serial-mtrr-debugn.log)."
   - "Written with AI assistance: Claude Opus 5.5 ran the tests, GPT 6.2 Sol checked the logs and wrote this page, and Gemini 4 Neon reviewed it without recorded human verification."

7. There is no "Testing and verification" collapsed section in this document—it is a proof page whose testing sections ("Save/restore test" and "Test environment") are already visible in the body. Of the two collapsed sections that do exist, I would open "Debug guest reads: slot 1 lost on stock Xen, preserved with the fix" because the linked log files are hidden as binary patches in the diff and I would want to see the actual pre/post MSR reads and check the mismatch between "slot 1" in the summary and "all eight slots" in the prose. I would probably skip "Models used" unless checking attribution for the unlinked Xen patch.
