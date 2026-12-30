# Defensive patches for four Qubes OS components

This folder holds eight small fixes for four Qubes OS components. Each fix has a test that fails on the current upstream code and passes with the fix. The table below names the components. Nothing here has been sent to the upstream projects.

None of the problems lets an untrusted qube attack dom0 or another qube. They are reliability bugs, and each one is described below with who hits it. One problem is not fixed and four others are fixed only in part. The section "Not changed" gives the reasons.

## What each patch does

| # | Component | What went wrong | Who hits it | Patches |
|---|---|---|---|---|
| 1 | `qubes-linux-utils` at `fc2391371f38` | `meminfo-writer` read past the end of its buffer when `/proc/meminfo` has no `SwapFree` line, and misread the lines after one that does not end in `kB`. | Qubes whose kernel has no swap support, or whose `/proc/meminfo` has a line such as `HugePages_Total` before the swap lines | `01` |
| 2 | `qubes-core-qrexec` at `e0e9458a9e3a` | Data that was waiting for a closed stdin stayed in the buffer, so `qrexec_process_io()` did not return after the other side disconnected. | A qrexec client or service that closes its input early while the other side still sends | `02-1` |
| 3 | `qubes-core-qrexec` | `qrexec-agent` did not report a connection it could not register, or one that named an invalid socket. `qrexec-daemon` kept the vchan port reserved and the client socket stayed open. | A qube that has all 256 connection slots in use, or a daemon message that names a socket the agent does not have | `02-2`, `02-3` |
| 4 | `qubes-core-qrexec` | A request line without `=` or with a non-ASCII byte raised an exception in the policy daemon, which asyncio logged as unhandled. | Anyone who writes to the policy socket by hand. `qrexec-daemon` sends well formed lines. | `02-4`, `02-5` |
| 5 | `qubes-core-qubesdb` at `f018c1646439` | `qdb_read_watch()` returned watch events in reverse order when they arrived while the library waited for the response to another command. | A program that sets several watches on one connection while the watched paths change, for example `qubesd` when it sets its watches | `03` |
| 6 | `qubes-core-admin` at `8e45f31d198d` | `Firewall.save()` started a timer for the next rule expiry on every call and never cancelled one. The timer of a removed qube still ran. | Anyone who removes a qube that has a firewall rule with an expiry time | `04-1`, `04-2` |
| 7 | `qubes-core-admin` | `qmemman` compared the domain ID it received as a string with the integer that Xen reports, so every request to keep the memory of a rebooting qube failed. | Every reboot of a qube while `qmemman` runs | `04-3`, `04-4` |
| 8 | `qubes-core-admin` | A preloaded disposable that was discarded while it was being created was still started and ran unpaused. | Hosts that use preloaded disposables and lower the maximum or suspend at the wrong moment | `04-5`, `04-6` |

### 1. meminfo-writer

`parse()` looped while the text was exhausted instead of stopping then. A `/proc/meminfo` without a `SwapFree` line made it read past the end of its 4096 byte buffer. A line that does not end in `kB` left the length of the previous line in `len`, so the parser continued in the middle of a later line. In a plain build the original code crashed with a segmentation fault on such a text. The fix stops at the end of the buffer, skips such lines up to their newline and compares the keys with `strncmp()`. The input is the qube's own kernel, so the problem stays inside one qube.

### 2. qrexec_process_io

`close_stdin()` closed the descriptor but left the data that was still waiting for it in `stdin_buf`. The loop ends after a vchan disconnect only when that buffer is empty, so it kept polling the closed vchan. The fix frees the buffer in `close_stdin()`. The test links `libqrexec` to a mock vchan and gives `qrexec_process_io()` half a second to return.

### 3. qrexec-agent connection slots

The agent keeps `MAX_FDS` (256) connections and reports the end of each with `MSG_CONNECTION_TERMINATED`. With no free slot it still started the connection and never reported its end. For a request from `qrexec-client-vm` it also left the client socket open. A `MSG_SERVICE_CONNECT` that names an invalid socket was ignored without a report. The fix looks for a free slot before it starts or answers anything. Without one it closes the client socket, if there is one, and sends `MSG_CONNECTION_TERMINATED`. It sends the same message for an invalid socket. Two of the three socket tests first fill all 256 slots with trigger requests that they send over the agent socket, the way `qrexec-client-vm` sends them.

### 4. qrexec-policy-daemon

A malformed request line is now logged like the other request errors and the connection is closed without a reply.

### 5. libqubesdb watch events

Events that arrive before the response to another command are queued and `qdb_read_watch()` returns the queue first. The queue was filled at its head, so the newest event came out first. The fix appends to its tail.

### 6. Firewall timer

The timer is now kept in the `Firewall` object. `save()` replaces it and a removed qube cancels it from its `domain-remove-from-disk` handler. Before, the timer of a removed qube raised an exception in `qubesd` or, if a qube with the same name had been created, overwrote its `firewall.xml`.

### 7. qmemman save_mem()

`save_mem()` read the maximum memory from the list that `domain_getinfo()` returns instead of from its first entry. A debug message in `release_unclaimed_mem()` formatted the string domain ID with `%d`, which raises an exception when debug logging is on. The patch fixes all three places.

### 8. Preloaded disposables

`gen_disposable()` adds the new qube to the preload list before it creates the qube on disk. If the list is emptied meanwhile, the qube was started anyway and kept running unpaused until the cleanup that was scheduled for it removed it. It is now not started.

## Test results

Each test runs against the original code and against the patched code. Three fixes are in C code that has no test fixture in its repository, so their tests are standalone programs in `harness/`. They are built with `-Wall -Wextra -Werror -fsanitize=address,undefined`.

| # | Test | Original code | Patched code |
|---|---|---|---|
| 1 | `harness/test_meminfo_parse.c` | UBSan: load of a misaligned address | passes |
| 2 | `harness/test_process_io_stdin_buf.c` | still running after the vchan was closed, killed by `SIGALRM` | returns, buffer released |
| 3 | 3 tests in `qrexec/tests/socket/agent.py` | 3 failed | 3 passed |
| 4 | 2 tests in `qrexec/tests/tools/qrexec_policy_daemon.py` | 2 failed, 39 passed | 41 passed |
| 5 | `harness/test_qdb_watch_order.c` | expected `/first`, got `/third` | passes |
| 6 | 2 tests in `qubes/tests/firewall.py` and `qubes/tests/vm/mix/net.py` | 2 failed | 2 passed |
| 7 | 3 tests in `qubes/tests/qmemman.py` | 2 failed, 1 passed | 3 passed |
| 8 | 1 test in `qubes/tests/vm/dispvm.py` | failed, `start()` was called | passed |

The decisive lines, all from `verification.log`:

```
$ meminfo harness against the original meminfo-writer.c
meminfo-writer.c:49:7: runtime error: load of misaligned address 0x51100000005c for type 'long long unsigned int', which requires 8 byte alignment

$ qrexec_process_io harness against the original libqrexec
FAIL: qrexec_process_io() still running after the vchan was closed (killed by signal 14)

$ watch order harness against the original qdb-client.c
FAIL: expected watch event /first, got /third

$ agent socket tests against the original qrexec-agent
FAILED qrexec/tests/socket/agent.py::TestAgent::test_exec_no_free_slot - Time...
FAILED qrexec/tests/socket/agent.py::TestAgent::test_service_connect_invalid_socket
FAILED qrexec/tests/socket/agent.py::TestAgent::test_service_connect_no_free_slot
```

After the patches the same commands pass.

Other checks that were run:

- The whole `qrexec/tests/socket` directory has five failing tests with and without the patches. They fail on a host where `/bin/sh` is dash, because the test scripts run `read` without a variable. With bash as `sh` they pass, also on the original code.
- A wider run of the `qubes-core-admin` tests covers the qube classes, the firewall, memory balancing, events and the Admin API. It has the same 36 failing tests before and after, mostly device tests that need dom0. 590 tests passed before and 596 pass now, which are the six new ones.
- Black with a line width of 80 passes on both Python source trees. Pylint rates the changed modules 10.00 out of 10. Mypy reports one error in `dispvm.py`, which is also there without the patches.
- The C sources of `qrexec` build with the compiler flags of the package, including `-Werror`. Its three fuzz targets also build with the patched `libqrexec`.
- The `qrexec` and `qubes-core-admin` patches apply together with the earlier patch sets for the same repositories, in either order, without conflicts and with the same resulting tree.
- Every patch replays with `git am` on a clean checkout of its base and gives the tree recorded in `trees.json`.

Nothing here ran on a Qubes OS machine. The `qrexec` socket tests run the real agent and daemon sources over a socket based vchan, not Xen vchan. The `qubes-core-admin` tests use the mocks of the repository, and the qmemman test replaces the `xen` module. No package was built.

## Not changed

- The updater in `qubes-core-admin-linux`. `MultipleUpdateMultipleProgressBar.feeding()` waits forever for a status that a worker killed by a signal never sends. Exceptions in a worker are already caught and reported, so a fix that reacts to finished tasks, such as an error callback or a check of `AsyncResult.ready()`, would change nothing. When a worker of a process pool is killed, its task never finishes, no callback runs and `Pool.join()` blocks as well. That also happens in the quiet mode, where `feeding()` returns at once. `evidence/pool_worker_killed.py` shows this. A fix needs a way to tell which qube a dead worker was updating, or another way to run the workers. That is more than a small patch.
- Events that the QubesDB client library reads while it waits for another response stay in memory. A program that polls the descriptor returned by `qdb_watch_fd()` does not see them. Patch 5 fixes the order only. Making the queue visible needs a descriptor that covers both the socket and the queue, or a new function. That changes the interface, so the maintainers should decide. The same finding lists changes in how `qubesd` handles a closed QubesDB connection. They are not part of these patches.
- The policy daemon keeps a confirmation dialog open when the requesting side goes away. The daemon that sends the request does not close its end of the socket, so the hangup can be detected. But cancelling the pending request would not close the dialog. The dialog belongs to a qrexec call to the GUI qube that `call_async()` starts, and cancelling the task leaves that process running. A fix has to stop that call as well.
- A preloaded disposable that is requested while it is created and then fails to start makes `get_preload()` wait for its whole timeout. A cleanup can also run while the qube is still being created. Both need a record of the creation task, which is more than patch 8 does.

## Files

- `01-` to `04-6-`: the patches, in the order in which they apply. They are made with `git format-patch`.
- `trees.json`: the base and the tree after each commit, for every repository.
- `harness/`: the standalone C tests, with small stand-ins for two Xen headers.
- `evidence/pool_worker_killed.py`: the Pool behaviour described above.
- `verify.sh`: runs every check on clean checkouts. The variable `REPOS` may point to a directory with local clones. It needs git, a C compiler, make, python3 with pytest, and network access for the first run.
- `verification.log`: the output of `verify.sh`, which exits with status 0.
- `style-check.log`: the output of the style checks on the commits, the branches and this file as it was before the review.
- `style-check-r2.log`: the output of the style check on this file after the model list below was added.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Finding the problems and the first analysis | Gemini 4 Carbon (`ai-gateway/gemini/gemini-4-carbon`) |
| Writing the 13 patches, the unit tests, the C harnesses, the commit messages and this text | Claude Sonnet 5.5 (`claude-sonnet-5-5`) |
| Independent review of the code, the commit shape, the tests, the conflicts between patch sets and this text | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`) |

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote the patches, the tests and this text and Gemini 4 Neon reviewed them, while no person has reviewed the patches or run them on Qubes OS yet.
