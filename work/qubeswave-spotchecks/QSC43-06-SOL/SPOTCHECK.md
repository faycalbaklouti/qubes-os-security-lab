# QSC43-06: Independent correctness spot check

Reviewed all 30 entries in the local `r43` tree. Seven functions or scripts had a missed functional defect; 11 had a narrower caveat.

| Verdict | Rows |
| --- | ---: |
| `agree` | 12 |
| `clean-with-note` | 11 |
| `missed-defect` | 7 |

GPT 6.2 Sol reviewed the source independently of the Gemini 4 Neon verdicts. The verdicts cover ordinary software correctness, not security. This was a source review with focused in-memory checks, not a live Qubes OS test. All paths below are relative to `<lanes>/qubeswave/trees/r43`.

## Missed defects

- `QubesVM.clone_disk_files` (`qubes-core-admin/qubes/vm/qubesvm.py:2302`): The guard compares `self.name` with `domains.keys()`, which aliases `qids()` (`qubes-core-admin/qubes/app.py:474-482`). A registered running destination with its normal directory reaches the existing-directory assertion instead of getting `QubesVMNotHaltedError`.
- `DVMTemplateMixin.remove_preload_excess` (`qubes-core-admin/qubes/vm/mix/dvmtemplate.py:813,817`): The function removes names from the preload feature before starting cleanup. It doesn't retain the tasks or handle their exceptions. If cleanup fails before removing a qube, it can remain present but no longer appear in the preload list.
- `NetVMMixin.on_property_set_ip6` (`qubes-core-admin/qubes/vm/mix/net.py:677`): The handler registers `property-reset:ipv6`, but the property is named `ip6` (line 144). Resetting a manually set IPv6 address emits `property-reset:ip6`, so observers don't receive this handler's `visible_ip6` and gateway notifications.
- `NetVMMixin.on_property_set_provides` (`qubes-core-admin/qubes/vm/mix/net.py:739-745`): The handler notifies observers about `gateway` and `gateway6` on assignment only. Resetting `provides_network` from true to its default false changes those derived properties but doesn't send the notifications.
- `Emitter.fire_event` (`qubes-core-admin/qubes/events.py:204-209`): A synchronous dispatch rejects async handlers as documented, but only after `_fire_event()` has created their coroutine objects. It raises without closing them. An in-memory check observed both the documented exception and an unawaited-coroutine warning.
- Update script (`qubes-core-agent-linux/package-managers/qubes-download-dom0-updates.sh:135-151`): Check-only mode treats `1` as an error and `100` as updates available. Other nonzero statuses go down the same success path as `0`, so a failed check can report “No new updates available.” The RPM database rebuild status is also unchecked at line 123.
- `Appmenus.appmenus_update` (`qubes-desktop-linux-common/qubesappmenus/__init__.py:706`): A forced template update passes `force` to child icon generation but drops it from child desktop-entry registration. Unchanged child entries that need re-registration are skipped. Separately, a nonzero cache-refresh result at lines 711-714 doesn't fail the update.

## Clean with notes

- `QubesVM.delay` (`qubes-core-admin/qubes/vm/qubesvm.py:2939-2940`): If the delay is cancelled during sleep, raw coroutine arguments never reach `gather()` and aren't closed. Existing callers pass raw cleanup coroutines; an in-memory check confirmed one was still unstarted and unclosed after cancellation.
- `QubesVM.get_power_state` (`qubes-core-admin/qubes/vm/qubesvm.py:2477-2486`): Each comparison reads a fresh libvirt state. A domain that pauses after the `PAUSED` comparison can miss that branch. Also, the docstring lists `NA` at line 2371, but the method never returns it.
- `DVMTemplateMixin.get_feat_preload_threshold` (`qubes-core-admin/qubes/vm/mix/dvmtemplate.py:599`): Valid values are converted from MiB to bytes. If a malformed value is already in the local configuration, `int()` raises during preload. The preload caller handles a missing memory file, not an invalid stored threshold (`qubes-core-admin/qubes/vm/mix/dvmtemplate.py:530-538`).
- `NetVMMixin.has_firewall` (`qubes-core-admin/qubes/vm/mix/net.py:788`): The result means a saved rules path exists, not that the rules differ from defaults. `Firewall.save()` can write the same rules produced by `load_defaults()` (`qubes-core-admin/qubes/firewall.py:512-514,600-629`).
- `PropertyHolder.property_dict` (`qubes-core-admin/qubes/__init__.py:648-653`): A subclass can shadow a base property with an ordinary attribute. The lookup still lists the base descriptor because only property descriptors count as seen names.
- `Emitter._fire_event` (`qubes-core-admin/qubes/events.py:170-175`): When a later synchronous handler raises, coroutine objects collected from earlier async handlers aren't returned or closed. An in-memory check observed an unawaited-coroutine warning on this exception path.
- `get_parser_for_command` (`qubes-core-admin/qubes/tools/__init__.py:542-544`): An `AttributeError` from inside an existing `get_parser()` factory gets the same top-level diagnostic as an absent factory. The original error remains in the exception context, but the reported reason is misleading.
- `is_protected_file` (`qubes-core-agent-linux/init/functions:97-100`): File-list read errors are silent, and a later no-match can overwrite an earlier error status. The hostname setup caller treats both outcomes as no match (`qubes-core-agent-linux/vm-systemd/qubes-early-vm-config.sh:20-29`).
- `is_updateable` (`qubes-core-agent-linux/init/functions:87`): It compares the read's output to `True` without checking its status. If QubesDB is unavailable, the caller skips the app-menu sync just as it would for a non-updateable VM (`qubes-core-agent-linux/app-menu/qubes-trigger-sync-appmenus.sh:7-9`).
- `Appmenus.write_desktop_file` (`qubes-desktop-linux-common/qubesappmenus/__init__.py:175-176`): Opening the destination in write mode truncates the current launcher first. An I/O failure while writing can leave the launcher empty or incomplete.
- `AppmenusExtension.collect_done_tasks` (`qubes-desktop-linux-common/qubesappmenusext/__init__.py:140-141`): `task.result()` can raise `CancelledError`, which bypasses `except Exception`. The cancelled task remains queued and can interrupt another collection. This was checked with a cancelled task; no normal cancellation path was established for these tasks.
