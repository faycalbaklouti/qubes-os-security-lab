# Audit Summary: Q44-S-0030

- Chunk: `Q44-S-0030` (`r44`, class `S`)
- Target: `qubes-core-agent-linux/qubes-rpc/qvm-actions.sh:1-80` (80 lines; byte-for-byte identical to `r43`)
- Model: `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- Ledger gate: `python3 /srv/lanes/qubeswave/ledger_check.py Q44-S-0030 LEDGER.tsv` -> `OK Q44-S-0030 rows=1` (exit 0)

## Counts

- functions: 1
- clean: 1
- lead: 0
- unreachable: 0
- not-built: 0

## Leads by Confidence

- high: 0
- medium: 0
- low: 0

## Summary

Exhaustive review of `qubes-core-agent-linux/qubes-rpc/qvm-actions.sh:1-80` (`<script-main>`, lines 4-80), its desktop callers (`qubes-rpc/thunar/uca_qubes.xml`, `qubes-rpc/pcmanfm-qt/*.desktop`), its downstream callees (`qvm-copy-to-vm.gnome`, `qvm-open-in-vm`, `qopen-in-vm.c`, `qfile-agent.c`, `qubes-fs-tree-check.c`, `qvm-convert-img.gnome`, `qvm-convert-pdf.gnome`), QSB/tracker history, and `qubesidx.py` cross-repo neighbors found zero security leads under Qubes OS defaults. Three minor non-security functional/CLI notes (missing `exit 1` on line 5, missing `--` on lines 45/59/73, and the unnecessary pipe into `zenity --notification` on lines 45/59/73) are recorded in `CHECKLIST.md` and `FINDINGS.md`.
