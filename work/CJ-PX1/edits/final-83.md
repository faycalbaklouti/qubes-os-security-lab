qvm-appmenus creates no menu entries or icons for a disposable with `auto_cleanup=True` (`qubesappmenus/__init__.py:307` and `:543` return early), but the extension still runs qubes.UpdateAppMenusFor for each such disposable (line numbers on main at 992d022):

- the `domain-create-on-disk` handler awaits an update (`qubesappmenusext/__init__.py:112-114`), so a new disposable is started only after a qvm-appmenus run in the GUI qube;
- the `menu-items` feature copied from the disposable template schedules another update (`:216-223`), using a preloaded disposable one more (`:225-231`).

This PR skips these updates for auto-cleanup disposables, also on label and guivm changes; named disposables and other qubes are handled as before. For such a disposable the skipped run also made an empty `~/.local/share/qubes-appmenus/<name>/` directory, ran `xdg-desktop-menu forceupdate`, and set its `menu-items` from its template's `default-menu-items` if it had none; the app menu shows it with its template's entries. Menu removal is unchanged: `qvm-appmenus --remove` also deletes that directory with anything `qvm-sync-appmenus` stored in it.

Unit tests: 2 new tests deliver the events in core-admin's order to the registered handlers. On main 1 of them fails (4 subtests, e.g. `2 != 0` updates for a disposable, `3 != 0` for a preloaded one); with this PR all 24 tests pass and pylint stays at 10.00/10.

Test with core-admin's DispVM code, main and release4.3 (storage, libvirt and start mocked, not a live system): app-menu calls per disposable 3 -> 1 (2 -> 1 when the template has no menu-items), per preloaded disposable 5 -> 2; a named disposable keeps its 3.

Tested on Qubes OS 4.3.2 in a nested test system (Xen 4.19.6 under KVM, qubes-desktop-linux-common 4.3.1, qubes-core-dom0 4.3.53). This commit's extension change, applied to the release4.3 extension (same added lines as here), was copied over the installed file; it was not built as an RPM or run on bare metal. An auto-cleanup disposable that was created, started and stopped logged 2 `Updating appmenus` lines and 1 `Removing appmenus` line with the stock extension, and only the `Removing` line with this change. A named disposable logged 3 calls both times, and qubesd logged no traceback. Commands and raw logs: https://github.com/faycalbaklouti/qubes-os-performance-review/blob/6b3d17ada400f3082ff1086589324228000488b3/impl/vm-startup/evidence/live-lab-appmenus/README.md

4.3 is affected too. The extension change cherry-picks cleanly to release4.3, the new tests do not (no extension tests there); I can open a PR for it.

`git merge-tree` shows one conflict with #81, in `create_on_disk()`; I can rebase on whichever lands first.

<details><summary>qubesd journal for one disposable and one named disposable, stock and with this change</summary>

```text
### phase stock
stock: disposable disp8276 auto_cleanup=True
stock: qvm-start exit 0
stock: qvm-shutdown exit 0
stock: qvm-create perf2b2-am-ctl-stock exit 0
stock: qvm-remove perf2b2-am-ctl-stock exit 0
2026-12-09T17:17:22+00:00 dom0 qubesd[297825]: INFO: Updating appmenus for 'disp8276' in 'dom0'
2026-12-09T17:17:22+00:00 dom0 qubesd[297825]: INFO: Updating appmenus for 'disp8276' in 'dom0'
2026-12-09T17:18:41+00:00 dom0 qubesd[297825]: INFO: Removing appmenus for 'disp8276' in 'dom0'
2026-12-09T17:18:42+00:00 dom0 qubesd[297825]: INFO: Updating appmenus for 'perf2b2-am-ctl-stock' in 'dom0'
2026-12-09T17:18:42+00:00 dom0 qubesd[297825]: INFO: Updating appmenus for 'perf2b2-am-ctl-stock' in 'dom0'
2026-12-09T17:18:45+00:00 dom0 qubesd[297825]: INFO: Removing appmenus for 'perf2b2-am-ctl-stock' in 'dom0'
RESULT stock disposable=disp8276 calls=3 control=perf2b2-am-ctl-stock calls=3
### phase patched
patched: disposable disp4664 auto_cleanup=True
patched: qvm-start exit 0
patched: qvm-shutdown exit 0
patched: qvm-create perf2b2-am-ctl-patched exit 0
patched: qvm-remove perf2b2-am-ctl-patched exit 0
2026-12-09T17:20:11+00:00 dom0 qubesd[1138639]: INFO: Removing appmenus for 'disp4664' in 'dom0'
2026-12-09T17:20:12+00:00 dom0 qubesd[1138639]: INFO: Updating appmenus for 'perf2b2-am-ctl-patched' in 'dom0'
2026-12-09T17:20:12+00:00 dom0 qubesd[1138639]: INFO: Updating appmenus for 'perf2b2-am-ctl-patched' in 'dom0'
2026-12-09T17:20:15+00:00 dom0 qubesd[1138639]: INFO: Removing appmenus for 'perf2b2-am-ctl-patched' in 'dom0'
RESULT patched disposable=disp4664 calls=1 control=perf2b2-am-ctl-patched calls=3
### qubesd tracebacks while the patched file was installed: 0
```

The disposables were created from `default-dvm` (its `menu-items`: `qubes-run-terminal.desktop org.mozilla.firefox.desktop`); the control is a named disposable created and removed in each phase. The stock extension was restored afterwards (sha256 `43514622...`, `rpm -V` clean).

</details>

Written with AI assistance.
