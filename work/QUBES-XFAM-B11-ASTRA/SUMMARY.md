# Batch 11 audit

All eight rows were checked against the local source snapshots, history and tracker. Three have source-confirmed results, one needs live verification, two are code notes, two are duplicates and none were refuted.

| Verdict | Batch entries | What the evidence establishes |
|---|---|---|
| confirmed-source | 3, 11, 12 | The optional DNF filter references an unimported name. Restore can exit before cleanup. The device result covers in-memory assignment and PCI lookup consistency only. |
| needs-live-verification | 8 | The test records a menu sync request. Its fake process cannot establish completion or a hang. |
| code-note | 4, 9 | The time estimate missed by one second. The import logger does not show a graphical prompt. Neither observation alone establishes a defect. |
| duplicate | 5, 7 | The tracker already records the IPv6 namespace result and the short-ID D-Bus environment behavior. |

Only entries 3 and 11 carry `[bug:low]`. The other six are ungraded. Seven source conditions appear in both trees. The eighth, classic Split GPG, appears only in the r44 inventory. Its `no` for r43 means missing source, not an unaffected installed package.

`AUDIT.md` gives the source and duplicate citations. `VERDICTS.tsv` preserves the original eight keys, including the combined device row. No harnesses were rerun, no live impact was assessed and no source trees were modified.
