# Audit Summary — Chunk Q43-D-0094

- **Chunk:** `Q43-D-0094` (`tree: r43`, `class: R43D`)
- **Scope:** `qubes-core-agent-linux/qubes-rpc/nautilus/qvm_nautilus_bookmark.sh:1-6` (6 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)

## Function Counts
- **Total functions:** 1
- **clean:** 1
- **lead:** 0
- **unreachable:** 0
- **not-built:** 0

## Leads by Confidence
- **high:** 0
- **medium:** 0
- **low:** 0

## Key Notes
- Sole caller is `qubes-core-agent-linux/qubes-rpc/qubes.Filecopy:2-5`, which runs `/usr/lib/qubes/qvm_nautilus_bookmark.sh >/dev/null 2>&1 </dev/null` with no arguments as the target VM's unprivileged `user` under default `ask` policy (`qubes-core-admin/qubes-rpc-policy/90-default.policy:31`).
- No untrusted data from any peer qube, stubdom, USBVM, or NetVM reaches the script; it uses only local `HOME` (`~`) and appends a constant literal to `~/.config/gtk-3.0/bookmarks` once per VM.
- Minor non-security functional quirks in `r43` (hardcoded `/home/user/QubesIncoming`, no `test -d ~/.config/gtk-3.0`, no `--` on `touch`) were already refactored into `qubes-core-agent-linux/qubes-rpc/bookmark/qvm_bookmark.sh` in `r44`.
