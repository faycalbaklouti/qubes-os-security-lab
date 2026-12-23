# Audit Summary — Q43-D-0095

- **Chunk:** `Q43-D-0095` (`r43`, class `R43D`)
- **File:** `qubes-core-agent-linux/qubes-rpc/post-install.d/10-qubes-core-agent-features.sh:1-138` (138 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`)
- **Ledger check:** `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0095 LEDGER.tsv` -> `OK Q43-D-0095 rows=2` (exit 0)

## Counts
- **Total functions:** 2 (`<script-main>`, `advertise_systemd_service`)
- **clean:** 2
- **lead:** 0
- **unreachable:** 0
- **not-built:** 0

## Leads by Confidence
- **high:** 0
- **medium:** 0
- **low:** 0

No cross-boundary security leads were found. Both `<script-main>` and `advertise_systemd_service` run inside the guest VM via `/etc/qubes-rpc/qubes.PostInstall` (denied to peer qubes under default Qubes OS policy), take no stdin/argv/`QREXEC_*` input, quote all shell expansions over root-owned system files and hardcoded service tuples, and emit feature requests that dom0 treats as untrusted and re-validates in `qubes/api/misc.py`, `qubes/ext/core_features.py`, and `qubes/ext/services.py`.
