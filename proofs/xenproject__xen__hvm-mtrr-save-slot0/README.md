# Xen HVM save/restore loses variable MTRRs

An x86 HVM guest can resume with the wrong memory cache settings after a save and restore. Xen copies variable memory type range register (MTRR) slot 0 into every saved slot, so ranges 1 to 7 lose their original values.

The loop in `hvm_save_mtrr_msr()` in `xen/arch/x86/hvm/mtrr.c` saves the first range's base and mask on every iteration. The tested fix saves the base and mask from the corresponding slot. The source history traces the bug to `343eb57023c7`, first released in Xen 4.12.0. Stable branches 4.17 through 4.22 were checked in source only.

## Save/restore test

The Xen Test Framework (XTF) guest set two distinct variable ranges and left the other six off. The control domain ran `xl save "$D" /tmp/mtrr.chk` and `xl restore /tmp/mtrr.chk`. The debug runs compared the guest's own register reads. A stock `xen-hvmctx` dump already shows the wrong values before the save because it uses the same save code.

- [Stock debug](xen-hvm-mtrr-save-1/stock-debugy-e2e.log): the guest read slot 0's values in all eight slots after restore.
- [Patched debug](xen-hvm-mtrr-save-1/patched-debugy-e2e.log): the guest read back all eight original values.
- [Patched release](xen-hvm-mtrr-save-1/patched-debugn-e2e.log): the before and after `xen-hvmctx` dumps matched. The logs do not capture a post-restore guest verdict for this build.

The XTF hvm64 selftest passed on all three builds. The patched debug log also records a QMP connection reset during the selftest run.

<details>
<summary>Debug guest reads: slot 1 lost on stock Xen, preserved with the fix</summary>

Stock:

```text
(d1) PRE-SAVE guest MSRs (vcnt=8):
(d1)   var[0] base=0x00000000f0000000 mask=0x0000007ff8000800
(d1)   var[1] base=0x00000000f8000000 mask=0x0000007ffc000800
(d2) POST-RESTORE guest MSRs:
(d2)   var[0] base=0x00000000f0000000 mask=0x0000007ff8000800
(d2)   var[1] base=0x00000000f0000000 mask=0x0000007ff8000800
(d2) Fail: 7 variable MTRR range(s) corrupted across save/restore
(d2) Test result: FAILURE
```

Patched:

```text
(d1) PRE-SAVE guest MSRs (vcnt=8):
(d1)   var[0] base=0x00000000f0000000 mask=0x0000007ff8000800
(d1)   var[1] base=0x00000000f8000000 mask=0x0000007ffc000800
(d2) POST-RESTORE guest MSRs:
(d2)   var[0] base=0x00000000f0000000 mask=0x0000007ff8000800
(d2)   var[1] base=0x00000000f8000000 mask=0x0000007ffc000800
(d2) Success: all 8 variable MTRR ranges preserved across save/restore
(d2) Test result: SUCCESS
```

</details>

## Test environment

The tests booted Xen 4.23-unstable from `staging` at `fd1959f8f6f5`, built with GCC 13.3.0. Xen ran inside KVM with an Ubuntu 24.04 control domain and Linux `6.8.0-147-generic`. KSM was on in the outer host and off in the control domain.

Serial logs: [stock debug](xen-hvm-mtrr-save-1/serial-stock-debugy.log), [patched debug](xen-hvm-mtrr-save-1/serial-mtrr-debugy.log), and [patched release](xen-hvm-mtrr-save-1/serial-mtrr-debugn.log).

These runs did not test bare metal, Qubes OS packages, or migration between hosts. The observed effect stayed within the restored guest.

<details>
<summary>Models used</summary>

| Step | Model |
| --- | --- |
| Original finding and fix | Not recorded |
| Patch kit preparation | Gemini 4 Carbon, Claude Opus 5.5 |
| Patch kit review | Gemini 4 Carbon |
| Live tests | Claude Opus 5.5 |
| Later source and scope checks | GPT 6.3 Astra, Gemini 4 Neon, GPT 6.2 Sol |
| Proof page and evidence checks | GPT 6.2 Sol |
| Proof page review | Gemini 4 Neon |

</details>

Written with AI assistance: Claude Opus 5.5 ran the tests, GPT 6.2 Sol checked the logs and wrote this page, and Gemini 4 Neon reviewed it without recorded human verification.
