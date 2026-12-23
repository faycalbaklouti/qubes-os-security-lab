# QSC-07 second-family spot check

GPT 6.2 Sol reviewed all 32 entries that Gemini 4 Neon marked `clean`. The review found **9 missed defects**, recorded **6 caveats**, and agreed without caveat on **17**. The most consequential failure is in ZFS: if the replacement rename fails after the old volume is removed, cleanup can discard the remaining copy.

The review used the `r44` source tree and traced callers where needed. The tag operator note was also checked against the extracted class in local Python. No live Qubes run, source patch, or exploit analysis was part of this check.

## Missed defects

### Q44-G-0126: `ZFSVolume._make_tmp_commit_rollback.finish`

`qubes-core-admin/qubes/storage/zfs.py:2116` removes the current volume before `:2120` renames the temporary volume into place. If the rename fails before moving the temporary dataset, the clone and copy callers run rollback (`:2159-2162`, `:2202-2205`), which deletes the temporary dataset. When the destination originally existed, neither copy is left.

### Q44-G-0130: `AdminVM.on_feature_pre_set_preload_dispvm_max`

`qubes-core-admin/qubes/vm/adminvm.py:501-503` skips all validation if no default disposable template is set. That is a supported configuration (`qubes-core-admin/qubes/app.py:1214-1222`). A nonnumeric setting accepted in that state later raises `ValueError` when the preload code reads it (`qubes-core-admin/qubes/vm/dispvm.py:105-106`, `:121`).

### Q44-G-0131: `template_changed_update_storage`

`qubes-core-admin/qubes/vm/appvm.py:41-43` replaces the existing snap-on-start volume with one initialized from class defaults. For example, changing a halted AppVM's template resets a read-only root volume to the default `rw=True` (`:132-139`). The admin API supports and saves such an override (`qubes-core-admin/qubes/api/admin.py:764-768`).

### Q44-G-0132: `DispVM.on_domain_started_dispvm`

`qubes-core-admin/qubes/vm/dispvm.py:737-748` catches cancellation of a child wait and cancellation of the handler in the same block. If the handler itself is cancelled while waiting, it can continue to pause the qube and signal preload completion (`:758-769`). If a service wait raises instead, the request waiter and any unfinished sibling service wait are left without cleanup by this handler.

### Q44-G-0134: `_default_bootmode`

`qubes-core-admin/qubes/vm/qubesvm.py:247-257` walks the configured `template` chain, but the kernel-option lookup at `:252` walks `active_template` by default (`qubes-core-admin/qubes/features.py:193-200`). During a deferred template switch, a new template whose default is `default` causes an immediate return at `qubes-core-admin/qubes/vm/qubesvm.py:250-251`. That drops a valid non-default mode from the still-active old template.

### Q44-G-0136: `QubesVM.on_create_on_disk`

`qubes-core-admin/qubes/vm/qubesvm.py:1470-1477` ignores the return value of `systemctl enable`. A nonzero exit leaves the on-disk creation hook reporting success even though it did not register the requested autostart. The property-change handler checks and reports the same class of failure (`:1430-1434`).

### Q44-G-0138: `QubesVM.get_mem`

`qubes-core-admin/qubes/vm/qubesvm.py:3133-3136` checks that the domain ID is present and assumes its row contains `memory_assigned_usable`. The host sampler keeps a partial row if the domain disappears before its name can be resolved (`qubes-core-admin/qubes/app.py:594-598`, `:617-623`, `:2168-2171`). In that case, the getter can raise `KeyError` rather than return zero for unavailable data.

### Q44-G-0141: `NetVMMixin.visible_ip`

`qubes-core-admin/qubes/vm/mix/net.py:178` uses the configured IPv4 override without parsing it. Its validator at `:686-692` listens for `feature-pre-set:net.fake-ip`, but the feature setter emits `domain-feature-pre-set:net.fake-ip` (`qubes-core-admin/qubes/features.py:69-83`). As a result, a malformed configured address can be returned as the visible IP.

### Q44-G-0143: `qubes-desktop-run` module entry point

`qubes-core-agent-linux/app-menu/qubes-desktop-run:7` forwards an empty argument list when invoked without a desktop entry. `launch` requires its first argument (`qubes-core-agent-linux/qubesagent/xdg.py:83`), so the CLI raises `TypeError` instead of showing usage.

## Clean with a note

### Q44-G-0126: `ZFSVolume.size`

`qubes-core-admin/qubes/storage/zfs.py:2287-2288` falls back to the configured size when `volume_exists()` returns false. That accessor also returns false for storage query failures (`:1126-1140`), so the property cannot distinguish an absent dataset from a failed existence check.

### Q44-G-0127: `ZFSVolume.latest_clean_snapshot`

`qubes-core-admin/qubes/storage/zfs.py:2778` filters by name but not `defer_destroy`, so a retained snapshot marked for deletion is still eligible. At `:2788`, equal creation times are resolved by list order because the accessor sorts only by creation time (`:1567-1581`). The review did not establish that every caller needs either stricter rule.

### Q44-G-0128: `XSWatcher.__init__`

`qubes-core-admin/qubes/tools/qmemmand.py:75-81` lets initialization failures propagate. The Xen 4.19.6 Python binding (`xspy_watch` and `none` in `tools/python/xen/lowlevel/xs/xs.c`) raises on a failed watch rather than returning an unchecked status. The startup sequence still sends `READY=1` before constructing the watcher (`qubes-core-admin/qubes/tools/qmemmand.py:340-344`).

### Q44-G-0129: `Tags.symmetric_difference_update`

`qubes-core-admin/qubes/vm/__init__.py:180-184` correctly rejects direct calls. The inherited `^=` operator still mutates a `Tags` instance without calling this override or emitting a tag event (`:153`, `:209-222`). The isolated Python check confirmed both behaviors; no application caller using `^=` was established.

### Q44-G-0130: `AdminVM.resume`

`qubes-core-admin/qubes/vm/adminvm.py:305` says the method does nothing, while `:310` always raises `QubesVMError`. The rejection matches the neighboring dom0 lifecycle methods; the mismatch is in the docstring.

### Q44-G-0132: `get_preload_max`

`qubes-core-admin/qubes/vm/dispvm.py:106` returns `""` for an explicitly empty feature, outside the declared `int | None` range. The current caller uses that value as false and reserves fallback to the local setting for `None` (`:119-133`), so the type mismatch does not change current template selection.
