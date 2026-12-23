# Audit Summary: Q44-G-0143

- **Chunk:** `Q44-G-0143`
- **Tree:** `r44` (identical in `r43`)
- **Class:** `G`
- **File:** `qubes-core-agent-linux/app-menu/qubes-desktop-run:1-7` (7 lines)
- **Model:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Ledger Gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0143 LEDGER.tsv` -> `OK Q44-G-0143 rows=1` (exit `0`)

## Function Counts

- Total functions: `1`
- Clean: `1`
- Lead: `0`
- Unreachable: `0`
- Not-built: `0`

## Leads by Confidence

- High: `0`
- Medium: `0`
- Low: `0`

## Conclusion

`qubes-core-agent-linux/app-menu/qubes-desktop-run` is a 7-line unprivileged guest-side Python 3 CLI wrapper forwarding `sys.argv[1:]` to `qubesagent.xdg.launch()`. It is not a qrexec RPC endpoint, is not installed in dom0, and receives no untrusted cross-boundary input under Qubes OS defaults. No leads were found.
