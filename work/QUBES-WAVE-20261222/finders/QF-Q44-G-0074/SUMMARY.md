# Audit Summary: Q44-G-0074

- **Chunk:** `Q44-G-0074` (`tree r44`, class `G`, 253 lines)
- **Files audited:**
  - `qubes-app-linux-input-proxy/src/input-proxy-sender.c:1-204`
  - `qubes-app-linux-input-proxy/src/protocol.h:1-49`
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (`reasoning: xhigh`)

## Function Counts
- **Total functions/blocks:** 7
- **Clean:** 5 (`send_caps`, `ignore_led_events`, `usage`, `main`, `protocol.h:<header-defs>`)
- **Lead:** 2 (`pass_event`, `process_events` — both part of Lead `Q44-G-0074-01`)
- **Unreachable:** 0
- **Not-built:** 0

## Leads Grouped by Confidence
- **High:** 0
- **Medium:** 1
  - `Q44-G-0074-01` | `qubes-app-linux-input-proxy/src/input-proxy-sender.c:97` (also `process_events` at `:119`) | Unfiltered reverse evdev injection from remote receiver allows a compromised opt-in `sys-gui-gpu` to inject persistent kernel-autorepeat keystrokes/power events and hardware callbacks into `dom0`
- **Low:** 0

## Ledger Verification
- `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0074 LEDGER.tsv`: `OK Q44-G-0074 rows=7` (exit code `0`)
