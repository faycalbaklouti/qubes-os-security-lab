# Audit Summary — Q44-S-0036

- **Chunk**: `Q44-S-0036` (`r44`, class `S`, `qubes-core-agent-linux/vm-systemd/user-environment-generators/30-qubes.sh:1-6`, 6 lines)
- **Model**: `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Counts
- **Functions**: 1
- **clean**: 1
- **lead**: 0
- **unreachable**: 0
- **not-built**: 0

## Leads by Confidence
- **high**: 0
- **medium**: 0
- **low**: 0

## Notes
- `<script-main>` (`30-qubes.sh:4-6`) is a 3-line POSIX shell `if [ -f /run/qubes-service/minimal-netvm ]; then echo "GIO_USE_VFS=local"; fi` systemd user environment generator running solely inside Linux guest VMs under `systemd --user`, with no untrusted inputs and no cross-boundary security defects.
- Compared against `r43`: `r44` intentionally dropped `|| [ -f /run/qubes-service/minimal-usbvm ]` in lockstep with `vm-systemd/user/gvfs-daemon.service.d/30_qubes.conf` and the removal of `vm-systemd/polkit.service.d/30_qubes.conf`; no security boundary is weakened.
