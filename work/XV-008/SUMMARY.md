# XV-008 summary

Second-family code review of the 21 leads from lanes XF44-0068 to XF44-0077 (Xen chunks X44-0068 to X44-0077; finders on Gemini 4 Neon), of a fixed-seed sample of their clean rows, and of their ledgers. Everything was read from the code: no test, no lab, nothing posted or queued.

## Verdicts

| Verdict | Leads | Count |
|---|---|---:|
| needs-lab | X44-0075-01 | 1 |
| code-note | X44-0070-01, X44-0072-02, X44-0072-03, X44-0072-04, X44-0072-05, X44-0073-02, X44-0073-04, X44-0073-05, X44-0074-02, X44-0074-03, X44-0075-02, X44-0075-04, X44-0075-05 | 13 |
| duplicate | X44-0069-01 (X44-0060-02), X44-0072-01 (X44-0031-04), X44-0073-01 and X44-0074-01 (XSA-551), X44-0073-03 (X44-0072-02), X44-0075-03 (X44-0078-02), X44-0077-01 (X44-0075-01) | 7 |
| refuted | none | 0 |
| confirmed-source | none | 0 |

Lanes XF44-0068, XF44-0071 and XF44-0076 had no leads. Similar code (VARIANTS.md): 63 xenidx runs plus direct greps found four new locations, all tied to the X44-0075-01 and X44-0075-05 patterns: V-008-01 (r43 read-only MMIO emulation, code-note), V-008-02 (shadow emulator, refuted because it isn't built for Qubes), V-008-03 (PV read-only MMIO, dom0 only, code-note) and V-008-04 (non-volatile `fnstcw`, code-note).

## What the orchestrator needs to know

1. X44-0075-01 is new and is the one lead that can reach Xen from a guest under Qubes defaults. A PV guest kernel that stores with an x87 instruction (for example `fsts`) through the read-only mapping of one of its own page-table pages sends Xen into writable-pagetable emulation. The emulator's `get_fpu()` macro records the FPU type before the call that fails on the missing hook, and the cleanup then calls the NULL `ops->put_fpu`. Under Qubes defaults the PV guests are the stub domains of HVM qubes. The code is the same in r43, r44 and dev-qubes of 2026-11-22. No XSA, tracker item or earlier lane covers it. The expected result on CPUs with SMEP is a host crash; the no-SMEP case was not evaluated. A lab test (described in VERIFY.md) decides it. If the test confirms it, it is a candidate security report under the project's claim bar: the attacker is a PV guest kernel (on Qubes a compromised stub domain), it crosses into the hypervisor, and the effect is a host crash. Shadow-paging builds (not Qubes) have the same path (V-008-02).
2. XSA-551 (CVE-2026-142568, the NULL `cpu_policy` in `pv_emulate_sw_interrupt()`) is still missing from both Qubes Xen packages. The lab clones show qubes-vmm-xen `main` 9b0525df4bcc with only `0500-xsa515.patch`, and `release4.3` 60777e871b5a ending at `0514-xsa552-4.19-2.patch`. The tracker already maps our superseded patch `11327-05` to it.
3. Tracker records contradicted by X44-0075-01: `work/EXP-U4/covered-clean.md:28` lists `ptwr_emulate_ops` among the ops tables audited as clean, and XV-009 `VERIFY.md:47` says PV64 callers cannot reach `x86emul_fpu()`. Both should be corrected when X44-0075-01 is recorded.
4. X44-0069-01 duplicates X44-0060-02, whose code-note verdict in XV-007 came from a Gemini pass. My reading agrees with code-note under Qubes defaults. On CPUs without unrestricted guest (Intel Nehalem class, or `unrestricted_guest=0`), a guest can make a fresh vCPU run emulated real-mode code before its first VM entry and hit `BUG()` through INVLPG with VPID 0.
5. X44-0073-04 (LOCK MOV CR adds 8 to any register number) is already fixed upstream by 7d48ef45b6 "x86/emul: Adjust handling of CR8_LEGACY". r44 and r43 predate it.
6. The other code-notes are emulator accuracy bugs whose effect stays inside the calling guest, or that need dom0 actions (X44-0070-01: TSC_AUX cache after S3 or CPU hotplug). Non-security findings stay in the tracker, so none of them is queued.

## Sample of clean rows

`awk -F'\t' '$7=="clean"' LEDGER.tsv | shuf -n 3 --random-source=<(yes 008)` per lane. XF44-0068 has 2 clean rows (both taken), and XF44-0072 and XF44-0074 have none (all their rows are leads), so 23 rows were taken. Agreement: 23 of 23 on the verdict. One reason is inaccurate: XF44-0075 `amd_like` says every emulation path sets a non-NULL `cpu_policy`, which XSA-551 disproves. The function itself is correct and the defect is recorded as X44-0073-01 and X44-0074-01, so it is not a redo. REDO.tsv therefore has only its header.

## Ledger checks

`ledger_check.py` passes on all ten ledgers (`OK X44-00nn rows=n`, exit 0; rows 2, 29, 20, 6, 4, 6, 1, 12, 15, 22). Every LEDGER.times exists with one line per function, at distinct times: XF44-0069 01:08-01:21, XF44-0070 01:05-01:15, XF44-0071 01:06-01:25, XF44-0072 01:19-01:28, XF44-0073 01:18-01:25, XF44-0075 01:08-01:21, XF44-0076 01:18-01:46 and XF44-0077 01:17-01:29 (UTC, 21 Dec). XF44-0068 (2 five-line functions, 60 s apart) and XF44-0074 (1 function) are too small to show a spread. Their lines are still per-function times, not one batch, so they are not flagged as written in one go.

## Model record

All steps of this run were done by Claude Opus 5.5 (from this session's transcript, counted at 03:36 UTC):

| Step | Model |
|---|---|
| Resume checks, lead verification, newer-code and duplicate checks | `anthropic/claude-opus-5-5` (20 assistant messages, 02:42:57Z-02:54:47Z), then `ai-gateway-anthropic/claude-opus-5-5` after a retry-engine route switch (same model) |
| Variant searches and their review, clean-row spot check, ledger and timing checks | `ai-gateway-anthropic/claude-opus-5-5` |
| VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, SUMMARY.md, STATUS | `ai-gateway-anthropic/claude-opus-5-5` (83 assistant messages up to 03:36Z) |

No refusal fallback answered any turn of this run. The earlier attempt of this lane (01:52-02:36Z, `attempt-1`) ran mostly on `ai-gateway/gemini/gemini-4-neon` and `gemini-4-carbon` through the refusal fallback and ended on proxy errors. None of its judgments were used. Its only reused output is the copy of the ten lane folders, which I fetched again and compared (identical).

## Hosts and files

aws2 `qubes-lab-aws2` (boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636) holds the trees, xenidx and ledger_check. The lab host `<cloud-host>` (boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88) holds the reviewer lane folders (read only), dev-qubes, qubes-vmm-xen, the tracker (read only) and this lane dir. No VM, build or background job was started.

Files in this lane dir: VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, SUMMARY.md, STATUS, NOTES.md (skills line and session notes), xenidx-runs.txt (raw output of the 63 xenidx runs), LEDGER-CHECKS.txt (ledger_check output, samples and LEDGER.times of the ten lanes).
