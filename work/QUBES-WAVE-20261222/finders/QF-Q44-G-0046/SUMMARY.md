# Audit Summary: Q44-G-0046

- **Chunk:** `Q44-G-0046` (`r44`, class `G`, `qubes-core-qrexec/qrexec/policy/parser.py:1788-2429`, 642 lines)
- **Model:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Function Counts (`LEDGER.tsv`)
- **Total functions:** 41
- **clean:** 31
- **lead:** 8 (grouped into 3 distinct leads in `FINDINGS.md`)
- **unreachable:** 2 (`ToposortMixIn.toposort`, `ToposortMixIn.dfs`)
- **not-built:** 0

## Leads Grouped by Confidence (`FINDINGS.md`)

### High Confidence (1)
- **Q44-G-0046-03** (`qubes-core-qrexec/qrexec/policy/parser.py:1890`, `AbstractPolicy.collect_targets_for_ask`): Late `@dispvm`/`@adminvm` normalization after reversed-rule `deny` subtraction (known in `ADV:20` / draft `qubes-core-qrexec#250` for dom0 prompts, plus new zero-dom0-consent bypass for compromised opt-in GuiVMs), unhandled `KeyError` on deleted `@dispvm:<gone>` / missing `default_dispvm` (known in `ADV:50`), and new cross-rule `user=` / `autostart=no` / `target=` redirect loss. Present identically in `r43`.

### Medium Confidence (2)
- **Q44-G-0046-01** (`qubes-core-qrexec/qrexec/policy/parser.py:2129`, covering `AbstractFileSystemLoader.resolve_path`, `AbstractFileLoader.resolve_filepath`, `AbstractDirectoryLoader.resolve_dirpath`, `AbstractFileLoader.handle_include_service`, and `ValidateParser.resolve_filepath`): **New.** Unconfined `(self.policy_path / included_path).resolve()` lets a restricted AdminVM with opt-in `policy.Replace+<file>` or `policy.include.Replace+<file>` probe arbitrary dom0 files/directories/symlinks as `root` via `qubes-policy-admin` (`ValidateParser`) and leak verbatim tokens from root-owned files in `PolicySyntaxError` messages, plus include out-of-tree directories unmonitored by `PolicyCache`. Sibling unconfined `resolve_path` in `parser_compat.py:193-195`. Present identically in `r43`.
- **Q44-G-0046-02** (`qubes-core-qrexec/qrexec/policy/parser.py:1998`, covering `AbstractFileLoader.handle_include`, `AbstractFileLoader.handle_include_service`, and `AbstractDirectoryLoader.handle_include_dir`): **New.** Missing cycle detection, recursion depth limit, and include-expansion cap cause uncaught `RecursionError` crashes in `ValidateParser` on include cycles and enable exponential DAG include-bomb OOM/DoS against dom0 `qrexec-policy-daemon` (compounded by `ValidateParser.handle_rule` discarding rules in O(1) memory while `FilePolicy.handle_rule` retains every expanded `Rule` in `self.rules`). Present identically in `r43`.

### Low Confidence (0)
- None.
