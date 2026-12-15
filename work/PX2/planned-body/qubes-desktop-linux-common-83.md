qvm-appmenus creates no menu entries or icons for a disposable with `auto_cleanup=True` (`qubesappmenus/__init__.py:307` and `:543` return early), but the extension still runs qubes.UpdateAppMenusFor for each such disposable (line numbers on main at 992d022):

- the `domain-create-on-disk` handler awaits an update (`qubesappmenusext/__init__.py:112-114`), so a new disposable is started only after a qvm-appmenus run in the GUI qube;
- the `menu-items` feature copied from the disposable template schedules another update (`:216-223`), using a preloaded disposable one more (`:225-231`).

This PR skips these updates for auto-cleanup disposables, also on label and guivm changes; named disposables and other qubes are handled as before. For such a disposable the skipped run also made an empty `~/.local/share/qubes-appmenus/<name>/` directory, ran `xdg-desktop-menu forceupdate`, and set its `menu-items` from its template's `default-menu-items` if it had none; the app menu shows it with its template's entries. Menu removal is unchanged: `qvm-appmenus --remove` also deletes that directory with anything `qvm-sync-appmenus` stored in it.

Unit tests: 2 new tests deliver the events in core-admin's order to the registered handlers. On main 1 of them fails (4 subtests, e.g. `2 != 0` updates for a disposable, `3 != 0` for a preloaded one); with this PR all 24 tests pass and pylint stays at 10.00/10.
Test with core-admin's DispVM code, main and release4.3 (storage, libvirt and start mocked, not a live system): app-menu calls per disposable 3 -> 1 (2 -> 1 when the template has no menu-items), per preloaded disposable 5 -> 2; a named disposable keeps its 3.

Tested on a bare-metal Qubes OS 4.3.2 machine (Xeon E-2386G, Xen 4.19.6, KSM off in dom0, dom0 as GUI qube) with `qubes-desktop-linux-common` and `qubes-menus` RPMs built from main `992d022c` and from this PR with the package's spec, each installed in turn and qubesd restarted:

| | main | this PR |
|---|---|---|
| `qvm-run -p --dispvm=<dvm> -- hostname`, appmenus calls per disposable (8 runs) | 2 updates + 1 removal | 1 removal |
| same, start + run + shutdown, median (min-max) of 8 | 9.41 s (9.28-10.37) | 9.16 s (8.86-11.34) |
| named disposable: create, start, stop, remove | 2 updates + 1 removal | 2 updates + 1 removal |

So with dom0 as the GUI qube a disposable saves about 0.25 s; I did not measure it with a separate GUI qube, where each skipped update is a qrexec call into it. The signed 4.3.1 packages were reinstalled afterwards (`rpm -V` clean). Commands, raw logs and the RPM build logs: https://github.com/faycalbaklouti/qubes-os-performance-review/blob/dce1c012e117024ea9bd25d86a6ec8f158536aeb/impl/vm-startup/evidence/bare-metal-rpm-appmenus/README.md

On main, the named disposable's two concurrent updates once collided: one `qvm-appmenus` run failed with `FileExistsError` on `~/.local/share/qubes-appmenus/e2e-px2-nd83/apps` (the qube still started). This PR doesn't touch named disposables and I saw it only once, so I left it out of this change.

4.3 is affected too. The extension change cherry-picks cleanly to release4.3, the new tests do not (no extension tests there); I can open a PR for it.
`git merge-tree` shows one conflict with #81, in `create_on_disk()`; I can rebase on whichever lands first.

<details><summary>qubesd appmenus lines and timings with each RPM installed (bare metal)</summary>

```text
[13:30:35] KSM in dom0: run=0 pages_shared=0 full_scans=0; Xen: 4.19.6; dom0 6.18.64-1.qubes.fc41.x86_64; Qubes release 4.3.2 (R4.3);  Intel(R) Xeon(R) E-2386G CPU @ 3.50GHz
[13:30:35] e2e-px2-dvm: template_for_dispvms=True template=fedora-44-xfce memory=400 maxmem=4000 guivm=dom0; menu-items='qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop'
[13:30:39] [before] now: qubes-desktop-linux-common-4.4.0-1.px2base83.fc41.noarch qubes-menus-4.4.0-1.px2base83.fc41.noarch
      563ecfdd1d08e47a430a6057adc706a3239df38fd7d2ed3fe702b381bc484c76 /usr/lib/python3.13/site-packages/qubesappmenusext/__init__.py
[13:31:08] [before] run 1: qvm-run --dispvm rc=0 in 10.37 s (start, run, shutdown), disposable disp9455: updates=2 removals=1
[13:31:25] [before] run 2: qvm-run --dispvm rc=0 in 9.53 s (start, run, shutdown), disposable disp2421: updates=2 removals=1
[13:31:41] [before] run 3: qvm-run --dispvm rc=0 in 9.42 s (start, run, shutdown), disposable disp421: updates=2 removals=1
[13:31:58] [before] run 4: qvm-run --dispvm rc=0 in 9.36 s (start, run, shutdown), disposable disp496: updates=2 removals=1
[13:32:14] [before] run 5: qvm-run --dispvm rc=0 in 9.34 s (start, run, shutdown), disposable disp9298: updates=2 removals=1
[13:32:31] [before] run 6: qvm-run --dispvm rc=0 in 9.52 s (start, run, shutdown), disposable disp6121: updates=2 removals=1
[13:32:47] [before] run 7: qvm-run --dispvm rc=0 in 9.28 s (start, run, shutdown), disposable disp9524: updates=2 removals=1
[13:33:03] [before] run 8: qvm-run --dispvm rc=0 in 9.39 s (start, run, shutdown), disposable disp5192: updates=2 removals=1
[13:33:24] [before] named disposable e2e-px2-nd83 (create, start, stop, remove): updates=2 removals=1; exists now: qvm-check: e2e-px2-nd83: non-existent!
[13:33:27] [after] now: qubes-desktop-linux-common-4.4.0-1.px2pr83.fc41.noarch qubes-menus-4.4.0-1.px2pr83.fc41.noarch
      82c875eb9169e06f9ec108dbc0e4e6fcd5b7ace330a80d8ee4b0f6aa7b5bcfbc /usr/lib/python3.13/site-packages/qubesappmenusext/__init__.py
[13:33:54] [after] run 1: qvm-run --dispvm rc=0 in 9.25 s (start, run, shutdown), disposable disp6369: updates=0 removals=1
[13:34:10] [after] run 2: qvm-run --dispvm rc=0 in 8.86 s (start, run, shutdown), disposable disp5248: updates=0 removals=1
[13:34:26] [after] run 3: qvm-run --dispvm rc=0 in 9.24 s (start, run, shutdown), disposable disp572: updates=0 removals=1
[13:34:42] [after] run 4: qvm-run --dispvm rc=0 in 9.01 s (start, run, shutdown), disposable disp8120: updates=0 removals=1
[13:34:59] [after] run 5: qvm-run --dispvm rc=0 in 9.11 s (start, run, shutdown), disposable disp4393: updates=0 removals=1
[13:35:15] [after] run 6: qvm-run --dispvm rc=0 in 9.20 s (start, run, shutdown), disposable disp9972: updates=0 removals=1
[13:35:33] [after] run 7: qvm-run --dispvm rc=0 in 11.34 s (start, run, shutdown), disposable disp1580: updates=0 removals=1
[13:35:49] [after] run 8: qvm-run --dispvm rc=0 in 9.00 s (start, run, shutdown), disposable disp4245: updates=0 removals=1
[13:36:09] [after] named disposable e2e-px2-nd83 (create, start, stop, remove): updates=2 removals=1; exists now: qvm-check: e2e-px2-nd83: non-existent!
[13:36:09] [after] qubesd tracebacks during this arm: 0
[13:36:14] rpm -V qubes-desktop-linux-common qubes-menus: clean
```

Counts are the qubesd journal lines `Updating appmenus for '<name>'` and `Removing appmenus for '<name>'`. Each arm started with one uncounted warm-up disposable.

</details>

Written with AI assistance.
