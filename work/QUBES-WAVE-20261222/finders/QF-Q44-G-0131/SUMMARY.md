# Audit Summary - Chunk Q44-G-0131

- Chunk: `Q44-G-0131` (`r44`, class `G`, `qubes-core-admin/qubes/vm/appvm.py:1-209`)
- Model run: `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- Ledger gate: `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0131 LEDGER.tsv` -> `OK Q44-G-0131 rows=10` (exit `0`)

## Function Verdict Counts

- Total functions: `10`
- `clean`: `5`
- `lead`: `5`
- `unreachable`: `0`
- `not-built`: `0`

## Leads Grouped by Confidence

Total distinct leads in `FINDINGS.md`: `4` (`high`: `4`, `medium`: `0`, `low`: `0`).

### High confidence (4)
1. `LEAD Q44-G-0131-01` (`qubes-core-admin/qubes/vm/appvm.py:124`, also `appvm.py:70-72`) - Missing `clone=False` on `AppVM.active_template` lets any untrusted guest invoking a default-allowed `@dispvm` qrexec service persist an invalid `TemplateVM` as the new disposable's `active_template` in `qubes.xml`, permanently wedging `qubesd` across restarts once dom0 changes a running disposable template's `template`. (Duplicate of tracker `AUDIT:exp-u36-2026-12-14` Finding 2; unfixed in `r44`, absent in `r43`.)
2. `LEAD Q44-G-0131-02` (`qubes-core-admin/qubes/vm/appvm.py:204`, also `appvm.py:61-76`) - `AppVM.on_property_set_template` records `active_template` during `property-set:template` after `LocalVM`-bound extensions (Whonix/Kicksecure) run in reversed MRO, updating running-guest qrexec policy tags (`anon-vm`, `sdwdate-gui-client`) before shutdown. (Duplicate of `QubesOS/qubes-issues#11418` / open PR `QubesOS/qubes-core-admin#1041`; unfixed in `r44`, absent in `r43`.)
3. `LEAD Q44-G-0131-03` (`qubes-core-admin/qubes/vm/appvm.py:58`, also `appvm.py:43,103-108`) - **New**: `domain_loaded` -> `apply_deferred_template` -> `template_changed_update_storage_tree` iterates halted descendant disposables during `Qubes.load()` in alphabetical name order while alphabetically-later disposables (e.g., `sys-firewall`, `sys-net`, `sys-usb` after `debian-13-dvm` or `fedora-44-dvm`) still have `storage=None`, crashing `qubesd` startup and `qvm-backup` (`offline_mode=True`) with `AttributeError`. (Absent in `r43`.)
4. `LEAD Q44-G-0131-04` (`qubes-core-admin/qubes/vm/appvm.py:96`, also `appvm.py:90-91,100,103-108`) - **New**: `apply_deferred_template` calls `vm.app.save()` mid-`Qubes.load()` while alphabetically-later VMs still have `volumes={}`, writing empty `<volume-config/>` for them into `/var/lib/qubes/qubes.xml` (stripping `ephemeral="True"`, custom `pool`, `size`, `revisions_to_keep`, `rw`, and `private-changes`); additionally, `appvm.py:90-91` compares `Volume` objects with `is not`, causing false triggers on `CallbackPool` and uncached `ThinPool`/`ZFSPool` loads. (Absent in `r43` `appvm.py`, but cross-file sibling `DVMTemplateMixin.on_domain_loaded` at `qubes/vm/mix/dvmtemplate.py:122` exists in both `r43` and `r44`.)

### Medium confidence (0)
- None.

### Low confidence (0)
- None.
