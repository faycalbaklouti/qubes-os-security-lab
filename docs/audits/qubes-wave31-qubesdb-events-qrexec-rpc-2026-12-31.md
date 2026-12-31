# Audit update 31 December 2026: Wave 31, QubesDB, events and qrexec RPC

Wave 31 found no Qubes security bulletin. It adds 46 defensive commits in 8 repositories, split into three tracker-only bundles: 34 minimal fixes and 12 separate test commits. No repository appears in more than one bundle. We opened no upstream pull request or ticket, and no patch ran on a Qubes OS system. The [model list](#models-used) names every model.

The worst bug is in the QubesDB daemon. A local client that sends part of a request and stops blocks every other client and the vchan. A second bug reads one byte before a buffer when a remove request has an empty path. The fixes use non-blocking client sockets and an early return.

| Bundle | Repositories | Commits | Fixes | Tests | Base commit |
|---|---:|---:|---:|---:|---|
| [qubes-defensive-qubesdb-oob-devices-denied-events-20261231](../../proofs/qubes-defensive-qubesdb-oob-devices-denied-events-20261231) | 2 | 10 | 7 | 3 | `7a8c9152cee9` |
| [qubes-defensive-events-dispatcher-appmenusext-qui-20261231](../../proofs/qubes-defensive-events-dispatcher-appmenusext-qui-20261231) | 3 | 18 | 13 | 5 | `43d10f131d47` |
| [qubes-defensive-qrexec-policy-multiplexer-vmlog-20261231](../../proofs/qubes-defensive-qrexec-policy-multiplexer-vmlog-20261231) | 3 | 18 | 14 | 4 | `021d7f147fa7` |

The commit counts come from the patch files of each bundle: 7 + 13 + 14 = 34 fixes and 3 + 5 + 4 = 12 tests. The 2 + 3 + 3 repositories are all different, so the table covers 8 unique repositories.

## Why nothing went to qubes-issues

New upstream submissions are paused, so every commit stays in our tracker. None of the bugs has a demonstrated security impact on a default Qubes OS install, so none meets the bar for `QubesOS/qubes-issues`.

- **QubesDB and qubesd** bugs need a local client that misbehaves or a non-dom0 qube that already holds an admin permission. The `devices_denied` fix is the closest to a security issue. Its attacker is a qube with `admin.vm.device.<class>.Attach` for another qube, and it needs an opt-in `devices_denied` value, so the priority would be low.
- **Admin client and tray widgets** lose events or show stale state until restarted. Nothing crosses a boundary.
- **qrexec policy and agent services** crash, leak a temporary directory or leave a caller stuck. A policy that includes itself or a source missing from the domain list was the only input that failed, and both are policy writer mistakes.

## Bundle 1A: QubesDB and core-admin

Two repositories with 10 commits: 7 fixes and 3 tests, on base commit `7a8c9152cee9`.

| Repository | What breaks | Fix | Commits |
|---|---|---|---:|
| `qubes-core-qubesdb` | A remove request with an empty path reads one byte before the string. | Return early when the path is empty. | 1 |
| `qubes-core-qubesdb` | The Python binding tests the address of its handle, so a closed object ends in a `SystemError`. | Test the handle itself. | 1 |
| `qubes-core-qubesdb` | After the daemon closes the socket, a watch loop keeps the dead descriptor, spins on `EPIPE` and never reconnects. | Drop the connection as the other read path does. | 1 |
| `qubes-core-qubesdb` | The daemon reads client requests with blocking calls, so one stalled client blocks all others. | Non-blocking sockets and a read queue per client. | 1 |
| `qubes-core-admin` | `admin.vm.device.<class>.Attach` checks `devices_denied` only for mode `manual`. | Check the denied list for every mode. | 2 |
| `qubes-core-admin` | A vetoed device assignment stays in memory and in `qubes.xml`. | Fire `device-pre-assign` before storing the assignment. | 2 |
| `qubes-core-admin` | A `domain-delete` event never reaches a non-dom0 `admin.Events` subscriber, because the qube is already gone when the policy runs. | Add the removed qube to the system info for that one policy check. | 2 |

The commit column counts each fix with its test in core-admin. The QubesDB package has no unit test directory, so its three checks are harnesses run on a stub vchan.

## Bundle 1B: lost events, stale caches and tray state

Three repositories with 18 commits: 13 fixes and 5 tests, on base commit `43d10f131d47`.

| Repository | What breaks | Fix | Commits |
|---|---|---|---:|
| `qubes-core-admin-client` | `listen_for_events()` stops for good after a truncated event or a field over 64 KiB, even with `reconnect=True`. | Reconnect in both cases. | 1 |
| `qubes-core-admin-client` | `wait_for_domain_shutdown()` never returns when the qube is deleted. | Stop waiting on a delete event. | 1 |
| `qubes-core-admin-client` | `detach()` clears the assignment cache instead of the attachment cache. | Clear the right cache. | 1 |
| `qubes-core-admin-client` | With caching off, `devices[...]` still caches what it finds, and `device-removed` cuts a port id such as `2-1:1.0` at its second colon. | Cache only when enabled and keep the whole port id. | 2 |
| `qubes-core-admin-client` | The new behavior has no tests. | Tests for reconnect, the deleted qube wait and both device caches. | 2 |
| `qubes-desktop-linux-common` | Two methods share the name `provides_network_setter`, so the second hides the first and menu entries never follow `provides_network`. | Rename the handler that belongs to `guivm`. | 1 |
| `qubes-desktop-linux-common` | Setting `internal` to an empty value does not bring the menu entries back. | Restore the entries on an empty value. | 1 |
| `qubes-desktop-linux-common` | The appmenus handlers have no tests. | One test commit. | 1 |
| `qubes-desktop-linux-manager` | qui-domains sorts a qube created while qubesd was away after the Qube Manager entry, and a property error calls the row removal with the wrong arguments. | Sort the row in and fix the call. | 2 |
| `qubes-desktop-linux-manager` | Resetting netvm, label or debug leaves the old tooltip, icon and debug entry. | Follow the reset events. | 1 |
| `qubes-desktop-linux-manager` | qui-updates never rereads its state on reconnect, keeps the unsupported warning after `os-eol` is removed, and raises `KeyError` for a vanished disposable. | Recheck after reconnect, clear the warning, ignore the missing qube. | 3 |
| `qubes-desktop-linux-manager` | The tray fixes have no tests. | Two test commits using real GTK menus under Xvfb. | 2 |

Not changed: the qui-domains row visibility after a reconnect is already right, because `update_state()` shows running qubes and hides halted ones. Only the sort position was wrong.

## Bundle 2: qrexec policy, agent services and repository tools

Three repositories with 18 commits: 14 fixes and 4 tests, on base commit `021d7f147fa7`.

| Repository | What breaks | Fix | Commits |
|---|---|---|---:|
| `qubes-core-qrexec` | A policy file that includes itself ends in `RecursionError`. | Report a syntax error that names the file and line. | 1 |
| `qubes-core-qrexec` | `policy.RegisterArgument` glues a new rule to a last line without a newline, and refuses a keyword target such as `@dispvm`. | Add the newline and accept the target. | 1 |
| `qubes-core-qrexec` | A denied request from a source missing in the domain list, such as a stubdomain, closes the connection without an answer. | Answer `result=deny`. | 1 |
| `qubes-core-qrexec` | `qrexec-policy-exec --path` raises `AttributeError`, and `policy.EvalSimple` refuses disposable template or UUID targets. | Fix both. | 2 |
| `qubes-core-qrexec` | `qvm-run --user root --gui` fails with a bus error, because `qubes.WaitForSession` waits for the wrong user. | Wait for the session of the default user. | 1 |
| `qubes-core-qrexec` | The multiplexer keeps its stderr FIFOs in a shared place, and `SocketService` fails on a dangling symlink at its socket path. | Use a private `mktemp -d` directory and remove the symlink. | 2 |
| `qubes-core-qrexec` | None of the above had tests. | Three test commits. | 3 |
| `qubes-core-agent-linux` | `qubes.RestoreById` leaves its FIFO directory behind and dies on an early broken pipe. | Remove the directory on exit and ignore the pipe error. | 1 |
| `qubes-core-agent-linux` | The backup location services strip spaces around the location. | Keep them. | 1 |
| `qubes-core-agent-linux` | `qvm-template-repo-query` expands wildcards in mirror URLs from `dnf5`. | Stop the expansion. | 1 |
| `qubes-core-agent-linux` | `vm-log` skips empty and NUL-prefixed lines, and a NUL byte hides the length of a long line. | Answer every line and handle the NUL byte. | 1 |
| `qubes-core-agent-linux` | `qvm-copy-to-vm.gnome` lets a file name that starts with a dash act as an option. | Pass a double dash before the file names. | 1 |
| `qubes-core-agent-linux` | The `vm-log` and backup location fixes have no tests. | One test commit. | 1 |
| `qubes-core-admin-linux` | `qubes.repos.Enable` prints a traceback when it gets no repository or an unknown one. | Exit with a short message. | 1 |

Not changed: include paths that point outside the policy directory, the process ID limit in the `meminfo-writer` code and the stubdomain match in the policy parser already belong to other patches. Three follow-ups stay open: the 4096th byte that `vm-log` drops, the single global session waiter of the agent, and a leftover hash file from the template query tool.

## What was and was not tested

All checks ran as unit tests, harnesses and sanitizer builds on a Linux build host, and each bundle has a script that rebuilds the trees from the patches. The new tests fail on the base commits and pass with the fixes.

| Bundle | New tests on base | New tests on patched sources |
|---|---|---|
| 1A, QubesDB harnesses | 8 failed, 5 passed | 13 passed |
| 1A, core-admin | 3 failed, 1 passed | 4 passed |
| 1B, admin client | 7 failed, 47 passed | 54 passed |
| 1B, appmenus | 1 failed, 3 errors, 22 passed | 26 passed |
| 1B, qui | 9 failed, 22 passed | 31 passed |
| 2, qrexec and agent | 14 new tests fail | all pass |
| 2, shell service harness | 8 of 10 checks fail | 10 passed |

No patch ran on a live Qubes OS system. QubesDB used a stub vchan and core-admin used mock qubes with the real policy parser. The shell services ran against stubs of the real user switch, package and logging tools. The admin client integration tests need a Qubes host, and one core-admin API test already fails on the base, so the verification script leaves it out.

<details id="models-used"><summary>Models used</summary>

| Step | Models |
|---|---|
| Discovery of the bugs | Gemini 4 Neon and Gemini 4 Carbon |
| Patches, tests, harnesses and this report | Claude Sonnet 5.5 |
| Bundle 1A review | Gemini 4 Carbon |
| Bundle 1B, Bundle 2 and report review | Gemini 4 Neon |

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote patches, tests and text, and Gemini 4 Carbon and Neon reviewed them.
