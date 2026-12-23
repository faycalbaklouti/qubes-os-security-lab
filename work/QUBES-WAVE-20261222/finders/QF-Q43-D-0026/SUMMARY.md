# Audit Summary: Q43-D-0026

- **Chunk:** `Q43-D-0026` (`tree r43`, class `R43D`)
- **Scope:** `qubes-core-qrexec/qrexec/policy/parser.py:871-1766` (896 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Mechanical gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0026 LEDGER.tsv` -> `OK Q43-D-0026 rows=33` (exit 0)

## Function Verdict Counts (`LEDGER.tsv`)
- **Total functions:** 33
- **clean:** 27
- **lead:** 6 (consolidated into 4 distinct leads in `FINDINGS.md`)
- **unreachable:** 0
- **not-built:** 0

## Leads Grouped by Confidence (`FINDINGS.md`)

### High confidence (0)
- None.

### Medium confidence (2)
1. **LEAD Q43-D-0026-01** (`qubes-core-qrexec/qrexec/policy/parser.py:1406`, `Rule.__init__`) — Unvalidated `user=` action parameter allows colon (`:`) injection into `QUBESRPC` command framing (`daemon/qrexec-daemon.c:1244` -> `libqrexec/exec.c:550,697-700`), escaping `!include-service` service confinement into arbitrary `root` shell command execution in target VMs for callers granted `policy.include.Replace+<file>`. Identical in `r44`. New.
2. **LEAD Q43-D-0026-02** (`qubes-core-qrexec/qrexec/policy/parser.py:1634,1723`, `AbstractParser.load_policy_file` and `AbstractParser.load_policy_file_service`) — Unvalidated `!include`/`!include-dir`/`!include-service` (`$include:`) paths and missing include-cycle/depth guards allow a caller granted `policy.Replace` or `policy.include.Replace` to probe arbitrary dom0 filesystem paths via `ValidateParser` (running as `root` in dom0), exfiltrate line-1 tokens verbatim through `PolicyAdminException`, trigger unhandled `RecursionError`, and couple system-wide policy loads to external files. Identical in `r44`. New (extends prior hand-edited cycle note in `audit/phase1/qrexec.md:147`).

### Low confidence (2)
3. **LEAD Q43-D-0026-03** (`qubes-core-qrexec/qrexec/policy/parser.py:1289,937`, `Ask.evaluate` and `AskResolution.handle_user_response`) — When an `ask` rule collects targets from other rules via `collect_targets_for_ask`, `Ask.evaluate` and `AskResolution.handle_user_response` apply the *matched* `ask` rule's `user=` and `autostart=` to whatever target is selected, overriding stricter `user=` and `autostart=no` rules on the selected target (requiring custom policies combining `user=`/`autostart=no` with an `ask` rule for the same service, plus user or compromised GuiVM selection). Identical in `r44`. New.
4. **LEAD Q43-D-0026-04** (`qubes-core-qrexec/qrexec/policy/parser.py:1022`, `Request.__init__`) — `requested_source` accepts `uuid:<remotevm_uuid>` via `system_info["domains"]` without normalizing `self.source` to `requested_source_info["name"]`, emitting `policy_source=uuid:<uuid>` into target `QREXEC_REMOTE_DOMAIN` and bypassing the `AllowResolution.execute` loopback check for `RemoteVM` setups. Identical in `r44`. New.
