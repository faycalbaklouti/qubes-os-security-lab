BLOCKING: none

NON-BLOCKING:
- Smallest fix | Replace the readability check with an existence or symlink check in both loaders, letting `cat` report read failures. The production diff does only that.
- State ownership | The startup loop at `src/start-agent:43-46` and `load_from_dir()` at `src/split-ssh:86-89` own per-key options in their respective execution contexts. Both already computed `opts`. The patch adds no third copy.
- Existing helpers | I searched both scripts for `ssh-add-option`, `opts` and `load_from_dir`, and the test module for socket waits, agent restarts and `ssh_add`. The CLI already shares its loader across `enroll`, argument-free `add` and `reload` at `src/split-ssh:61,110,118`. No shared option reader exists in the supplied scripts.
- Test helpers | Keep `tests/splitssh/tests.py:89-113`. The extracted polling loop serves socket readiness, key availability and service failure at lines 97, 112 and 306. Both service tests reuse the restart and key helpers.
- Tests | Delete none. `test_080` checks signing refusal, `test_090` checks reload failure and the empty agent, and `test_100` checks service failure and recovery. None merely exercises a guard. The integration fixture follows the [maintainer’s request on PR #1](https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/1).
- Scope | Both `-L` and `-e` are needed because a dangling link fails `-e`. An unreadable option file now stops the scan before that key loads. Missing option files, explicit `add` arguments, defaults and restart policy are unchanged. Existing tests retain their assertions and polling interval.
- Verification | The supplied results show all three new tests passing on Fedora 44 and Debian 13. Each final-tree run skipped one existing test. The fix-only suite was still pending in the supplied context.

CHOICE: n/a
VERDICT: ship
