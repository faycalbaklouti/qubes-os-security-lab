# Summary — Chunk Q44-G-0045

- **Chunk:** `Q44-G-0045` (`qubes-core-qrexec/qrexec/policy/parser.py:890-1787`, tree `r44`, class `G`, 898 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`)
- **Ledger check:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0045 LEDGER.tsv` -> `OK Q44-G-0045 rows=32` (exit `0`)

## Function Counts (`LEDGER.tsv`)
- **Total functions:** `32`
- **clean:** `24`
- **lead:** `8` (mapping to `5` distinct leads in `FINDINGS.md`)
- **unreachable:** `0`
- **not-built:** `0`

## Leads Grouped by Confidence (`FINDINGS.md`)

### High (`2` — both NEW, unfixed in `r44` and `r43`)
1. **LEAD Q44-G-0045-01** (`qubes-core-qrexec/qrexec/policy/parser.py:1066`, `Request.__init__`) — Accepts `uuid:<uuid>` in `requested_source` (allowed by `daemon/qrexec-daemon.c:1554`) without canonicalizing to domain name, propagating `QREXEC_REMOTE_DOMAIN="uuid:<uuid>"` to target qubes (bypassing Split-GPG2 per-client `[client:<name>]` restrictions in `splitgpg2/__init__.py:1505-1516`, obscuring Split-GPG prompts, breaking loopback guard, and crashing `qrexec-policy-agent` icon lookup). **NEW.**
2. **LEAD Q44-G-0045-02** (`qubes-core-qrexec/qrexec/policy/parser.py:1473`, `Rule.__init__` / `Allow.__init__` / `Ask.__init__`) — Unvalidated `user=` action parameter accepts `:` (e.g. `user=root:sh;#`), causing `daemon/qrexec-daemon.c:1249` + `libqrexec/exec.c:546-573, 697-701` + `agent/qrexec-agent.c:316` to bypass `QUBESRPC` dispatch and execute arbitrary shell commands as `root` in any target VM (escaping single-service `!include-service` delegation via `policy.include.Replace`). **NEW.**

### Medium (`1` — duplicate of tracker unsent proof / phase-1 note, unfixed in `r44` and `r43`)
3. **LEAD Q44-G-0045-03** (`qubes-core-qrexec/qrexec/policy/parser.py:1665`, `AbstractParser.load_policy_file` / `AbstractParser.load_policy_file_service`) — `!include`, `!include-dir`, `!include-service`, and `$include:` lack path confinement and cycle detection; via `PolicyAdmin._validate` (`ValidateParser`), a delegated qube can probe dom0 `user:qubes`-readable paths, leak line tokens via `PolicySyntaxError`, or trigger uncaught `RecursionError`. **Duplicate** of `ref/tracker/proofs/QubesOS__qubes-core-qrexec__validateparser-include-bounds/README.md` and `audit/phase1/qrexec.md:147` (unfixed).

### Low (`2` — duplicates of `ADV:16`, unfixed in `r44` and `r43`)
4. **LEAD Q44-G-0045-04** (`qubes-core-qrexec/qrexec/policy/parser.py:1218`, `Allow.evaluate`) — Passes raw `uuid:<own_uuid>` into `AllowResolution` without `uuid_to_name` canonicalization, bypassing `AllowResolution.execute`'s `request.source == target` loopback check. **Duplicate** of `ADV:16` / `audit/phase1/qrexec.md` Finding 5 (unfixed).
5. **LEAD Q44-G-0045-05** (`qubes-core-qrexec/qrexec/policy/parser.py:1314`, `Ask.evaluate`) — When `ask target=...` is set, skips `.verify()`, `@dispvm` expansion, `uuid_to_name`, and loopback filtering, causing unhandled `KeyError`/`AssertionError` or malformed prompts on custom rules. **Duplicate** of `ADV:16` / `audit/phase1/qrexec.md` Finding 4 (unfixed).
