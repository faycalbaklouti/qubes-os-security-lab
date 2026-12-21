# XF43-0087 Summary

- **Chunk:** `X43-0087` | tree `r43` (Xen 4.19.6 + Qubes `release4.3` queue rel 9, including patch `0505`) | `xen/arch/x86/cpu-policy.c:1-1139`
- **File class:** `D0` (confirmed; 0 functions moved to `G`)
- **Counts:**
  - Total functions: 25
  - `unreachable`: 24 (17 boot-only `__init`, 7 dom0-only runtime)
  - `not-built`: 1 (`build_assertions`, `built=no`)
  - `clean`: 0
  - `lead`: 0
  - Class changes: 0
- **Ledger gate:** `python3 /srv/lanes/xenwave/ledger_check.py X43-0087 LEDGER.tsv` -> `OK X43-0087 rows=25` (exit 0)
- **Model used (from `out.jsonl` transcript and `lane.conf`):**
  - Source audit, caller/XSM class check, XSA/upstream duplicate check, ledger and internal report writing: `ai-gateway/gemini/gemini-4-neon` (reasoning effort `xhigh`, 100% of assistant turns; no refusal fallbacks).
- **Hosts used (boot IDs):**
  - `aws2` (`qubes-lab-aws2`, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`): source reads, `xenidx.py`, `ledger_check.py`, report generation.
  - `aws` (boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`): upstream `git log`/`git show` in `/srv/qubes-lab/repos/xen`, tracker grep, deliverable storage in `/srv/qubes-lab/runs/completion-20261212/XF43-0087/`.
