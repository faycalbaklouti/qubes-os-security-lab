# Audit Summary — Chunk Q44-G-0171

- **Chunk:** `Q44-G-0171` (`tree: r44`, `class: G`, 79 lines)
- **Files reviewed:**
  - `qubes-app-linux-split-gpg2/splitgpg2/__main__.py:1-3` (1 function)
  - `qubes-app-linux-split-gpg2/splitgpg2/stdiostream.py:1-76` (6 functions)
- **Model:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0171 LEDGER.tsv` -> `OK Q44-G-0171 rows=7` (exit `0`)

## Function Verdict Counts

| Category | Count |
|---|---:|
| Total functions | 7 |
| clean | 7 |
| lead | 0 |
| unreachable | 0 |
| not-built | 0 |

## Leads by Confidence

- **high:** 0
- **medium:** 0
- **low:** 0

## Notes

All 7 functions in `splitgpg2/__main__.py` and `splitgpg2/stdiostream.py` are clean. `splitgpg2/__main__.py` is a 3-line package entry point delegating to `splitgpg2.main()`. `StdoutWriterProtocol` in `splitgpg2/stdiostream.py` is a direct, type-annotated port of CPython's `asyncio.streams.FlowControlMixin` with a `_closed` future for `StreamWriter.wait_closed()`, including the v1.1.6 fix ensuring `_closed` is always resolved in `connection_lost()`. Caller-side backpressure (missing `client_writer.drain()` calls in `splitgpg2/__init__.py`) is outside this chunk and already recorded in `ADV:14-LOW-split-gpg2-and-gpg-sign-filter-fixes`.
