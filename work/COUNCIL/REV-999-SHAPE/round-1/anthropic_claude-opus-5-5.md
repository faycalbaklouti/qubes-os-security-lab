1. Smallest change: arm the expiry timer that `save()` already arms whenever rules enter memory (`Firewall.load()`, `Firewall.clone()`), and load every qube's firewall on `domain-load` so a qubesd restart re-arms it. Line numbers below are in the reviewed tree `26583ee5` (the patch applied to `54618967`).
   The diff does only that, plus what keeps it correct:
   - The callback stops reloading the file (`qubes/firewall.py:512-519`), because `load()` now arms a timer and a disposable has no `firewall.xml`.
   - `save()` drops expired rules from `self.rules` (`:528-536`), because `min()` at `:559-562` counts expired rules and would otherwise re-arm at once, forever.
   - The removed-qube check (`:514-516`) is needed because disposables are usually removed before a cloned rule expires, and the callback no longer re-reads the file.
   - The `except` in the handler (`qubes/vm/mix/net.py:786-791`) keeps qubesd starting when a `firewall.xml` can't be loaded.

   The `test_006` change is forced: main's version fails on this tree. The clone hunk (one line plus `test_009`) goes past issue #11319, which reports the restart case, and closes the same gap where disposables get their rules. One test is surplus (see 4).

2. `qubes.firewall.Firewall` owns the state. `save()` (`firewall.py:521-553`) is the only place that drops expired rules and fires `firewall-changed`. `_schedule_expire_rules()` (`:555-569`) is the only place that computes the next expiry and arms `_expire_rules()`. `NetVMMixin.firewall` (`net.py:776-780`) owns the lazy instance, and the new handler (`net.py:782-791`) only forces it.
   - **Earliest expiry:** computed at `firewall.py:559-562`, nowhere else.
   - **Expired-rule filter:** `firewall.py:530-531`. The same test outside the diff (`Rule.rule` `:373`, `Rule.api_rule` `:388`, `qdb_entries()` `:582`, `qubes/api/admin.py:2348`) still covers the time before the timer fires and offline mode.
   - **Scheduling:** `firewall.py:483` (clone), `:503` (load) and `:553` (save), all through `:563-569`. It is reached from `net.py:787` (domain-load) and `firewall.py:519` (timer, then `save()`).
   - **Removed-qube check:** `firewall.py:515`, nowhere else.

   Two overlaps remain:
   - `save()` now walks the rules twice (`:529-535` and `:559-562`) where main walked once. That's the cost of one shared expiry computation, on lists of a few rules.
   - Nothing cancels a pending timer. A timer armed at domain-load (`:503`) and one armed by an Admin API save (`admin.py:2375`, then `:553`) both run `save()` at the same expiry. Main already stacks timers on repeated `save()`.

3. What I searched:
   - `call_later|call_at` in `qubes/`: only `firewall.py:569`, so there is no timer helper to reuse.
   - Every `domain-load` handler. `net.py:288` (`on_domain_load_netvm_loop_check`) has another job and returns early when there is no netvm. The new handler follows its `on_domain_load_<purpose>` naming.
   - `not in self.app.domains`: `qubesvm.py:1550-1552`, whose comment the diff copies, and `dispvm.py:1157`.
   - Every `__eq__` under `qubes/`: only `Label` and `property` (`qubes/__init__.py:101,367`). So `VMCollection.__contains__` (`app.py:871-872`) compares qubes by identity, and a re-created qube with the same name doesn't pass the check.
   - Writers of `firewall.xml`: only `Firewall.save()`. Callers of `clone()` and `Firewall(`: `dispvm.py:441` and `net.py:779`.

   The diff reuses:
   - `save()` as the whole timer body.
   - `Expire.expired` (`firewall.py:243`).
   - Main's scheduling block, unchanged.
   - The test fixtures `TestVM`, `TestApp` and `TestVMM` (`tests/firewall.py:40-58`), plus `QubesTestCase.loop`.
   - The `qubes.config.qubes_base_dir` patch pattern (`tests/vm/qubesvm.py:3434`).

   Not used, correctly: `TestEmitter`/`assertEventFired` (`tests/__init__.py:177,723`), since `TestVM` isn't an emitter and patching `fire_event` is lighter; and `TestQubesDB` (`tests/vm/qubesvm.py:106`), since the tests assert the event.

4. On the tree, `pytest qubes/tests/firewall.py qubes/tests/vm/mix/net.py` gives 71 passed, 1 skipped, 2 xfailed. All six new or changed tests fail on base code. I then removed one hunk at a time and reran them.
   - **Delete `test_190_domain_load_firewall`** (`tests/vm/mix/net.py:410-413`). It asserts the private `vm._firewall` and still passed with `firewall.py:503` removed, so it doesn't check what the handler is for. Removing the handler fails `test_191` as well.
   - **Guard tests.** `test_010_auto_expire_removed_vm` (`tests/firewall.py:667-675`) is the only test that fails without `firewall.py:514-516`, and it calls the private `_expire_rules()`. `test_191_domain_load_firewall_broken` (`tests/vm/mix/net.py:415-432`) is the only one that fails without the `except`. Both stay, because each is the only coverage of a line that keeps the fix safe. The last assertion of `test_191` (`:430-432`) passes on base code.
   - **No code hunk goes.** Removing `:483`, `:503`, `:514-516`, `:536`, the handler or its `except` each fails a test and reopens a case from the notes.
   - **`fw.rules = list(rules)` stays** (`tests/firewall.py:593`). Without the copy, `test_006` also passed when `save()` stopped dropping expired rules.

5. What changes beyond the bug:
   - **Operators:** none. `Expire.expired` keeps `<`, and `min(..., default=None)` gives what main's `<` scan gave.
   - **Defaults:** none.
   - **Public behaviour:**
     - qubesd start reads every qube's `firewall.xml` and logs a warning for one it can't load. The notes credit this to Marek's #999 review; I couldn't see that comment.
     - Rules that expired while qubesd was down are dropped at start: the file is rewritten and `firewall-changed` updates the net qube of running qubes.
     - The timer no longer re-reads `firewall.xml`, so a hand edit made while qubesd runs is overwritten at the next expiry.
     - A disposable gets its own `firewall.xml` when a cloned rule expires.
     - `save()` removes expired rules from `vm.firewall.rules`. Neither `admin.vm.firewall.Get` nor QubesDB showed them anyway.
     - Removed qubes no longer log "firewall save error" plus an asyncio traceback when their timer fires.
   - **Existing tests:** `test_006_auto_expire_rules` changed in three lines (`:579`, `:589`, `:593`) and `TestVM` gained `app.domains` (`:55`). No test was removed or weakened.
   - **Lint:** black 26.12.0 (`-l80`) leaves the four files unchanged. pylint 4.2.0 with the repo `.pylintrc` reports nothing new compared with base.

BLOCKING:
- `qubes/tests/vm/mix/net.py:410-414` (`test_190_domain_load_firewall` and the blank line after it) | It asserts the private `vm._firewall` and stayed green when I removed the timer arming in `load()` (`qubes/firewall.py:503`). Removing the handler fails `test_191` as well, and loading a qube without `firewall.xml` is already covered by `test_001_save_load_empty` (`qubes/tests/firewall.py:495-498`). Maintainers reject tests that restate the code: "This test just repeats the logic of the function." (marmarta, https://github.com/QubesOS/qubes-desktop-linux-manager/pull/330) | `test_191` keeps the handler's wiring and error path. `test_008` keeps the behaviour: load arms the timer, the expired rule leaves memory and file, and `firewall-changed` fires. Coverage stays: `ci/coveragerc` measures lines only, `test_191` runs all of `net.py:786-791`, and `qubes/tests/vm/appvm.py:154` fires `domain-load` on an AppVM.

NON-BLOCKING:
- `qubes/tests/vm/mix/net.py:430-432` passes on base code, so it tests the unchanged `NetVMMixin.firewall`. The `QubesVMError` comes from `vm.firewall` itself, `.qdb_entries()` never runs, and no qube is started. | Drop the three lines, or keep them as the fail-closed check with a comment that says what is checked: `# a later vm.firewall still raises; no default rules`.
- Stacked timers can run `save()` twice for one expiry (`firewall.py:503` at domain-load, `:553` after an Admin API Set). | No change. Main already stacks timers on repeated `save()`, the second run changes nothing, and a timer handle with cancel sites is what bloated #999.
- The commit subject's "resync" appears nowhere in the body, and "load/clone" is a slash pair. | `firewall: schedule rule expiry on load and clone`
- Outside this diff, from reading only (not run): a disposable's cloned rules live only in memory. `DispVM.__init__` only calls `clone()` (`dispvm.py:441`), and only `Firewall.save()` writes `firewall.xml`. So after a qubesd restart, `vm.firewall` loads the default accept rule (`firewall.py:465-467`, `:502`), and the next netvm reload would apply it. This exists on main and this diff doesn't change it. | Check and file separately, not in this PR.

CHOICE: n/a

VERDICT: shrink
