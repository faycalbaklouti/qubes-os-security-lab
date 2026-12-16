# A waiting preloaded disposable keeps its template's old features

Preloading keeps one or two disposables paused. If you change a template feature or `default_dispvm`, the next request still gets the waiting disposable with its old settings. Disposables started after it get the new settings.

No qube can cause this. It follows a change made in dom0 and affects only the disposables already waiting. It was confirmed on bare metal on 12 December 2026. A second run ruled out the patch, so this remains a tracker-only `bug:low` finding.

## Result

While a disposable waited, the test set the template's `default_dispvm` to none. It replaced `service.u7-old` with `service.u7-new`. Forty seconds later it requested a disposable, as `qvm-run --dispvm` does.

| | Stock `qubes-core-dom0` 4.3.53 | With the tested patch |
|---|---|---|
| Waiting disposable before the change | `disp4450` | `disp5098` |
| Waiting disposable 40 s after the change | `disp4450`, the same | `disp7487`, a new one |
| Disposable the request got | `disp4450`, with the old `default_dispvm` and the old feature | `disp7487`, with no `default_dispvm` and the new feature |
| Request with the template unchanged | not run | the waiting `disp7284`, in 1295 ms |

From [`logs/swap-run.log`](logs/swap-run.log), with the stock files:

```text
== 16:16:42 waiting preloaded disposable: 'disp4450' state=Paused default_dispvm=other-dvm
== 16:16:42 admin now changes the template: default_dispvm -> none, removes service.u7-old, adds service.u7-new
== 16:17:23 preload list now: 'disp4450'
disposable hostname: disp4450
qubesdb /qubes-service/: u7-old
== 16:17:30 running disposable disp4450: was_the_waiting_preload=yes default_dispvm=other-dvm features: service.u7-old 1;
```

With the patched files:

```text
== 16:19:29 preload list now: 'disp7487'
disposable hostname: disp7487
qubesdb /qubes-service/: u7-new
== 16:19:36 running disposable disp7487: was_the_waiting_preload=no default_dispvm= features: service.u7-new 1;
```

Here `other-dvm` replaces the second template's lab name in the raw log. The QubesDB inside each disposable agrees with dom0. An earlier run with the stock files gave the same result ([`logs/f2-before.log`](logs/f2-before.log)). A qubesd restart on the shared host caused a connection error in the last step.

## Cause

The relevant code matches 4.3.53 on `main` (`fb2b66d8`, 16 December):

- [`is_preload_outdated()`][outdated] compares volumes and properties. Of the features, it compares only `ephemeral-storage`.
- The comparison [skips][ignored] the template's `default_dispvm`.
- The template [refreshes waiting disposables][propchanged] 30 seconds after a property change, but not after a feature change.

[qubes-issues#11372][11372] and our open [qubes-core-admin#1015][1015] cover the same gap for firewall rules and tags.

## Why the patch was rejected

The patch compares all features except those that only track preloading. It compares `default_dispvm` with the value a new disposable would get, and it refreshes waiting disposables after a feature change.  On `main` (`d6f47cb4`), 70 unit tests passed. On `release4.3` (`271eeb6a`), 48 passed and 1 was skipped. The counts include tests for another finding fixed in the same run. Results for the new tests without the fix weren't kept.

A second run on 12 December, on Qubes OS 4.3.2 in KVM, found that comparing all features makes some waiting disposables look outdated every time:

- Whonix: after a user unsets `gui-events-max-delay` on a Whonix disposable template, the Whonix extension still sets it to 100 on each new disposable.
- Application menus: when the disposable template has `default-menu-items` but no `menu-items`, the menu tool gives each new disposable that missing feature.

Each request would discard the waiting disposable and start a new one, defeating preloading for that template. Menu edits in dom0 would also restart waiting disposables. A fix needs a narrower rule, for example comparing only the features that reach the qube (`service.*`, `vm-config.*`). The raw log is unavailable. The [verdict record][work] quotes the decisive lines.

## Setup

- Qubes OS 4.3.2 on bare metal with KSM off, dom0 `qubes-core-dom0-4.3.53-1.fc41`, disposable templates from `fedora-44-xfce`. Another test on the same boot recorded `ksm_run: 0` ([log][ksm]).
- The patched run swapped three Python files of the installed package, restarted qubesd and then put the stock files back. The log lists the files and their hashes. One of the files belongs to another finding tested in the same window, the [`qubes.FeaturesRequest` limit][fr], whose lines are in the same log.
- The same `rpm -V` output appeared before and after the run.
- The KVM host had KSM on for the second run. No result here depends on timing or memory accounting.

## How to reproduce

Run the scripts in [`scripts/`](scripts/) as root in dom0 of a test system. They create throwaway test qubes.

1. `f2_preload.sh` creates two disposable templates from `fedora-44-xfce` and turns preloading on for one. It changes that template while a disposable waits, then requests a disposable 40 s later.
2. `f2_regress.sh` requests a disposable without a change.
3. `swap_run.sh` runs both around the file swap. It expects the backups and the patched files under `/root/e2e/U7/`.

## Not tested

- Whonix, Debian and minimal templates with the stock code.
- A call through the stale `default_dispvm`. The log shows the old value that policy reads.
- The patch on `main` in a running system, or built as a package.

## Files

- [`logs/swap-run.log`](logs/swap-run.log): the stock run, the patched run, the run with an unchanged template, and the restore.
- [`logs/f2-before.log`](logs/f2-before.log): the earlier stock run.
- [`logs/test-main-patched.out`](logs/test-main-patched.out): the unit tests with the patch on the main branch.
- [`logs/test-r43-patched.out`](logs/test-r43-patched.out): the same on the 4.3 release branch.
- [`patches/`](patches/): the patch for 4.3.53, used live, and for `main`, used for the unit tests.
- [`scripts/`](scripts/): the test scripts.

Host names in the logs and scripts are replaced with `<bare-metal-host>`, and the run folder is named `U7`.

[outdated]: https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/dispvm.py#L600-L638
[ignored]: https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/dispvm.py#L34-L63
[propchanged]: https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/mix/dvmtemplate.py#L171-L179
[11372]: https://github.com/QubesOS/qubes-issues/issues/11372
[1015]: https://github.com/QubesOS/qubes-core-admin/pull/1015
[work]: ../../work/README.md
[ksm]: ../QubesOS__qubes-core-agent-linux__initialize-home-chown-and-nautilus-recent/logs/live-baremetal-output.txt
[fr]: ../QubesOS__qubes-core-admin__features-request-limit/README.md

Models used: finding, bare-metal runs and patch by Claude Fable 5.2. Second run and review by Gemini 4 Carbon. Text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
