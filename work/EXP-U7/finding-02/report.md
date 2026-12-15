# Finding 02: waiting preloaded disposables keep the template's old features and old `default_dispvm`

Status: confirmed live on bare-metal Qubes OS 4.3.2 (perf3bm), fix tested live before and after. Not posted anywhere. This is a leftover of the same bug as qubes-issues#11372 (firewall rules and tags), not a new class of bug.

## What breaks

With preloading on, Qubes keeps one or two disposables started and paused. If you then change a feature of the disposable template (for example a `service.*` switch) or its `default_dispvm`, the waiting disposable is not replaced. The next disposable you open is the old one, with the old settings. Disposables created after that are correct.

For `default_dispvm` this matters when the change is a tightening. The shipped policy lets every qube run `qubes.VMShell`, `qubes.OpenInVM` and similar services in `@dispvm`, which means "a new disposable of my `default_dispvm`". If you set a template's `default_dispvm` to none so that its disposables cannot open further disposables, the waiting one can still do it once.

Like #11372, this needs a settings change in dom0, affects only the one or two waiting disposables, and heals once they are used. No qube can trigger it. It is a `[bug:low]` to `[bug:mid]` reliability bug, same rating question as #11372.

## Shown live on stock `qubes-core-dom0-4.3.53-1.fc41`

`poc/f2_preload.sh` creates a disposable template `e2e-u7-dvm` with `default_dispvm=e2e-u7-dvm2` and feature `service.u7-old=1`, waits for a preloaded disposable, then changes the template (`default_dispvm` to none, removes `service.u7-old`, adds `service.u7-new`), waits 40 s and asks for a disposable. Verbatim (`poc/traces/swap-run.log`, the part before the file swap):

```
== 16:16:32 template e2e-u7-dvm: default_dispvm=e2e-u7-dvm2 service.u7-old=1 service.u7-new=
== 16:16:42 waiting preloaded disposable: 'disp4450' state=Paused default_dispvm=e2e-u7-dvm2
== 16:16:42 admin now changes the template: default_dispvm -> none, removes service.u7-old, adds service.u7-new
== 16:16:43 template e2e-u7-dvm: default_dispvm='' service.u7-old='' service.u7-new=1
== 16:16:43 sleep 40 (qubesd refreshes outdated preloads 30 s after a template property change)
== 16:17:23 preload list now: 'disp4450'
== 16:17:23 request a disposable of e2e-u7-dvm (as a user would: qvm-run --dispvm)
disposable hostname: disp4450
qubesdb /qubes-service/: u7-old 
== 16:17:30 running disposable disp4450: was_the_waiting_preload=yes default_dispvm=e2e-u7-dvm2 features: service.u7-old 1;
== 16:17:37 a disposable created after the change, for comparison (preloading off)
disposable hostname: disp5694
qubesdb /qubes-service/: u7-new 
```

The disposable handed out 47 s after the change still has `default_dispvm=e2e-u7-dvm2` and the removed service, and lacks the new one. The inside of the qube agrees (`/qubes-service/u7-old` in its QubesDB).

An earlier run of the same script (`poc/traces/f2-before.log`) shows the same result. It ended with a `qubesd` connection error because another lane restarted `qubesd` on the shared host at that moment, so the run above was repeated inside the host lock.

## Why it happens

`qubes/vm/dispvm.py` (4.3.53):

- `DispVM.__init__()` copies the template's features once, at creation (lines 398 to 404).
- `is_preload_outdated()` (lines 449 to 481) compares volume state and properties. It never looks at features.
- `default_dispvm` is in `PRELOAD_OUTDATED_IGNORED_PROPERTIES` (line 37). It has to be skipped in the generic comparison, because a disposable's default is its own template while an AppVM's default is the global setting, so the two differ even when nothing was changed. The side effect is that a value set on the template is never compared either.

`qubes/vm/mix/dvmtemplate.py`, `on_dvmtemplate_property_changed()` (lines 162 to 170) refreshes preloads on property changes only, and skips the ignored names. Nothing reacts to feature changes. (`main` handles one feature, `ephemeral-storage`, as a special case.)

Upstream closed qubes-issues#10525 ("preloaded disposables should refresh after any change in disposable settings") with the property comparison. Firewall rules and tags are #11372 and `qubes-core-admin#1015`. Features and `default_dispvm` are what is still missing.

## Fix

Three small changes, in the style of the existing code:

1. `is_preload_outdated()` also compares the two feature sets, ignoring the prefixes that belong to one side only: `preload-dispvm` (all preload bookkeeping), `internal`, `deferred-netvm-original`, and on `main` `ephemeral-storage`, which is not copied.
2. `is_preload_outdated()` compares `default_dispvm` with what a new disposable would get: the template's value if it is set there, else the template itself.
3. The disposable template refreshes its preloads when one of its features changes, the same way it already does for properties (30 s delay).

Patches: `patch/qubes-core-admin-main-d6f47cb4-preload-features-default-dispvm.patch`, `...-release4.3-271eeb6a-...` and `...-v4.3.53-...` (the files used for the live test).

A change of `default_dispvm` is caught when the next disposable is requested, not 30 s after the change: the stale preload is discarded and a fresh disposable is created for that request. Making it proactive too means taking `default_dispvm` out of the ignore list, which made an existing unit test fail, so it was left alone.

### After the fix, live on perf3bm

Same script, patched files in place (`poc/traces/swap-run.log`):

```
== 16:18:39 template e2e-u7-dvm: default_dispvm=e2e-u7-dvm2 service.u7-old=1 service.u7-new=
== 16:18:48 waiting preloaded disposable: 'disp5098' state=Paused default_dispvm=e2e-u7-dvm2
== 16:18:48 admin now changes the template: default_dispvm -> none, removes service.u7-old, adds service.u7-new
== 16:18:49 template e2e-u7-dvm: default_dispvm='' service.u7-old='' service.u7-new=1
== 16:18:49 sleep 40 (qubesd refreshes outdated preloads 30 s after a template property change)
== 16:19:29 preload list now: 'disp7487'
== 16:19:29 request a disposable of e2e-u7-dvm (as a user would: qvm-run --dispvm)
disposable hostname: disp7487
qubesdb /qubes-service/: u7-new 
== 16:19:36 running disposable disp7487: was_the_waiting_preload=no default_dispvm= features: service.u7-new 1;
```

`qubesd` log: `vm.e2e-u7-dvm: Removing qube(s) from preloaded list because of outdated volume(s) or property(ies): 'disp5098'`.

Regression check, template not changed (`poc/f2_regress.sh`): the waiting preload is still used, and the only features that differ between it and its template are the ignored ones.

```
== 16:20:15 waiting preloaded disposable: 'disp7284' state=Paused
== 16:20:15 features that differ between disp7284 and e2e-u7-dvm: < internal 1;< preload-dispvm-completed 1;< preload-dispvm-in-progress ;> preload-dispvm disp7284;> preload-dispvm-max 1;
== 16:20:15 no change to the template; sleep 35; then request a disposable
== 16:20:50 preload list now: 'disp7284'
== 16:20:51 disposable that answered: disp7284 (waiting preload was disp7284) -> preload_used=yes, request took 1295 ms
```

### Unit tests

`test_024_is_preload_outdated` in `qubes/tests/vm/dispvm.py` gets new cases: a new template feature marks the preload outdated, a `preload-dispvm-*` feature does not, a `default_dispvm` set on the template does, and removing it clears the mark. Fedora 43 CI container, Python 3.14 (`patch/unit-tests-before-after.log`):

| Branch | Extended test on unpatched code | With the fix |
|---|---|---|
| `main` `d6f47cb4` | `test_024_is_preload_outdated` fails | 70 passed |
| `release4.3` `271eeb6a` | `test_024_is_preload_outdated` fails | 48 passed, 1 skipped |

(The counts include the two tests of finding 01.)

## Risk a maintainer should look at

The feature comparison is strict. If some extension sets a feature on a disposable after it was created, or a disposable announces `supported-rpc.*` entries that its disposable template does not have, every preload of that template would be judged outdated and preloading would quietly stop working for it. On the test host the only differences were the ignored ones (see the regression trace), with a Fedora 44 template and no Whonix or GUI-domain extensions in play. This was not tested with Whonix disposable templates, with `sys-gui`, or with a disposable template that has services in `/usr/local/etc/qubes-rpc`. If that risk is not wanted, a narrower rule (compare only `service.*` and `vm-config.*`, the features that are pushed into the qube) would cover the visible effect.

## What was not tested

- Whonix, Debian and minimal templates; GUI domain setups.
- `main` live (the live run used the 4.3.53 files; `main` was unit-tested only).
- A real two-step leak through `@dispvm` from the stale disposable. The trace shows the stale `default_dispvm` property, which is what the policy reads; no call was made through it.
- The package was not rebuilt as an RPM (three Python files swapped and restored, sha256 back to stock).

## Duplicate check

- Tracker advisories 01 and 49 and qubes-issues#11372 cover firewall rules and tags. The tracker's own second-pass review (`verification/adversarial-review/second-pass/k2-fable.md`, item 3, and `k2-gemini.md`) noted "preloaded disposables also keep old features" as unverified, source only, and the published patch does not compare features. `default_dispvm` is not mentioned anywhere in that context.
- Upstream: `qubes-core-admin#1015` (open) adds firewall and tags only. #10525 (closed) was the property fix. Nothing open for features or `default_dispvm` (GitHub search, 12 December 2026).

## Suggested route

Do not open a separate issue or PR. Offer this as a follow-up inside the #11372 / `qubes-core-admin#1015` discussion (same function, same reviewer), and let the maintainer choose between the strict and the narrow feature comparison.
