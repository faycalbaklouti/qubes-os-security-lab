# Defensive fixes for qrexec policy, RPC services and vm-log

Fourteen small bugs across 18 commits crash a service, leak a temporary directory, or leave a caller stuck. Eight of them are in `qubes-core-qrexec`. Five are in the agent services of `qubes-core-agent-linux`. The last one is in the update tooling of `qubes-core-admin-linux`. None of them crosses a security boundary in a default setup. The patches are in `patches/`, one directory per repository, as `git format-patch` files in apply order. The bundle has not been sent upstream.

| Repository | Patches | Base commit |
|---|---|---|
| `qubes-core-qrexec` | 11 (3 are `tests:` commits) | `e0e9458a9e3a` |
| `qubes-core-agent-linux` | 6 (1 test commit) | `b7b82087aaf3` |
| `qubes-core-admin-linux` | 1 | `3cddca7df6b8` |

## What changes

In `qubes-core-qrexec`:

- A policy file that includes itself now fails with a syntax error that names the file and line. The same holds for the service and directory variants of include. Before, Python raised `RecursionError`.
- `policy.RegisterArgument` adds the newline that a hand-edited policy file may lack. Before, the new rule was glued to the last line and the whole policy failed to load. It also accepts a keyword target such as `@dispvm`, which the policy then refuses as an invalid source.
- A denied request from a source that is not in the domain list, such as a stubdomain, gets `result=deny` from the policy daemon. Before, a `KeyError` closed the connection without an answer.
- `policy.EvalSimple` accepts targets that name a disposable template or a UUID.
- `qrexec-policy-exec --path` works. Before, it raised `AttributeError`.
- `qubes.WaitForSession` waits for the session of the default user when it runs as root. Before, `qvm-run --user root --gui` failed with a bus error.
- The multiplexer keeps its stderr FIFOs in a private directory made by `mktemp -d` and removes it. `SocketService` removes a dangling symlink at its socket path.

In `qubes-core-agent-linux`:

- `qubes.RestoreById` removes its FIFO directory when it exits, and ignores the early broken pipe of the backup command.
- The two backup location services keep spaces around the location.
- `qvm-template-repo-query` no longer expands wildcards in the mirror URLs from `dnf5`.
- `vm-log` answers every line, including empty and NUL-prefixed ones. A NUL byte no longer hides the length of a long line, so the tail of such a line is not logged as a second line.
- `qvm-copy-to-vm.gnome` passes a double dash before the file names to `qfile-agent`.

In `qubes-core-admin-linux`, `qubes.repos.Enable` exits with a short message when it gets no repository or an unknown one. Before, it printed a traceback.

## Left out

Include paths that point outside the policy directory are already covered by another patch in the tracker. Four more items belong to other patches:

- The process ID limit in the `meminfo-writer` code of the agent.
- The process I/O code of libqrexec.
- The stubdomain match in the policy parser.
- The `dd` handling in the template query tool.

These problems stay open:

- The `toposort` method of the policy parser.
- The RemoteVM handling of `ask` and `deny` in the policy daemon.
- Unix-socket handlers in the multiplexer.
- The single global `WaitForSession` process in `qrexec-agent`.
- `qubes.WaitForSession` exiting with 0 on an unexpected argument.
- The 4096th byte that `vm-log` drops.
- `qubes.repos.Disable`, which has the same code as `Enable`.
- The hashfile that `qvm-template-repo-query` leaves in `/tmp` on every run.

## Verification

`verify.sh` clones each repository at its base commit and applies the patches with `git am`. It checks the tree hash against `trees.json`. Then it runs these checks:

- The repository's own tests with the fixes, and again with the fixed files reverted. The new tests must fail then: 11 in `qubes-core-qrexec` and 3 in `qubes-core-agent-linux`.
- The linters black, shellcheck and pylint on the changed files, which must show no new findings.
- `vm-log` built with `-Wall -Wextra -Werror -fsanitize=address,undefined`.
- `harnesses/harness_shell_services.py`, which runs copies of the shell and Python services against stubs. All 10 checks pass on the patched code, and 8 fail on the base commits.

Set `QUBES_REPOS_DIR` to a directory with clones of the three repositories and of `qubes-linux-utils`. Set `PYTHON` to a Python that has pytest and pytest-asyncio. `verification.log` is the output of one run. I did not test on a running Qubes OS system, so the real runuser, dnf5 and logger are covered by stubs only.

`style-check.log` has the output of the style checker for this file and for every commit message.

## Review

A separate reviewer read the series without editing it. It found two real problems, and both are fixed. A keyword target reaches the RegisterArgument service without the `@`. The multiplexer did not check whether `mkfifo` worked.

Three smaller points stay open. The `--path` test uses the default paths. The multiplexer test finds the script relative to the checkout. The `vm-log` test counts answers and does not read the log output.

A second model family reviewed the code and the text, and that review is complete. No person has read the patches.

Written with AI assistance: Gemini 4 Carbon and Gemini 4 Neon found the bugs, Claude Sonnet 5.5 wrote the patches, tests, harnesses and this text, and Gemini 4 Neon reviewed the code and the text.
