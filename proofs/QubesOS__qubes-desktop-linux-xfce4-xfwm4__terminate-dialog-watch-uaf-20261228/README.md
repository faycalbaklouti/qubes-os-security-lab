# Proof: xfwm4 use-after-free in the "not responding" dialog watch

Finding: a compromised qube can make xfwm4, the window manager in dom0, use freed memory after the user closes one of its windows. xfwm4 watches the pipe of its "not responding" dialog with a GLib IO watch that holds a pointer to the window record. If the window is destroyed or unmapped while the dialog is open, `clientFree()` frees the record but leaves the watch. The watch then runs on freed memory.

Security grounds: the attacker is a compromised qube that controls the GUI messages qubes-guid reads from it. Withholding part of one keeps qubes-guid from answering `_NET_WM_PING`, so xfwm4 opens the dialog for the window the user closed, and the qube then destroys the window. The boundary is the memory of the dom0 window manager. The precondition is one normal close of an unresponsive window on a default Qubes OS 4.3 dom0, with no click on the dialog. Shown: the use-after-free, on the real xfwm4 4.18.0 and its real `helper-dialog` under AddressSanitizer, with a local window that ignores pings. Not shown: the qube side, which is read in the source and was not run, and what happens when the freed block is reused.

Fix: [QubesOS/qubes-desktop-linux-xfce4-xfwm4#PR_NUM](https://github.com/QubesOS/qubes-desktop-linux-xfce4-xfwm4/pull/PR_NUM), for [QubesOS/qubes-issues#ISSUE_NUM](https://github.com/QubesOS/qubes-issues/issues/ISSUE_NUM). The patched binary also ran on a live Qubes OS 4.3.2 dom0. There was no unpatched run on it.

| Item | Value |
| --- | --- |
| Package base | `4ff19c6e6061e5f4fcdc754cedd1512a5eaff76f`, upstream `main` |
| Reviewed commit | `32d0ce06200cfe6044f962913f93312001370b4b`, unsigned |
| Reviewed tree | `8b43972d6e5e87b2c7e52519234405cfcf499d56` |
| Upstream fix | `9f2315e6df348a2c7a66f9231fb964cfaf2b9359`, in `xfwm4-4.21.0` |

The tree is what was built, tested and reviewed. Signing the commit changes its hash and leaves the tree as it is.

## What each piece of evidence shows

| Evidence | Shows | Does not show |
| --- | --- | --- |
| AddressSanitizer and UBSan builds of 4.18.0, Xvfb, real `helper-dialog`, real key presses | the use-after-free, and that the patch removes it | a trigger from a qube |
| Installed RPM builds with strace | the bug is silent without a sanitizer: a second `kill()` and a failing `close()` | a crash |
| Live Qubes OS 4.3.2 dom0, patched binary | the dialog starts and is cleaned up, xfwm4 keeps managing windows | an unpatched run, a trigger from a qube |
| Reading `read_data()` in `gui-common/txrx-vchan.c` of qubes-gui-daemon | how a qube can keep the ping unanswered | that it was run |

## Verification

The runs used a Fedora 41 container with glib2 2.82.5, gtk3 3.24.43, gcc 14.3.1 and Xvfb 21.1.21. The AddressSanitizer builds use `-O1 -g -fsanitize=address,undefined -fno-omit-frame-pointer` on the xfwm4 4.18.0 tarball with the nine Qubes patches. The RPMs come from `rpmbuild -bb` of the spec rendered from `xfwm4.spec.in`. The patch list is read from that spec, so a wrong `Patch9:` line would fail the build. The unpatched and the patched builds show the same 11 compiler warnings, none in the changed lines.

The test program drives xfwm4 the way a Qubes user and a qube do. A window labeled like a qube window never answers `_NET_WM_PING`. The test closes it with `_NET_CLOSE_WINDOW`, as a taskbar does, and xfwm4 starts the dialog after the ping timeout. Then the window goes away, or the test answers the dialog with real key presses through XTest. The title bar button and Alt+F4 end in the same `clientClose()` function. No test sleeps: every wait is an X property event, a pidfd or the end of xfwm4, with a timeout that only bounds it. Each scenario gets its own Xvfb, D-Bus session and xfwm4.

| Scenario | What it does | Checks |
| --- | --- | --- |
| `destroy` | the window ignores the ping, the user closes it, the dialog opens, the window is destroyed | 11 |
| `unmap` | the same, and the window is unmapped | 11 |
| `dialog-actions` | Keep Waiting keeps the window, a second close opens a second dialog, End Process ends the app with SIGKILL | 21 |
| `responsive` | an app that answers the ping and `WM_DELETE_WINDOW` closes without a dialog | 8 |
| `churn` | 50 windows come and go | 6 |

Every scenario also checks that xfwm4 still frames a new window, that no `helper-dialog` is left and that xfwm4 has exactly the descriptors it started with. Clean means test exit 0, xfwm4 exit 0, no sanitizer report and no `-CRITICAL` line in the xfwm4 log. Only the two usual warnings appear, an unsupported GL renderer and no session manager.

| Arm | destroy | unmap | the other three |
| --- | --- | --- | --- |
| unpatched, AddressSanitizer build | use-after-free at `terminate.c:42` | same | clean |
| patched, AddressSanitizer build | clean | clean | clean |
| unpatched, installed RPM | clean, silent | clean, silent | clean |
| patched, installed RPM | clean | clean | clean |
| patched, together with QubesOS/qubes-desktop-linux-xfce4-xfwm4#26 | clean | clean | clean |
| Xfce's commit instead of the patch | clean | clean | clean |
| patch without the `clientFree()` change | use-after-free | use-after-free | not run |
| patch without the `g_source_remove()` call | use-after-free | use-after-free | not run |

The last two rows show that each hunk is needed. The ping timeout is 3000 ms (`CLIENT_PING_TIMEOUT` in 4.18.0 and 4.20.0), and the dialog opened 3058 to 3231 ms after the close request in every kept Xvfb run.

A reviewer from another model family rebuilt both RPMs and the AddressSanitizer builds from the branch and got the same binary hashes. With `G_DEBUG=fatal-criticals`, all five scenarios were clean on the patched AddressSanitizer build and on the installed patched RPM, and the unpatched AddressSanitizer build reproduced the use-after-free. An extra run killed `helper-dialog` from outside while the dialog was open, opened a second dialog on the same window and destroyed the window. That run was clean too.

The live run replaced the running window manager of a Qubes OS 4.3.2 dom0 with the patched binary from the RPM, which has no sanitizer, through `xfwm4 --replace`. A local dom0 window that ignores pings, closed with `_NET_CLOSE_WINDOW`, started the dialog. After the window was destroyed the dialog was gone, no `helper-dialog` was left and xfwm4 was still running. A `vault` terminal window got frame extents 4, 4, 24, 4, and the stock xfwm4 was put back afterwards. Frame colors and titles were not compared.

<details><summary>Binary hashes</summary>

```text
e6db67f866639a27909e789567d44496fc1f6483924172f312ce41f47203fdb6  patched xfwm4, built in the Fedora 41 container, used in both the RPM runs and the live run
1e00d3e22b632cbd0135c01d0ba6c8eef192431ea129cc7d17e865808dea7d97  unpatched xfwm4, built in the same container
1b6a0c94feaeb5984281c92924ffc77c873dde2e347f7e814a62ba38abc38161  stock /usr/bin/xfwm4 of the dom0 before the live run
0052878f38804badfe6894759b9e7870e70cd5beabe2efc65b893e6929e8aa9c  0010-Fix-use-after-free-in-the-terminate-dialog-watch.patch
```

The dom0 package is built by Qubes OS, so its binary differs from the container builds. The container builds use the same source, the same nine patches and the same spec.

</details>

<details><summary>Unpatched AddressSanitizer build, destroy scenario</summary>

```text
==65933==ERROR: AddressSanitizer: heap-use-after-free on address 0x51c00000bed4 at pc 0x000000516817 bp 0x7ffce832fc40 sp 0x7ffce832fc38
READ of size 4 at 0x51c00000bed4 thread T0
    #0 0x516816 in terminateCloseDialog /work/build/base-src/src/terminate.c:42
    #1 0x516a31 in terminateProcessIO /work/build/base-src/src/terminate.c:91
0x51c00000bed4 is located 1620 bytes inside of 1704-byte region [0x51c00000b880,0x51c00000bf28)
freed by thread T0 here:
    #2 0x412b42 in clientFree /work/build/base-src/src/client.c:1560
    #3 0x412b42 in clientUnframe /work/build/base-src/src/client.c:2272
    #4 0x476182 in handleUnmapNotify /work/build/base-src/src/events.c:1271
previously allocated by thread T0 here:
    #2 0x426ee2 in clientFrame /work/build/base-src/src/client.c:1801
SUMMARY: AddressSanitizer: heap-use-after-free /work/build/base-src/src/terminate.c:42 in terminateCloseDialog
```

```text
PASS: the dialog opens when the window does not answer the ping
  dialog window 0xa00003 opened 3092 ms after the close request (ping timeout 3000 ms)
PASS: helper-dialog is ended when its window goes away
FAIL: xfwm4 is still running: xfwm4 has exited
RESULT: 10 checks, 4 failures
```

</details>

<details><summary>All five scenarios, AddressSanitizer builds and installed RPMs</summary>

```text
arm              scenario         test     xfwm4    sanitizer glib   verdict
base-asan        destroy          1        1        2        0      UAF reproduced (expected)
base-asan        unmap            1        1        2        0      UAF reproduced (expected)
base-asan        dialog-actions   0        0        0        0      clean (expected)
base-asan        responsive       0        0        0        0      clean (expected)
base-asan        churn            0        0        0        0      clean (expected)
patched-asan     destroy          0        0        0        0      clean (expected)
patched-asan     unmap            0        0        0        0      clean (expected)
patched-asan     dialog-actions   0        0        0        0      clean (expected)
patched-asan     responsive       0        0        0        0      clean (expected)
patched-asan     churn            0        0        0        0      clean (expected)
base-rpm         destroy          0        0        0        0      clean
base-rpm         unmap            0        0        0        0      clean
base-rpm         dialog-actions   0        0        0        0      clean
base-rpm         responsive       0        0        0        0      clean
base-rpm         churn            0        0        0        0      clean
patched-rpm      destroy          0        0        0        0      clean (expected)
patched-rpm      unmap            0        0        0        0      clean (expected)
patched-rpm      dialog-actions   0        0        0        0      clean (expected)
patched-rpm      responsive       0        0        0        0      clean (expected)
patched-rpm      churn            0        0        0        0      clean (expected)
```

</details>

<details><summary>strace on the installed RPM, destroy scenario, unpatched then patched</summary>

```text
kill and failing close calls made by xfwm4 (pid 31514), in order:
31514 kill(31578, SIGKILL)              = 0
31514 kill(31578, SIGKILL)              = 0
31514 close(12)                         = -1 EBADF (Bad file descriptor)

kill and failing close calls made by xfwm4 (pid 97959), in order:
97959 kill(98023, SIGKILL)              = 0
```

The second `kill()` returns 0 here because init in the container does not reap the dead helper. In a real session it would fail with ESRCH or hit a reused pid.

</details>

<details><summary>Live Qubes OS 4.3.2 run of the patched binary, decisive lines</summary>

```text
Qubes release 4.3.2 (R4.3)
xfwm4-4.18.0-4.fc41.x86_64
qubes-gui-dom0-4.3.18-1.fc41.x86_64
HELPER_DIALOG_SPAWNED at 2.50s: 161535 /usr/lib64/xfce4/xfwm4/helper-dialog 0x4400001 [dom0] ...
HELPER_DIALOG_AFTER_DESTROY: GONE_CLEAN
_QUBES_VMNAME(STRING) = "vault"
_NET_FRAME_EXTENTS(CARDINAL) = 4, 4, 24, 4
NO_HELPER_DIALOG_LEFT
dom0|Running
vault|Running
```

The `...` replaces the test window's title. The `2.50s` is the live script's own figure, not the delay from the close request: xfwm4 waits 3000 ms before it starts the dialog, and the Xvfb runs measured 3058 to 3231 ms.

</details>

## Upstream fix and design

Xfce fixed the same bug on 2025-06-26 in [commit 9f2315e6df34](https://github.com/xfce-mirror/xfwm4/commit/9f2315e6df348a2c7a66f9231fb964cfaf2b9359), reported as [issue 822](https://gitlab.xfce.org/xfce/xfwm4/-/work_items/822) and merged as [merge request 170](https://gitlab.xfce.org/xfce/xfwm4/-/merge_requests/170), both by correctmost. The commit is in the tags xfwm4-4.21.0 and xfce-4.22pre1 and in none of the tags for 4.18.0, 4.19.0, 4.19.1 and 4.20.0. Xfce has no 4.18 or 4.20 maintenance branch and no point release for them, so the package needs its own patch until it moves to 4.21 or later. Drop the patch at that rebase.

Xfce's commit keeps the second copy of the kill and close in `clientFree()`, removes the watch there and only clears the ID in `terminateCloseDialog()`. It adds 14 lines and removes 4. The patch lets `terminateCloseDialog()` own the pid, the pipe and the watch, with 12 lines added and 12 removed. `kill (c->dialog_pid, SIGKILL)` now appears in 1 place instead of 2, `close (c->dialog_fd)` in 1 instead of 2, and the watch is removed before the pipe is closed on every path. Xfce's commit, applied to 4.18.0, builds and passes the same five scenarios, and it is in the proof folder as `upstream-9f2315e6df34.diff`.

`terminateProcessIO()` ends by calling `terminateCloseDialog()`, which now removes the source that is being dispatched, and then returns FALSE. GLib allows this, and `clientXSyncTimeout()` in `src/xsync.c` does the same. The runs with `G_DEBUG=fatal-criticals` show no critical.

QubesOS/qubes-desktop-linux-xfce4-xfwm4#26 also adds a patch numbered 0010. The two patches are independent, apply in either order and give the same tree, with only the offsets changing. Their lines in the two patch lists, `xfwm4.spec.in` and `series-debian.conf`, conflict. Whichever merges second needs a rename to 0011 and `Patch10:`, and that changes its tree.

## Not tested

- A trigger from a real qube. The stall in qubes-guid is read in the source and was not run, and the window in the tests is a local X client that ignores pings.
- What reuses the freed block, and any outcome beyond the use-after-free itself, such as code execution.
- An unpatched run on the live dom0.
- Windows of a GUI domain such as `sys-gui`, frame colors and titles, and setups with more than one monitor.
- The Fedora 40 and Debian builds. Only the Debian series file was checked, with `debian-quilt`.
- xfwm4 4.20.0. The patch applies with `--fuzz=0` on the patch stack of the `xfce-4.20` branch but was not compiled, because Fedora 41 has no Xfce 4.20 libraries.

<details><summary>Files in this proof folder</summary>

```text
0001-Fix-use-after-free-in-the-terminate-dialog-watch.patch  the commit, from git format-patch
0010-Fix-use-after-free-in-the-terminate-dialog-watch.patch  the quilt patch the commit adds to the package
upstream-9f2315e6df34.diff  Xfce's commit applied to 4.18.0, used as the upstream arm
mutants/M1-no-clientfree-change.patch  the patch without the clientFree() change, used as the first mutant
mutants/M2-no-source-remove.patch  the patch without the g_source_remove() call, used as the second mutant
tests/xfwm4_dialog_test.c  the test program: real xfwm4, real helper-dialog, real key presses
tests/run-tests.sh  runs the scenarios against one xfwm4 binary
tests/build-asan.sh  builds xfwm4 with AddressSanitizer and UBSan from the tarball and the patches
tests/build-rpm.sh  builds the RPM from xfwm4.spec.in with rpmbuild
out/  logs of the final round: matrix-*.txt summaries, *-test.log, *-xfwm4.log, *-strace-summary.txt, *-binaries.txt
live-qubes-4.3.2.log  the live Qubes OS 4.3.2 dom0 run of the patched binary
review-gemini-neon.md  independent code review of the final tree
```

</details>

<details><summary>How to rerun</summary>

The scripts assume the proof files are mounted at `/work` in a Fedora 41 container with the xfwm4 build dependencies, Xvfb, D-Bus and strace. Run the commands from that directory.

```sh
gcc -Wall -Wextra -Werror -fsanitize=address,undefined tests/xfwm4_dialog_test.c -o /tmp/xfwm4_dialog_test -lX11 -lXtst
BASE="0001-Qubes-decoration.patch 0002-Qubes-decoration-custom-colors.patch 0003-Qubes-decoration-black-hack.patch 0004-Don-t-reset-client-struct.patch 0005-Qubes-decoration-handle-guivm-windows-prefix.patch 0006-Qubes-decoration-title-colors.patch 0007-Colors-overhaul.patch 0008-Fail-safe-when-displaying-colors.patch 0009-Keep-state-files-only-when-SaveOnExit-is-true.patch"
FIX=./0010-Fix-use-after-free-in-the-terminate-dialog-watch.patch
tests/build-asan.sh base xfwm4-4.18.0.tar.bz2 <directory with the Qubes patches> $BASE
tests/build-asan.sh patched xfwm4-4.18.0.tar.bz2 <directory with the Qubes patches> $BASE $FIX
TEST_BIN=/tmp/xfwm4_dialog_test tests/run-tests.sh base-asan /work/build/base/src/xfwm4 uaf out
TEST_BIN=/tmp/xfwm4_dialog_test tests/run-tests.sh patched-asan /work/build/patched/src/xfwm4 clean out
STRACE=1 tests/run-tests.sh patched-rpm-strace /usr/bin/xfwm4 clean out destroy unmap
```

</details>

## Models used

<details><summary>Per-step model table</summary>

| Step | Model |
| --- | --- |
| Discovery | Gemini 4 Carbon |
| Triage | Gemini 4 Neon, finished on Gemini 4 Carbon after an automatic fallback |
| Patch, test program and scripts | Claude Sonnet 5.6 and 5.5 |
| Code review of the patch | GPT 6.3 Astra in two rounds, Gemini 4 Neon on the final tree |
| Text of the issue, the pull request and this page | Claude Sonnet 5.5 |
| Review of the text | Gemini 4 Neon |
| Live Qubes OS 4.3.2 verification | Automated run on a Qubes OS 4.3.2 dom0, no check by hand |

</details>

Written with AI assistance: Claude Sonnet 5.6 and 5.5 wrote the patch, Claude Sonnet 5.5 wrote the text, Gemini 4 Neon reviewed both, GPT 6.3 Astra reviewed the patch, with no check by hand.
