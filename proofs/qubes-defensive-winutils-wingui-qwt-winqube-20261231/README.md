# Qubes Windows Tools and Windows GUI: 24 small fixes in four repositories

A Windows qube with Qubes Windows Tools has bugs in the agents, the installer and the dom0 script. They show up as a hung agent, leaked memory and handles, released keys and a policy that stays behind in dom0. This folder has a fix for each of 24 of them, one commit each, in four repositories. It also has checks that fail on the audited commits and pass with the fixes. Nothing is sent upstream.

The audit also covered the GUI agent of the HVM stubdomain. Nothing there was worth a fix, as the section "Left out on purpose" says.

No Windows qube was built or run for this work, and nothing ran on a Qubes dom0. The checks compile the real functions on Linux against a small model of Windows. They show what the changed code does against that model. They do not show that the agents and the installer build with the EWDK or run on Windows.

None of the fixes claims a security impact, and no priority judge has looked at them.

## Audited commits and results

| Repository | Base | Head | Head tree | Commits |
|---|---|---|---|---|
| `qubes-windows-utils` | `4bc6bebc827efdca5b97f9136152ad97ba0bd731` | `225504a0049356dfe7dfbc01170062de0b84db42` | `f7f1c72b711cbeef000127208eb961d4ee85fa89` | 10 |
| `qubes-gui-agent-windows` | `e32cf3a072f760793d6d1440830a6216ca95faf8` | `e2c49cb8c2a10a971bd18a38cd4c10e123501998` | `020c2823e58f6c6a75b5f887704d7afbae93906f` | 7 |
| `qubes-installer-qubes-os-windows-tools` | `90dcb223b225c55175b44704f8c3fd0deaefa582` | `f99cd183ff037cb306bfcf75d398be96e6cb14b9` | `855dee88fc5db4ab9145f592c8857bdf985a847c` | 3 |
| `qvm-create-windows-qube` | `03920d6662f483569819071e4b70e6d89f3eb322` | `f44e7d320e5ae36d0565f39612ffd4affe2b834f` | `e43a5050c731090b9210a91e8b7e895911ba1e98` | 4 |
| `qubes-gui-agent-xen-hvm-stubdom` | `9c7c0302c40b8c1c31accabe66fc40bff443996f` | `9c7c0302c40b8c1c31accabe66fc40bff443996f` | `615aa1629d0c2419709775144551fedaaf756688` | 0 |

`trees.json` has the commit, the parent and the tree of every patch.

## The fixes

| Repository | Commit | What breaks |
|---|---|---|
| `qubes-windows-utils` | Pass the formatted message to `_LogFormat` as an argument | A `%` in a message that libvchan logs, for example in a XenStore value at the debug level, is expanded a second time with no arguments. |
| | Don't wait for vchan space when the peer is gone | A send waits forever when the peer closes the vchan while the ring is full, and when the buffer is larger than the ring. |
| | Return the LocalAlloc error for a pipe security descriptor | A failing `LocalAlloc()` is reported as success with no descriptor, and the ACL leaks. |
| | Close the logon token when the user is not logged on | `CreatePipedProcessAsUser()` leaks the token of the logon when it refuses to start a process for a user who is not logged on. |
| | Fix the format specifiers of two pipe-server log messages | `%ll` and a `%s` with an integer can take the process down when the debug log level is on. |
| | Terminate the pipe name from the server with a NUL | `QpsConnect()` ends the name with the digit `0`, not a NUL. |
| | Close the read pipe when QpsConnect fails | Two error paths leave the read pipe open. |
| | Take the host reference in QpsConnectClient early | The client can be freed before the reference of the host is counted, and the count and the callback then use freed memory. |
| | Keep the pipe server running after a failed handshake | One client that closes its pipe at the wrong moment ends the accept loop of `qrexec-agent`, and no later client can connect. |
| | Report the exit code of a service to the service manager | A service that fails while starting is reported as stopped with exit code 0. |
| `qubes-gui-agent-windows` | Pass the formatted message to `_LogFormat` as an argument | The same as above, for the messages of libxencontrol. |
| | Look up modifier keys by X11 keycode in KeymapNotify | Every focus change releases all held modifier keys, also those that the GUI daemon reports as held. |
| | Fail VchanSendMessage when sending to the vchan fails | A failed send is never reported, and the body of a message follows a failed header. |
| | Free the data of windows that are not added to the list | In seamless mode each frame leaks one structure for every hidden or filtered top-level window. |
| | Free the window entry when RemoveWindow can't send | A failed unmap or destroy message leaks the window entry. |
| | Treat Win32 errors from GetRealWindowRect as errors | A failing `GetMonitorInfo()` counts as success, and the window gets a rectangle that was never filled in. |
| | Fix the failure paths of CreatePublicAcl | An early failure frees an uninitialized pointer, one failure returns success, and one allocation is not checked. |
| `qubes-installer-qubes-os-windows-tools` | Don't run the install helper when uninstalling | `RunInstallHelper` has no condition, so it also runs for an uninstall. |
| | Zero the input events that install-helper sends | The flags, the scan code and the time of the key events come from the stack. |
| | Send the I key, not the numpad 9 key, in install-helper | The driver prompt gets `VK_NUMPAD9` (0x69) because the code says `'i'`. |
| `qvm-create-windows-qube` | Exit with 0 for --help in dom0 | `--help` exits with 1 in dom0. |
| | Name the resources qube when it fails to start | The message reads "Failed to start !". |
| | Exit unpack-qwt-installer.sh if loop-setup fails | The script retries the mount of an empty device name forever, and `qvm-create-windows-qube` waits for it. |
| | Remove the temporary Filecopy policy when the script fails | After a failure or an interrupt, the policy that lets the resources qube copy files to the new qube stays in dom0. |

## What the checks show

None of the five repositories has a test suite in its tree, so there are no test commits. The checks live in `harnesses/`.

`verify.sh` runs 67 cases. 38 fail on the audited commits and pass with the fixes. The other 29 are controls that pass both ways, so a case that fails for no reason would show. Each C harness cuts the real functions out of the source with `extract_c.py`, once at the audited commit and once with the fixes. It compiles them with `gcc -Wall -Wextra -Werror`, AddressSanitizer, UBSan and LeakSanitizer (`detect_leaks=1`). A small model replaces Windows. A case fails when one of its checks fails or when a sanitizer stops the process.

| Harness | Fixes | Before the fix | After the fix |
|---|---|---|---|
| `h_logger.c` | the two format string fixes | The message is the format string of the log call. | The message is the argument of `"%s"`. |
| `h_vchan_send.c` | `VchanSendBuffer()` | The call never returns for a buffer larger than the ring, or when the peer closes a full vchan. | It sends in pieces and returns FALSE for a closed vchan, also for a send of 0 bytes. |
| `h_exec.c` | `LocalAlloc()` status, logon token | Success with no descriptor and a leaked ACL. A token stays open. | The error, the ACL freed, no token open. |
| `h_pipe_server.c` | the five pipe-server fixes | Invalid log formats, a name without terminator, an open read pipe, a heap-use-after-free on the reference count, and a loop that ends at the first failed client. | None of those. |
| `h_service.c` | exit code | 0 | The code that the caller gave. |
| `h_gui_keymap.c` | KeymapNotify | Held modifiers are released. | Only the stale ones. |
| `h_gui_send.c` | `VchanSendMessage()` | TRUE after a failed send. | FALSE. |
| `h_gui_windows.c` | window data, entry, rectangle | Leaked structs, and a window with an uninitialized rectangle. | Freed, and an error. |
| `h_gui_acl.c` | `CreatePublicAcl()` | `LocalFree()` of an uninitialized pointer, success after an error, a NULL dereference. | The error, and nothing freed that was not allocated. |
| `h_install_helper.c` | key events | Flags from the stack, and the code 0x69. | Zeros, and the code 0x49. |
| `h_wxs.py` | `Package.wxs` | The helper also runs when `REMOVE` is `ALL`. | It is skipped. |
| `h_qvm_create.sh` | the dom0 script | Exit 1, "Failed to start !", the policy left after a failed copy and after SIGTERM. | Exit 0, the right name, the policy removed. |
| `h_unpack_qwt.sh` | the unpack script | It retries forever. | It exits with 1. |

After the harnesses, `verify.sh` compiles the 10 changed C files with the MinGW-w64 headers (`-fsyntax-only`, Unicode on). No file has a diagnostic that the audited file did not have, and `vchan-common.c` has two fewer. The two shell scripts pass `bash -n` and `shellcheck` with no new finding. `Package.wxs` is well-formed XML.

## What the checks do not show

- Nothing was built with MSVC or the EWDK, so the `/W4 /WX` gate of the projects is unchecked. The MinGW-w64 run is a syntax check. It says nothing about linking or about WiX.
- Nothing ran on Windows. The models follow the documentation of the APIs and the sources of the libraries.
- Three facts matter most. `libxenvchan_send()` fails for data larger than the ring and blocks until the data fits. The virtual key code of a letter is its upper case ASCII code. A Windows service reports its exit code in `dwWin32ExitCode`.
- Only the pipe-server harness has a 2 byte `WCHAR`, as on Windows, because `QpsConnect()` computes the index of the terminator from a byte count. The other harnesses use the 4 bytes of Linux.
- The use after free in `QpsConnectClient()` is shown with a hook that runs the reader and writer threads at the moment the lock is released. The real window is small, and nobody has seen it happen.
- The new `VchanSendBuffer()` keeps the old design of polling with `Sleep(1)`. It was not run against a real ring or a real peer.
- One case, `inputs_are_zeroed` in `h_install_helper.c`, reads memory that the code leaves uninitialized. It fills the stack with a pattern first, so it depends on the frame layout that GCC gives at `-O0`. `verify.sh` fails if that case stops failing before the fix.
- `h_wxs.py` evaluates one Windows Installer condition. No MSI was built or run.
- `qvm-create-windows-qube` runs with a stub for every Qubes tool, and with three absolute paths pointed into a sandbox. It never ran against a real dom0. A bash 5.2 script runs its `EXIT` trap on SIGINT, SIGTERM and SIGHUP, which the check relies on.
- The `'I'` fix assumes that the helper meant the I key. The code did not send it before, and no test of the real prompt was possible.

## Left out on purpose

| Item | Why it is not changed |
|---|---|
| The ACL of the `qrexec_trigger` pipe grants Everyone `FILE_CREATE_PIPE_INSTANCE` | `FILE_GENERIC_WRITE` already holds the same bit (`FILE_APPEND_DATA`, 0x4). `QpsConnect()` opens the pipe with `GENERIC_WRITE`, so taking the bit away from Everyone would lock the clients out, and the SYSTEM server would need an entry of its own to create more instances. That needs a test on Windows with both sides. |
| `Global\QGA_SHUTDOWN`: the missing `ERROR_ALREADY_EXISTS` check and the right for Authenticated Users | The function that creates the event also creates the two fullscreen events, and it grants the right on purpose. A check would turn a second agent away, and I can't tell whether the watchdog starts the new agent while the old one is still alive. |
| `QpsConnect()` reading the name with `QioReadBuffer()` | The real server writes each field in one call, so a short read is not expected. `QioReadBuffer()` returns at the end of the data without setting an error code, so `QpsConnect()` could then return success after an error. |
| Capture teardown, `CaptureStop()` and the lock around `ProcessNewFrame()` | The change needs a desktop switch with DXGI to test, and it touches several functions and locks. `CaptureTeardown()` also overwrites the saved error code, which is a real bug for a later change with a live test. |
| The order of `install-helper`, which waits 30 minutes before it stops `xenbus_monitor`, its endless poll, and the `MessageBox()` in session 0 | The right order and time limit depend on how long a real driver install takes. A live install has to decide that. |
| Two `LogDir` components, `powershell.exe` without a path, the ACL of `Q:\` | These are choices of the maintainers, or need a live install. |
| Validation of GUI messages, zero screen size, `GetGuiDomainId()` | The GUI daemon and QubesDB are trusted peers. |
| The mouse wheel events on press and on release | I can't tell without a test whether the double scroll is intended. |
| `watchdog.c` | Unmerged patches of an earlier bundle already change those functions. |
| The `Disconnecting` race, the NULL check in `QpsDisconnectClient()`, the size in `QpsDestroy()`, partial failures in `QpsConnectClient()` | No deterministic test shows the race, and each caller disconnects a client once. |
| `LogInitDefault()` leak, the `LogLevel` clamp, `CfgReadMultiString()` | One-time allocations and registry values that only an administrator writes. |
| `create-media.sh`, the `$choco_pkgs` check and the `pgrep` wait | A misuse of the script by hand, or a question for the maintainers. |
| Stubdom GUI agent: the leak in `get_vm_name()` | Nothing calls the function. `qubes-gui.c` takes the name of the domain from `qemu_get_vm_name()`. |
| Stubdom GUI agent: `hdr.type == 0`, partial header reads, negative sizes in `double_buffer_*` | The only peer is the GUI daemon, which sends whole messages with valid types. |

## Behaviour changes to know

- `VchanSendBuffer()` sends a buffer that is larger than the ring in pieces, where it used to hang. A closed vchan makes it fail at once, also for a send of 0 bytes.
- Callers of `VchanSendMessage()` now see failed sends, and `SendWindowCreate()` and its siblings return an error for them. That was the intent of their checks.
- `QpsMainLoop()` goes on after a failed handshake. It still returns the error of `QpsConnectClient()`.
- `RunInstallHelper` no longer runs for an uninstall.

## Stacking

I applied the patches with `git am --keep-cr` to scratch clones, in both orders. They went onto the audited commits together with the diffs of five pull requests and the unmerged patches of earlier bundles for the same repositories. Every patch applies. I took the diffs of the pull requests on 30 December and did not read them again.

- [QubesOS/qubes-windows-utils#9](https://github.com/QubesOS/qubes-windows-utils/pull/9) and [QubesOS/qubes-windows-utils#11](https://github.com/QubesOS/qubes-windows-utils/pull/11)
- [QubesOS/qubes-gui-agent-windows#15](https://github.com/QubesOS/qubes-gui-agent-windows/pull/15) and [QubesOS/qubes-gui-agent-windows#16](https://github.com/QubesOS/qubes-gui-agent-windows/pull/16)
- [QubesOS/qvm-create-windows-qube#101](https://github.com/QubesOS/qvm-create-windows-qube/pull/101)

This check is not part of `verify.sh`. The installer files have CRLF line ends, so those patches need `--keep-cr`.

## Run it

```
./verify.sh
git am --keep-cr patches/qubes-windows-utils/*.patch
```

`verify.sh` takes the directory of the checkouts as its argument and removes its temporary files on exit. The `git am` line is for a checkout of the audited commit, which `trees.json` lists.

## Files

| File | What |
|---|---|
| `patches/<repository>/` | The 24 commits as patch files. The stubdom repository has none. |
| `harnesses/` | The 13 harnesses, `winshim.h`, `winsec.h`, `winlist.h` and `logcheck.h` with the model of Windows, and `extract_c.py`. |
| `verify.sh`, `verification.log` | The runner and its output, with the tool versions. |
| `trees.json` | The audited commit of each repository, and the commit, the parent and the tree of each patch. |

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Code audit of the five repositories | Gemini 4 Neon |
| Patches, harnesses, `verify.sh` and this page | Claude Sonnet 5.5 |
| Review of the patches and harnesses while they were written | Gemini 4 Carbon |
| Independent review of the final trees and this page | Gemini 4 Neon |

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote the patches, harnesses and text, Gemini 4 Neon and Gemini 4 Carbon audited and reviewed them, and nothing was checked by hand.
