# Audit Summary: Q43-D-0079

- **Chunk:** `Q43-D-0079` (`qubes-core-admin/qubes/vm/dispvm.py:1-895`, tree `r43`, class `R43D`)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0079 LEDGER.tsv` -> `OK Q43-D-0079 rows=27` (exit 0)

## Function Counts

| Category | Count |
|---|---:|
| Total functions / blocks | 27 |
| `clean` | 22 |
| `lead` | 5 |
| `unreachable` | 0 |
| `not-built` | 0 |

*(Note: 5 ledger rows have verdict `lead` — `<module-top>`, `DispVM.__init__`, `DispVM.is_preload_outdated`, `DispVM.from_appvm`, and `DispVM.gen_disposable` — mapping to 5 leads in `FINDINGS.md`: `<module-top>` and `DispVM.is_preload_outdated` share LEAD-03, while `DispVM.__init__` carries LEAD-01 and LEAD-02.)*

## Leads by Confidence

### High confidence
- **LEAD Q43-D-0079-01** (`qubes-core-admin/qubes/vm/dispvm.py:397`, `DispVM.__init__`): Cloned firewall rules are never saved to `firewall.xml`, failing open to `0 accept` after `qubesd` restart or reboot. *(Duplicate of open `#11318` / `#1000` / `ADV:04-HIGH`; still present in `r44`.)*
- **LEAD Q43-D-0079-03** (`qubes-core-admin/qubes/vm/dispvm.py:449` & `34-61`, `DispVM.is_preload_outdated` & `PRELOAD_OUTDATED_IGNORED_PROPERTIES`): Waiting preloaded disposables miss template changes to firewall rules, tags, security-relevant features, and `default_dispvm`. *(Firewall/tags duplicate of open `#11372` / `#1015`; features/`default_dispvm` duplicate of tracker-held `U7-02`; still present in `r44` except `ephemeral-storage`.)*

### Medium confidence (includes one high-confidence known half + one new medium-confidence half)
- **LEAD Q43-D-0079-02** (`qubes-core-admin/qubes/vm/dispvm.py:405`, `DispVM.__init__`): Stale system-default `guivm-*`/`audiovm-*` tags persist after `clone_properties` *(duplicate of open `#11371` / `#1014`, high confidence)* **and** `self.tags.update(template.tags)` unconditionally copies `PROTECTED_TAG_PREFIXES` (`guivm-*`, `audiovm-*`, `relayvm-*`, `created-by-*`) with `events_enabled=True`, bypassing `#1014` on explicit overrides, re-firing `GUI.set_guivm_on_created_by` to revert `guivm`, and crashing with `KeyError` if the template's creator was deleted *(**NEW**, medium confidence; still present in `r44`)*.
- **LEAD Q43-D-0079-04** (`qubes-core-admin/qubes/vm/dispvm.py:786`, `DispVM.from_appvm`): Returning an already-booted, already-unpaused preloaded disposable before `admin.vm.CreateDisposable` adds `created-by-<src>` defeats `GUI.set_guivm_on_created_by` (`set-created-guivm`) isolation, leaving the disposable's GUI wired to `dom0` while tagged for the caller's GuiVM *(**NEW**; still present in `r44`)*.

### Low confidence
- **LEAD Q43-D-0079-05** (`qubes-core-admin/qubes/vm/dispvm.py:836`, `DispVM.gen_disposable`): Missing `try/except` rollback when `create_on_disk()` fails after `add_new_vm()` and `mark_preload()` leaks persistent ghost `DispVM` entries in `app.domains`/`qubes.xml` and stalls subsequent `@dispvm` callers for 72 seconds *(**NEW**, sibling of `admin.py:_vm_create`; still present in `r44`)*.
