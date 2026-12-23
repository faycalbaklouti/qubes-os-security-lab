# Sweep 4 audit

VAR-26 is already tracked as EXP-U36-05 and EXP-U63-05. The 4.4 records show a stale cached value and a policy evaluation using the old target while the disposable was halted. They don't show a call delivered to the wrong target or a 4.3 run of that case.

| Verdict | Count | Records |
|---|---:|---|
| confirmed-source | 1 | VAR-27: the template handler subscribes to set events only |
| needs-live-verification | 2 | VAR-25: file contents after an error; VAR-28: socket behavior beyond the helper check |
| code-note | 1 | VAR-29: no explicit local close, but no measured descriptor leak |
| duplicate | 1 | VAR-26: named disposable's cached default |
| refuted | 0 | None in full |

The source observations apply to both snapshots except for VAR-25's image handling, which is r44-only. Release flags in [VERDICTS.tsv](VERDICTS.tsv) describe source, not installed systems. [AUDIT.md](AUDIT.md) gives the citation corrections and prior records. This was a local review only, with no new runtime testing or security-impact assessment.
