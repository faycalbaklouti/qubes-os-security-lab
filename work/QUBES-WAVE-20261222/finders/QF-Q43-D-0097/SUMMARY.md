# Audit Summary: Q43-D-0097

- **Chunk:** `Q43-D-0097`
- **Tree / Class:** `r43` / `R43D`
- **Target:** `qubes-core-agent-linux/vm-systemd/user-environment-generators/30-qubes.sh:1-6` (6 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0097 LEDGER.tsv` -> `OK Q43-D-0097 rows=1` (exit 0)

## Counts
- **Functions:** 1
- **clean:** 1
- **lead:** 0
- **unreachable:** 0
- **not-built:** 0

## Leads by Confidence
- **high:** 0
- **medium:** 0
- **low:** 0

## Notes
- `30-qubes.sh` is a 6-line POSIX shell systemd user-environment generator installed inside guest VMs (`/usr/lib/systemd/user-environment-generators/30-qubes.sh` on Fedora/RPM, `/lib/systemd/user-environment-generators/30-qubes.sh` on Debian). It checks `[ -f /run/qubes-service/minimal-netvm ] || [ -f /run/qubes-service/minimal-usbvm ]` and outputs `GIO_USE_VFS=local`. No untrusted cross-boundary input reaches this script and no security defect is present.
- Comparison against `r44`: `r43` includes the `|| [ -f /run/qubes-service/minimal-usbvm ]` condition (consistent with `r43`'s `vm-systemd/user/gvfs-daemon.service.d/30_qubes.conf`), whereas `r44` only checks `minimal-netvm`. Both are clean.
