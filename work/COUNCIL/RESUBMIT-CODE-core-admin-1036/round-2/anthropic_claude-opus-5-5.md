1. **Smallest fix.** Before the resume loop in `suspend_post()`, call the existing `Firewall.save()` for each qube that has a rule with `expire=`. `save()` already skips expired rules, fires `firewall-changed` and schedules the next expiry. The diff does only that: 7 code lines and a 4-line comment in `qubes/api/internal.py:406-419`, one fixture line and one test.

2. **Owner and places.** `qubes.firewall.Firewall` owns the state (`qubes/firewall.py:445`). `save()` at `:517-560` skips expired rules and schedules the timer, and `qdb_entries()` at `:573` filters what reaches QubesDB. The diff has one place that touches this state: `qubes/api/internal.py:416`, `any(rule.expire for rule in vm.firewall.rules)`. That line decides whether to save at all. It does not decide which rules have expired, so it doesn't repeat `save()`. Removing it would rewrite every `firewall.xml`, create one for qubes that have none, and reload every running qube's rules in its net qube. The domain walk with the two `isinstance` filters (`internal.py:410-414`) is now in 5 places, up from 4, and it sits next to the resume loop at `:421-431`. A separate step keeps every save finished before the first `resume()` is created, so it stays. Neither filter line can go: `AdminVM` is a subclass of `LocalVM` (`qubes/vm/adminvm.py:67`) and has no `NetVMMixin`, so it has no `firewall`.

3. **Existing helpers.** I searched for `_expire_rules`, `firewall.save()`, `call_later`, `firewall-changed`, `Firewall(` and `def firewall` in `qubes/`, and read `qubes/vm/mix/net.py:757-780` and `qubes/firewall.py:445-585`. `Firewall.save()` does the whole job and the diff reuses it. `Firewall._expire_rules()` (`firewall.py:510`) is a private `load()` plus `save()`. The `load()` adds nothing here because the in-memory rules are what the API saves. Nothing in `qubes/app.py` or `qubes/ext/` already loads or re-checks firewalls on resume. The test uses the existing `TC_00_API_Misc.create_mockvm()` fixture and the `PREVIOUSLY_PAUSED` patching that the neighbouring tests use.

4. **What to delete.** Nothing in the code: every line is needed. The fixture line `firewall=mock.Mock(rules=[])` (`qubes/tests/api_internal.py:76`) is required. Without it, `create_mockvm()`'s `spec=LocalVM` mock raises `AttributeError` on `vm.firewall`, and then again on `vm.log` inside the `except`, which would break `test_000` and `test_001`. Every assertion in `test_002` (`api_internal.py:222-246`) checks behaviour: a qube with an expiring rule is saved, a qube without one is not, and the save comes before `resume()`. `assertIsNone(ret)` copies its neighbours and is harmless. No test only reaches a guard. The broad `except` is justified by a reproduced case (a halted qube with a truncated `firewall.xml`) and copies `suspend_pre()`'s `except Exception` at `internal.py:376-378`.

5. **Beyond the bug.**
   - No operator, default, API or existing assertion changes.
   - Each resume now loads `firewall.xml` lazily for every local qube, halted ones included. Before, only qubes whose firewall had been touched were loaded. A broken file in a halted qube now logs one warning per resume.
   - The timer handle from before the suspend is not cancelled. It fires late and runs a harmless `_expire_rules()`.
   - Both points were recorded as limits in round 1. Removing lines can't change either of them.

BLOCKING: none

NON-BLOCKING:
- `qubes/api/internal.py:406-409`: the comment says saving "re-arms the timer", but `save()` adds a second `call_later` and the old one stays. | Shrink it to two lines without "re-arms", e.g. `# Timers that end expire= rules don't count suspended time; drop the` / `# rules that expired meanwhile before any qube runs again.`
- Commit body, last sentence of the first paragraph ("qvm-firewall already hides it as expired."). | Keep it, since it names the visible mismatch a maintainer would check first. Drop it only if the body needs to get under the repository's 9-line p90.

CHOICE: n/a

VERDICT: ship
