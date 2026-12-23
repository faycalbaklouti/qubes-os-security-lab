# Audit Summary: Q44-G-0019

- Chunk: `Q44-G-0019` (`r44`, class `G`, 89 lines across `qubes-gui-daemon/pulse/pacat-simple-vchan.h:1-59` and `qubes-gui-daemon/pulse/qubes-vchan-sink.h:1-30`)
- Tree comparison: both files are byte-for-byte identical between `r44` and `r43`.
- Model run: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)

## Function Counts
- Total functions: 2
- Clean: 2
- Lead: 0
- Unreachable: 0
- Not-built: 0

## Leads by Confidence
- High: 0
- Medium: 0
- Low: 0

## Notes
- Both headers are included solely by `qubes-gui-daemon/pulse/pacat-simple-vchan.c` and define only internal daemon state (`struct userdata`), compile-time macro constants (pidfile path template, volume sentinel, vchan ports `4713`/`4714`, and 4 fixed `uint32_t` control commands), and the `pacat_log` prototype.
- Non-security hygiene note: `pacat_log` (`pacat-simple-vchan.h:57`) omits `__attribute__((format(printf, 1, 2)))`, hiding a `%d`/`size_t` mismatch at `pacat-simple-vchan.c:228` under `-v`; all 92 callers pass compile-time string literals as `fmt`, so there is no format-string defect.
