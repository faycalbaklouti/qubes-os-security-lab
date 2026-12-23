# Audit Summary: Q44-G-0082

- **Chunk:** `Q44-G-0082`
- **Tree:** `r44` (comparison tree `r43`: identical, 0 diff lines)
- **Class:** `G` (`G08 stubdom-linux`)
- **Target:** `qubes-vmm-xen-stubdom-linux/pulseaudio/patches/pulseaudio-minimal-vchan-sink.patch:1-24` (24 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0082 LEDGER.tsv` -> `OK Q44-G-0082 rows=2` (exit 0)

## Counts

| Metric | Count |
| --- | ---: |
| Total functions | 2 |
| `clean` | 2 |
| `lead` | 0 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads by Confidence

- **High:** 0
- **Medium:** 0
- **Low:** 0

No security leads were identified. Both entries (`<patch-hunk-1>` lines 1-2 and `<patch:src/Makefile.am>` lines 3-24) are build-time Automake patch lines applied to `pulseaudio-14.2` for `xen-hvm-stubdom-linux-full`; they preserve PulseAudio's compiler/linker flags while restricting built modules, binaries, and libraries to the minimal local/vchan set required by the HVM stubdomain.
