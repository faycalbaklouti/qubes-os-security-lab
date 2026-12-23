# Chunk Review Summary: Q44-S-0035

- **Chunk:** `Q44-S-0035` (`r44`, class `S`, `qubes-core-agent-linux/vm-systemd/*`, 11 scripts, 568 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (thinking: `xhigh`, `PI_MODEL=gemini/gemini-4-neon`)

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 23 |
| `clean` | 23 |
| `lead` | 0 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads by Confidence

- **High:** 0
- **Medium:** 0
- **Low:** 0

No cross-boundary security leads were found under Qubes OS defaults. All 11 scripts run locally at VM boot or shutdown via systemd using template/local files and trusted dom0-populated QubesDB keys.

## Notable Non-Lead Observations

- **Intra-VM `custom-persist` hardening gap (`bind-dirs.sh:197-223`, non-default):** When opt-in `service.custom-persist` is enabled and default `passwordless-root` is removed, `mk_parent_dirs` runs before `init()` creates `/rw/bind-dirs` and creates `/rw/bind-dirs` or `/rw/home/user` owned by `user:user` under traversable `/rw` (`0755`), while line 197 (`! [ -e "$rw_path" ]`) follows dangling symlinks in `touch`/`chown`/`chmod`. Purely intra-VM (`user -> root`), outside the Qubes cross-boundary threat model.
- **Known internal-fault fail-open (`network-proxy-setup.sh`, `QubesOS/qubes-issues#2248`):** Enabling `ip_forward=1` if `qubes-firewall.service` fails internally on startup is already documented and live-tested in `AUDIT:exp-11352-order-2026-12-14` (`bug:low`, no untrusted qube trigger).
- **Other minor local quirks:** Missing `set -e` in `network-proxy-setup.sh` makes `modprobe_fail_cmd='false'` non-fatal; `mount-dirs.sh:28-29` ignores metadata-prefixed `/home` and `/usr/local` entries in `/persist/`; `qubes-early-vm-config.sh:21,41` still reads `/rw/config/protected-files.d` under `custom-persist`; `mount-dirs.sh:50` unnecessary `systemctl daemon-reload` is tracked in open PR `QubesOS/qubes-core-agent-linux#709`.
