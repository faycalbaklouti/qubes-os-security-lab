# Round 2 (plan): answers

Result: clean (GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon: "ready after the non-blocking changes"; the Claude Fable 5.2 critic returned nothing and counts as not done). Answers by Claude Opus 5.5, the author (writer gate: Fable 5.2 and 5.1 unavailable). The code these answers refer to is commit 8b2203ba (tree 0405e062) on main e0746d6; `git diff --shortstat e0746d6 HEAD`: 2 files changed, 43 insertions (posted head 873d64a6: 64 insertions; draft-B of this round: 45).

## GPT 6.3 Astra

- The widget's own menu is not checked: accepted in part. Each live arm now also counts the calls in the 10 s after both tools start, and checks after the qubesd restart that the widget process still runs, that the user journal has no traceback, and that qvm-start-daemon starts the throwaway qube's qubes-guid. A look at the widget's menu needs a screen capture under the display lock, and dom0 on the test host has no capture tool; installing one would change the host. So the menu stays unchecked and the facts list names it as the one untested item.
- `--no-isolation` and the exact pylint call: accepted. `run-ci.sh` runs `python3 -m build --no-isolation`, then `xvfb-run ./run-tests` with ENABLE_SLOW_TESTS=1, and `PYTHONPATH=test-packages pylint --extension-pkg-whitelist=rpm,lxml qubesadmin`, in the CI image GitLab used (digest 01037ac482d8), on main and on the commit (logs `PR-541/ci/r2-*.txt`).
- Redundant `cache_enabled = True`: accepted and removed from both tests (`EventsDispatcher(app)` enables the cache, events/__init__.py lines 81-82). Arms recorded: test_013 fails on main and with the app.py hunk reverted (unexpected `admin.vm.CurrentState`), test_014 passes on main and fails with the fill unconditional ('Running' != 'Halting'), both pass on the commit.
- The two cache operations conflated: accepted. No text names `clear_cache()`; the commit message says the connection-established handler drops every cached power state.
- "Marek is processing these PRs": accepted; no text says it. The facts list cites only 79c7392 and #499.
- "The gain is shown live": accepted. The facts list reports the new runs on their own, as dom0-wide counts of `admin.vm.CurrentState` calls in a stated window.

## Gemini 4 Neon

- RPM stack, package repository and revert: accepted. The run log records `rpm -q` of qubes-core-dom0, qubes-core-qrexec-dom0 and the client packages and the enabled dom0 repository (`current`; `security-testing` and `current-testing` off). The client RPMs from main ask for qubes-core-qrexec >= 4.4.2 and go in with `--nodeps` over the 4.3 qrexec; the facts list states that. The run ends by reinstalling the host's signed stock packages with `rpm -V` clean before it releases /root/e2e/LOCK.
- CI commands: accepted (as for Astra).
- The widget after a state change: as for Astra.
- Commit message decisions and 4.3: accepted. The message (PR-541/commit-message.txt) has the unprefixed imperative subject, says in its second paragraph why an event-set state wins, and has no issue line (no issue exists). The facts list records that release4.3 has the same gap and names the dictionary `_vm_list` there, so the cherry-pick needs that rename.
- test_014 with a scalar reply: accepted. Both replies are now one two-element list, so `assertAllCalled()` also checks that each is used once. Asserting vm2's first state in test_013: rejected; that state comes from `get_blind()`, which test_010 covers, and test_013 checks both objects after the reconnect.

## Gemini 4 Carbon

- Commit body contents: accepted. It opens with the calls the tools make, keeps at most two code names per sentence, and gives the reason for keeping a cached state in one short paragraph; style-check --kind commit-msg: 0 failures, 0 warnings.
- Start versus restart: accepted. Both tools list the qubes before their events connection opens (qvm_start_daemon.py main(), domains.py DomainTray.__init__), so the first connection also drops the states they have; each arm now counts the start window and the restart window separately.
- Package restoration on the shared host: accepted. The script holds /root/e2e/LOCK for the whole run, writes SWAP START and SWAP END lines, waits before each qubesd restart until no qube is Transient and no qvm-create, qvm-clone, qvm-remove or qvm-start runs, and reinstalls stock qubes-core-dom0 4.3.53 and the 4.3.36 client with `rpm -V` clean.
- release4.3 note: accepted (facts list).
- Constructions in the plan and the draft comment: accepted. The commit message separates the start from the reconnect, and the code comment is now two sentences.
