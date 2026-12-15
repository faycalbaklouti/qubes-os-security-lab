# Plan: revision of QubesOS/qubes-desktop-linux-common#83

Problem: starting an unnamed disposable waits for a menu update that creates no entries or icons. The qubesd appmenus
extension asks the interface qube for one (a `qubes.UpdateAppMenusFor` call, one `qvm-appmenus --update` run) when
the disposable is created, and qubesd awaits that call before the disposable starts. Copying the `menu-items` feature
of the disposable template and using a preloaded disposable trigger more requests. qvm-appmenus makes no menus for a
disposable with `auto_cleanup` set.

The open PR (head 9428ee94) adds a helper `is_auto_cleanup_dispvm()`, called by five handlers (19 changed non-test
lines), and 97 test lines with an event-delivery harness.

## Options

A. Keep the PR's code: five handlers decide whether to request an update.
   + Also skips the task and `collect_done_tasks()` those handlers create.
   - One decision spread over five handlers; callers it doesn't guard still reach the interface qube (queued updates
     replayed by `on_domain_start()`); tests need a harness that replays events.

B. One early return at the top of `update_appmenus(vm)`, the function that makes the call, before `guivm = vm.guivm`:
       if vm.klass == 'DispVM' and vm.auto_cleanup:
           # qvm-appmenus creates no menus for it
           return
   and one unit test in `TC_00_Appmenus` calling `update_appmenus()` with `TestVM` stand-ins: an auto-cleanup
   disposable gets no service call, a named one still gets `qubes.UpdateAppMenusFor+<name>`.
   + 3 changed lines; all current callers of `update_appmenus()` share the check, including the queue.
   + `update_appmenus()` already holds the other per-qube "don't ask" decisions (no interface qube, not running).
   + `create_on_disk()` stays untouched; `git merge-tree` with fepitre's #81 is clean on the revised tree.
   - The asynchronous handlers still schedule a task that returns at once.

C. Make the interface qube's `qubes.UpdateAppMenusFor` exit early: qubesd still waits for the service call.

## Behaviour change to document

The skipped `qvm-appmenus --update` also ran `appmenus_init()`, which gives a disposable without `menu-items` the
`default-menu-items` of its disposable template. A disposable normally gets `menu-items` with the template's other
features at creation, so this applies only when the template has `default-menu-items` and no `menu-items`. Nothing
reads that feature on an auto-cleanup disposable: no menus or icons are made for it, and the app menu builds its
entries from the disposable template's files. Checked live (below).

## Must keep working (checked before and after)

Named disposables (`auto_cleanup=False`) get menu files, which are removed with them; app qubes and TemplateVMs
unchanged (label change re-tints icons, clone creates menus); removal of an auto-cleanup disposable still calls
`qubes.RemoveAppMenusFor` and deletes what `qvm-sync-appmenus` stored for it; the disposable template's menu files and
its entries in the app menu unchanged; no "Failed to update/remove appmenus" lines and no qubesd tracebacks.

## Tests and proof

CI exactly: pylint on `qubesappmenus`, `coverage run -m unittest -v qubesappmenus.tests` in the Qubes CI image with
core-admin-client and linux-utils on PYTHONPATH; the new test fails on `main`, passes on the revision, fails with the
fix reverted. End to end on a bare-metal Qubes OS 4.3.2 dom0 (KSM off), RPMs of `main` and of the revision built with
the package spec, signed 4.3.1 restored at the end with `rpm -V` clean. Run 1: appmenus journal lines per unnamed,
preloaded and named disposable, stock, `main`, revision, `main` again. Run 2: the checks of the two lists above, and
time until `qvm-run -p --dispvm` prints its output, in interleaved blocks on `main` and the revision.

## Maintainers' preference, with evidence

B. The repository guide lists "New helper functions next to an existing one that could take a parameter" under
Avoid and quotes marmarek: "better extend `_is_old_path`, instead of adding separate function" (#59). The family
guide: "Simplicity wins. Overengineering ... helper sprawl ... are turned down". marmarek named "the amount of
duplication" in our core-admin#999 (Matrix, 14 Dec). The merged #74 added per-handler guards, but each of those
depends on the event (whether `appmenus-dispvm` or `template_for_dispvms` matters); this one depends only on the qube.

Chosen: B (round 1, GPT 6.3 Astra agreed; Gemini critics timed out, round 2 runs on this plan).
