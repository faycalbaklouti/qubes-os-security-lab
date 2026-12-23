# Batch 8 evidence review

Two local defects are supported by source and the saved logs. Both trees show stale metadata immediately after a global audio/GUI reset. Only r44 has the deferred-template load failure. The latter can prevent an offline copy of the store from opening, but the test didn't restart qubesd or run a backup.

| Verdict | Count | Batch rows |
|---|---:|---|
| confirmed-source | 2 | 5, 7 |
| needs-live-verification | 1 | 1 |
| code-note | 4 | 3, 6 (parent length only), 10, 11 |
| duplicate | 2 | 2 (name case), 9 (same wave) |
| refuted | 0 | None |

Keep the name case with the existing qubes-mcp record. Count the feature API inconsistency once with Q44-G-0112-01. The separate count-limit report doesn't cover it.

The block fixture supplied its own exception. The PCI fixture supplied its own delay. The icon control never reached the second update. The UUID configuration comparison ran only on r44. These limits rule out treating the logs as live reproductions, not the possibility of a defect.

The count covers nine local evidence assessments. It does not certify nine end-to-end source audits or security determinations. I reviewed ordinary correctness, fixture provenance and local prior records, not new attack paths or exploitability. No harness reruns, remote tests, external searches, submissions or source edits. See [AUDIT.md](AUDIT.md) for scope and references and [VERDICTS.tsv](VERDICTS.tsv) for the row data.
