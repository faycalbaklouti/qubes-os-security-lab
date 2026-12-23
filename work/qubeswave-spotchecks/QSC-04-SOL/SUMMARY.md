# QSC-04 independent spot check

Reviewed all 32 functions in the `r44` snapshot: 19 `agree`, 6 `clean-with-note`, and 7 `missed-defect`. Two of the seven were already noted in the first pass but classified as clean under its scope.

| Function | Code-correctness finding |
|---|---|
| `Qubes._migrate_labels` | A custom label can be recolored by the built-in gray label migration. |
| `Qubes.create_empty_store` | The existence check can go stale before the save lock is acquired. |
| `Qubes.load` | A parse failure skips store lock release. |
| `Backup.__init__` | Two backups created in the same second by one daemon can share an ID. |
| `VirtualDevice.__init__` | Omitting the port raises `AttributeError` despite the declared default. |
| `Rule.__hash__` | A rule's hash can change when it expires. |
| `sbdf_to_path` | A missing device can get a path when its root bus exists. |

See [SPOTCHECK.tsv](SPOTCHECK.tsv) for all verdicts in manifest order and [SPOTCHECK.md](SPOTCHECK.md) for source citations, caveats, and verification scope. The review used source inspection and isolated checks, not live Qubes tests. No source files were changed.
