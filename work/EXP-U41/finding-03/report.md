# EXP-U41-03: `qubes-core-admin#1013` Functional, PF/VF Conflict, Rebase, and CI/Packaging Defects (Non-Security)

Tracker-only record (functional/reliability/CI bugs in unmerged PR #1013; summarized inside the single planned review comment on `QubesOS/qubes-core-admin#1013`, not filed as a separate issue or PR).

See `pr1013-review-notes.md` for line-by-line details. Summary of verified before -> after checks in Fedora 41 container (`localhost/exp-u41-test:f41`):
- `test_02`: `pick_free_virtual_function()` skips VFs whose parent PF is assigned (`FAIL -> PASS`).
- `test_03`: `_holds()` handles wildcard `port_id="*"` + `device_id="*"` (`FAIL -> PASS`).
- `test_04`: `_holds()` normalizes legacy SBDF `01_10.0` vs canonical `00_03.0-00_10.0` (`FAIL -> PASS`).
- `test_05`: `PCIDeviceExtension.on_device_list_attached()` catches `UnsupportedDevice` when a behind-bridge VF disappears while attached (`ERROR -> PASS`).
- `test_06`: `qubes/ext/pci.py:_cache_get()` does not cache `UnknownDevice` misses permanently (`FAIL -> PASS`).
- `test_07a`, `test_07b`: `PCIDeviceExtension.on_domain_pre_start()` refuses starting a PF qube while a running qube holds one of its VFs (and vice versa) right before `bind_pci_to_pciback()` (`FAIL -> PASS`).
- `test_08`: `on_domain_dispvm_created()` refuses `preload=True` instead of silently grabbing VFs while paused (`FAIL -> PASS`).
- `u41_sriov_lease_after_failed_start.py`: failed `dispvm.start()` leaks VF on PR base `16d5a733`, fixed after rebase onto `release4.3@d092db8b` (`_auto_cleanup` -> `_delete_domain`).
- `check-spec-files.sh`: `rpm_spec/core-dom0.spec.in` omits `qubes/tests/ext_sriov.py` (GitLab `build-fc41` `18875904912`: `1 unpackaged -> 0`).
- `test_013_from_appvm_created_event_failure`: sync `def handler` leaves unawaited coroutine (GitLab `checks-tests` `18875904909`: `ERROR -> PASS` with `async def`).
- `domain-create-on-disk` trap: calling `cleanup(force=True)` on `domain-create-on-disk` for named disposables (`auto_cleanup=False`) triggers `KeyError` at `qubes/api/admin.py:1318`.
