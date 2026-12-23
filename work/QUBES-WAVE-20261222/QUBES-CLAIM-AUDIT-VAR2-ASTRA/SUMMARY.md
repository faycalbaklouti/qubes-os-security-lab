# VAR-09 to VAR-18: partial audit

The evidence does not support ten new confirmed defects. Three narrower maintenance bugs hold up in source, and one report duplicates an existing advisory. No live Qubes test was performed.

| Verdict | Count | Reports |
|---|---:|---|
| confirmed-source | 3 | VAR-12, VAR-13, VAR-15 |
| needs-live-verification | 1 | VAR-17 |
| code-note | 5 | VAR-09, VAR-10, VAR-11, VAR-16, VAR-18 |
| duplicate | 1 | VAR-14 |
| refuted | 0 | None in full |

VAR-12 is an r44 property reload inconsistency, not an observed permanent daemon failure. VAR-13 concerns preload number conversion in both snapshots. The long maximum overlaps phase-one note L2. VAR-15 leaves two pipe descriptors open after a failed fork in both snapshots. The claim about delayed peer EOF does not follow.

VAR-14 is already in tracker advisory 02, line 166. The archived patch covers both set and delete events. All six VAR-17 clock fragments parse as XML, but the sweep did not establish what libvirt does with them.

All ten reports received an evidence review. The five code notes are limited to evidence or design checks, not independent vulnerability validation or affected-release determinations. No row establishes a security impact. `unknown` is not a negative finding.

See [AUDIT.md](AUDIT.md) for the fixture limitations, source references and prior records, and [VERDICTS.tsv](VERDICTS.tsv) for the machine-readable results.
