# Audit Summary: Q43-D-0027

- **Chunk:** `Q43-D-0027` (`tree r43`, class `R43D`, `qubes-core-qrexec/qrexec/policy/parser.py:1767-2385`, 619 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0027 LEDGER.tsv` -> `OK Q43-D-0027 rows=40` (exit 0)
- **Comparison tree (`r44`):** Checked `/srv/lanes/qubeswave/trees/r44/qubes-core-qrexec/qrexec/policy/parser.py`; diff vs `r43` contains docstring and line-wrapping edits only, so all 4 leads are present in both `r43` and `r44`.

## Function Verdict Counts (`LEDGER.tsv`)

- **Total functions:** 40
- **clean:** 32
- **lead:** 6 (`AbstractPolicy.collect_targets_for_ask`, `AbstractFileLoader.handle_include`, `AbstractFileLoader.handle_include_service`, `AbstractDirectoryLoader.handle_include_dir`, `AbstractFileSystemLoader.resolve_path`, `ValidateParser.resolve_filepath`)
- **unreachable:** 2 (`ToposortMixIn.toposort`, `ToposortMixIn.dfs`)
- **not-built:** 0

## Leads Grouped by Confidence (`FINDINGS.md`, 4 distinct leads)

### High (1)
- **LEAD Q43-D-0027-02** (`qubes-core-qrexec/qrexec/policy/parser.py:1899`) — `AbstractPolicy.collect_targets_for_ask` post-loop `@dispvm`/`@adminvm` expansion resurrects explicitly denied targets (`@dispvm:<default_dispvm>`, `@dispvm:@tag:<tag>`, `@adminvm`, `dom0`) into `targets_for_ask`, and missing `KeyError` guards crash ask evaluation on stale DispVM templates or unknown `policy.EvalSimple` sources. *Status: already reported in tracker (`ADV:20` / `H02-04`, `ADV:50`) except unknown-`source` `EvalSimple` `KeyError` at lines `1870-1872`; unfixed in `r43` and `r44`.*

### Medium (1)
- **LEAD Q43-D-0027-01** (`qubes-core-qrexec/qrexec/policy/parser.py:1875`) — `AbstractPolicy.collect_targets_for_ask` fails to subtract `rule.target` on higher-precedence `allow`/`ask` redirect rules (`target=X`) and ignores higher-precedence `user=`, `autostart=no`, and `notify=yes` constraints when a fallback `ask` rule matches and `AskResolution.handle_user_response` approves the target without re-evaluating policy. *Status: **new** (not in `history.tsv` or `ref/tracker/`); present in `r43` and `r44`.*

### Low (2)
- **LEAD Q43-D-0027-03** (`qubes-core-qrexec/qrexec/policy/parser.py:2095`) — `AbstractFileSystemLoader.resolve_path` and `ValidateParser.resolve_filepath` lack `policy_path` containment checks on `!include`/`!include-service`/`!include-dir`, letting a delegated `PolicyAdmin` caller probe and leak tokens from `user:qubes`-readable dom0 files via `PolicySyntaxError` messages (requires non-default delegation of `policy.Replace` / `policy.include.Replace`). *Status: already reported in tracker (`EXP-U17-02`, held as `[bug:low]`); unfixed in `r43` and `r44`.*
- **LEAD Q43-D-0027-04** (`qubes-core-qrexec/qrexec/policy/parser.py:1965`) — `AbstractFileLoader.handle_include`, `handle_include_service`, `AbstractDirectoryLoader.handle_include_dir`, and `ValidateParser.resolve_filepath` lack cycle detection, recursion-depth limits, and include/rule-expansion caps; direct cycles trigger unhandled `RecursionError` / FD exhaustion, and acyclic repeated/exponential include DAGs exploit the `ValidateParser.handle_rule` (`pass`, O(1) RAM) vs `AbstractPolicy.handle_rule` (`append`, O(N) RAM) asymmetry to exhaust memory in `qrexec-policy-daemon` and `qubesd` (requires non-default `policy.Replace` / `policy.include.Replace` delegation). *Status: direct cycle known (`audit/phase1/qrexec.md:147`, `EXP-U17-rev-02`), acyclic DAG / memory-asymmetry DoS **new**; unfixed in `r43` and `r44`.*
