# Audit Summary — Q44-G-0118

- **Chunk:** `Q44-G-0118` (`tree r44`, class `G`)
- **Scope:** `qubes-core-admin/qubes/storage/callback.py:1-673` (673 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0118 LEDGER.tsv` -> `OK Q44-G-0118 rows=59` (exit 0)

## Verdict Counts

| Category | Count |
| --- | ---: |
| Total functions | 59 |
| `clean` | 59 |
| `lead` | 0 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads by Confidence

- **High:** 0
- **Medium:** 0
- **Low:** 0

No cross-boundary security leads were found in `qubes-core-admin/qubes/storage/callback.py`. The callback storage pool driver is opt-in (configured only via dom0-owned `/etc/qubes_callback.json`, absent by default), its pool management RPCs (`admin.pool.*`) are denied to non-dom0 qubes under default Qubes OS policies (`include/admin-global-rwx` / `include/admin-global-ro`), all reachable volume arguments are validated upstream and quoted with `shlex.quote()` in `CallbackPool._callback`, and `subprocess.CalledProcessError` details are withheld from Admin API clients by `qubesd`. Four dom0-only functional/persistence caveats (non-persistent `ephemeral_volatile`/`revisions_to_keep` via `admin.pool.Set.*`, missing `_cb_requires_init` guards in synchronous `list_volumes`/`get_volume`/`revisions`, uncalled `CallbackPool.destroy` and partial error rollback, and `ZFSVolume` `isinstance` mismatch) are recorded in `FINDINGS.md` and `CHECKLIST.md` as non-security observations.
