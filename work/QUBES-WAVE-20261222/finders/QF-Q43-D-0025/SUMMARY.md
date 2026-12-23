# Audit Summary — Chunk Q43-D-0025

- **Chunk:** `Q43-D-0025` (`tree: r43`, `class: R43D`)
- **Target:** `qubes-core-qrexec/qrexec/policy/parser.py:1-870` (870 lines)
- **Model Run:** `ai-gateway/gemini/gemini-4-neon` (`PI_PROVIDER=ai-gateway`, `PI_MODEL=gemini/gemini-4-neon`, `PI_REASONING_LEVEL=xhigh`)
- **Ledger Gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0025 LEDGER.tsv` -> `OK Q43-D-0025 rows=43` (exit code `0`)

## Function Verdict Counts (`LEDGER.tsv`)

| Category | Count |
|---|---:|
| Total functions | 43 |
| `clean` | 29 |
| `lead` | 14 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads Grouped by Confidence (`FINDINGS.md` — 9 distinct leads covering all 14 `lead` functions)

### High Confidence (3)
- **LEAD Q43-D-0025-01** (`qubes-core-qrexec/qrexec/policy/parser.py:852` — `AllowResolution.execute`): RemoteVM `service=` embeds untrusted `request.target` instead of resolved `self.target` (opt-in RemoteVM cross-boundary target substitution; **already reported**, `ADV:20` / open PR `QubesOS/qubes-core-qrexec#263`; unfixed in `r43` and `r44`).
- **LEAD Q43-D-0025-05** (`qubes-core-qrexec/qrexec/policy/parser.py:644` — `DispVMTemplate.match`): Missing `[8:]` prefix slice on `@dispvm` comparison bypasses `@dispvm:uuid:<uuid> deny` rules without prompt (custom policy; **already reported**, `ADV:20`; unfixed in `r43` and `r44`).
- **LEAD Q43-D-0025-06** (`qubes-core-qrexec/qrexec/policy/parser.py:649` — `DispVMTemplate.match`, `DispVMTag.match`): Both inherit `Source` and are accepted in the source column by parser/linter/docs, yet `isinstance(other, DispVMTemplate)` always returns `False` on `str` `request.source`, silently failing open (custom policy; **already reported**, `ADV:20` / `qubes-issues#11017`; unfixed in `r43` and `r44`).

### Medium Confidence (4)
- **LEAD Q43-D-0025-02** (`qubes-core-qrexec/qrexec/policy/parser.py:793` — `AllowResolution.execute`): `is_dom0(target)` branch omits `policy_source={request.source}`, causing dom0 services to run with `QREXEC_REMOTE_DOMAIN=<relayvm>` instead of `<remotevm>` (opt-in RemoteVM; **already reported**, `ADV:20`; unfixed in `r43` and `r44`).
- **LEAD Q43-D-0025-03** (`qubes-core-qrexec/qrexec/policy/parser.py:441` — `IntendedTarget.verify`): Rewriting non-existent targets to `DefaultVM("@default")` while keeping existing domains (including halted/internal qubes and UUIDs) creates a default-config qube-existence oracle via `90-default.policy:68` (`qubes.Notifications * @anyvm @default allow target=dom0`) where misses return allow/exit 0 silently and hits return deny/exit 126 (**new for Qubes OS core**; previously noted only in third-party `qubes-mcp` `ADV:04`; present in `r43` and `r44`).
- **LEAD Q43-D-0025-04** (`qubes-core-qrexec/qrexec/policy/parser.py:554` — `TypeVM.match`, `TypeVM.expand`, `TagVM.match`, `TagVM.expand`): Inconsistent `dom0` vs `@adminvm` matching — matches `"dom0"` and dom0's UUID (contradicting `doc/qrexec-policy.rst:41-42` that `@tag:`/`@type:AdminVM` never match dom0) while NOT matching `"@adminvm"` (allowing a guest to bypass `@type:AdminVM deny` or `@tag:<dom0-tag> deny` before `* allow/ask` via `@adminvm`, and mismatching `AdminVM.expand` in `collect_targets_for_ask`) (**new**; present in `r43` and `r44`).
- **LEAD Q43-D-0025-07** (`qubes-core-qrexec/qrexec/policy/parser.py:487` — `WildcardVM.expand`, `AdminVM.expand`, `AnyVM.expand`, `DispVM.expand`): Yielding unnormalized `@adminvm` (vs `dom0`) and unresolved `@dispvm` (vs `@dispvm:<default_dvm>`) defeats deny-before-ask subtraction in `collect_targets_for_ask` (custom policy + user choice in ask dialog; **already reported**, `ADV:20` / draft PR `QubesOS/qubes-core-qrexec#250`; unfixed in `r43` and `r44`).

### Low Confidence (2)
- **LEAD Q43-D-0025-08** (`qubes-core-qrexec/qrexec/policy/parser.py:610` — `DispVM.get_dispvm_template`, `DispVMTemplate.expand`, `DispVMTag.match`): Unchecked `system_info["domains"]` indexing and missing `template_for_dispvms` validation cause unhandled `KeyError` fail-closed denials on stale policy rules or inconsistent `default_dispvm` (reliability/defense-in-depth; **already reported**, `ADV:50` / `audit/phase1/qrexec.md` #4; unfixed in `r43` and `r44`).
- **LEAD Q43-D-0025-09** (`qubes-core-qrexec/qrexec/policy/parser.py:788` — `AllowResolution.execute`): Loopback check `request.source == target` is bypassed by `uuid:<self>` (intra-VM self-call only), and `policy_source={request.source}` emits raw `uuid:<uuid>` if `requested_source` is supplied as a UUID (opt-in RemoteVM; **already reported**, `ADV:16` / F5 & `08-gemini-hostile-review-repaired4.md`; unfixed in `r43` and `r44`).
