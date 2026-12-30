# Qubes Windows Tools: a 4 byte stack leak and 19 smaller bugs, with 20 patches and tests

A Windows qube with Qubes Windows Tools sends 4 bytes of uninitialized stack memory back to every qube that sends it files. They are in the 16 byte status that ends each file transfer. The same sources have 19 smaller bugs in the guest agents, the PV driver library and `qvm-create-windows-qube`. This folder has one patch for each fix, 20 in all, and test harnesses that fail on the base commits and pass with the patches. Nothing is sent upstream, because upstream submissions are paused.

No Windows qube was built or run for this work. The harnesses compile the real functions on Linux against a small model of Windows. They show what the changed code does against that model. They do not show that the agents and drivers build or run on Windows.

| Patch | Where | What breaks | Tag held |
|---|---|---|---|
| 01a | core agent, `file-receiver` | The result header of every transfer holds 4 bytes of stack memory | `sec:low` |
| 02a | core agent, `file-receiver` | A transfer that stops before its end marker is reported as done | `bug:low` |
| 03a | core agent, `file-receiver` | A file named `NUL`, `CON.txt` or `sub\AUX` is not created, because Windows opens a device | `bug:low` |
| 05a | `xeniface`, `xencontrol` | A grant or map request writes its result into a stack frame that has returned, and closing the handle leaves it pending | `bug:mid` |
| 06a | `xennet` | A packet with no hash gets an undefined hash type | `bug:low` |
| 07a | `windows-utils`, pipe server | A client can be freed between its lookup and its reference count | `bug:low` |
| 08a | `windows-utils`, pipe server | Disconnecting a client kills its reader and writer threads | `bug:low` |
| 09a | `windows-utils`, pipe server | A failing `CreateNamedPipe()` makes the server retry for ever | `bug:low` |
| 10a | `windows-utils`, `qubes-io` | A read error in the middle of a copy gives a truncated file and a success, also when the pipe closes right after the error | `bug:low` |
| 11a | `windows-utils`, `exec` | `GetArgument()` reads past the command line when the program has no arguments and its path has no spaces, or when the command line is empty | `bug:low` |
| 12a | core agent, `qrexec-agent` | A service config file with only white space crashes the agent, and one of 0 bytes gives a success with no command | `bug:low` |
| 13a | core agent, `qrexec-agent` | Only the first `Autostart` entry is started | `bug:low` |
| 14a | core agent, `autologon` | The installer step for autologon asks session 0 for a user and fails | `bug:mid` |
| 15a | GUI agent, watchdog | The watchdog starts the agent as SYSTEM with an unquoted path | `bug:low` |
| 16a | GUI agent, watchdog | The watchdog leaks its tokens at every start | `bug:low` |
| 17a | GUI agent, watchdog | Any process whose name starts with `gui-agent.exe` counts as the agent | `bug:low` |
| 18a | GUI agent | Window titles go to the GUI domain with stack memory after the name | `bug:low` |
| 19a | GUI agent | `HandleMotion()` reads the window list without its lock | `bug:low` |
| 20a | `qvm-create-windows-qube`, `mido.sh` | Most curl errors are reported as crashes or signals | `bug:low` |
| 21a | `qvm-create-windows-qube`, `mido.sh` | A failed download deletes the finished ISO and keeps the bad partial file | `bug:low` |

The tags are mine. No priority judge has ruled on them.

An earlier revision of this folder had a patch 04a for the device list that `XcOpen()` leaks. Upstream already fixed that leak on its master branch (commit `e2ae4b01`, 11 December 2026), so I dropped the patch and the other numbers stay as they were. Patch 05a now applies on that commit. The Qubes repository pins an older `xeniface`, so the leak fix reaches Qubes with a bump of that pin.

## The stack leak in file-receiver

The attacker is any qube that may send files to the Windows qube with `qubes.Filecopy`. It gets a 16 byte status back after each transfer, whether the transfer worked or not. Bytes 4 to 7 of that status are padding. `file-receiver.exe` never writes them, so they hold what was on its stack.

I rate this `sec:low`. The helper exits right after it sends the status. The sender gets 4 bytes per transfer, and I do not know what they hold on a Windows qube. They could be part of an address or part of an earlier value. The Linux receiver in `qubes-linux-utils` writes `hdr._pad = 0` for the same field, so the Windows receiver also differs from it. I would not file this as a security issue until someone shows what the bytes hold.

The harness fills the stack below the caller with a pattern. The unpatched function sends the pattern and the patched one sends zeros. The audit that found this reports that the shipped `file-receiver.exe` of 4.2.2 and 4.3.0 does not write the field either. I did not repeat that check.

## What the checks show

`verify.sh` runs 61 cases. 41 fail on the base commits and pass with the patches. The other 20 are controls that pass both ways, so a case that fails for no reason would show. Each harness cuts the real functions out of the source with `extract_c.py`, once at the base commit and once at the patched commit. It compiles them with `gcc -Wall -Wextra -Werror` and AddressSanitizer plus UBSan. A small model replaces Windows. A case fails when one of its checks fails or when a sanitizer stops the process.

| Harness | Patches | Before the fix | After the fix |
|---|---|---|---|
| `h_unpack.c` | 01a to 03a | The padding holds the stack pattern, a stream with no end marker reports status 0, `NUL` and `CON.txt` are accepted | Zero padding, `EREMOTEIO`, `EINVAL` |
| `h_xencontrol.c` | 05a | The driver writes into a stack frame that has returned, and a request is still pending after the handle is closed. The model notes the address instead of writing | No stale write, `CancelIoEx()` cancels the requests, the close and the revoke wait for the event of each one, nothing leaks |
| `h_xennet.c` | 06a | The hash type is the stack pattern | `XENVIF_PACKET_HASH_TYPE_NONE` |
| `h_pipe_server.c` | 07a to 09a | A heap-use-after-free on the reference count, `TerminateThread()` is needed, the main loop spins | No stale access, no kill, the error is returned |
| `h_qubes_io.c` | 10a | A read error counts as the end of the data, also when the end of the data follows it | `QioCopyUntilEof()` returns `FALSE` with the error |
| `h_exec.c` | 11a | A heap-buffer-overflow in `GetArgument()`, also for an empty command line | It returns `NULL` |
| `h_qrexec_agent.c` | 12a, 13a | A crash on a file with only a line break, a success with no command for a file of 0 bytes, one of three entries starts | An error, an error, all three start |
| `h_autologon.c` | 14a | An empty user name from session 0, the password changes before the secret is stored, the password is not wiped | The console user, the password last, the password wiped |
| `h_watchdog.c` | 15a to 17a | No application name, handles leak, `gui-agent.exe.exe` counts as the agent | The path as application name, no leak, an exact match |
| `h_gui_agent.c` | 18a, 19a | Stack bytes after the title, a lookup without the lock | Zeros, the lock is held |
| `h_mido.sh` | 20a, 21a | `Curl crashed!` for status 11, the ISO is deleted and the bad part file stays | A network error, the part file is deleted and the ISO stays |

After the harnesses, `verify.sh` compiles 10 of the changed C files with the MinGW-w64 headers (`-fsyntax-only`, Unicode on). The patched file has no diagnostic that the base file does not have. The file of 06a needs the WDK headers and can't be checked this way. The ISO downloader `mido.sh` passes a shell syntax check and shellcheck with no findings.

## What the checks do not show

- No driver or agent was built with the WDK, and none ran on Windows. `WCHAR` is 4 bytes in the harnesses and 2 bytes on Windows.
- The model follows Microsoft's documentation, not a run. Four facts matter. `CancelIo()` only cancels the I/O of the calling thread and `CancelIoEx()` cancels the I/O of every thread (08a). The system writes the result of a pending request into its `OVERLAPPED` in two steps, and the event comes last, so only a wait on the event ends a request safely (05a). `CloseHandle()` does not cancel the requests that wait in the driver, and a cancelled request completes later (05a). The services session has no logged-on user (14a).
- 05a makes `XcGnttabRevokeForeignAccess()` and `XcGnttabUnmapForeignPages()` wait for the event of the request. The driver completes the request before it returns success, so the wait should end at once. `XcClose()` calls `CancelIoEx()` and then waits for the event of each request that is left, so it ends once the driver has completed the cancelled requests. I read that in the sources of xeniface and did not run it.
- 14a stops with an error when the console has no user, and it changes nothing then. It sets the password after the registry and the LSA secret, so a failing step no longer leaves the user with a random password.
- 02a and 03a make a transfer fail where it used to go on. A file named `aux.c`, as in the Linux kernel sources, now stops a transfer from a Linux qube to a Windows qube with `EINVAL`. Microsoft's rules for file names say that Windows takes such a name for the device, so no file was created before. I did not try it.
- A model of another family than the writer reviewed the trees of the revision before this one and found the defects that this revision fixes. The same model then reviewed these trees and returned SHIP. No person has reviewed them. That has to happen before anything is sent.

## Left out on purpose

| Item | Why it is not changed |
|---|---|
| The status of `CreateIpForwardEntry()` in `qubes-network-setup.c` | The error is logged and the function then reports success. That looks deliberate, and returning the error would also skip the DNS setup. I can't tell on Windows whether the call returns a harmless error on a normal qube. A live run would settle it. |
| An empty or repeated secondary DNS server | dom0 writes both servers to QubesDB for every qube that has a netvm, so a standard qube has neither case. |
| `FRAMEBUFFER_PAGE_COUNT()` wrapping for a very large screen | Pull request 15 of the GUI agent removes the macro and counts the pages in `size_t`. |
| `StopFrameProcessing()` and the main loop with no capture context, and the `IDXGIResource_Release()` count read as an `HRESULT` | No path reaches them. The capture thread sets the error event, so a context exists, and a reference count of 0x80000000 or more does not occur. |
| A check of `untrusted_len` for each GUI message type | The protocol header says the field is for skipping unknown messages from the trusted daemon. |
| A NULL check in `QpsDisconnectClient()`, the size in `QpsDestroy()` and a handle leak in `QpsConnect()` | Each caller disconnects a client once, and the connect callback holds a reference until then. `QpsDestroy()` only wipes memory that it frees next. `QpsConnect()` leaks a handle only when the SYSTEM server sends a bad size. |
| A size overflow in `XcGnttabPermitForeignAccess2()`, `XcGnttabMapForeignPages()` and `XcStoreSetPermissions()` | It needs 2^30 pages or 2^29 permissions. The callers pass a framebuffer or 2 permissions. |
| The arguments of `CreateEvent()` in `xenagent` | The swapped arguments give the same event, which is auto-reset, not signaled and has no name. |
| Synchronous IOCTLs that pass a NULL `lpOverlapped` on an overlapped handle | They are on the event channel path, and a change needs a test on Windows. |
| Quoting in `qvm-create-windows-qube` | All answer files use the user name `user` and the default ISO names have no spaces, so no space reaches those commands by default. The `pgrep` loops and the Chocolatey installer are questions for the maintainers. |
| `Return="ignore"` of the autologon step in the installer | The feature is optional, so a failure should not roll back the whole install. Patch 14a fixes the cause in `autologon.exe`. |
| Status 0 for `LEGAL_EOF` when a stream stops inside a file name | On Linux the status is `LEGAL_EOF`, which tells the sender that the other side already printed an error. The Windows code sends 0. I could not tell if that is on purpose. |
| `Autostart` entries run as a command line with no application name | The administrator writes the entries and quotes a path with spaces. |

## Stacking

| Repository | Open pull requests that change files of the same repository | Result |
|---|---|---|
| core agent | 19 (the `qrexec-agent` trigger pipe), 20 (`open-url`), 21 (`vm-file-editor`) | 19 and 12a and 13a change `qrexec-agent.c` in different functions. The others share no file |
| GUI agent | 15 (framebuffer pages and screen size), 16 (keymap) | 15 and 18a change `send.c`, and 16 and 19a change `vchan-handlers.c`, each in different functions |
| `windows-utils` | 9 (`exec.c`), 11 (`pipe-server.c`), and the `log.c` patch of the earlier Windows bundle | 9 and 11a change `exec.c`, and 11 and 07a to 09a change `pipe-server.c`, each in different functions. The `log.c` patch shares no file |
| `qvm-create-windows-qube` | 101 (`mido.sh`) | 101 and 21a both change `scurl_file()`. Their changed lines are 6 lines apart, and the patch applies as it is |
| `xeniface`, `xennet` | none | The earlier bundle's patches are in the `xenvbd` submodule, which these patches do not touch. 05a applies on the `xeniface` base of `verify.sh`, which is upstream `origin/master` |

`stacking/stack.sh` applies the diffs of those pull requests and the earlier `log.c` patch to a scratch clone of each base commit. Then it applies all 20 patches with `git am --keep-cr`, with no 3-way fallback. Every patch applies. Patch 14a needs `--keep-cr` because `autologon.c` has CRLF line ends.

## Run it

```
./verify.sh
stacking/stack.sh
git am --keep-cr patches/*-windows-utils-*.patch
```

The last command is for a checkout of the base commit of `windows-utils`. `verify.sh` takes the directory of the checkouts as its argument and removes its temporary files on exit.

## Files

| File | What |
|---|---|
| `patches/` | The 20 patches. The numbers keep the order in which each repository's patches apply |
| `harnesses/` | The 11 harnesses, `winshim.h` with the model of Windows, and `extract_c.py` |
| `verify.sh`, `verify.log` | The runner and its output, with the tool versions |
| `stacking/` | `stack.sh`, the diffs of the open pull requests and the earlier `log.c` patch |
| `trees.json` | The base commit of each repository, and the commit, the parent and the tree of each patch |
| `style-check.log` | The style check of this page, the commit messages and the shapes |

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery of the bugs | `ai-gateway/gemini/gemini-4-carbon`, as named by the discovery run |
| Patches, harnesses and this page | `anthropic/claude-sonnet-5-5`, then `ai-gateway-anthropic/claude-sonnet-5-5` after a provider fallback |
| Review of the first revision | `ai-gateway/gemini/gemini-4-neon` (Gemini 4 Neon), which asked for the changes of this revision |
| Revision after the review | `anthropic/claude-sonnet-5-5` (Claude Sonnet 5.5) |
| Review of this revision | `ai-gateway/gemini/gemini-4-neon` (Gemini 4 Neon), verdict SHIP |

</details>

Written with AI assistance: Gemini 4 Carbon found the bugs, Claude Sonnet 5.5 wrote the patches, the harnesses and this page, and Gemini 4 Neon reviewed both the first revision and this revision (SHIP). No person has reviewed the patches.
