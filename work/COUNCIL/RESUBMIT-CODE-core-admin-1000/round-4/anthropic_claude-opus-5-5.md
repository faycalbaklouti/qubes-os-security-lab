1. The smallest fix is to write the disposable's in-memory firewall rules to `firewall.xml` once its directory exists. The diff does that and nothing else. In `qubes/vm/dispvm.py`, it adds a handler at lines 649-656 and the `qubes.firewall` import at line 31. In `qubes/tests/vm/dispvm.py`, it adds one test at lines 1146-1158 and the `tempfile` and `qubes.firewall` imports at lines 23 and 30. I would also keep the `!=` condition. Without it, every disposable with default rules gets a `firewall.xml` and fires `firewall-changed`. That would change behaviour beyond the bug. It would also make the 16 existing creation tests that mock `os.makedirs` fail (`PR-1000/proto-B-unconditional/failed-ids.txt`). Changing those tests would be a change beyond the bug too.

2. `qubes.firewall.Firewall` owns the state, and so does the disposable's `_firewall` instance (`qubes/vm/mix/net.py:285`). `Firewall.load()` at `firewall.py:484` decides between the file and the defaults. `Firewall.__eq__` at `firewall.py:460` compares rules, and `Firewall.save()` at `firewall.py:517` writes the file. The diff calls all three and computes nothing itself. Only one place in the diff decides whether to save: `qubes/vm/dispvm.py:655`. It adds no second check for whether the file exists. The two existing ones stay as they are, `firewall.py:487` and `backup.py:429`, and the head adds none. Only one place clones the rules, the existing `dispvm.py:442`. Nothing in the diff schedules anything; any expiry timer comes from the existing `Firewall.save()`.

3. I searched `qubes/` for these:
   - `firewall.clone`: only `dispvm.py:442`.
   - `firewall.save` / `.firewall.save()`: only `api/admin.py:2375` and the integration tests.
   - `firewall_conf` / `firewall.xml`: `firewall.py:486,519` and `backup.py:428`.
   - `domain-create-on-disk`: `qubesvm.py:1466,2691`.
   - `qubes_base_dir` / `TemporaryDirectory` in `qubes/tests/vm/`.

   The diff reuses `Firewall.load_defaults` through `load`, plus `Firewall.__eq__` and `Firewall.save`. It does not re-implement any of them. The test uses the class's own `_create_dispvm` helper (`tests/vm/dispvm.py:934`). It patches the base directory the same way `qubes/tests/vm/qubesvm.py:3433-3434` already does. No existing test in `TC_00_DispVM` covers firewall persistence. The handler name `on_domain_create_on_disk` doesn't override `QubesVM.on_create_on_disk` (`qubesvm.py:1467`), so both handlers run.

4. I wouldn't delete any hunk, branch or test. The `!=` branch isn't there just to keep the tests green. It keeps disposables with default rules exactly as they are on `main`. `test_034` tests a behaviour, not a guard. It saves real rules into a temporary directory, loads a new `Firewall` from disk, and compares the rules. In `unit-arms/arms.txt` it fails on base, passes on the fix and fails again with the fix reverted. No test reaches only the guard.

5. Disposables whose template has non-default rules now get a `firewall.xml` when they're created. That's the fix. As side effects, `backup.py:428-430` now includes that file in a backup of a named disposable. `Firewall.save()` also fires `firewall-changed` once at creation, which does nothing before the qube starts. If a rule has `expire`, the save schedules its expiry timer. Operators, defaults, public signatures and existing tests are unchanged. CI on this tree shows the same 50 environment failures as `main`, with pylint, mypy and black clean (`PR-1000/ci-head/`).

BLOCKING: none

NON-BLOCKING:
- The commit body's last claim, that disposables with default rules still get no `firewall.xml`, has no direct test. Only the 16 existing creation tests that mock `os.makedirs` would catch it (C4.5), and the live run checks it on the installed package. | Keep the sentence, or remove it from the message if a reviewer asks for every claim to be tested. Add no test in this round.
- `test_034` sits between `test_033` and the existing `test_024` (`tests/vm/dispvm.py:1146`, `1162`). | It fits after `test_033` and the number is free, so leave it where it is.

CHOICE: n/a

VERDICT: ship
