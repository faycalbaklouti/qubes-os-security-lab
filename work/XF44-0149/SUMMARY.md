# SUMMARY: XF44-0149 (chunk X44-0149, r44 xen/arch/x86/nmi.c:1-607)

## Counts

| Functions | clean | lead | unreachable | not-built |
|---:|---:|---:|---:|---:|
| 25 | 1 | 1 | 23 | 0 |

`ledger_check.py X44-0149 LEDGER.tsv` prints `OK X44-0149 rows=25`. LEDGER.times has one line per function, written as each was read, from 02:41:05Z to 02:56:30Z on 21 Dec.

Most rows are `unreachable` because every function in this file is one of these: `__init` boot code, a dom0 or serial-console debug path (keyhandlers, S3, microcode), dead code (`reserve_lapic_nmi`, `release_lapic_nmi`, `enable_lapic_nmi_watchdog`), or watchdog code that runs only with the non-default `watchdog` command-line option. `watchdog_disable()` is `clean`: it is a single atomic increment reached from dom0 paths and terminal panic paths.

## Leads by confidence

| Lead | Where | Defect | Trigger under Qubes defaults |
|---|---|---|---|
| X44-0149-01 | xen/arch/x86/nmi.c:497 | low | low |

X44-0149-01: `nmi_watchdog_tick()` adds every NMI to the stuck-CPU counter before it checks whether the perf counter overflowed. With `watchdog` on, a burst of 4 to 9 extra NMIs on one CPU within one second (the default threshold is `5 * nmi_hz`) reaches `fatal_trap()` and crashes the host. Under Qubes defaults the watchdog is off and no domain can turn it on. The only threat-model source of extra NMIs is a passthrough device whose errors the platform turns into SERR#/IOCHK# NMIs, and I couldn't establish whether that happens (unknown). The code is identical in r43 and in the newest upstream.

Not a lead: r44 lacks upstream fix dc5a77c6c4 for the P6 counter width at nmi.c:324. It is host-only and needs the non-default watchdog. It is recorded in FINDINGS.md, "Other observations".

## scope.tsv correction

The reachability note ("PCI SERR and IOCHK NMIs can come from a passthrough device") describes traps.c, where `do_nmi()`, `pci_serr_error()` and `io_check_error()` live. Under Qubes defaults this file behaves as D0/BOOT; it is G only on hosts booted with `watchdog` (FINDINGS.md, last section).

## Duplicates and submissions

There is nothing to submit. The lead is a low-priority hardening note with no demonstrated security impact, and non-security submissions are stopped. docs/submissions.md and a tracker grep show no earlier item on nmi.c. No proof-for-publish folder and no queue item.

## Models used (from this session's transcript)

| Step | Model |
|---|---|
| Lane configured model | ai-gateway/gemini/gemini-4-neon (xhigh); it failed at the start and did no work |
| Setup, reading the chunk, ledger rows 1-23 (parse_watchdog to do_nmi_trigger), drafting of the lead verdict | ai-gateway/gemini/gemini-4-carbon (retry-engine fallback) |
| Ledger rows 24-25 (do_nmi_stats, register_nmi_trigger), ledger gate, lead investigation (r43 comparison, upstream log and blame, xenidx variants, the dc5a77c6c4 check), CHECKLIST.md, FINDINGS.md, SUMMARY.md, STATUS | ai-gateway-anthropic/claude-opus-5-5 (retry-engine fallback) |

No fix code and no submitted text were written. skills loaded: none needed (source review only, no code edits and no text to be posted).
