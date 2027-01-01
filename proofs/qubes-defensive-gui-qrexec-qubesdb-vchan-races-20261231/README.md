# Nine small fixes in the Qubes GUI, qrexec, QubesDB and vchan code, each with a before and after check

Each fix below fails its check on the current upstream code and passes once its patch is applied. The patches are plain `git am` patches, so anyone can re-run them.

| Repository | What was wrong | Fix |
|---|---|---|
| qubes-gui-daemon | While another client held the keyboard grab, for example a screen locker, and the focus moved to a qube's window, `qubes-guid` sent the qube the whole keymap. The qube saw the keys that the user was typing into the locker. The same happened for a `FocusIn` that the daemon handled after the focus had left, because it waited in the X queue or in the `events_max_delay` queue. The `FocusOut` of a new grab waited in that queue too. A grab that started while the `FocusIn` was unread, with the focus staying in the qube's window, left its `FocusOut` behind the `FocusIn`. | The grab state is recorded when the event arrives. Both focus handlers pass it to `send_keymap_notify()`, which sends the whole keymap only if one of the qube's windows still has the X focus and nobody holds the grab. It also notes the focus events that Xlib has queued by then, without removing them. |
| qubes-gui-daemon | The size limit and the on-screen rule for override-redirect windows ran only when the qube created, mapped or configured a window. After the work area shrank, a mapped window kept its old size and could exceed the 90% limit of the smaller work area. Its right and bottom frame edges ended up off the screen, while the top and left edges stayed visible. | After the work area is read again, all override-redirect windows get the same checks. |
| qubes-gui-daemon | `pacat-simple-vchan` watched only the playback vchan for a close. If the recording vchan connected and closed first, the daemon never connected to the audio server and never exited. | The timer checks both vchans. |
| qubes-gui-daemon | `icon-receiver` let a BadWindow error for a window that was destroyed meanwhile escape from `poll_for_event()`. The events behind it waited, and `search_for_window()` failed. | The error is skipped while the events are read. |
| qubes-gui-agent-linux | `get_net_wmname()` did not free the buffer that Xlib returns for a `_NET_WM_NAME` of another type than `UTF8_STRING`. | The buffer is freed. |
| qubes-core-qrexec | The policy child of an allowed call between two qubes writes `MSG_SERVICE_CONNECT` and exits. If the daemon handled the child's exit before it read that message, the slot was gone and the call was dropped. | The slot is kept until the message is read. |
| qubes-core-qubesdb | `get_response()` dropped the connection only on a clean EOF. After a read error or a short read, the next command reused the broken socket. | Every failed header read drops the connection, so the next command reconnects. A read that a signal interrupted is repeated. |
| qubes-core-qubesdb | A client with the default `SIGPIPE` action died in `write()` on a closed socket and never reached its reconnect code. | The three writes use `send()` with `MSG_NOSIGNAL`. |
| qubes-core-vchan-xen | A client took a `srv_live` of 2, a value that the server writes, for a server that is still starting. It skipped the `@releaseDomain` watch and the event channel check. | Only a server counts 2 as waiting. |

## Commits

The commits come out the same on every machine, so `verify.sh` compares them with these hashes and with `trees.json`.

| Repository | Base commit | Patch commits | `HEAD^{tree}` |
|---|---|---|---|
| qubes-gui-daemon | `74767b65a5d279487e5bbfd241035509a901f349` | `f55639677be62014387979f3ebea60e140bbb78c`<br>`1255f6d8dc81945ccb01a5fc1d0926970130f360`<br>`97a680aca924d344561d23ee180692c49ddb80c8`<br>`a5028808891be0ebde96095c2a3a617973ca537b` | `9c0170819c42b183e481dca69dc777f9ec76c4ed` |
| qubes-gui-agent-linux | `da90c4ff73e9db5f6a25971af29737cce039d149` | `abc5273e83fd87d11e5129b38ac74800a9ac35e7` | `f6af9d9a2a5e6ade2a93aecd39e9406c7d4975da` |
| qubes-core-qrexec | `e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770` | `9d9a756fd0869cd781eae9899fee7d4de794bece` | `431c6dc057d4af3b0683c26784d2462700025a25` |
| qubes-core-qubesdb | `f018c1646439f1c1ae9a655798e87d6211ca864f` | `cae649117d2481d720205f33d9e79dab071826c8`<br>`de72f2c0a9755c25a3223c05ede077983f6d9339` | `5615ff3a11b16690b6ff5e9edde7a342e98a64fe` |
| qubes-core-vchan-xen | `866285adb87896e3e25d97c5865e3fef1ec73689` | `ca24cc309227e1fe21fec9e06d199fb0db78dab8` | `479f32c37e9de0094c3dcdfbb6e1ad6cdcabfd6f` |
| qubes-app-linux-input-proxy | `7d6ceb87f1b25bdff97811a91fc508f9fe783544` | none | `2d54dac9b66637e1c4c1c242e79f06bc391e4b9b` |

## Run it

```
REPOS_DIR=/path/to/clones ./verify.sh
```

`REPOS_DIR` holds one clone per repository, named as in the table, with the base commits in their history. The checks also read three headers of `qubes-gui-common` and `qubes-linux-utils`. Copies of them are in `harnesses/include/`, so those two clones are not needed, and nothing patches them. `verification.log` lists their checksums. For each repository with commits the script does three things:

1. It clones the base commit and runs the checks from `harnesses/`, which must fail.
2. It applies the patches with `git am --committer-date-is-author-date` and compares every commit and tree hash with `trees.json`.
3. It runs the same checks again, which must pass.

A passing run ends `verification.log` with `ALL CHECKS PASSED`. The log in this folder comes from one such run. The script exits with status 2 and stops if a check does not build or start, for example because a library is missing. Such a run says nothing about the patches and never counts as a failed check.

### Header copies

The copies are unchanged files from upstream, taken at these commits:

| File in `harnesses/include/` | Repository | Commit |
|---|---|---|
| `qubes-gui-protocol.h`, `qubes-xorg-tray-defs.h` | `QubesOS/qubes-gui-common`, `include/` | `f8237f662f1b8dd66388bad6616b5764be705a14` |
| `qubes/pure.h` | `QubesOS/qubes-linux-utils`, `qrexec-lib/pure.h` | `fc2391371f38e23cd996822fb6950a18a0a311db` |

## What the checks run

Every check compiles the real source file of the repository with `-Wall -Wextra -Werror` and the address and undefined behavior sanitizers, and replaces only the libraries below it that a Xen qube provides.

| Check | Runs against |
|---|---|
| `xside.c` and `icon-receiver` | A real X server (`Xvfb`) and real X events, including a keyboard grab, a grab that starts behind an unread `FocusIn`, a focus that leaves before the daemon reads the `FocusIn`, the `events_max_delay` queue, `XTest` key presses and a destroyed window. `libvchan` is replaced by a buffer that records what the daemon sends. |
| `vmside.c` | `Xvfb`. `libvchan` is not used. |
| `pacat-simple-vchan.c`, `qrexec-daemon.c`, `io.c` | Stand-ins for `libvchan` or for `libxenvchan`, `libxenctrl` and `libxenstore`. The qrexec check forks real children and reads real unix sockets. |
| `qdb-client.c` | Real unix sockets. One `read()` fails with `EINTR` the way a signal would make it fail. |

## Not tested

None of this ran in a Qubes OS dom0 or in a qube. No Xen hypervisor, qrexec agent or audio server took part, so the effect of each fix on a running system is not shown. The Xen stand-ins follow the ring rules of the real library, but they are not Xen.

The repositories' own test suites did not run. The qrexec suite needs a socket vchan library and the gbulb Python package, and this host has neither. Each changed file also compiled with its repository's Makefile flags when the patches were written. `verify.sh` does not repeat that.

No qube can send `XEMBED_FOCUS_IN` to dom0 over vchan, so the check for it only keeps that handler in line with the other focus handlers. A docked tray icon that does not hold the X input focus itself now gets only the modifiers and the keys sent before when its embedder sends that message. No real tray embedder took part in the checks.

The checks ran with Xen 4.17.0 headers. On a newer Xen, the vchan script switches to the matching stand-in. No test files are added to the repositories.

If a policy child exits successfully and its `MSG_SERVICE_CONNECT` never arrives, the qrexec slot stays in use. The child writes the message before it exits, so this is not expected, but it is not tested.

## Size of the GUI daemon and QubesDB branches

The shape check warns that the GUI daemon branch changes 100 lines and the QubesDB branch 32, both above the limit of 30 lines (C3.1). Each branch holds independent fixes for separate pull requests. The GUI daemon commits change 54, 30, 2 and 14 lines, and the QubesDB commits 26 and 6. The keymap fix is the largest on purpose. It closes the late `FocusIn`, the delayed `FocusOut` and the tray message together, and a fix of the first alone leaves the other two open.

## Left alone

- libvchan: a server cannot tell a client that wrote 2 after connecting from a client that has not connected yet. It also removes its xenstore entry on the first wakeup. Changing either needs a larger change.
- libqrexec: the helper that closes the standard streams only shuts a socket down and never closes it. The process exits right after, and closing the descriptor needs bookkeeping so that none is closed twice.
- qubes-gui-agent-linux: a window title of exactly 127 bytes gets a trailing ellipsis as if it were cut.
- qubes-app-linux-input-proxy has no commits. Its base commit and tree are recorded in `trees.json` only.

<details>
<summary>Models used</summary>

| Step | Models |
|---|---|
| Finding the issues | Gemini 4 Carbon |
| Patches, checks, `verify.sh` and this page | Claude Sonnet 5.5 |
| Independent review, three rounds | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Carbon found the issues, Claude Sonnet 5.5 wrote the patches, checks and this page, and Gemini 4 Neon reviewed them in three rounds, without hand checks.
