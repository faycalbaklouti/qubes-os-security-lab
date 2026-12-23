# Audit Summary — Chunk Q44-G-0153

- **Chunk:** `Q44-G-0153` (`r44`, class `G`, 7 scripts in `qubes-core-agent-linux/qubes-rpc/`, 495 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`)
- **Ledger counts (13 functions total):**
  - `clean`: 11
  - `lead`: 1 (`qubes-core-agent-linux/qubes-rpc/qvm-template-repo-query:<script-main>`)
  - `unreachable`: 0
  - `not-built`: 1 (`qubes-core-agent-linux/qubes-rpc/sync-ntp-clock:<script-main>`, omitted from `qubes-rpc/Makefile` `install` target and RPM/Debian/Arch packaging)
- **Leads in `FINDINGS.md` (2 total, grouped by confidence):**
  - **High:** 0
  - **Medium:** 0
  - **Low:** 2
    - `Q44-G-0153-01` (`qubes-core-agent-linux/qubes-rpc/qvm-template-repo-query:39`): Unconstrained wrapper file write (prior tracker F10 / PATCH 07/13, unfixed in `r44`/`r43`) and DNF `$SPEC` option injection missing `--` (new); dom0-only under default policy, becomes UpdateVM RCE under non-default MgmtVM/GuiVM delegation.
    - `Q44-G-0153-02` (`qubes-core-agent-linux/qubes-rpc/qvm-template-repo-query:95`): Unquoted glob/word splitting of DNF5 mirror URLs (prior tracker F10 / PATCH 08/13, unfixed in `r44`/`r43`) and `curl -L` missing `--` and `--proto`/`--proto-redir` restrictions (new); defense-in-depth hardening in network-facing UpdateVM code.
- **Verification:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0153 LEDGER.tsv` passed (`OK Q44-G-0153 rows=13`, exit code 0).
