# XV-043 summary

I reviewed the 12 leads that the Gemini 4 Neon finder lanes for the boot-class chunks X44-0324 to X44-0333 noted. They come from XF44-0325, XF44-0326, XF44-0328, XF44-0329, XF44-0330 and XF44-0332; XF44-0324, XF44-0327, XF44-0331 and XF44-0333 noted none. Every lead has a verdict line at the top of VERIFY.md. None is a new guest-reachable defect with an effect on Xen, the host or another qube under Qubes defaults. One repeats a needs-lab lead that an earlier verifier holds. Five are new code-notes, all reachable only from trusted firmware data at boot.

## Verdicts

| Verdict | Leads |
|---|---:|
| duplicate | 7 |
| code-note | 5 (X44-0328-01, X44-0328-02, X44-0329-01, X44-0330-02, X44-0332-01) |
| refuted | 0 |
| needs-lab | 0 |
| confirmed-source | 0 |

The 7 duplicates:

- **X44-0190-02 (XV-020, needs-lab), 1 lead:** X44-0325-01, the RCU idle window in `mwait_idle()`. XV-020 named this function and these lines. My reading is needs-lab, as theirs.
- **X44-0259-02 (XF44-0259, XV-035 code-note), 5 leads:** X44-0325-02 and X44-0326-01 to X44-0326-04, the after-boot ACPI probe of Qubes patch 0625. XF44-0259 had already listed all four fault sites and checked them in the built `xen-syms`. My reading is code-note.
- **Upstream a6bc1a68b0, 1 lead:** X44-0330-01, the EDD string padding. It is in 4.22.1 as 29f64dfca2. My reading is code-note.

VARIANTS.md adds one location, V-043-01. `pvh_add_mem_range()` has the same merge bug as X44-0329-01. Upstream already fixed it (5dbe9edbbf, in 4.22.1 as 9f62a1b12a), but r44 lacks the fix. It reaches only a PVH dom0, which Qubes doesn't use.

## What the orchestrator may want to act on

1. **The tracker note for X44-0259-02 should also cover r43.** In r43's version of the patch (0627), the `__init` `hpet_broadcast_init()` call is the only fault on the path. It is reachable with `mwait-idle-acpi` plus `arat=0` on an Intel CPU that the built-in table doesn't cover. EXP-U16's note "CPUs that reach it have ARAT" misses the `arat=` option, which both trees have (cpu/common.c:31-32). Both options are opt-in, and only dom0 triggers the path.
2. **X44-0329-01 is the host-side twin of an upstream fix.** `e820_add_range()` lowers an entry's start without growing its size, exactly as `pvh_add_mem_range()` did before 5dbe9edbbf, and the fix is the same one line. It is a non-security finding from code analysis, so it belongs in a tracker note. dev-qubes still has the bug.
3. **Two fixes in these files reach R4.4 only with 4.22.1.** They are the EDD padding fix (X44-0330-01) and the PVH E820 merge fix (V-043-01). Both are already on the tracker's stable-4.22 list (rows 78 and 51).
4. **The four other firmware-only code-notes** (X44-0328-01, X44-0328-02, X44-0330-02, X44-0332-01) matter only on broken firmware, and X44-0332-01 only with `dom0=pvh` as well. One tracker note on boot-time table parsing would cover them. For X44-0328-02, Linux's copy of the parser already has both missing length checks.
5. **Nine of the ten ledgers were written in one go** (REDO.tsv). Their leads and sampled rows held up, so the orchestrator may weigh this as a process finding rather than as missing review.

## Spot check and ledgers

The fixed random source (`shuf -n 3 --random-source=<(yes 043)`) gave 4 clean rows: the only one from XF44-0324, and three of the four from XF44-0331. The other eight lanes have no clean rows. Their non-lead rows are all `unreachable`, which these lanes used for boot-only and dom0-only code. I agree with all four sampled rows (SPOTCHECK.tsv), and none misses a guest-supplied value. In XF44-0332's ledger, the `unreachable` row for `pvh_add_mem_range()` already names the truncation that became V-043-01 and its upstream fix.

`ledger_check.py` passes for all ten ledgers (`OK <chunk> rows=<n>`).

LEDGER.times has one line per function in every lane, but none is spread over its session:

| Lane | Rows | Spread of the times | Session (started.at to last transcript write) | Result |
|---|---:|---|---|---|
| XF44-0324 | 22 | 10 s (07:29:03Z to 07:29:13Z) | 07:22:30Z to 07:31:33Z | REDO |
| XF44-0325 | 9 | 0 s (07:34:53Z) | 07:22:34Z to 07:38:37Z | REDO |
| XF44-0326 | 13 | 0 s (07:33:14Z) | 07:22:37Z to 07:37:25Z | REDO |
| XF44-0327 | 1 | one row (07:29:31Z) | 07:22:41Z to 07:31:59Z | not applicable: a one-function chunk can't show a spread |
| XF44-0328 | 19 | 0 s (07:38:54Z) | 07:22:45Z to 07:42:03Z | REDO |
| XF44-0329 | 30 | 0 s (07:41:39Z) | 07:22:49Z to 07:44:37Z | REDO |
| XF44-0330 | 27 | 1 s (07:32:43Z to 07:32:44Z) | 07:22:52Z to 07:35:55Z | REDO |
| XF44-0331 | 17 | 0 s (07:38:36Z) | 07:28:15Z to 07:41:03Z | REDO |
| XF44-0332 | 25 | 0 s (07:38:39Z) | 07:28:18Z to 07:41:06Z | REDO |
| XF44-0333 | 2 | 0 s (07:35:01Z) | 07:28:22Z to 07:36:40Z | REDO |

## Models

| Step | Model (from the transcripts) |
|---|---|
| First review of all ten chunks (findings, ledgers, class notes) | Gemini 4 Neon (`gemini/gemini-4-neon`), every assistant message in each lane's `out.jsonl` on aws2: 18, 24, 22, 16, 29, 41, 21, 23, 21 and 14 messages for XF44-0324 to XF44-0333 |
| Memory-reflection runs inside those lanes (not review work) | `anthropic/claude-opus-5-5`, one or two `reflection-run-1` records per lane (none in XF44-0333) |
| This second review: lead verification, newer-code and duplicate checks, variant searches, spot check, ledger checks, every file in this lane dir | Claude Opus 5.5 (`claude-opus-5-5`), every assistant message of this lane (51 when SUMMARY.md was written); no refusal fallback answered |

The two families are independent: no finder lane has an assistant message from Claude, and this lane has none from Gemini.

## Files

VERIFY.md, VARIANTS.md, SPOTCHECK.tsv, REDO.tsv, XENIDX-RUNS.txt (the 33 `xenidx.py` runs), this SUMMARY.md, and STATUS. This lane prepared nothing to publish, post or queue: no proof-for-publish folder and no judge items.
