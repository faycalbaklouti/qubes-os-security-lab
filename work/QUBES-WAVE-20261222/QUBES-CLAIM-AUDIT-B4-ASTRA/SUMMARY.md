# Batch 4 review

The ten entries do not establish ten new Qubes defects. Four support narrower source findings: inconsistent file-snapshot reads, missing image-converter cleanup, inherited agent descriptors and repeated icon lookups. None of the supplied logs establishes a new security impact on live Qubes.

| Verdict | Rows | Count |
|---|---|---:|
| confirmed-source | 4, 6, 10, 11 | 4 |
| needs-live-verification | 1, 2 | 2 |
| code-note | 3, 5 | 2 |
| duplicate | 8 | 1 |
| refuted | 9 | 1 |

Keep the preload report with phase-one core-admin L2. The oversized icon in row 11 is also old (GUI F4); only the event-handling finding counts there. Rows 7 and 12 were excluded as requested.

The strongest misleading measurements are the unserved socket in row 5 and the manually completed ID blacklist in row 9. Neither demonstrates the outage claimed. The block-device and firewall fixtures in rows 1 and 2 do not establish the claimed effects on a stock installation.

This was a local review of source, fixture design, existing logs and tracker history, not a new test run or exploit validation. No upstream status or deployed release was verified. See `AUDIT.md` for the evidence limits and `VERDICTS.tsv` for the ten machine-readable records.
