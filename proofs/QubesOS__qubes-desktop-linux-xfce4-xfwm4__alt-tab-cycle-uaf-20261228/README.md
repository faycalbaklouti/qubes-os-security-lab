# Proof: xfwm4 use-after-free in Alt+Tab window cycling

Finding: a compromised qube can make xfwm4, the window manager in dom0, read freed memory by closing or hiding one of its windows while the user has the Alt+Tab list open. While the list is up, xfwm4 keeps four pointers that can outlive what they point to. On the RPM build, 2 of the 13 test scenarios end in SIGSEGV and a third logs GTK criticals. A sanitizer build reports a use-after-free read in 8.

Security grounds: the attacker is a compromised qube. It controls when its own windows are withdrawn or destroyed. When the qube sends `MSG_UNMAP`, qubes-guid withdraws the window on the dom0 display, and it destroys the window on `MSG_DESTROY`. The boundary is the memory of xfwm4, the window manager in dom0. The precondition is that the user presses Alt+Tab while a window of that qube is in the list, with the default xfwm4 settings. One of the four bugs gives the qube no time limit. After Alt is released with the pointer over the bare desktop, xfwm4 waits until the pointer enters a window, and the qube can destroy the selected window at any moment in between. Shown: the use-after-free read and the crashes, on real xfwm4 4.18.0 with local test windows standing in for qube windows. Not shown: the qube side, which is read from the source and was not run, and what happens when something reuses the freed memory.

Fix: [QubesOS/qubes-desktop-linux-xfce4-xfwm4#PR_NUM](https://github.com/QubesOS/qubes-desktop-linux-xfce4-xfwm4/pull/PR_NUM), for [QubesOS/qubes-issues#ISSUE_NUM](https://github.com/QubesOS/qubes-issues/issues/ISSUE_NUM). The patched binary also ran on a live Qubes OS 4.3.2 dom0. There was no unpatched run on it.

| Item | Value |
| --- | --- |
| Package base | `4ff19c6e6061e5f4fcdc754cedd1512a5eaff76f`, upstream `main` |
| Reviewed commit | `c435b1de821be13b4ec0bff69b2350dd38ee184b`, unsigned |
| Reviewed tree | `55f4f0307bab89cf917fbbfc229852f66d25edf0` |
| Upstream fix, first bug only | `ce9f6e1187867c4fbb7935e08a9ab4d9d8dea8c3`, in xfwm4 4.20.0 |

The tree is what was built, tested and reviewed. Signing the commit changes its hash and leaves the tree as it is. A `git am` of the exported patch on the package base gives the same tree.

## The four bugs

Alt+Tab (`clientCycle()`) shows a GTK list and runs a nested main loop. When a window is unmapped or destroyed meanwhile, `clientCycleEventFilter()` calls `tabwinRemoveClient()`. Four pointers outlive what they point to. The numbers are used on this page only.

| # | Pointer left behind | Read at | Upstream |
| --- | --- | --- | --- |
| 1 | the list node that the icon loop in `tabwinRemoveClient()` has just freed | `tabwin.c:996` | fixed in 4.20.0 |
| 2 | `tabwin->selected`, after the last window goes away | `tabwin.c:956` | not fixed |
| 3 | `tabwin_widget->hovered`, after its button is destroyed | `tabwin.c:1297` | not fixed |
| 4 | the `Client *` that `clientCycle()` keeps across `clientCycleFlushEventFilter()` | `cycle.c:202` | not fixed |

The lines refer to [`tabwin.c`](https://github.com/xfce-mirror/xfwm4/blob/3967f5f5c73944f59cdf4ab7ad95123999b7cd7f/src/tabwin.c) and [`cycle.c`](https://github.com/xfce-mirror/xfwm4/blob/3967f5f5c73944f59cdf4ab7ad95123999b7cd7f/src/cycle.c) of the tag xfwm4-4.18.0. The Qubes patches don't touch these two files. Bug 2 is read in `tabwinGetSelected()`, and bug 3 on the next click in the list.

## What each piece of evidence shows

| Evidence | Shows | Does not show |
| --- | --- | --- |
| Sanitizer builds of 4.18.0 on Xvfb, real key presses and pointer motion | the use-after-free reads, and that the patch removes them | a trigger from a qube |
| Installed Fedora 41 RPM builds | two SIGSEGVs and one case with GTK criticals before the patch, none after | what triggered the crash in QubesOS/qubes-issues#6152, which has the same call chain |
| xfwm4 4.20.0 as released | bugs 2 to 4 are still there after Xfce's fix | the package's `xfce-4.20` branch, which was not built |
| Live Qubes OS 4.3.2 dom0, patched binary | normal Alt+Tab works, and windows closing during Alt+Tab didn't stop xfwm4 | an unpatched run, a trigger from a qube |
| Reading `handle_unmap()` and `handle_destroy()` in qubes-gui-daemon | how a qube makes its windows go away | that it was run |

## Verification

The runs used a Fedora 41 container with glib2 2.82.5, gtk3 3.24.43, libxfce4ui 4.18.6, gcc 14.3.1 and Xvfb 21.1.21. The sanitizer builds use `-O1 -g -fsanitize=address,undefined -fno-omit-frame-pointer -DSHOW_POSITION` on the xfwm4 4.18.0 tarball with the nine Qubes patches. The RPM build is the Fedora 41 package from `rpmbuild -bb` of the spec rendered from `xfwm4.spec.in`, with no sanitizer. The patch list comes from that spec, so a wrong `Patch9:` line would fail the build. The unpatched and the patched builds show the same 11 compiler warnings, all in the Qubes patches and none in the new lines.

The test program drives xfwm4 the way a Qubes user and a qube do. It creates, withdraws, destroys and minimizes windows labeled like qube windows, with the `_QUBES_VMNAME` and `_QUBES_LABEL` properties that qubes-guid sets, so the Qubes decoration code runs. Key presses and pointer motion go through XTest. No test sleeps. Every wait is an X event or the end of xfwm4. A step that needs xfwm4 to have handled earlier events asks it a question, which it answers from its main loop. Each scenario gets its own Xvfb, D-Bus session and xfwm4. Each scenario also checks that xfwm4 still runs, that the expected window is active, that the keyboard is free again and that xfwm4 frames and focuses a new window afterwards. Clean means test exit 0, xfwm4 exit 0, no sanitizer report and no `-CRITICAL` line in the xfwm4 log. Only the two usual warnings appear, an unsupported GL renderer and no session manager.

| Scenario | What it does | Group | Checks |
| --- | --- | --- | --- |
| `multi_unmap`, `multi_destroy` | two windows, the selected one is withdrawn or destroyed | removal | 20 each |
| `multi_minimized` | a minimized window of a qube is in the list and is withdrawn (xfwm4 lists minimized windows by default) | removal | 25 |
| `remove_other`, `remove_selected` | three windows, one that is not selected or the selected one is destroyed | removal | 20 each |
| `single_last_unmap` | the only window is withdrawn | bug 2 | 15 |
| `hovered_destroy` | the pointer is on the icon of one window, which is destroyed, then the list is clicked | bug 3 | 25 |
| `flush_over_root` | Alt is released with the pointer over the bare desktop, the selected window is destroyed, the pointer then enters another window | bug 4 | 20 |
| `switch`, `switch_twice`, `switch_reverse`, `cancel` | Alt+Tab, Alt+Tab+Tab, Alt+Shift+Tab, Escape: the expected window is active | normal use | 17, 18, 17, 17 |
| `click_icon` | clicking the icon of a window activates it | normal use | 20 |

The removal scenarios are fixed by the `break` alone, which is bug 1.

| Build | Removal (5) | `single_last_unmap` | `hovered_destroy` | `flush_over_root` | Normal use (5) |
| --- | --- | --- | --- | --- | --- |
| unpatched, sanitizer | use-after-free | use-after-free | use-after-free | use-after-free | clean |
| unpatched, RPM | clean | SIGSEGV | 2 GTK criticals | SIGSEGV | clean |
| only Xfce's `break`, sanitizer | clean | use-after-free | 2 GTK criticals | use-after-free | clean |
| 4.20.0 as released, sanitizer | clean | use-after-free | 2 GTK criticals | use-after-free | clean |
| patched, sanitizer, 4 rounds | clean | clean | clean | clean | clean |
| patched, RPM, 4 rounds | clean | clean | clean | clean | clean |
| 4.20.0 + 15-line variant, sanitizer | clean | clean | clean | clean | clean |
| patch without bug 2 change | clean | use-after-free | clean | clean | clean |
| patch without bug 3 change | clean | clean | 2 GTK criticals | clean | clean |
| patch without the `break` | use-after-free | use-after-free | use-after-free | clean | clean |
| patch without bug 4 change | clean | clean | clean | use-after-free | clean |

The first use-after-free report is in `tabwinRemoveClient()` for bug 1. It is in `tabwinGetSelected()` for bug 2 and in `clientCycleActivate()` for bug 4. The unpatched sanitizer build stops at the first report, so bug 1 hides bugs 2 and 3 on it. The rows with only Xfce's `break` show them on their own. The 4.20.0 builds come from the released tarball without the Qubes patches, which don't touch `tabwin.c` or `cycle.c`. The last four rows show that each change is needed, because dropping one brings back exactly its scenarios.

The RPM build shows nothing for bug 1 in these runs. It reads the freed list node too, but what it finds there depends on the state of glibc's free lists, and here the loop ended. Each patched arm ran four full rounds, so the patched rows stand for 104 scenario runs with no sanitizer report, no GLib or GTK critical and xfwm4 exiting 0.

A reviewer from another model family rebuilt the sanitizer builds and the patched RPM from the branch. Its patched RPM binary has the same `.text` and `.rodata` as the one in these runs, and the ELF files differ only in build-id and build path metadata. All 13 scenarios gave the same table on the unpatched build and the `break`-only build, and 13 of 13 were clean on three patched builds. The reviewer also ran five more scenarios. Each failed on the `break`-only build and was clean on the patched build:

- the hovered icon is also the selected one, and that window is destroyed
- the only window is withdrawn while its icon is hovered
- two windows are removed in a row
- a window is withdrawn instead of destroyed in the flush loop
- a second Alt+Tab starts inside the flush loop

A second reviewer from another model family read the same tree against the same questions. Both found nothing to delete.

The live run replaced the running window manager of a Qubes OS 4.3.2 dom0 with the patched binary from the RPM through `xfwm4 --replace`, with the screen saver inactive. Alt+Tab switched between two windows of the `vault` qube. A window was closed during Alt+Tab, then the last window, and xfwm4 kept running with no GLib or GTK critical in its log. The stock xfwm4 was put back afterwards. Frame colors and titles were not compared.

<details><summary>Binary hashes</summary>

```text
34e9e2ec2f0f4fad6ce5df851ab29ea89a14c5d0c1c1ef26fffae546940c1308  patched xfwm4 from the Fedora 41 RPM, used in the RPM runs and the live run
1e00d3e22b632cbd0135c01d0ba6c8eef192431ea129cc7d17e865808dea7d97  unpatched xfwm4 from the Fedora 41 RPM
1b6a0c94feaeb5984281c92924ffc77c873dde2e347f7e814a62ba38abc38161  stock /usr/bin/xfwm4 of the dom0 before the live run
ec64a27c752acc0f64284808220ce380ce30df9aaa811d375f181efc3dc4420b  0010-Fix-use-after-free-in-Alt-Tab-window-cycling.patch
56ebd979f40d381f9188773b5f9a237653862b4144af1db4a113b332d2b1507a  0001-Fix-use-after-free-in-Alt-Tab-window-cycling.patch, from git format-patch
5f8f36ce77d86c0d02fe4a3b0768cc40866f344d394bf730ad51ca469cb1f6d8  0010-4.20.0-variant.diff
```

The RPM file hashes change with the build time. The binary inside does not: the patched RPM was built twice and holds the same binary both times. The dom0 package is built by Qubes OS, so its binary differs from the container builds. The container builds use the same source, the same nine patches and the same spec.

</details>

<details><summary>Unpatched sanitizer build, flush_over_root</summary>

Frames of GLib, GDK and the sanitizer runtime are left out. The line `cycle.c:555` is the `gtk_main ()` of the flush loop, so the window was freed while xfwm4 waited there.

```text
==350==ERROR: AddressSanitizer: heap-use-after-free on address 0x51c00000b880 at pc 0x00000045f421 bp 0x7fff767619a0 sp 0x7fff76761998
READ of size 8 at 0x51c00000b880 thread T0
    #0 0x45f420 in clientCycleActivate /work/build/base-src/src/cycle.c:202
    #1 0x45ffa5 in clientCycle /work/build/base-src/src/cycle.c:563
    #2 0x46be15 in handleKeyPress /work/build/base-src/src/events.c:329
0x51c00000b880 is located 0 bytes inside of 1704-byte region [0x51c00000b880,0x51c00000bf28)
freed by thread T0 here:
    #2 0x412b42 in clientFree /work/build/base-src/src/client.c:1560
    #3 0x412b42 in clientUnframe /work/build/base-src/src/client.c:2272
    #4 0x476182 in handleUnmapNotify /work/build/base-src/src/events.c:1271
    #16 0x4604b0 in clientCycle /work/build/base-src/src/cycle.c:555
previously allocated by thread T0 here:
    #2 0x426ee2 in clientFrame /work/build/base-src/src/client.c:1801
SUMMARY: AddressSanitizer: heap-use-after-free /work/build/base-src/src/cycle.c:202 in clientCycleActivate
```

```text
FAIL: xfwm4 handled everything sent so far: xfwm4 exited
FAIL: xfwm4 is still running: xfwm4 has exited
FAIL: xfwm4 frames and focuses the window probe: not framed: xfwm4 exited
FAIL: xfwm4 is still running after the probe: xfwm4 has exited
RESULT: 19 checks, 4 failures
```

</details>

<details><summary>Unpatched RPM build, decisive lines</summary>

```text
arm                scenario           test  xfwm4 san   crit  uaf    verdict
base-rpm           single_last_unmap  1     139   0     0     0      not clean
base-rpm           flush_over_root    1     139   0     0     0      not clean
base-rpm           hovered_destroy    0     0     0     2     0      not clean
```

The xfwm4 column is the exit status of xfwm4, and 139 means SIGSEGV. These are the two criticals of `hovered_destroy`:

```text
(xfwm4:462): Gtk-CRITICAL **: 13:08:47.646: gtk_widget_grab_focus: assertion 'GTK_IS_WIDGET (widget)' failed
(xfwm4:462): GLib-GObject-CRITICAL **: 13:08:47.646: g_object_get_data: assertion 'G_IS_OBJECT (object)' failed
```

This is the SIGSEGV of `flush_over_root` as the log has it, with the offsets in the xfwm4 binary and the function names that `addr2line` gives for them with the debuginfo of the same RPM. The `.lto_priv` suffixes are left out.

```text
SIGSEGV at address 0x559
g_list_last+0x13   (libglib)
xfwm4+0x3ee3a      clientGetTransientFor
xfwm4+0x1bcbe      clientCycleFocusAndRaise
xfwm4+0x21011      clientCycle
xfwm4+0x22b2b      handleKeyPress
xfwm4+0x2453e      xfwm4_event_filter
```

The coredump in QubesOS/qubes-issues#6152 (xfwm4 4.16.1) has this top of the stack:

```text
#0  0x00007429f83c9f23 g_list_last (libglib-2.0.so.0 + 0x46f23)
#1  0x00005d78754031ea clientGetTransientFor (xfwm4 + 0x491ea)
#2  0x00005d78753dc96e clientCycleFocusAndRaise (xfwm4 + 0x2296e)
#3  0x00005d78753dce86 clientCycle (xfwm4 + 0x22e86)
#4  0x00005d78753e4c02 xfwm4_event_filter (xfwm4 + 0x2ac02)
```

The SIGSEGV of `single_last_unmap` is in `clientCycleEventFilter()` at offset `0x14a3e`, called from `clientCycle()`. [xfce/xfwm4#902](https://gitlab.xfce.org/xfce/xfwm4/-/work_items/902) crashed in the same function on 4.20.0, in the inlined `clientCycleUpdateWireframe()`.

</details>

<details><summary>xfwm4 4.20.0 as released, sanitizer build</summary>

```text
u420-base          single_last_unmap  1     1     2     0     1      use-after-free reproduced (expected): #0 0x50e561 in tabwinGetSelected /work/build/u420-base-src/src/tabwin.c:956
u420-base          flush_over_root    1     1     2     0     1      use-after-free reproduced (expected): #0 0x45d69f in clientCycleActivate /work/build/u420-base-src/src/cycle.c:202
u420-base          hovered_destroy    0     0     0     2     0      criticals reproduced (expected)
u420-fixed         single_last_unmap  0     0     0     0     0      clean (expected)
u420-fixed         flush_over_root    0     0     0     0     0      clean (expected)
u420-fixed         hovered_destroy    0     0     0     0     0      clean (expected)
```

The `u420-fixed` rows are 4.20.0 with the 15-line variant of the patch, which leaves out the `break` that 4.20.0 has. All 13 scenarios were clean on it.

</details>

<details><summary>Patched builds, all 13 scenarios, first round of each</summary>

The three repeat rounds of each build gave the same table.

```text
arm                scenario           test  xfwm4 san   crit  uaf    verdict
patched-asan       multi_unmap        0     0     0     0     0      clean (expected)
patched-asan       multi_destroy      0     0     0     0     0      clean (expected)
patched-asan       multi_minimized    0     0     0     0     0      clean (expected)
patched-asan       single_last_unmap  0     0     0     0     0      clean (expected)
patched-asan       flush_over_root    0     0     0     0     0      clean (expected)
patched-asan       hovered_destroy    0     0     0     0     0      clean (expected)
patched-asan       switch             0     0     0     0     0      clean (expected)
patched-asan       switch_twice       0     0     0     0     0      clean (expected)
patched-asan       switch_reverse     0     0     0     0     0      clean (expected)
patched-asan       cancel             0     0     0     0     0      clean (expected)
patched-asan       remove_other       0     0     0     0     0      clean (expected)
patched-asan       remove_selected    0     0     0     0     0      clean (expected)
patched-asan       click_icon         0     0     0     0     0      clean (expected)
```

```text
arm                scenario           test  xfwm4 san   crit  uaf    verdict
patched-rpm        multi_unmap        0     0     0     0     0      clean (expected)
patched-rpm        multi_destroy      0     0     0     0     0      clean (expected)
patched-rpm        multi_minimized    0     0     0     0     0      clean (expected)
patched-rpm        single_last_unmap  0     0     0     0     0      clean (expected)
patched-rpm        flush_over_root    0     0     0     0     0      clean (expected)
patched-rpm        hovered_destroy    0     0     0     0     0      clean (expected)
patched-rpm        switch             0     0     0     0     0      clean (expected)
patched-rpm        switch_twice       0     0     0     0     0      clean (expected)
patched-rpm        switch_reverse     0     0     0     0     0      clean (expected)
patched-rpm        cancel             0     0     0     0     0      clean (expected)
patched-rpm        remove_other       0     0     0     0     0      clean (expected)
patched-rpm        remove_selected    0     0     0     0     0      clean (expected)
patched-rpm        click_icon         0     0     0     0     0      clean (expected)
```

</details>

<details><summary>Applying the patch</summary>

Checked with `patch --fuzz=0 --dry-run` and `git apply --check --whitespace=error`:

```text
== 4.18.0 + 0001..0009, then 0010
git apply --check --whitespace=error: ok
patch --dry-run --fuzz=0: rc=0
== 4.20.0 (pristine), dry run of 0010 as it is
Hunk #2 FAILED at 1002.
1 out of 2 hunks FAILED
patch --dry-run --fuzz=0: rc=1
== 4.20.0 (pristine), dry run of the 4.20.0 variant (no break, which 4.20.0 has)
patch --dry-run --fuzz=0: rc=0
```

The commit also cherry-picks onto `release4.3` without changes. That branch has the same xfwm4 4.18.0, release 4, spec and Debian series as `main`, and `main` is ahead of it only by a README.

The package has two more open patches numbered 0010, QubesOS/qubes-desktop-linux-xfce4-xfwm4#26 (head `5b83a37c4dee`) and QubesOS/qubes-desktop-linux-xfce4-xfwm4#27 (head `e31015e297c7`). With them, all six orders apply with `patch --fuzz=0` on 4.18.0 plus the nine Qubes patches. This patch changes `tabwin.c` and `cycle.c`, which neither of the other two touches. The check applied the patch files and did not build the result:

```text
this patch, #26, #27   ok ok ok
this patch, #27, #26   ok ok ok
#26, this patch, #27   ok ok ok
#27, this patch, #26   ok ok ok
#26, #27, this patch   ok ok ok
#27, #26, this patch   ok ok ok
```

</details>

<details><summary>Live Qubes OS 4.3.2 run of the patched binary, decisive lines</summary>

```text
Qubes release 4.3.2 (R4.3)
xfwm4-4.18.0-4.fc41.x86_64
qubes-gui-dom0-4.3.18-1.fc41.x86_64
34e9e2ec2f0f4fad6ce5df851ab29ea89a14c5d0c1c1ef26fffae546940c1308  /tmp/xfwm4-patched
The screensaver is inactive
OPEN_VAULT_WIDS=69206546 69206551
_QUBES_VMNAME(STRING) = "vault"
_NET_FRAME_EXTENTS(CARDINAL) = 4, 4, 24, 4
WM_NAME(UTF8_STRING) = "LIVE-A"
_QUBES_VMNAME(STRING) = "vault"
_NET_FRAME_EXTENTS(CARDINAL) = 4, 4, 24, 4
WM_NAME(UTF8_STRING) = "LIVE-B"
TABWIN_XFWM4_WINDOWS_DURING_HOLD=4
NORMAL_ALTTAB_BEFORE=69206551 (LIVE-B)
NORMAL_ALTTAB_AFTER=69206546 (LIVE-A)
NORMAL_ALTTAB_SWITCH_OK=YES
AFTER_MID_CYCLE_CLOSE_XFWM4:
176263 /tmp/xfwm4-patched --replace
AFTER_LAST_WINDOW_CLOSE_XFWM4:
176263 /tmp/xfwm4-patched --replace
(xfwm4-patched:176263): xfwm4-WARNING **: 13:57:31.723: Unsupported GL renderer (llvmpipe (LLVM 19.1.7, 256 bits)).
(xfwm4-patched:176263): xfwm4-WARNING **: 13:57:31.864: Failed to connect to session manager: Failed to connect to the session manager: SESSION_MANAGER environment variable not defined
```

The log has terminal color codes, the `runuser` command lines and an internal prefix on the window titles and on the file name of the binary. They are left out of the quoted lines. `TABWIN_XFWM4_WINDOWS_DURING_HOLD` is a counter of the live script, and it was 4 while Alt was held. The same process, 176263, was running after both closes, and the log has no critical.

</details>

## Upstream status and design

Xfce fixed the first bug with a `break;` in [commit ce9f6e11](https://github.com/xfce-mirror/xfwm4/commit/ce9f6e1187867c4fbb7935e08a9ab4d9d8dea8c3), which is [merge request 148](https://gitlab.xfce.org/xfce/xfwm4/-/merge_requests/148) for [issue 762](https://gitlab.xfce.org/xfce/xfwm4/-/work_items/762). The commit is in xfwm4 4.19.1 and 4.20.0 and not in 4.18.0. The other three bugs are in 4.20.0 as released and in Xfce master on 28 Dec 2026, where `tabwin.c` and `cycle.c` match the tag xfwm4-4.21.0. [xfce/xfwm4#902](https://gitlab.xfce.org/xfce/xfwm4/-/work_items/902) is a 4.20.0 crash in `clientCycleUpdateWireframe()` called from `clientCycleEventFilter()`. No Xfce merge request covers the second to the fourth bug, as of 28 Dec 2026.

Xfce has no maintenance branch for 4.18 or 4.20 and no point release for them, so the package needs its own patch. The package needs a patch for the last three bugs after a move to 4.20.0 as well. On 4.20.0 the hunk with the `break` fails because the line is already there. The variant without it has 15 added lines, applies on pristine 4.20.0, builds and passes all 13 scenarios.

Each bug is fixed where its pointer is owned. `tabwinRemoveClient()` owns the list and the icons. The function ends its icon loop after the free and clears the selected entry and the hovered button when their targets go away. The empty list is handled after the delete, with the check that the function uses at its start. `clientCycle()` decides how long it trusts the client it will activate. It remembers the window ID and looks the client up again with `myScreenGetClientFromWindow()`, which `clientCycleEventFilter()` already uses for the same lookup. The C change is 9 added lines in `tabwin.c`, 7 in `cycle.c` and none deleted.

Both reviewers agreed with leaving out three further changes:

- Decrementing `tabwin->client_count`. It is set once and read only while the list is built, so a decrement would update a value nobody reads.
- Clearing `tabwin_widget->selected`. No scenario needs it. With other windows left it has already moved on, and after the last window no button is left to read it.
- A NULL guard in `cb_window_button_leave()`. No path leads to NULL there, so a guard would have no reason.

## Not tested

- A trigger from a real qube. The qube side is read from the source and was not run, and the windows in the tests are local X clients with the properties that qubes-guid sets.
- What reuses the freed memory, and any outcome beyond the read and the crash.
- An unpatched run on the live dom0.
- More than one monitor, list mode and `cycle_workspaces`. xfwm4 has one list per monitor, Xvfb has one monitor, and the tests use the default grid mode. These paths are checked by reading the source only.
- Windows of a GUI domain such as `sys-gui`, and frame colors and titles in the live run.
- The Fedora 40 and Debian builds. Only the Debian series file was checked: `debian-quilt` copies the ten patches in order and skips the stale `0009-XXX-Reduce-error-trap-leak.patch`, which is left alone.
- The package's `xfce-4.20` branch. Its patch stack was not built.
- Compositing off, a real pointer and human typing speed. The tests wait for X events only and don't run at human speed.

## Found on the way, not part of this change

These are observations about xfwm4 without a security claim.

- The signal handler `handleSignal()` in the main source file calls `gtk_main_quit()` directly, in Xfce master too. When SIGTERM arrives while the main loop holds the GLib context lock, xfwm4 can hang. xfwm4 hung 6 times in test rounds that sent SIGTERM, on the unpatched and the patched binary alike, and `out/wedge-observation.txt` has the stacks. The tests end xfwm4 through its manager selection instead, which is what `xfwm4 --replace` does.
- A branch of `tabwinSelectDelta()` casts the client list pointer to a client pointer. The event filter returns early when nothing is selected, so it can't reach that branch here.

<details><summary>Files in this proof folder</summary>

```text
0001-Fix-use-after-free-in-Alt-Tab-window-cycling.patch  the commit, from git format-patch
0010-Fix-use-after-free-in-Alt-Tab-window-cycling.patch  the quilt patch the commit adds to the package
0010-4.20.0-variant.diff  the same patch without the break hunk, for xfwm4 4.20.0
mutants/  the patch without one change at a time, and with only the break, for the mutant builds
tests/xfwm4_alttab_test.c  the test program: real xfwm4, real key presses and pointer motion
tests/run-tests.sh  runs the scenarios against one xfwm4 binary
tests/arm.sh  refreshes the icon cache, optionally installs an RPM, and runs run-tests.sh
tests/build-asan.sh  builds xfwm4 with AddressSanitizer and UBSan from the tarball and the patches
tests/build-rpm.sh  builds the RPM from xfwm4.spec.in with rpmbuild
tests/segv-trace.c  a preload library that prints a stack trace on SIGSEGV
out/  logs of the final round: matrix-*.txt summaries, *-test.log, *-xfwm4.log, *-binaries.txt, apply-check.txt, wedge-observation.txt
live-qubes-4.3.2.log  the live Qubes OS 4.3.2 dom0 run of the patched binary
review-gemini-neon.md  independent code review of the final tree
```

</details>

<details><summary>How to rerun</summary>

The scripts assume the proof files are mounted at `/work` in a Fedora 41 container with the xfwm4 build dependencies, Xvfb, D-Bus and `gtk-update-icon-cache`. The Qubes patches 0001 to 0009 and `xfwm4-4.18.0.tar.bz2` must be in place, and the tarball must match `xfwm4-4.18.0.tar.bz2.sha512` of the package. Run the commands from `/work`.

```sh
BASE="0001-Qubes-decoration.patch 0002-Qubes-decoration-custom-colors.patch 0003-Qubes-decoration-black-hack.patch 0004-Don-t-reset-client-struct.patch 0005-Qubes-decoration-handle-guivm-windows-prefix.patch 0006-Qubes-decoration-title-colors.patch 0007-Colors-overhaul.patch 0008-Fail-safe-when-displaying-colors.patch 0009-Keep-state-files-only-when-SaveOnExit-is-true.patch"
FIX=./0010-Fix-use-after-free-in-Alt-Tab-window-cycling.patch
gcc -Wall -Wextra -Werror -fsanitize=address,undefined tests/xfwm4_alttab_test.c -o tests/xfwm4_alttab_test -lX11 -lXtst
tests/build-asan.sh base xfwm4-4.18.0.tar.bz2 <directory with the Qubes patches> $BASE
tests/build-asan.sh patched xfwm4-4.18.0.tar.bz2 <directory with the Qubes patches> $BASE $FIX
EXPECT_UAF="multi_unmap multi_destroy multi_minimized single_last_unmap hovered_destroy remove_other remove_selected flush_over_root" tests/arm.sh base-asan /work/build/base/src/xfwm4 clean
tests/arm.sh patched-asan /work/build/patched/src/xfwm4 clean
```

`tests/build-rpm.sh` builds the RPM the same way, and `tests/arm.sh <label> rpm:<RPM file> clean` installs it and runs the 13 scenarios. The `Killed` lines in the output come from the script stopping its Xvfb and D-Bus processes.

Run again from these files in a fresh Fedora 41 container on 28 Dec 2026, the two sanitizer builds had the SHA256 values in `out/base-asan-binaries.txt` and `out/patched-asan-binaries.txt`. The 13 scenarios gave the results in the table above: 8 use-after-free reports on the unpatched build and 13 clean on the patched build.

</details>

## Models used

<details><summary>Per-step model table</summary>

| Step | Model |
| --- | --- |
| Discovery | Gemini 4 Carbon |
| Triage | Gemini 4 Neon |
| Patch, test program and scripts | Claude Sonnet 5.5 |
| Code review of the patch | GPT 6.3 Astra in one round, Gemini 4 Neon on the final tree |
| Text of the issue, the pull request and this page | Claude Sonnet 5.5 |
| Live Qubes OS 4.3.2 verification | Automated run on a Qubes OS 4.3.2 dom0, no check by hand |

Both Claude sessions started on Claude Sonnet 5.6, which failed with HTTP 503 errors and was replaced by Claude Sonnet 5.5 automatically. In the session that wrote the patch, Claude Sonnet 5.6 produced no output. In the session that wrote the text, its one successful turn only read files and made a plan.

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote the patch and the text, Gemini 4 Neon and GPT 6.3 Astra reviewed the patch, with no check by hand.
