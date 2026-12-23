# Audit Summary: Q44-S-0034

- Chunk: `Q44-S-0034` (`r44`, class `S`, 495 lines across 7 files in `qubes-core-agent-linux/vm-init.d/`)
- Model run: `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- Ledger check: `python3 /srv/lanes/qubeswave/ledger_check.py Q44-S-0034 LEDGER.tsv` -> `OK Q44-S-0034 rows=29` (exit 0)

## Verdict Counts

| Category | Count |
| --- | ---: |
| Total functions | 29 |
| `clean` | 26 |
| `lead` | 0 |
| `unreachable` | 3 |
| `not-built` | 0 |

## Leads by Confidence

- `high`: 0
- `medium`: 0
- `low`: 0

## Notes

All 7 files in `qubes-core-agent-linux/vm-init.d/` are legacy SysVinit scripts (byte-for-byte identical in `r43` and `r44`) that are deleted in Fedora/RHEL/openSUSE RPM builds (`rpm_spec/core-agent.spec.in:542`), omitted in Debian/Whonix builds (`debian/rules:20`, `Makefile:281`), and inert under systemd on Arch Linux (`archlinux/PKGBUILD.in:112`).

Three functions containing defects if executed on a legacy SysVinit VM were marked `unreachable` rather than leads because none can be reached under Qubes OS defaults:
1. `qubes-core-agent-linux/vm-init.d/qubes-updates-proxy:start` (lines 44-47): inverted `if qsvc qubes-updates-proxy` check.
2. `qubes-core-agent-linux/vm-init.d/qubes-updates-proxy:stop` (line 62): `killproc -p` reads a PID file inside `tinyproxy:tinyproxy`-owned `/run/tinyproxy-updates`.
3. `qubes-core-agent-linux/vm-init.d/qubes-updates-proxy-forwarder:start` (lines 53-60): `ncat -k -l` omits `127.0.0.1` and port `8082` (wildcard port 31337) and mixes RHEL init helpers with Debian `start-stop-daemon`.
