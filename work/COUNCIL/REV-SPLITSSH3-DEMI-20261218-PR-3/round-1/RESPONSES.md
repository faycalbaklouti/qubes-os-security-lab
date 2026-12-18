# Round 1 responses (plan), author Claude Fable 5.1

Critic: GPT 6.3 Astra. Each point: accepted (with the change) or rejected (with the reason).

## Blocking

1. `lexists` can silently discard restrictions. Accepted. `read_options()` now calls `os.lstat(path)` and treats only `FileNotFoundError` as "no option file"; any other `OSError` from `lstat` or from `open()` (permission, I/O, a dangling link's `ENOENT` on open, a directory) is reported with the file and the reason, and that key is not loaded.
2. Decision 3, CLI failure semantics. Accepted. One loader, two policies as today: by default the first key that fails to load ends the run with that status (the CLI's `set -e` behaviour); the agent service passes `--ignore-errors`, which reports the failure and loads the remaining keys, as its per-key `|| true` did. Deterministic order (`sorted`), the CLI's "no key directory" check (kept in `split-ssh`) and "no keys found" error (exit 1 without the flag) stay.
3. Decision 4, closing the labelling issue. Accepted. The commit carries the bare `QubesOS/qubes-issues#11396` reference and the PR body `Related to QubesOS/qubes-issues#11396`.
4. Decision 6, regression coverage. Accepted. test_090 gets a second key without an option file that sorts after the fixture key, so the failed reload must leave the agent empty (the CLI stopped at the failing key). test_100 uses the same second key: the service names the option file in its journal, the second key is listed and the fixture key is not. Unreadable key candidates stay silently skipped (point 6 below), so there is no new key-file behaviour to cover. Arms: the shipped package with the new tests (fail), the branch (pass), the shipped package again after the branch run (fail again), recorded on the proof page.

## Non-blocking

5. Decision 1, service availability and masking. Accepted. The service keeps running and skips only the failing key. With `--ignore-errors` the loader exits 0 after reporting, so `start-agent` no longer needs `|| true`: a loader that can't start (missing interpreter or file) fails the unit under `set -e`, visibly, while a per-key failure is a journal line.
6. Decision 2, reporting unreadable private keys. Accepted. A candidate that can't be read is skipped as `grep -q ... || continue` skipped it; only the option file of a readable key is subject to the new rule.
7. Decision 5, keep unrelated commands in shell and drop the CLI question. Accepted. `list`, `add <args>`, `enroll`, the agent-name checks and the policy are untouched; the reply doesn't ask about rewriting them.
8. File and argument conventions. Accepted: regular files only, hidden files, `.pub` and option files excluded, `PRIVATE KEY-----` marker, whitespace-split options, `--` before the key path, arguments passed straight to `ssh-add`.
9. Installation confined to the VM package. Accepted: `install-vm-common`, `%files`, `debian/*.install`, `Requires: python3`, `Depends: python3`, PKGBUILD `python`; dom0 package and `version` untouched; an Arch build in a container is attempted and recorded.
10. Decisive service test. Accepted: two keys with distinct comments, wait for the valid key, assert the rejected key is absent, journal checked for the unit after the restart.
11. Proof: policy prediction vs live result. Accepted. The live run records the loader's SELinux domain from an audit exec watch on `/usr/lib/split-ssh/load-keys` and `ausearch -m avc` after boot and reload, and a probe that opens an option file from a Python script at `/usr/lib/split-ssh/` run by systemd (the prediction for option B). The unmodified agent's refusal of a `-c` key and the askpass-instrumented confirmation request are recorded as separate steps.
12. Commits. Accepted: fix and tests separate; the fix message says why the options are read as the vault user; the test commit builds on its own.
13. Prose points (W12, S1, T1, W4, T7, S6). Accepted for the body: the boundary first, the cause separately, predictions replaced by the live observation.
14. PR and reply separation. Accepted: Testing and verification spoiler, then plain decisive-trace folds, `Related to`, disclosure; the reply answers the Python request and does not repeat the labelling question unless the live run shows a decision is still needed.
