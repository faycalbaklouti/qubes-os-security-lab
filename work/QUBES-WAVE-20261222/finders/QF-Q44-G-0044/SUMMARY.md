# Audit Summary — Q44-G-0044

- **Chunk:** `Q44-G-0044` (`r44`, class `G`, `qubes-core-qrexec/qrexec/policy/parser.py:1-889`, 889 lines)
- **Ledger Gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0044 LEDGER.tsv` -> `OK Q44-G-0044 rows=43` (exit `0`)
- **Model Run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)

## Function Verdict Counts (`LEDGER.tsv`)
- **Total functions:** `43`
- **clean:** `36`
- **lead:** `7` (`IntendedTarget.verify`, `TypeVM.match`, `TagVM.match`, `DispVMTemplate.match`, `DispVMTemplate.verify`, `DispVMTag.match`, `AllowResolution.execute`)
- **unreachable:** `0`
- **not-built:** `0`

## Leads Grouped by Confidence (`FINDINGS.md`: 8 leads total — 3 new, 5 already reported/tracked but unfixed in `r44` and `r43`)

### High Confidence (6 leads)
- **LEAD Q44-G-0044-01 (NEW)** — `parser.py:431` (`IntendedTarget.verify`): Default-configuration cross-qube domain-name and UUID existence oracle via `@default allow` rules (`qubes.Notifications` at `90-default.policy:68` for all qubes including `@tag:anon-vm`, and `qubes.UpdatesProxy` at `90-default.policy:74,78` for all TemplateVMs). Present in `r44` and `r43`.
- **LEAD Q44-G-0044-02 (NEW)** — `parser.py:674` (`DispVMTemplate.verify`): Default-configuration cross-qube disposable-template existence and `template_for_dispvms` oracle via eager `AccessDenied` before policy evaluation under `qubes.GetDate * @anyvm @anyvm allow target=dom0` (`90-default.policy:35`). Present in `r44` and `r43`.
- **LEAD Q44-G-0044-04 (Already reported: `QubesOS/qubes-core-qrexec#263`, `ADV:20`)** — `parser.py:862` (`AllowResolution.execute`): RemoteVM `service=` interpolates untrusted `request.target` instead of resolved `self.target`, allowing a caller to reach another RemoteVM behind the same relay after `ask` or `allow target=`. Present in `r44` and `r43`.
- **LEAD Q44-G-0044-05 (Already tracked unsent: `ADV:20`; security impact expanded)** — `parser.py:809` (`AllowResolution.execute`): `is_dom0(target)` branch omits `policy_source={request.source}`, so `qrexec-daemon` runs dom0 RPCs with `QREXEC_REMOTE_DOMAIN = relayvm`; under default `@anyvm dom0 allow` services (`qubes.FeaturesRequest`, `qubes.NotifyTools`, `qubes.NotifyUpdates`, `qubes.SyncAppMenus`, `qubes.WindowIconUpdater`), a RemoteVM can overwrite its honest relay's dom0 state, and a denied relay can invoke a dom0 service allowed to its RemoteVM attributed to itself. Present in `r44` and `r43`.
- **LEAD Q44-G-0044-06 (Already tracked: `ADV:20`)** — `parser.py:657` (`DispVMTemplate.match`): Missing `[8:]` prefix slice in `match_strings(info, self, other_template)` causes `@dispvm:uuid:<uuid> deny` rules to miss `@dispvm` calls and fall through to fallback allow rules. Present in `r44` and `r43`.
- **LEAD Q44-G-0044-07 (Already reported: `ADV:20`, `QubesOS/qubes-issues#11017`)** — `parser.py:639,686` (`DispVMTemplate.match`, `DispVMTag.match`): Both inherit `Source` and are accepted in the source column by parser/linter, yet always return `False` for plain-string `request.source`, silently failing open on source deny rules. Present in `r44` and `r43`.

### Medium Confidence (1 lead)
- **LEAD Q44-G-0044-03 (NEW)** — `parser.py:558,582` (`TypeVM.match`, `TagVM.match`): Neither maps `"@adminvm"` to `"dom0"` before looking up `system_info["domains"]`, so `@type:AdminVM deny` and `@tag:<dom0-tag> deny` match `"dom0"` and `"uuid:00000000-0000-0000-0000-000000000000"` but return `False` for `"@adminvm"`, letting `"@adminvm"` fall through to `* allow` and execute in `dom0`. Requires custom policy; `tests/policy/parser.py:614-615` currently asserts `False` for these pairs. Present in `r44` and `r43`.

### Low Confidence (1 lead)
- **LEAD Q44-G-0044-08 (Already tracked: `ADV:16`)** — `parser.py:802` (`AllowResolution.execute`): Raw equality `request.source == target` fails to normalize `uuid:<self-uuid>` (and runs before RemoteVM rewrites `target` to `relayvm_name`), allowing loopback qrexec calls to self (intra-VM unless loopback triggers a `qrexec-daemon` DoS/resource leak). Present in `r44` and `r43`.
