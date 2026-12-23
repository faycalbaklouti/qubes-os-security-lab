# Audit Summary: Q44-S-0029

- Chunk: `Q44-S-0029`
- Tree: `r44` (byte-identical to `r43`)
- Class: `S` (`S11`, in-VM desktop convenience wrapper)
- Target: `qubes-core-agent-linux/network/show-hide-nm-applet.sh:1-13` (13 lines)
- Model run: `ai-gateway/gemini/gemini-4-neon` (`thinking=xhigh`)
- Ledger check: `python3 /srv/lanes/qubeswave/ledger_check.py Q44-S-0029 LEDGER.tsv` -> `OK Q44-S-0029 rows=1` (exit 0)

## Counts
- Total functions: 1
- Clean: 1
- Lead: 0
- Unreachable: 0
- Not-built: 0

## Leads by Confidence
- High: 0 (none)
- Medium: 0 (none)
- Low: 0 (none)

## Conclusion
`qubes-core-agent-linux/network/show-hide-nm-applet.sh` is an in-VM XDG autostart wrapper launched inside a guest VM's own desktop user session (`00-qubes-show-hide-nm-applet.desktop` -> `qubes-session-autostart`) with hardcoded arguments and no untrusted cross-boundary input. It exits cleanly if `nm-applet` is absent and fails closed on `qsvc network-manager`. No security leads were found.
