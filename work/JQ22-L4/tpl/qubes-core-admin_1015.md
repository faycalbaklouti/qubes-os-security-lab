Updating a disposable template's firewall rules or tags does not mark already-preloaded disposables outdated, so the next `qvm-run --dispvm` hands out a preloaded qube running stale firewall rules or old tags.

Compare firewall rules and non-system tags in `is_preload_outdated()` and refresh waiting preloads on template firewall or tag changes. Without #1000, a waiting preload whose template has custom firewall rules will also be replaced after a `qubesd` restart.

### Tested

Unit tests in Fedora 45: the new firewall, tag, and refresh tests fail on `main` and pass with the fix (`pylint 4.2` `10.00/10`, `black -l80`, `mypy`, `0` merge conflicts with #989, #999, #1000, #1010, #1011). GitLab CI for this head [passed](https://gitlab.com/QubesOS/qubes-core-admin/-/pipelines/3187755801).

End to end on Qubes OS 4.3.2 nested in KVM (Xen 4.19.6), with this commit cherry-picked onto `v4.3.53` (runtime changes identical, see [backport-equivalence.txt](@@LOG QubesOS__qubes-core-admin__1015 backport-equivalence.txt@@)) and installed as a `qubes-core-dom0` RPM. With `preload-dispvm-max=1` and one preload waiting, the disposable template got a `drop` rule and a new tag.

| | Stock 4.3.53 | With this PR |
|---|---|---|
| Preload after the template change | same qube, still `accept` and old tags | replaced, `drop` and the new tag |
| Pings from `qvm-run --dispvm` | 3/3 left the NetVM | 0 |
| Preload refilled after use | yes | yes |

```
# stock 4.3.53
    preloaded now: disp9235 (was disp9235)
    running in disp9235 3 received
# with this PR
    preloaded now: disp4834 (was disp409)
    running in disp4834 0 received
```

One side effect showed up with this PR. The old preload (`disp409`) was still starting when it was discarded, its start then failed, and `qubesd` logged an unhandled exception from the task that was filling the preload:

```
2026-12-12T15:03:11+00:00 dom0 qubesd[91479]: ERROR: vm.disp409: Start failed: Cannot connect to qrexec agent for 1800 seconds, see /var/log/xen/console/guest-disp409.log for details
2026-12-12T15:03:11+00:00 dom0 qubesd[91479]: ERROR: Task exception was never retrieved
2026-12-12T15:03:11+00:00 dom0 qubesd[91479]: future: <Task finished name='Task-691' coro=<Emitter.fire_event_async() done, defined at /usr/lib/python3.13/site-packages/qubes/events.py:212> exception=QubesVMError('Cannot connect to qrexec agent for 1800 seconds, see /var/log/xen/console/guest-disp409.log for details')>
```

The traceback goes through `on_domain_preload_dispvm_used()` and `DispVM.start()` ([full journal](@@LOG QubesOS__qubes-core-admin__1015 logs/qubesd-journal-pr1015-run.txt@@)). The replacement preload worked normally. I haven't checked whether discarding a still-starting preload logs the same on `main` through another path, so this may need a guard here.

Full logs and the package swap record: [proof](@@PROOF QubesOS__qubes-core-admin__1015@@). Qube names in the traces are shortened to `test-*`.

@@FOLD QubesOS__qubes-core-admin__1015 | Before: | Before: stock qubes-core-dom0 4.3.53@@

@@FOLD QubesOS__qubes-core-admin__1015 | After: | After: qubes-core-dom0 4.3.53 with this PR (same steps)@@

Fixes QubesOS/qubes-issues#11372

Written with AI assistance.
