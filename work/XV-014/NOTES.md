# XV-014 lane notes

model: claude-opus-5-5 (PI_MODEL=claude-opus-5-5, PI_PROVIDER=anthropic), reasoning max
host: aws2 qubes-lab-aws2 boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636; lab host <cloud-host> boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88
skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-21T03:29:54Z
guide read: xen (qubes-code-quality/references/repos/xen.md) 2026-12-21T03:29:54Z

work log (all on aws2 unless stated; lab host only read, plus writes to R/XV-014):
- read the 32 LEAD headers and claims, then the code in r44, r43, dev-qubes 119f9b8f47 and upstream staging 4d908c5ec8 / stable-4.22 / stable-4.19 (setup clone on aws)
- matched fixes by grepping each branch for the fix's own code; checked tracker records and earlier XV lanes (XV-001B, XV-002, XV-012) for the same code
- variant search: tmp/xenidx_batch.py (20 similar + 64 query runs, k=12, one index load), plus targeted greps; output xenidx-runs.tsv
- spot checks: shuf -n 3 --random-source=<(yes 014) on the clean rows of each LEDGER.tsv (tmp/sample.sh)
- ledger gate: ledger_check.py on all ten ledgers (all OK); LEDGER.times reviewed per lane
- no refusal, no fallback; finished 2026-12-21T04:30:50Z
