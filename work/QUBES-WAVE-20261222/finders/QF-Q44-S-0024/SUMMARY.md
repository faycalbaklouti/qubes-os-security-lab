# Summary — Chunk Q44-S-0024

- **Chunk:** `Q44-S-0024` (`r44`, class `S`, 188 lines, 6 files in `qubes-core-agent-linux/app-menu/`)
- **r43 comparison:** All 6 files are identical between `r43` and `r44`.
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-S-0024 LEDGER.tsv` exited `0` (`OK Q44-S-0024 rows=12`).
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (`PI_PROVIDER=ai-gateway`, `PI_MODEL=gemini/gemini-4-neon`, `PI_REASONING_LEVEL=xhigh`).

## Function Verdict Counts

| Category | Count |
| --- | ---: |
| Total functions | 12 |
| `clean` | 12 |
| `lead` | 0 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads by Confidence

- **High (0):** None
- **Medium (0):** None
- **Low (0):** None

## Key Takeaways

All 12 functions across the 6 files (`qubes-run-alacritty`, `qubes-run-gnome-console`, `qubes-run-gnome-terminal`, `qubes-run-terminal`, `qubes-session-autostart`, and `qubes-trigger-sync-appmenus.sh`) run inside guest VMs as session/launcher helpers and process no untrusted cross-boundary input under Qubes OS defaults. A few minor intra-VM non-security edge cases (missing `--` before `"$1"` in `qubes-run-terminal:6,11`, `OnlyShowIn` returning before `NotShowIn` in `qubes-session-autostart:63-66`, and `startswith` prefix check at `qubes-session-autostart:93`) are documented in `CHECKLIST.md`.
