# Audit Summary: Q44-G-0085

- **Chunk:** `Q44-G-0085` (`tree: r44`, `class: G`, `priority: G08 stubdom-linux`)
- **Target:** `qubes-vmm-xen-stubdom-linux/qemu/patches/seabios-svgamodes-Add-all-HD-and-QXGA-resolutions.patch:1-80` (identical in `r43`)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0085 LEDGER.tsv` -> `OK Q44-G-0085 rows=1` (exit 0)

## Verdict Counts
- Total functions: `1`
- Clean: `1`
- Lead: `0`
- Unreachable: `0`
- Not-built: `0`

## Leads by Confidence
- High: `0`
- Medium: `0`
- Low: `0`

## Non-Security Observations (Intra-Guest Functional Bugs Only)
- Duplicate VBE mode IDs `0x1a2`, `0x1a3`, `0x1a4` are assigned to both `1280x1080` (patch lines 18-20) and `2048x1080` (patch lines 21-23), shadowing the `2048x1080` modes on linear lookup (plus an ID gap from `0x1b9` to `0x1c6`).
- Mode `0x1cb` (`17280x4320x32`, patch line 50) has a 69120-byte scanline (overflowing 16-bit `bytes_per_scanline`), and modes `0x1c9`-`0x1cb` (`17280x4320`, patch lines 48-50) exceed QEMU stdvga's 16000-pixel width limit and default VRAM. Because the table is compiled solely into the guest-side SeaBIOS VGA option ROM (`vgabios-stdvga.bin`), neither defect crosses any Qubes OS trust boundary.
