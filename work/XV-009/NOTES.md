# XV-009 provenance notes

- Lane: `XV-009` (verifier for `XF44-0078`, `XF44-0079`, `XF44-0080`, `XF44-0081`, `XF44-0082`, `XF44-0083`, `XF44-0269`, `XF44-0270`, `XF44-0274`, `XF44-0322`).
- Hosts verified:
  - `aws2` (`qubes-lab-aws2`, `boot_id` `e8ad5338-df7d-4ce8-b79d-67546ebeb636`): read-only source reads in `/srv/lanes/xenwave/trees/{r44,r43}`, `xenidx.py` searches, `ledger_check.py` / `LEDGER.times` / `shuf` checks, local scratch under `/srv/lanes/XV-009/tmp/`.
  - `aws` lab host (`boot_id` `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`): read-only inspection of `QubesOS/xen` `dev-qubes` (`119f9b8f47`), `/srv/qubes-lab/tracker`, and sibling `XF44-*`/`XV-*` lanes; writes limited strictly to `/srv/qubes-lab/runs/completion-20261212/XV-009/`.
- Models from `/srv/lanes/XV-009/out.jsonl`:
  - `anthropic/claude-opus-5-5`: 12 `toolUse` turns + 1 `error` stop (Anthropic cyber safeguards).
  - `ai-gateway/gemini/gemini-4-neon` (refusal fallback, thinking `xhigh`): all 15 lead verdicts, `r43`/`dev-qubes`/XSA/tracker checks, 8 `similar` + 30 `query` `xenidx.py` runs, 14 clean-row spot checks, ledger/times checks, and deliverable files.
- Source review only; no tests, no test or demonstration code, no edits to reviewer lane directories.
