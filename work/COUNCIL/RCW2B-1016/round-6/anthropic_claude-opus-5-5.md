1. **Smallest change.** Put a time limit on dom0's wait for the clockvm's `qrexec-client` in both programs that wait without one. On timeout, kill the client and exit non-zero. `qvm-sync-clock` must also wait before its `read(36)`, because that read blocks with no limit of its own. The diff does only that. It has 22 changed non-test lines (`style-check --kind shape`: 0 FAIL, 0 WARN, tree a77cfdf7aaec2e38c7356144eb1b53d7a0b0d8fd, checked in the worktree). It also has the test module, its `load_tests` line and its `%files` line, which `rpm_spec` needs because every file in `qubes/tests` is listed there.

2. **Owner of the state.** Each program owns its own `qrexec-client` child: `main()` in `qubes-rpc/qubes.GetDate` and `main()` in `qvm-tools/qvm-sync-clock`. Two places in the diff do the same job:
   - `qubes-rpc/qubes.GetDate:27-28` (constant and comment) and `:53-59` (wait, kill, reap, message, exit 1).
   - `qvm-tools/qvm-sync-clock:28-29` (constant and comment) and `:48-55` (wait, kill, message, exit 1; the `with` block reaps).

   That is 0 copies on base and 2 on head. Both programs are separate executables that import only `qubesadmin`; one is installed to `/etc/qubes-rpc/` and the other to `/usr/bin/` (`Makefile:169,176`). There is no shared module they could both call. Moving the limit into `qubesadmin` or `qrexec-client` would be another repository and a new API, and both programs would still have to pass it. So the second copy is justified, and nothing else in the diff computes or schedules the same thing.

3. **Existing helpers.** I searched for `TimeoutExpired`, `wait(timeout`, `timeout=` and `timeout` in `qubes/` and `qubes/config.py`, and for `SourceFileLoader`, `module_from_spec` and `skipUnlessGit` in `qubes/tests`. I also looked at every file that mentions `GetDate` or `sync-clock`.
   - `qubes.config.suspend_timeout = 60` is the only timeout constant. It belongs to suspend and the scripts don't import `qubes`.
   - `qubes/tests/extra.py:61` raises `TimeoutExpired` inside a wrapper for the `qubes.tests.extra` tests. It can't be reused here.
   - `qubes/tests/integ/vm_qrexec_gui.py:592 test_210_time_sync` is an integration test that needs a test machine. It doesn't cover a clockvm that stalls.
   - The diff reuses what does exist: `qubes.tests.skipUnlessGit` (as `qubes/tests/app.py:1622` does), the script path taken from the test module's own location (as `rpc_import.py` does), and the `rpc_*.py` module naming.
   - `qubesadmin`'s `run_service_for_stdio(timeout=)` is in the client repository. I didn't open its source; PLAN.md's reason for not using it (`communicate()` reads without a size limit and doesn't kill the child) is unverified by me.

4. **What I would delete.** Nothing.
   - Each test checks behaviour, not a guard: exit 1, the child ended by SIGKILL (no client left behind), and for `qvm-sync-clock` that no date was set.
   - `unit-arms.txt` shows each assertion turning red: the fix reverted fails both tests, removing both `p.kill()` lines fails both, and reading before the wait fails `test_001`.
   - The `os.environ`, `geteuid` and `sys.modules` patches are needed to run `main()` in-process; without them the tests can't run.
   - The `p.wait()` after `p.kill()` in `qubes.GetDate` reaps the child (`qvm-sync-clock`'s `with` does the same). `test_000`'s return-code assertion depends on it.
   - `skipUnlessGit` is needed: the scripts sit beside the package only in a checkout.

5. **Changes beyond the bug.**
   - There is one new limit, 20 s, which is the fix itself. On timeout a qube's `qubes.GetDate` call now ends with exit 1 and one stderr line instead of hanging. `qvm-sync-clock` exits 1 with "ClockVM … timed out, aborting!".
   - One side effect of waiting before the read: a clockvm that sends more than a pipe buffer after its date now times out. On stock, its first 36 bytes were accepted (case 7b: clock set 119 to 120 s ahead on stock, unchanged with the commit, in `live-01/02/03` and `live-21/22/23`). A real clockvm prints one line.
   - No operator, policy, default, option, existing test or packaging change beyond the new test file's entry.
   - The commit message as it stands should ship. Its body lines are wrapped at 72 or less, with no prefix, and it ends with a bare `QubesOS/qubes-issues#11373` because the grant-page limit is not fixed. `style-check --kind commit-msg` gives 0 FAIL and 0 WARN; subject 45 characters against the repository's median of 44.

BLOCKING: none

NON-BLOCKING:
- The commit message doesn't name the 7b side effect (a clockvm that floods after its date is now refused by `qvm-sync-clock`) | Leave the commit as is and give it one clause in the PR text, as FACTS.md already plans.
- The 20 s figure rests on `qrexec-client`'s 10 s connection timeout. The slowest normal answer observed was 9 s, in a nested 24-call burst (`live-02-with-commit.log` case 3, about 9 s); no run covered resume after suspend | Name "not tested after a real suspend and resume" as the one untested case in the PR text.

CHOICE: n/a

VERDICT: ship
