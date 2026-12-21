# XV-019 summary

Second-family review of the leads that the Gemini lanes XF44-0176 to XF44-0185 noted in chunks X44-0176 to X44-0185, plus a sample of their clean rows. Four of the seven leads are real defects that a lab test should confirm, one duplicates an earlier lead, and two are refuted. All 29 sampled clean rows hold up. Two lanes are listed for a redo only because the LEDGER.times rule catches small chunks.

skills loaded: clear-human-communication 2026-12-21T05:31Z (lane notes only; no code, patch or submitted text was written, so the code and description skills weren't needed)

## Verdicts

| Verdict | Leads | Variants |
|---|---:|---:|
| needs-lab | 4 | 0 |
| duplicate | 1 | 0 |
| refuted | 2 | 1 |
| code-note | 0 | 0 |
| confirmed-source | 0 | 0 |

| Lead | Verdict | What it is |
|---|---|---|
| X44-0179-01 | needs-lab | While the TLB clock wraps (reads 0), `accumulate_tlbflush()` skips the safety flush for pages freed before the wrap. Same defect as X44-0137-01, which has no XV verdict yet; treat both as one lab item. |
| X44-0179-02 | duplicate X44-0041-04 | The ioport/iomem deny paths call `memory_type_changed()` only when it does nothing. XV-005 judged it code-note; the dead call is in r43 too, which XV-005's note didn't say. |
| X44-0180-01 | needs-lab | A flush IPI taken in the middle of a PV guest's CR4.FSGSBASE 0-to-1 write can leave `info->cr4` claiming FSGSBASE while `%cr4` has it clear, so Xen's next RD/WRGSBASE raises #UD (host crash). Needs a CPU without INVPCID or `invpcid=0`, and global pages in the PV vCPU's CR4. |
| X44-0180-02 | needs-lab | On Intel CPUs where Xen skips the idle MSR_SPEC_CTRL write (eIBRS parts, and pre-eIBRS parts with SMT off in firmware), idle still turns on shadowing with value 0, so an interrupt taken inside the idle window leaves MSR_SPEC_CTRL at 0 instead of Xen's IBRS value until the next guest transition. Introduced by upstream `ffc7694e0c` (2022). |
| X44-0181-01 | needs-lab | `local_irq_restore()` has had no `"memory"` clobber since `e5fc6434d7` (2013). Whether any IRQ-off section in the shipped build got miscompiled needs a disassembly check. |
| X44-0181-02 | refuted | The empty `smp_mb__{before,after}_atomic()` macros sit only next to operations that are already ordered. |
| X44-0185-01 | refuted | Under Qubes defaults Xen runs in x2APIC mode, where the shorthand IPI has no busy window; in xAPIC mode the code shows no wrong result. |
| V-019-01 | refuted | `sti_mwait_cli()` has the same missing clobber as X44-0181-01 but turns interrupts off again within the asm. |

None of the seven locations is changed in dev-qubes `119f9b8f47` or in upstream staging `4d908c5ec815` (19 Dec 2026), and all of them have the same code in r43.

## Clean-row sample

I drew three clean rows per lane with `shuf -n 3 --random-source=<(yes 019)`; XF44-0182 has only two functions, so 29 rows in all. I agree with all 29 (`SPOTCHECK.tsv`). One row, `write_gs_shadow` in XF44-0179, is correct as a function, but its FSGSBASE test trusts the cached CR4 that X44-0180-01 can make stale.

## Ledger checks

`ledger_check.py` passes for all ten lanes (`OK` with 25, 55, 10, 53, 62, 13, 2, 16, 8 and 23 rows). Each LEDGER.times has one line per ledger row. I applied the times rule as written, treating three minutes as "a few":

| Lane | Rows | Distinct times | Span | Session |
|---|---:|---:|---:|---:|
| XF44-0182 | 2 | 2 | 1.2 min | 12 min |
| XF44-0183 | 16 | 16 | 2.5 min | 14 min |
| XF44-0184 | 8 | 5 | 4.2 min | 13 min |
| others | 10 to 62 | 7 to 53 | 6 to 19 min | 12 to 31 min |

XF44-0182 and XF44-0183 are in `REDO.tsv` with the reason `ledger written in one go`. Their rows have distinct times (6 to 19 seconds apart in XF44-0183, 70 seconds in XF44-0182), so they look written one at a time. The spans are short because one chunk has two functions and the other is 16 instances of a single 20-line macro, and my spot checks agree with all their sampled verdicts. A redo of these two adds little, and the orchestrator may waive it. XF44-0176, XF44-0177 and XF44-0180 wrote some rows in batches (up to 9, 14 and 13 rows with the same second) but over 13 to 19 minutes, so the rule doesn't catch them.

## Earlier records this review touches

X44-0137-01 (R/XF44-0137/FINDINGS.md:16) is the same TLB-clock defect as X44-0179-01, and no XV lane has judged it. X44-0041-04 (R/XF44-0041/FINDINGS.md:274) covers X44-0179-02. The tracker page `audit/tcb/novel-microarchitectural-flaws-qubes-xen.md:223` calls the SPEC_CTRL shadowing verified clean, which X44-0180-02 contradicts for the idle path on Intel. XSA-511 (`ed7e656e6c`) is still missing from both trees, as XV-014 already recorded; it doesn't change the X44-0179-01 comparison. Upstream `c42bb919d5` (Jan 2026) removed the 10-bit TLB-clock wrap from debug builds. A lab build that restores it would make the X44-0179-01 window frequent.

Not checked: xen-devel message bodies. xenbits and lore answered with a bot challenge, so I searched only the subject lines in the tracker's archived xen-devel indexes (2025-03 to 2026-12). None matches these defects. No test, harness or demonstration code was run or written, as the brief requires.

## Model record

| Step | Model |
|---|---|
| Lead verification, variant search, clean-row spot checks, ledger and times checks, all notes in this lane | `anthropic/claude-opus-5-5` |
| Reviewer lanes XF44-0176 to XF44-0185 (for independence) | `ai-gateway/gemini/gemini-4-neon` only |

From this lane's own transcript (`out.jsonl`), all 487 assistant-message records name `anthropic/claude-opus-5-5`, and no refusal-fallback model answered. Two earlier attempts at this turn were stopped by the provider's policy check and re-run on the same model. The reviewers' transcripts name only Gemini 4 Neon, so this review comes from another model family.

## Files

On the lab host in R/XV-019/: `VERIFY.md`, `VARIANTS.md`, `SPOTCHECK.tsv`, `REDO.tsv`, `SUMMARY.md`, `xenidx-runs.txt` and `STATUS`. No proof folder or judge queue item was prepared: nothing here is ready to send, and the needs-lab items go to a lab lane first.
