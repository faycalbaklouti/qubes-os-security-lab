# Summary: Q44-S-0026

- Chunk: `Q44-S-0026` (`r44`, class `S`, 4 lines, 2 functions)
- Files:
  - `qubes-core-agent-linux/config-overrides/profile.d_qt_x11_no_mitshm.sh:1-2`
  - `qubes-core-agent-linux/config-overrides/profile.d_qubes_disable_lesspipe.sh:1-2`
- Model: `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)

## Function Counts

- Total functions: 2
- `clean`: 2
- `lead`: 0
- `unreachable`: 0
- `not-built`: 0

## Leads by Confidence

- `high`: 0
- `medium`: 0
- `low`: 0

No security leads were found. Both files are 2-line static POSIX shell `/etc/profile.d/` scripts executing literal builtins (`export QT_X11_NO_MITSHM=1` and `unset LESSOPEN LESSCLOSE`) with no untrusted inputs and identical contents in `r43`.
