# Audit Summary: Q44-G-0132

- **Chunk:** `Q44-G-0132` (`tree r44`, class `G`, 880 lines)
- **File:** `qubes-core-admin/qubes/vm/dispvm.py:1-880`
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (`PI_REASONING_LEVEL=xhigh`)
- **Ledger check:** `OK Q44-G-0132 rows=24` (`exit 0`)

## Function Verdict Counts (`LEDGER.tsv`)
- **Total functions:** `24`
- **`clean`:** `21`
- **`lead`:** `3` (`DispVM.__init__`, `DispVM.is_preload_outdated`, `DispVM.wait_operational_preload`)
- **`unreachable`:** `0`
- **`not-built`:** `0`

## Leads Grouped by Confidence (`FINDINGS.md`: 7 leads)

### High Confidence (6 leads)
- **`LEAD Q44-G-0132-01`** (`dispvm.py:441`) — `DispVM.__init__` clones template firewall rules via `self.firewall.clone(template.firewall)` without ever saving `firewall.xml`, silently resetting named disposables to `action=accept` after any `qubesd` restart or reboot. *(Duplicate: already reported as `QubesOS/qubes-issues#11318`, open PR `QubesOS/qubes-core-admin#1000`, `ADV:04-HIGH`; still present in `r44` and `r43`.)*
- **`LEAD Q44-G-0132-02`** (`dispvm.py:451`) — `DispVM.__init__` fires `domain-init` (adding default `guivm-*`/`audiovm-*` tags), clones properties via `_property_init` (no `property-set` cleanup), and appends `template.tags`, leaving stale default `guivm-*`/`audiovm-*` tags that let a compromised GuiVM/AudioVM match `@tag:guivm-*`/`@tag:audiovm-*` policies against unrelated disposables. *(Duplicate: already reported as `QubesOS/qubes-issues#11371`, open PR `QubesOS/qubes-core-admin#1014`; still present in `r44` and `r43`.)*
- **`LEAD Q44-G-0132-03`** (`dispvm.py:437`) — `DispVM.__init__` clones `allowed_reboots` (`clone=True`) via `_property_init` onto `auto_cleanup=True` disposables, bypassing `setter_allowed_reboots` (`dispvm.py:66-75`). Persisting `auto_cleanup=True` with `allowed_reboots!=0` in `qubes.xml` crashes `qubesd` on reload (`load_stage=4` `QubesPropertyValueError`) and breaks guest-reboot cleanup. *(NEW in `r44`; not in `r43`, `history.tsv`, or `ref/tracker/`.)*
- **`LEAD Q44-G-0132-04`** (`dispvm.py:437`) — `DispVM.__init__` clones `active_template` (`clone=True`) from a running disposable template with a deferred template change via `_property_init` (bypassing `_setter_template`), assigning a `TemplateVM` (`template_for_dispvms=False`) to `dispvm.active_template`. Start and cleanup fail, leaving un-loadable XML that crashes `qubesd` on next restart. *(Previously noted in tracker `AUDIT:exp-u36-2026-12-14`, not filed upstream; `r44`-only.)*
- **`LEAD Q44-G-0132-05`** (`dispvm.py:600`) — `DispVM.is_preload_outdated` omits firewall rules and tags when checking waiting preloaded disposables against their template, handing out disposables with stale permissive firewall rules and old qrexec-policy tags. *(Duplicate: already reported as `QubesOS/qubes-issues#11372`, open PR `QubesOS/qubes-core-admin#1015`, `ADV:01-MEDIUM`; still present in `r44` and `r43`.)*
- **`LEAD Q44-G-0132-06`** (`dispvm.py:615`) — `DispVM.is_preload_outdated` checks `appvm.features.get("ephemeral-storage", False)` instead of `check_with_template` (unlike `DispVM._update_ephemeral_storage` at line 506), so enabling `ephemeral-storage` on a `TemplateVM` fails to invalidate waiting preloaded disposables (handing out non-ephemeral disposables writing unencrypted data to disk) and discards newly preloaded ones forever; also misses deferred TemplateVM root-volume source switches on non-snapshotting/`file` pools (medium confidence for the deferred-root sub-case). *(NEW in `r44`; not in `r43`, `history.tsv`, or `ref/tracker/`.)*

### Medium Confidence (1 lead)
- **`LEAD Q44-G-0132-07`** (`dispvm.py:664`) — `DispVM.wait_operational_preload` regresses from `r43`'s `stdout=DEVNULL, stderr=DEVNULL` to `self.run_service_for_stdio(service, stderr=subprocess.STDOUT)`, allowing a compromised disposable template (via `/rw/usrlocal/etc/qubes-rpc/qubes.WaitForRunningSystem` or `qubes.WaitForSession`) or boot-compromised preloaded disposable to stream unbounded bytes into dom0 `qubesd` RAM (`p.communicate()`) and trigger OOM, plus leaking `qrexec-client` subprocesses on timeout or early-request cancellation. *(NEW `r44` regression; not in `history.tsv` or `ref/tracker/`; sibling unbounded `run_service_for_stdio` callers also identified in `qubesvm.py`, `net.py`, `storage/__init__.py`, and `ext/pci.py`.)*

### Low Confidence (0 leads)
- None.
