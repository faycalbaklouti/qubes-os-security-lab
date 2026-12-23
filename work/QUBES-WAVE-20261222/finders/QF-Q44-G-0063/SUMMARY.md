# Audit Summary: Q44-G-0063

- Chunk: `Q44-G-0063` (`r44`, class `G`, `qubes-linux-utils/gptfixer/gpt.c:868-1085`, 218 lines)
- Comparison tree (`r43`): identical (`sha256: 9cbdf5aac18339fbd09c69f01a0bb82de24e2a6a6c34632cee67868675ea638d`)
- Model run: `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Function Counts

| Metric | Count |
|---|---:|
| Functions | 1 |
| Clean | 1 |
| Lead | 0 |
| Unreachable | 0 |
| Not-built | 0 |

## Leads by Confidence

- High: 0
- Medium: 0
- Low: 0

## Summary

`qubes-linux-utils/gptfixer/gpt.c:main` (lines 875-1085) has no cross-boundary security defects under Qubes OS defaults. `gptfix` is packaged only in `qubes-kernel-vm-support` and invoked exclusively inside a guest VM's own initramfs (`dracut/simple/init.sh:32`, `dracut/full-dmroot/qubes_cow_setup.sh:59`) with hardcoded arguments `fix /dev/xvda` on the VM's own dom0-backed root disk, never in dom0, stubdom, udev, USBVM, NetVM, or qrexec. Four local non-security functional/reliability observations (`old_sectors < 6` abort at `gpt.c:1010-1013`, already tracked in `ADV:50-LOW`; `flock(LOCK_EX)` dropped across `dup3` at `gpt.c:1033`; unchecked `malloc` and stale `errno` on short read at `gpt.c:990-993`; and missing `--help` entry in `options[]` at `gpt.c:869-873`) are documented in `CHECKLIST.md` and `FINDINGS.md`.
