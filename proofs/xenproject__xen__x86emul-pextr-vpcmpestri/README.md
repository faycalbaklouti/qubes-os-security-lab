# Wrong results in Xen x86 emulation

Xen can leave old bits in the destination register when it emulates a byte or word extract. In 32-bit mode, it can also return the wrong string comparison index or mask.

## Byte and word extracts

Native `PEXTRB` and `PEXTRW` cleared the destination bits above the extracted byte or word. The emulator kept those bits in 14 of 14 tested register cases: seven legacy, VEX and EVEX encodings in both 32-bit and 64-bit modes. For example, the byte extract returned `0xdeadbe42` rather than `0x42`.

The [extract path](https://github.com/xen-project/xen/blob/779c0514aa27b5d6dc996d39f4c333fde9fa49fd/xen/arch/x86/x86_emulate/x86_emulate.c#L7206-L7233) runs the memory form in a stub even for a register destination. The stub writes only the extracted byte or word before the emulator writes back four bytes.

## String comparisons in 32-bit mode

Native 32-bit execution returned the same results with `VEX.W` set or clear. The [emulator path](https://github.com/xen-project/xen/blob/779c0514aa27b5d6dc996d39f4c333fde9fa49fd/xen/arch/x86/x86_emulate/x86_emulate.c#L7591-L7652) kept `VEX.W=1` in the stub and disagreed with hardware in all four tested cases, covering register and memory operands.

With the test inputs, `VPCMPESTRI` returned index 1 with carry set instead of index 16 with carry clear. `VPCMPESTRM` returned mask `0xfffe` instead of zero.

## What was tested

A userspace harness linked unmodified Xen emulator objects and compared the results with native execution on an Intel Xeon 6527P. The tests ran on December 22, 2026, with GCC 13.3.0 and KSM off.

Both mismatches appeared on [Xen staging `779c0514aa27`](staging.txt) and on [Xen 4.22.0 with Qubes packaging at `9b0525df4bcc`](qubes-build.txt). All 12 focused controls matched hardware on both builds, including memory-destination extracts and string comparisons with the expected operand width.

<details>
<summary>Native 32-bit results and focused test totals</summary>

```text
NATIVE 32-bit HW: VEX.W=1 -> VPCMPESTRI ECX=16 CF=0, VPCMPESTRM XMM0=0x0000
NATIVE 32-bit HW: VEX.W=0 -> VPCMPESTRI ECX=16 CF=0, VPCMPESTRM XMM0=0x0000
PEXTR SUMMARY: bugs_reproduced=14/14 controls_ok=8 controls_fail=0
VPCMPESTR SUMMARY: bugs_reproduced=4/4 controls_ok=4 controls_fail=0
```

</details>

The [upstream emulator suite](upstream-suite.txt) logged 159 passes and 11 skips before stopping at a separate EVEX `vmovq` failure. That [test case](https://github.com/xen-project/xen/blob/779c0514aa27b5d6dc996d39f4c333fde9fa49fd/tools/tests/x86_emulator/test_x86_emulator.c#L3998-L4023) sets `%xmm11`, but its encoded store reads `%xmm1`.

The focused traces omit run headers and internal labels. The suite transcript is unchanged.

## Limits

These tests show instruction-result mismatches in userspace. They did not exercise a running guest, test a fix or demonstrate a security impact.

## Models used

| Step | Model |
| --- | --- |
| Source checks, harness and tests | Neon |
| Proof page and log checks | Sol |
| Council review | Neon |

Models used: Neon is `ai-gateway/gemini/gemini-4-neon` and Sol is `openai/gpt-6.2-sol`.

Written with AI assistance: the models ran the diagnostic tests, checked the retained output against the source logs, and wrote and reviewed this page.
