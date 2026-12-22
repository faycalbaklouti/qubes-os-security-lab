skills loaded: clear-human-communication, qubes-code-quality, qubes-description-quality, programming, git, omo-relay, bun 2026-12-22 19:04 UTC
No qubes-os-security-lab guide found under references/repos.

Owner: ops_sync.FILES maps each workstation source to its public export path.
Reuse: main() reads those sources and calls scrub() before packing and generating the restore manifest.
Sibling entries use ops/tools for scripts and instructions, ops/state for queues and saved data.
Places this patch will change: FILES only. Keep every other mapping, scanner and export path intact.

The existing tests exercise filters, staging checks and remote reads, not this restore layout.
Check the actual mapping for missing, misrouted, overwritten or retired destinations without calling main().
Only earlier snapshots of nine names were found; no workstation accesses are authorized.

Internal run record: openai/gpt-6.3-astra. The public-text check flagged internal paths and tool names, so these stay here. I resolved its W11 warning by listing the four unavailable files separately.

The 13-line diff applies to the script directory, not to the tracker root:

```sh
patch -s --fuzz=0 -o - base/ops_sync.py diffs/ops_sync.diff | cmp - staged/ops_sync.py
```

Snapshot sources relative to /srv/lanes/ on the lane host:

| Snapshot | Files |
|---|---|
| `MODEL-ROUTING-BEDROCK-20261222/staged/` | `test_model_routing.py` |
| `xenwave/orchestrator/coverage-fix3/` | `xenwave_coverage.py` |
| `EXP-U56/notes/` | `xen-AGENTS.md` |
| `xenwave/orchestrator/followups-fix3/ledger/` | `xenwave_prompts.py`, `xenlab.queue`, `xenwave.queue`, both TSVs and `xenwave-secondpass.json` |

Boot IDs: lane e8ad5338-df7d-4ce8-b79d-67546ebeb636; lab 843bd23c-1911-4b25-977e-80b053fa9928.
Staged ops_sync.py SHA-256: 99681b5e25191c61ab40997a41438938b3173c0b343fababa648eeae04462a65.
