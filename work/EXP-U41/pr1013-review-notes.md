# PR #1013 (`QubesOS/qubes-core-admin#1013`, head `b4f3f4ce` on `release4.3@16d5a733`) — Audit Review Notes

Reviewed `QubesOS/qubes-core-admin#1013` as posted (`b4f3f4ce`) and rebased onto current `release4.3` (`d092db8b`). All unit checks ran in a Fedora 41 container (`localhost/exp-u41-test:f41`, Python 3.13.9, `qubes-core-qrexec`) against real core-admin objects; the shipped `85-admin-backup-restore.policy` evaluation also ran directly in the nested Qubes OS 4.3.2 lab dom0 (`qubes-core-dom0-4.3.53-1.fc41`).

## Summary of defects (with before/after verification)

1. **Admin API policy bypass via `admin.vm.feature.Set+sriov-pool` and `Remove` (Security — Policy Bypass):**
   - `qubes/ext/sriov.py` registers no `admin-permission:admin.vm.feature.Set`/`Remove` restriction on `sriov-pool`, and `qubes/ext/admin.py:PROHIBITED_FEATURES` does not include it.
   - Any non-dom0 caller granted `admin.vm.feature.Set` without `admin.vm.device.pci.Assign` can set `sriov-pool=<vendor>:<device>` on a disposable template so `qubesd` assigns host PCI VFs to new disposables.
   - Verified in live dom0 (`03-pciback-config-reset.log` Phase 3F): `qrexec.policy.parser.FilePolicy` resolves `admin.vm.feature.Set+sriov-pool` and `admin.vm.property.Set+template_for_dispvms` from `@tag:backup-restore-mgmt` to `@tag:backup-restore-in-progress` as `AllowResolution` via `/etc/qubes/policy.d/85-admin-backup-restore.policy:15,17`, while denying `admin.vm.device.pci.Assign` and `Attach` (`AccessDenied: no matching rule found`).
   - Tests: `test_01_non_dom0_feature_set_sriov_pool_blocked` and `test_10_non_dom0_feature_remove_sriov_pool_blocked` (FAIL on `b4f3f4ce` & `d092db8b` -> PASS with `AdminVM` check); `test_09_dom0_feature_set_sriov_pool_allowed` positive control passes before and after.

2. **Cross-qube VF reuse without reset/scrub confirmation (Security — Cross-Qube State Leakage):**
   - As soon as disposable A stops and is removed, `is_in_use()` returns `False` and disposable B receives the same VF without confirming that hardware FLR and PF-side cleanup succeeded.
   - Live nested Qubes OS 4.3.2 bed (`01-vf-reuse.log`): on emulated Intel 82576 (`igb`), `u41-a`'s secondary unicast MAC filters survived `xen-pciback` PCIe FLR, `igb_vf_reset_event()`, and Xen `DomIO:8007` quarantine, delivering `3/3` `STALE-A-MV1` and `3/3` `STALE-A-MV2` frames to unconfigured, non-promiscuous `u41-b`.
   - Source reading (`xe` on Linux `6.18.66-qubes` & `7.3.7-qubes`; no SR-IOV Intel GPU hardware in lab): PCIe FLR returns to `xen-pciback` before the PF's async FLR state machine completes GGTT/LMEM scrubbing, `xe_sriov_vfio_wait_flr_done` is exported only to `xe-vfio-pci`, and `xe` has no sysfs FLR-completion ABI.

3. **No PF-vs-VF conflict check (`pick_free_virtual_function` and `domain-pre-start`) (Reliability / Isolation Hygiene):**
   - `pick_free_virtual_function()` never checks whether a VF's parent physical function (`physfn`) is assigned or attached to another qube (`test_02`: FAIL before -> PASS after).
   - `PCIDeviceExtension.on_domain_pre_start()` does not refuse starting a qube with a PF while a running qube holds one of its VFs (or vice versa), allowing `bind_pci_to_pciback()` to unbind the PF driver and invoke `pci_disable_sriov()` underneath running VF guests (`xe_pci_sriov_configure(..., 0)` omits `pci_vfs_assigned()`, unlike `igb` which refused teardown in Phase 3E).
   - Checking in `PCIDeviceExtension.on_domain_pre_start()` right before `bind_pci_to_pciback()` (rather than blocking persistent Admin API `Assign`) is deterministic (no handler-set ordering bug) and preserves legal persistent multi-assignment between halted qubes (`test_07a`, `test_07b`: FAIL before -> PASS after).

4. **Lease-tracking gaps in `_holds()` (Functional Bug):**
   - Wildcard `port_id="*"` with `device_id="*"` (verified accepted by `VirtualDevice.from_qarg("dom0+*+*")` and `DeviceAssignment.deserialize`) returns `False` in `_holds()`, disagreeing with `DeviceAssignment.matches()` (`test_03`: FAIL before -> PASS after).
   - Behind-bridge VF assigned in legacy SBDF form (`01_10.0`, accepted by `PCIDevice` and `VirtualDevice.from_qarg`) does not match canonical `00_03.0-00_10.0` (`test_04`: FAIL before -> PASS after).

5. **`sriov_numvfs` changes under running qubes break `is_in_use()` and poison `_cache_get()` (Functional Bug in `qubes/ext/pci.py` hit by `#1013`):**
   - Lowering `sriov_numvfs` while a running qube holds a behind-bridge VF removes its sysfs entry; `PCIDeviceExtension.on_device_list_attached()` calls `PCIDevice(..., libvirt_name=...)` -> `sbdf_to_path()` returns `None` -> raises uncaught `UnsupportedDevice` (even after `e54b1cd2` on `release4.3`, which catches only `DeviceNotFound`), crashing `is_in_use()` for subsequent disposables (`test_05`: ERROR before -> PASS after).
   - `_cache_get()` permanently caches `UnknownDevice` misses in `lru_cache(maxsize=None)`, so querying a VF port before `sriov_numvfs` creates it causes `pick_free_virtual_function()` to skip it permanently (`test_06`: FAIL before -> PASS after).

6. **Preloaded disposables silently grab VFs (`preload=True`) (Functional Bug):**
   - `on_domain_dispvm_created()` ignores `preload=True`, so preloaded disposables hold VFs while paused and fail preload creation when `preload-dispvm-max` exceeds available VFs (`test_08`: FAIL before -> PASS after).

7. **Failure paths, rebase breakage, and `domain-create-on-disk` trap (Functional / Rebase Bugs):**
   - On PR base `16d5a733`, a failed `dispvm.start()` leaves the disposable in `qubes.xml` and leaks its VF lease permanently (`u41_sriov_lease_after_failed_start.py`: FAIL on `wt-pr`, PASS after rebasing onto `release4.3@d092db8b` which has PR `#1005`).
   - Rebasing onto `d092db8b` requires renaming `dispvm._auto_cleanup()` to `dispvm._delete_domain()` (`e302f3da`) and resolving `qubes/tests/__init__.py` (`93530090`).
   - An unstarted disposable created via `admin.vm.CreateDisposable` still holds its VF until removed or rebooted.
   - Author's planned move to `domain-create-on-disk` calling `cleanup(force=True)` (comment `2026-12-12T10:23:40Z`): `domain-create-on-disk` also runs for named disposables (`qvm-create --class DispVM`, `auto_cleanup=False`) in `admin._vm_create()`; removing `vm` from `app.domains` before re-raising causes `del self.app.domains[vm]` (`qubes/api/admin.py:1318`) to raise `KeyError` and mask the pool-exhaustion error.

8. **CI and packaging failures on PR head `b4f3f4ce`:**
   - `rpm_spec/core-dom0.spec.in` omits `%{python3_sitelib}/qubes/tests/ext_sriov.py` -> GitLab `build-fc41` (`18875904912`) fails with `Installed (but unpackaged) file(s) found` (`check-spec-files.sh`: 1 unpackaged before -> 0 after).
   - `qubes/tests/vm/dispvm.py:test_013_from_appvm_created_event_failure` adds a sync `def handler` on `DispVM` that raises after `SRIOVPoolExtension.on_domain_dispvm_created` (on parent `LocalVM`) already created an unawaited coroutine -> `RuntimeWarning` -> `RuntimeError` in GitLab `checks-tests` (`18875904909`) (ERROR before -> PASS after changing `handler` to `async def`).
   - Read the Docs failure (`36566582`, `doc/index.rst:13: nonexisting document 'qubes-api'`) is pre-existing on `release4.3@16d5a733`.
