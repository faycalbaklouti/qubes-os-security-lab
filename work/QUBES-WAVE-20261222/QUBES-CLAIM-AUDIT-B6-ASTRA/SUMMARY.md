# Batch 6 review

Only one distinct defect is confirmed here, and only locally: the menu cleanup code removed directories outside its test menu directory. None of the ten records supports a new security classification on this evidence.

done: 10/10 audited (1 confirmed-source, 5 needs-live, 2 code-note, 1 duplicate, 1 refuted)

| Verdict | Batch rows |
|---|---|
| confirmed-source | 1: local menu cleanup only |
| needs-live-verification | 2: resume, 4: address mapping, 9: concurrent copies on r43, 11: namespace replies, 12: dialogs and file logging |
| code-note | 5: restore permissions, 10: remaining firewall cases |
| duplicate | 3: fake-address validation and shared-list handling |
| refuted | 8: the claimed memory ceiling and causal comparison |

The memory fixture loses its stated ceiling during refresh. It also combines results from two different simulated systems. Keep the earlier timeout and shrinkage records, but don't count this as evidence of permanent memory use.

The duplicate count is for whole rows. Parts of other rows were already known. Advisory 25 covers the bind flags, H12 test C covers both DNS size cases, and EXP-U63 records the log write size. The GUI test did not display a dialog. The r43 snapshot has no file logger.

All ten quoted log blocks match the supplied logs. This was a read-only review of the pinned sources, fixtures, logs, history and local tracker, not an independent execution or live Qubes test. Rows 6 and 7 were already marked duplicate and are excluded.

See [AUDIT.md](AUDIT.md) for source references and evidence limits, and [VERDICTS.tsv](VERDICTS.tsv) for the ten grouped decisions. The release columns describe only the scoped observation, not a verified deployment impact.
