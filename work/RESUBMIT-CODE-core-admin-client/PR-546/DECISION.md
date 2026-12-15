# QubesOS/qubes-core-admin-client#546: decision

Written by Claude Opus 5.5 (writer gate's choice while Fable 5.2 is constrained), 15 Dec 2026.

## State read

Open, one commit 1657a8a on base 9bd168a, mergeable. Comments: marmarek's `PipelineRetry` (15 Dec 03:03 UTC) and Codecov's report (all modified lines covered). No review, no inline comment, no request from a maintainer, so no reply is owed. Upstream `main` is e0746d6; our #540, which changed the same function, was merged as 1d5b0d3 and doesn't conflict with this PR.

## Decision: rewrite (revise the commit)

The owner is right and stays: `extract_rpm()` creates the extracted files with tar and is the first code that uses them by path, and its only caller turns `False` into "Failed to extract ... template". The check stays where the PR put it, as one walk with the function's own refusal convention (message on stderr, `return False`, as in Marek's 7f8da8a). What changes, and why:

1. The check misses the normal case it is for. `os.walk()` ignores directories it can't list. tar keeps directory modes from the package, so a template directory with mode 0300 lets the dom0 user, who runs `qvm-template`, reach `root.img.part.00` but not list the directory: the walk sees nothing, the check passes, and `truncate` follows the symlink. Reproduced with the pipeline `extract_rpm()` runs, as a non-root user (1984 bytes before, 512 after), and live on Qubes OS 4.3.2: `qvm-template install --nogpgcheck` as the dom0 user with the PR head's code on `PYTHONPATH` refused the two plain symlink packages but cut the canary behind the 0300 directory from 1856 to 512 bytes (`work/e2e/live/run.log`). As root the walk lists the directory and refuses it, which is why the PR's own test and live run (both through paths that can list the directory) didn't show it. The revision passes `onerror=errors.append` and refuses the package when anything couldn't be listed (one walk, one new `if errors:` branch; C3.8 entry (b): the failure was reproduced on the shipped code).
2. The test checked two things that can't fail or don't matter: the size of the file outside (with `truncate` mocked it can never change) and the message text. It now runs once per directory mode (0o755 and 0o300, as `test_011` loops over its cases), creates what tar leaves, and asserts the behaviour the commit claims: `False`, and no command after `rpm2archive` and `tar`. It fails on `main` and with the fix reverted, and the 0o300 case fails with the PR head's code as `gitlab-runner` (the user CI runs as).
3. The two messages print the package path and the entry with `!r`: the entry name comes from the package, and `repr()` prints a normal name the same way the quotes did while escaping control characters.
4. The commit carried a `Co-authored-by` trailer, which the rules of 14 Dec no longer allow, and its subject (62 characters) fails `style-check --kind commit-msg` for this repository (limit 61). New subject: `qvm-template: accept only regular files in template packages` (60).
5. Rebased onto `main` e0746d6 (after #540).

Considered and not taken (PLAN.md): an `os.scandir()` walk that raises on a listing error (the result would depend on whether the suite runs as root), a check of the header's file modes before extraction (checks what the header says instead of what tar wrote, and about 20 install tests build headers without that tag), and keeping 1657a8a (misses the 0300 directory as a non-root user).

## Size

| | files | insertions | non-test lines | test lines |
|---|---|---|---|---|
| PR head 1657a8a against 9bd168a | 2 | 46 | 14 | 32 |
| revision against main e0746d6 | 2 | 46 | 20 | 26 |

`git diff --shortstat`: 2 files changed, 46 insertions(+) before and after. The diff doesn't grow; the six more code lines are the fail-closed branch for the reproduced gap, and the test is six lines shorter.

## Noticed, not changed (no item queued)

- `test_300_r4_no_space` (backup compatibility, two classes) errors in an unprivileged container on `main` and on the revision alike: it needs `sudo mount -t tmpfs`. An environment limit of the container, not a code issue.
- An `lstat()` error during the walk (a directory that can be listed but not searched) raises, as on the PR head; `main()` prints it as `ERROR: ...` and the install stops, so it fails closed without a second refusal path.
- `qvm-template-postprocess` run directly on a directory (the legacy RPM `%post` path, where dom0's rpm already runs package scripts as root) is unchanged, as the PR already says.
