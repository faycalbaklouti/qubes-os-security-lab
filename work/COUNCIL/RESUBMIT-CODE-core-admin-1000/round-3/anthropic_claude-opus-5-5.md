1. The smallest fix is to write the disposable's in-memory firewall rules to `firewall.xml` once its directory exists. The diff does that and nothing more. The handler is the save and its condition (`qubes/vm/dispvm.py:649-656`), and the test is `qubes/tests/vm/dispvm.py:1146-1158`. The new imports are only the ones those lines need (`qubes.firewall` in both files, `tempfile` in the test).

2. `qubes.firewall.Firewall` owns the state: `clone()` (`qubes/firewall.py:469`), `load()` (`:484`), `save()` (`:517`) and `__eq__` (`:460`). The disposable reaches it through `NetVMMixin.firewall` (`qubes/vm/mix/net.py:777-780`). The diff only touches that state at three places:
   - `qubes/vm/dispvm.py:655` compares the rules by building a fresh `Firewall(self)`, which reuses `load()` and `load_defaults()` instead of a second file check.
   - `qubes/vm/dispvm.py:656` writes them through `Firewall.save()`, which also sends the existing `firewall-changed` event and arms the existing expiry timer.
   - `qubes/tests/vm/dispvm.py:1157` loads them back through `Firewall(dispvm)`.

   Nothing else in the diff computes, filters or schedules firewall state. `git grep 'firewall.clone\|firewall.save()'` outside the tests finds only `qubes/api/admin.py:2375` (the `admin.vm.firewall.Set` handler), `dispvm.py:442` (the clone this patch completes) and the new line `dispvm.py:656`.

3. What I searched: `qubes/firewall.py`; the `domain-create-on-disk` event (`qubesvm.py:2691`, plus the handler at `qubesvm.py:1466`); `firewall` across `qubes/vm/*.py` and `qubes/vm/mix/net.py`; the `TemporaryDirectory` and `qubes_base_dir` patches in `qubes/tests/vm/*.py`; and the `_create_dispvm` fixture. The diff reuses what it found:
   - `Firewall.__eq__`, `Firewall.load()`/`load_defaults()` and `Firewall.save()`.
   - The existing `domain-create-on-disk` event, fired after `os.makedirs` (`qubesvm.py:2672`).
   - The `_create_dispvm()` fixture (`tests/vm/dispvm.py:934`).
   - The `TemporaryDirectory()` + `mock.patch("qubes.config.qubes_base_dir", ...)` pattern from `tests/vm/qubesvm.py:3433-3435`.

   The handler is named differently from `QubesVM.on_create_on_disk` (`qubesvm.py:1467`), so the parent's autostart handler isn't shadowed. Its signature `(self, _event, **_kwargs) -> None` matches its neighbours at `dispvm.py:871` and `:882`. No file-presence check is duplicated.

4. I would delete nothing. The `!=` branch isn't a guard that only keeps tests green. Disposables whose template has the default rules stay as they are on `main`: no `firewall.xml` is written and no `firewall-changed` event fires. An unconditional save breaks 16 existing creation tests that mock `os.makedirs` (`PR-1000/proto-B-unconditional/failed-ids.txt`). `test_034` tests behaviour, not a guard: it saves real rules to a temporary directory, loads them from disk again and compares. `arms.txt` shows it fails on the base and with `dispvm.py` reverted, and passes on the head. No test in the diff exercises a guard alone. The skip branch has no new test, but the 16 existing tests above cover it, and adding a test is outside a removal-only review.

5. Behaviour beyond the bug: none for disposables whose template has the default rules. For a template with non-default rules, three things change:
   - The disposable now gets a `firewall.xml` at creation. That is the fix.
   - `firewall-changed` fires once at creation. The handler at `net.py:757-762` sees the qube not running and does nothing.
   - An inherited rule with `expire=` now arms the expiry timer through `save()`.

   No operator, default, API or existing test changes. Disposables that already lost their rules before this patch aren't repaired, which is a known limit and not code to add.

BLOCKING: none

NON-BLOCKING:
- The handler docstring at `qubes/vm/dispvm.py:651-654` is three lines for a two-line body. | Optionally shorten it to one line: `"""Save the firewall rules cloned from the disposable template."""`. The condition line already explains the skip.
- `save()` now arms an expiry timer for inherited temporary rules on a disposable that may be removed before the rule ends (`qubes/firewall.py:568-575`, reached from `dispvm.py:656`). | No code change. Keep it as the live check already planned, and record the stock-versus-patched result in FACTS.md before calling anything pre-existing.

CHOICE: n/a

VERDICT: ship
