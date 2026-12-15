# Plan: revision of QubesOS/qubes-builderv2#274

Author: Claude Fable 5.2. Base: `main` `12fc331`. Reasons for rewriting at all: `DECISION.md`.

## Problem

`QubesExecutor.copy_out()` gives the destination directory to `qfile-unpacker`, which writes every top-level entry the disposable sends, not only the requested path. The fetch stage copies out into `artifacts/sources`, shared by all components, so a disposable compromised while fetching one component can add files to another component's sources (shown live: a git hook that ran on that component's next fetch).

## Options for the code

A. In `QubesExecutor.copy_out()` only: unpack into an empty directory created inside the destination, raise `ExecutorError` unless it holds exactly the requested name, then rename that entry into place. About 8 new lines plus the existing `qrexec_call(...)` block indented under a `with`.

B. Same place, lenient: move the requested entry and silently drop whatever else arrived.

C. The PR's scope: the same staging in `ContainerExecutor.copy_out()` too (twice, or as a helper in the `Executor` base class), plus a symlink validator for the container executor.

D. In the callers: give every fetch its own destination directory and move the result in the plugin.

## Trade-offs

- A fails loudly when a disposable sends something nobody asked for, and nothing from that disposable is used. It also turns "the requested entry never arrived" into an `ExecutorError`, which `run()` needs: it only cleans up the disposable on `ExecutorError`.
- B has no error path for extras, but a missing entry would surface as `FileNotFoundError` from the move, which `run()` doesn't catch, so the disposable would be left running. B needs a check anyway, and then it is A with a weaker condition.
- C changes an executor that doesn't have the problem (`podman cp`/`docker cp` name the entry themselves, and containers run with `privileged=True`, `container.py:230`), changes its behaviour (replace instead of merge, refused symlinks) and adds a second symlink validator. 130 changed non-test lines on the PR head.
- D touches every plugin that copies out and leaves `copy_out()` unsafe for the next caller.

## What the maintainers would prefer: A

- The repository already does exactly this for the other direction: `rpc/qubesbuilder.FileCopyIn:58-71` unpacks into an empty `/builder/incoming` and moves the one expected name. A is the same idiom on the builder's side.
- "I don't like windows special case here." (marmarek, https://github.com/QubesOS/qubes-builderv2/pull/233): the general fix in the shared code, which is `QubesExecutor.copy_out()` for both Qubes executors, not per-caller code (against D).
- "Requiring a change to the existing `baseurl` values is not an option I'm afraid" (https://github.com/QubesOS/qubes-builderv2/pull/136) and #173, #242 in the guide: no change to what existing setups do (against C's container behaviour changes).
- The guide's "Avoid": "New verification or sanitizing code next to the existing helpers" (against C's validator). `qfile-unpacker` already refuses a top-level symlink and symlinks leaving their top-level directory.
- Merged PRs here have a median of 30 changed lines in one commit (guide, section 6).

## Details of A

- Staging directory: `tempfile.TemporaryDirectory(dir=dst)` used as a context manager, as `container.py:115` does for copy-in. Inside the destination, so the rename never crosses a filesystem and a failed copy-out leaves nothing behind.
- The old destination is still removed before the copy, as on `main`. The PR's change of that order is dropped.
- Error: `Failed to copy-out: ...` like the other copy-out errors (the existing tests match on that prefix), raised as `ExecutorError(msg, name=self.dispvm)`. No names received from the disposable in the message.
- No symlink code. No change to `container.py`, `local.py`, `windows.py`, the rpc services or the README.
- One commit, subject `executors/qubes: copy out only the requested path` (the log has `executors/container:` and `executors/local:`).

## Options for the test

T1. One test in `tests/test_executors.py` beside `test_qubes_clean_on_error`, with a real `LinuxQubesExecutor`: the command run in the disposable replaces its copy-out service by one that sends a second entry; the test expects `ExecutorError` and an empty destination.

T2. A unit test that replaces `qrexec_call` with a fake that writes two entries into the unpack directory (what the PR has now).

T3. Both.

Preferred: T1. The module's Qubes tests all run a real disposable and none uses a mock; the CI job for this module has the `qubes` tag, so the test runs there and counts for Codecov. Reviewers ask for the real path: "There should be also a tests with actual signature verification" (https://github.com/QubesOS/qubes-builderv2/pull/250), and fepitre on https://github.com/QubesOS/qubes-builderv2/pull/263, where the test didn't reproduce the bug. T2 would pass without `qfile-unpacker` ever running. T1 fails outside Qubes, like its two neighbours.

## Verification

1. `black -l80`, `mypy`, `shellcheck` and the `pytest` job's targets as CI runs them, on `main` and on the commit.
2. On a private Qubes OS 4.3.2 lab, in a builder qube with a disposable template: `tests/test_executors.py` on `main` plus the test (fails), with the commit (passes), with the commit's `qubes.py` change reverted (fails).
3. Same lab: the PR's scenario (a compromised fetch disposable, then a real `qb package fetch` of the other component) on `main` and with the commit, and the must-keep-working list from `DECISION.md`, including a component build through the Qubes executor.
4. `git diff --shortstat` against `main` before and after; council patch rounds; shape round on the final tree.

## Choice

A with T1, after round 1 (GPT 6.3 Astra: blocking, 2 points; Gemini 4 Neon and Opus 5.5: ready after non-blocking changes). Answers in `round-1/RESPONSES.md`. What changed from the plan:

- T1 matches the new message `expected only '<name>'`, starts with a sibling directory holding one file, and has the replaced copy-out service add a new file inside that sibling. On `main` the transfer then succeeds (`qfile-unpacker` accepts an existing directory and creates files with `O_EXCL`), so the base and reverted arms fail with `DID NOT RAISE`. The service is replaced in place with `sudo tee`, which keeps its mode and SELinux label.
- Staging errors stay `OSError`, like the older-copy removal and `dst.mkdir()` above them on `main`; the missing cleanup on `OSError` in `LinuxQubesExecutor.run()` is a tracker note, and the unwritable-destination case is compared live on both trees.
- Live checks added: a failed copy-out over an older copy, a source whose last component is a symlink, an unwritable destination.
- Code: `prefix=".copy-out-"`, comment `# unpack into an empty directory and take only the requested entry`, message `f"Failed to copy-out: expected only '{src.name}'"`.

Code and commit message written by Claude Opus 5.5 on 15 Dec (Fable 5.2 access constrained; writer gate).
