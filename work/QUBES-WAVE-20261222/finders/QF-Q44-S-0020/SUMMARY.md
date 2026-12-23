# Audit Summary — Chunk Q44-S-0020

- **Chunk:** `Q44-S-0020` (`r44`, class `S`, `qubes-core-admin/qubes-rpc-policy/generate-admin-policy:1-85`)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-S-0020 LEDGER.tsv` -> `OK Q44-S-0020 rows=3` (exit `0`)

## Function Counts
- **Total functions:** 3
- **clean:** 3 (`<module-top>`, `write_default_policy`, `main`)
- **lead:** 0
- **unreachable:** 0
- **not-built:** 0

## Leads by Confidence
- **high:** 0
- **medium:** 0
- **low:** 0

## Key Notes
- `qubes-core-admin/qubes-rpc-policy/generate-admin-policy` is a build-time tool invoked only during `make install` (`qubes-core-admin/Makefile:185-197`) to generate `$(DESTDIR)/etc/qubes/policy.d/90-admin-default.policy`; it is not packaged into dom0 (`rpm_spec/core-dom0.spec.in`) and has no runtime exposure to untrusted qubes.
- All 89 `@qubes.api.method` classifiers in `qubes/api/admin.py` (in both `r44` and `r43`) were verified to have valid `scope` (`local`/`global`) and `read`/`write`/`execute` flags mapping mutating/executing operations to `rwx` and read-only operations to `ro`, with all four default include files shipping empty of `allow`/`ask` rules.
- The only difference between `r43` and `r44` in this file is renaming the parameter `clasifiers` -> `classifiers` in `write_default_policy` (no behavioral difference).
