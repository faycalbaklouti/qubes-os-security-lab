# XV-004 summary: second review of XF44-0028 to XF44-0037

This lane re-checked, from the code alone, all 35 leads that the Gemini 4 Neon finder lanes XF44-0028 to XF44-0037 noted in chunks X44-0028 to X44-0037 (r44 `vpmu_intel.c`, `cpuid.c`, `emul-i8254.c`, `hvm/asid.c`, `hvm/domain.c`, `hvm/emulate.c`, `hvm/hpet.c`, `hvm/hvm.c`). It also ran the variant search, re-reviewed 27 sampled clean ledger rows, and checked the ledgers. No test was run and nothing was posted or queued.

## Verdicts

| Verdict | Count | Leads |
|---|---:|---|
| needs-lab | 3 | X44-0030-02, X44-0034-01, X44-0035-01 |
| confirmed-source | 0 | |
| code-note | 25 | the 6 vPMU leads other than -05, X44-0030-01/-03, X44-0031-02/-04/-05/-06/-07, X44-0032-02/-03, X44-0033-01, X44-0034-02/-03/-04/-06, X44-0036-01, X44-0037-01/-02/-03/-05 |
| duplicate | 6 | X44-0031-01 (XSA-510), X44-0031-03 (V-PILOT-01), X44-0032-01 (X44-0031-04), X44-0034-05 (EXP-U4-03), X44-0036-02 (ENTRY-XEN-20261217 LEAD-01), X44-0037-04 (EXP-U19-03) |
| refuted | 1 | X44-0028-05 |

The three needs-lab leads, most serious first:

- **X44-0035-01** (`dm.c` `inject_event()`): a stub domain's `XEN_DMOP_inject_event` with a software interrupt and `insn_len` 0 can reach the release-build `BUG_ON()` in `get_instruction_length()` (`vmx.c:3209`). This needs a target vCPU in 32-bit code with a task gate at that vector, on an Intel CPU that accepts zero-length injection. The missing validation itself is our earlier EXP-U19-05, which concluded that only the target crashes; the same wave's X44-0060-01 describes this chain from `vmx.c`. The held EXP-U19-05 fix does not check `insn_len`.
- **X44-0034-01** (`hpet.c` / `vioapic.c` / `vpt.c`): `vhpet.lock` is taken before `irq_lock` in `hpet_write()`, and `irq_lock` before `vhpet.lock` in `vioapic_write_redirent()` through `pt_adjust_global_vcpu_target()`. A 2-vCPU HVM qube with default emulation (sys-net, sys-usb) can then hang two physical CPUs inside Xen. The vRTC has the same inversion. The same wave's X44-0050-02 and X44-0064-04 found it from the other side; there is no earlier record and no upstream fix.
- **X44-0030-02** (`hvm/domain.c` `arch_set_info_hvm_guest()`): `VCPUOP_initialise` can set CR4.PKE without the XSA-220 step that adds PKRU to `xcr0_accum`, so that vCPU's PKRU is never switched and it reads the PKRU of whatever ran before it on the pCPU, possibly another domain. Reachable by any HVM or PVH qube on PKU hardware.

VERIFY.md describes what a test should observe for each of them.

Other points for the orchestrator:

- XSA-510 is still missing from both Qubes patch queues (r44 `main` and r43 `release4.3`). That is known and recorded (tracker `work/ENTRY-XEN-20261217/reviews.md` R17), and dev-qubes has the fix.
- X44-0030-01 (ASID generation reset on S3 or CPU online, SVM only) is kept as a code-note because only dom0 arms it and the coincidence it needs cannot be steered. If it ever happened, the effect would cross domains, so it is worth a Xen hardening note.
- Many code-notes are debug-only assertions a guest can reach: X44-0031-03/-04/-05, X44-0032-03, X44-0034-02/-03, X44-0037-03. Qubes ships release builds.
- Same-wave overlaps, for whoever verifies those lanes: X44-0031-04 matches X44-0072-01, X44-0034-01 matches X44-0050-02 and X44-0064-04, X44-0034-02 matches X44-0064-06, X44-0037-02 matches X44-0041-02, X44-0037-03 matches X44-0101-02, X44-0035-01 matches X44-0060-01 (and X44-0046-03 for SVM), X44-0028-06 relates to X44-0027-07, and X44-0032-02 to X44-0087-04.

## Variants

102 xenidx runs gave one new location, V-004-01: `amd_vpmu_dump()` (`vpmu_amd.c:433`) dereferences the context before checking that it is allocated and takes no lock, the AMD twin of X44-0028-07. Code-note, since vPMU is off under Qubes defaults and only dom0 can press the debug key. VARIANTS.md lists the hits checked for every lead.

## Sample of clean rows and ledgers

- Spot check: 27 rows (3 for each of the 9 lanes with clean rows, chosen with `shuf -n 3 --random-source=<(yes 004)`). I agree with all 27 (27/27). XF44-0028 has no clean rows (8 lead, 13 unreachable, all vPMU code), so nothing was sampled there. Four rows carry a note the reviewer had already made or that changes nothing (`hpet_get_comparator`, `hvm_combine_hw_exceptions`, `_hvm_map_guest_frame`, `hvm_task_switch`).
- `ledger_check.py` passes on all 10 ledgers (`OK <chunk> rows=<n>`).
- `LEDGER.times`: every file has one line per ledger row with matching names, spread over 6 to 27 minutes of each session. XF44-0029, -0031, -0032 and -0035 wrote rows in batches of up to 9 at one timestamp, but no ledger was written in one go.
- REDO.tsv therefore has only its header.

## Models used, from the transcripts

| Step | Model |
|---|---|
| Leads and ledgers (finder lanes XF44-0028 to XF44-0037) | Gemini 4 Neon (`gemini/gemini-4-neon`, ai-gateway, xhigh) for every review message; each transcript also has one background memory-reflection run on Claude Opus 5.5 that did no review work |
| Verification, variant review, spot check, ledger checks, all text in this lane | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, max), every assistant message of this lane (no refusal fallback answered) |
| Variant ranking | xenidx index model `Qwen/Qwen3-Embedding-0.6B` (local, no API) |

## Files (R/XV-004/ on the lab host)

VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, this SUMMARY.md, NOTES.md (hosts, boot ids, skills), `variants/run.py` and `variants/raw.tsv` (the 102 runs), STATUS.

`style-check` was not run: it accepts only texts meant for posting (PR bodies, issues, comments, replies, mail, commits, branches), and this lane prepares none.
