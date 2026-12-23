# Audit Summary: Q44-S-0038

- **Chunk:** `Q44-S-0038` (`r44`, class `S`)
- **File:** `qubes-app-linux-split-gpg/qubes-gpg.sh:1-16`
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-S-0038 LEDGER.tsv` -> `OK Q44-S-0038 rows=1` (exit `0`)

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 1 |
| Clean | 1 |
| Lead | 0 |
| Unreachable | 0 |
| Not-built | 0 |

## Leads by Confidence

- **High:** 0
- **Medium:** 0
- **Low:** 0

No cross-boundary security leads were found. `qubes-app-linux-split-gpg/qubes-gpg.sh` is a 16-line VM-local `/etc/profile.d` environment setup snippet (not installed in `dom0`) that sets `QUBES_GPG_DOMAIN` from root-owned `/rw/config/gpg-split-domain` or defaults to `@default` for dom0 qrexec policy resolution, without consuming any attacker-controlled cross-boundary input.
