# Batch 10 local evidence review

Only two entries support distinct source-level defects in both pinned trees: the default-kernel directory check and the seven-underscore device identity round trip. Both are `[bug:low]` for the local result only.

| Verdict | Count | Batch entries |
|---|---:|---|
| confirmed-source | 2 | #3, #7 |
| needs-live-verification | 4 | #5, #6, #9, #12 |
| code-note | 1 | #8 |
| duplicate | 2 | #2, #11 |
| refuted | 1 | #1 |

The policy matcher in #1 behaves as both upstream test suites expect. In #8, the parser resolves a name, but the tested manual mode cannot reach collection insertion. The four unresolved fixtures substitute a socket for a device, a recorder for interface setup, forced PTY ordering for domain timing, or a return marker for client cleanup.

Keep #2 with `EXP-U17-02` and #11 with `audit/phase1/qubesdb.md` section 6. The latter adds a list-to-read regression example. In #7, only `Q44-G-0094-03` counts. The companion `Q44-G-0095-01` repeats `Q44-G-0094-01` and `U2-01`. Entries #4 and #10 were excluded.

Of 88 excerpt lines, 73 match literally and 15 are edited. The r43 input-proxy checkout is absent. For #11 and #12, the relevant r43 source matches r44, but only r44 has a build log. No harness was rerun, no input was edited and no live impact was assessed.

[Entry notes and source references](AUDIT.md) · [Machine-readable verdicts](VERDICTS.tsv)
