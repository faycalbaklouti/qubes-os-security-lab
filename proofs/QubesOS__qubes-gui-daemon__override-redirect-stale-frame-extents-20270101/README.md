# A qube can place an override-redirect window over the dom0 top panel

A malicious qube can make the GUI daemon draw one of its windows over the dom0 top panel on Qubes OS 4.3.2. The qube unmaps a framed window and maps it again as override-redirect, and the daemon subtracts the frame size of the first mapping from the new position. The fix skips the frame size for override-redirect windows. The live run on Qubes OS 4.3.2 showed the window over the top panel at (-4, 7) before the fix. After the fix, the window was below the panel at (0, 31).

This page holds the patch, the build results and the before, after and reversal runs on a live Qubes OS 4.3.2 system. The project is [QubesOS/qubes-gui-daemon](https://github.com/QubesOS/qubes-gui-daemon).

| Item | Detail |
|---|---|
| Project | `QubesOS/qubes-gui-daemon` |
| Code | `moveresize_vm_window()` in `gui-daemon/xside.c` |
| Tested on | Qubes OS 4.3.2, `qubes-gui-daemon-4.3.23-1.fc41` |
| Base commit | `954b409b8107` (`954b409b8107e5b9ffd1c4fff845fef77f3340ab`) |
| Fix commit | `fa5152419c54` (`fa5152419c54dee0501971b32e97985b5ae6158b`) |
| Fix tree | `c85cf4d6bc83` (`c85cf4d6bc832aed6ed609727e852982dd662e50`) |
| Change | 1 file, 18 insertions, 13 deletions, 1 hunk |

## Before and after

Both captures show the whole dom0 screen at 1280x800. The window belongs to the `untrusted` qube, which has a red label, so the daemon draws a red frame 2 pixels wide inside the window. The window is 600x29 pixels and filled with magenta.

![Whole dom0 screen before the fix: the magenta window with a red frame covers the left part of the top panel and the Qubes menu button, and its left frame edge is cut off at the screen edge](before-4.3.23.png)

Before, with the stock daemon: the window is at (-4, 7). It spans screen columns -4 to 595 and rows 7 to 35, so it covers the Qubes menu button and the left part of the panel, and its left frame edge is off screen.

![Whole dom0 screen after the fix: the same window sits directly below the top panel and its red frame is complete, including the left edge](after-4.3.23.png)

After, with the patched daemon: the window is at (0, 31), directly below the panel. It spans columns 0 to 599 and rows 31 to 59, and the whole frame is visible.

## Why this is a security issue

The attacker is a malicious qube. It controls the position, size and override-redirect flag that it requests for its own windows, and it needs no user action. The boundary is the edge of the dom0 work area. The daemon otherwise keeps override-redirect windows out of the panel, and here a window covers part of the panel and hides the left edge of its own colored frame.

The daemon accepts a new override-redirect flag only for a window that is unmapped and unframed, and only below a size limit. A 600x29 window passes both.

The window covers panel rows 7 to 30. The panel covers rows 0 to 30, because `_NET_WORKAREA` starts at row 31, so 24 of its 31 rows are covered.

The live run shows the overlap and the hidden frame edge. It does not show that a user can be misled by the covered panel.

## Live run on Qubes OS 4.3.2

The dom0 had these packages and a work area that starts at row 31:

```text
6.18.51-1.qubes.fc41.x86_64
qubes-gui-daemon-4.3.23-1.fc41.x86_64
qubes-gui-dom0-4.3.23-1.fc41.x86_64
xfwm4-4.18.0-4.fc41.x86_64
xfce4-panel-4.18.6-2.fc41.x86_64
qubes-core-dom0-4.3.53-1.fc41.noarch
_NET_WORKAREA(CARDINAL) = 0, 31, 1280, 769, 0, 31, 1280, 769, 0, 31, 1280, 769, 0, 31, 1280, 769
```

The run has three phases: before with the stock daemon, after with the patched daemon, and a reversal with the stock daemon restored. In each phase `qubes-guid` for the `untrusted` qube ran with the binary named below, and the log checks that the running process has the same SHA-256 as the installed file. Then a window of the qube went through one sequence: map a 500x29 window with a frame, unmap it, set override-redirect, resize it to 600x29, move it and map it again.

| Step | Daemon | Remap at | Window at | Result |
|---|---|---|---|---|
| Before | stock | (0, 0) | (-4, 7) | covers panel rows 7 to 30, left frame edge off screen |
| After | patched | (0, 0) | (0, 31) | directly below the panel |
| After | patched | (0, 31) | (0, 31) | directly below the panel |
| Normal use | patched | managed window moved to (200, 160), resized to 360x200 | (200, 160) | as requested, frame offsets (4, 24) |
| Reversal | stock restored | (0, 0) | (-4, 7) | the overlap comes back |

SHA-256 of `/usr/bin/qubes-guid` in the run:

- Stock `qubes-gui-daemon-4.3.23-1.fc41`: `91291a9030fd0df1d2a2ee2de4bee8408b53ca9adcd50fd6368c82c4ab2a0b58`
- Commit `fa5152419c54` on v4.3.23: `ee11327f2e04778058e81760574150b6d11e9155ee7c73c2872a700d1d5cdbca`

The log reports `rpm_V_stock=CLEAN` before the run and after the stock binary was restored, and `final_rpm_V=CLEAN` at the end. The full log is [live-qubes-4.3.2-before-after-reversal.log](live-qubes-4.3.2-before-after-reversal.log).

<details><summary>Decisive lines from the log</summary>

`abs` is the window position on the root window, `local` the position inside its parent, and `OR=1` marks an override-redirect window. Other lines of the log are left out.

```text
rpm_V_stock=CLEAN
91291a9030fd0df1d2a2ee2de4bee8408b53ca9adcd50fd6368c82c4ab2a0b58  /usr/bin/qubes-guid
91291a9030fd0df1d2a2ee2de4bee8408b53ca9adcd50fd6368c82c4ab2a0b58  /proc/21827/exe

[managed phase]
UNTRUSTED_WIN 0x2a0018b abs=(390,411) local=(4,24) size=500x29 border=0 map_state=2 OR=0
   _NET_FRAME_EXTENTS(CARDINAL) = 4, 4, 24, 4
[remapped override_redirect=1 phase]
UNTRUSTED_WIN 0x2a0018b abs=(-4,7) local=(-4,7) size=600x29 border=0 map_state=2 OR=1
   _NET_FRAME_EXTENTS(CARDINAL) = 4, 4, 24, 4

ee11327f2e04778058e81760574150b6d11e9155ee7c73c2872a700d1d5cdbca  /usr/bin/qubes-guid
ee11327f2e04778058e81760574150b6d11e9155ee7c73c2872a700d1d5cdbca  /proc/22131/exe

[managed phase]
UNTRUSTED_WIN 0x2a0018b abs=(390,411) local=(4,24) size=500x29 border=0 map_state=2 OR=0
   _NET_FRAME_EXTENTS(CARDINAL) = 4, 4, 24, 4
[remapped override_redirect=1 phase]
UNTRUSTED_WIN 0x2a0018b abs=(0,31) local=(0,31) size=600x29 border=0 map_state=2 OR=1
   _NET_FRAME_EXTENTS(CARDINAL) = 4, 4, 24, 4

[managed phase]
UNTRUSTED_WIN 0x2a0018c abs=(390,411) local=(4,24) size=500x29 border=0 map_state=2 OR=0
   _NET_FRAME_EXTENTS(CARDINAL) = 4, 4, 24, 4
[remapped override_redirect=1 phase]
UNTRUSTED_WIN 0x2a0018c abs=(0,31) local=(0,31) size=600x29 border=0 map_state=2 OR=1
   _NET_FRAME_EXTENTS(CARDINAL) = 4, 4, 24, 4

UNTRUSTED_WIN 0x2a00192 abs=(200,160) local=(4,24) size=360x200 border=0 map_state=2 OR=0
   _NET_FRAME_EXTENTS(CARDINAL) = 4, 4, 24, 4

rpm_V_stock=CLEAN
91291a9030fd0df1d2a2ee2de4bee8408b53ca9adcd50fd6368c82c4ab2a0b58  /usr/bin/qubes-guid
91291a9030fd0df1d2a2ee2de4bee8408b53ca9adcd50fd6368c82c4ab2a0b58  /proc/22837/exe

[managed phase]
UNTRUSTED_WIN 0x2a0018b abs=(390,411) local=(4,24) size=500x29 border=0 map_state=2 OR=0
   _NET_FRAME_EXTENTS(CARDINAL) = 4, 4, 24, 4
[remapped override_redirect=1 phase]
UNTRUSTED_WIN 0x2a0018b abs=(-4,7) local=(-4,7) size=600x29 border=0 map_state=2 OR=1
   _NET_FRAME_EXTENTS(CARDINAL) = 4, 4, 24, 4

final_rpm_V=CLEAN
```

</details>

## The fix

The daemon reads `_NET_FRAME_EXTENTS` in `moveresize_vm_window()` to turn window content coordinates into frame coordinates. The window manager sets the property when it frames a window. In xfwm4 4.18.0, `clientUnframe()` deletes other properties but not this one, and the daemon never deletes it. After an unmap and a remap as override-redirect the old value is still set, so the daemon subtracts it, although an override-redirect window has no frame. A read of the GUI agent source shows that any X11 program in the qube can produce this sequence. The agent keeps the window in its list after the unmap and reports the later configure and map of the same window. That part comes from reading the source, and the live run above confirms the result.

The patch reads the property only for windows that are not override-redirect. It also checks that the type is `XA_CARDINAL` with format 32 and 4 items, and frees the reply whenever the property exists, which the old code did not do for a rejected value. The decision sits in the one function that reads the property. Deleting the property in the unmap and reparent handlers would also remove a fresh value that the window manager may have just set for a framed window.

## Builds and review

Both builds ran in a Fedora 41 container with gcc 14.3.1 and the Makefile flags `-Wall -Wextra -Werror -Werror=missing-prototypes`, from a clean tree, and each log ends with `make exit code: 0`.

| Build | Command | Result |
|---|---|---|
| Fix commit on base `954b409b8107`, with the `gui-common` headers from `main` | `make qubes-guid BACKEND_VMM=xen` | exit 0, no warnings |
| Same patch on v4.3.23 (`f79fafb`), applied at offset -254 with no fuzz | `make qubes-guid BACKEND_VMM=xen` | exit 0, no warnings |

SHA-256 of the two `qubes-guid` build outputs:

- Fix commit on base `954b409b8107`: `c0ca6931bfbdddb1a1042ed0e3a55d024b785e70f3ef5302e3b73205c0749e75`
- Same patch on v4.3.23: `ee11327f2e04778058e81760574150b6d11e9155ee7c73c2872a700d1d5cdbca`, the binary used in the live run

A reviewer from another model family read the commit in two rounds, and the second round passed this commit and tree. The review confirmed three things:

- Only one function changes, and the unmap and reparent handlers match the base.
- The patch file equals the output of `git format-patch -1`.
- Both binaries match their build output and the hashes above.

It was a read-only review of source and build artifacts, not a rebuild or a live test.

## Not tested

The live run used the default Qubes OS 4.3.2 dom0 desktop on one 1280x800 screen. Other releases (R4.2), other themes, several monitors and other panel positions were not tested.

## Files

- [The patch](0001-xside-no-frame-extents-for-override-redirect-windows.patch) as `git format-patch -1` writes it, with SHA-256 `f70f62d8fba3d295f8bc1ffcee63b2ea01e736d6d250b6f5283b53bab0b378ef`.
- [`before-4.3.23.png`](before-4.3.23.png) and [`after-4.3.23.png`](after-4.3.23.png) are the whole-screen captures.
- [`live-qubes-4.3.2-before-after-reversal.log`](live-qubes-4.3.2-before-after-reversal.log) is the log of the live run.
- [`build-4.3.23.log`](build-4.3.23.log) and [`build-main-base954b409.log`](build-main-base954b409.log) are the two build logs.
- [`code-review.md`](code-review.md): independent code review record, rounds 1 and 2.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Finding the bug | Gemini 4 Neon |
| Verifying the finding against the source and the screen geometry | Gemini 4 Carbon |
| Writing the patch | Claude Sonnet 5.5 |
| Code review of the patch, two rounds | GPT 6.3 Astra |
| Container builds (`build-4.3.23.log`, `build-main-base954b409.log`) | Claude Sonnet 5.5 |
| Live before, after and reversal run on Qubes OS 4.3.2 | Gemini 4 Neon |
| Writing this page, the issue text and the PR text | Claude Sonnet 5.6 read the sources, then Claude Sonnet 5.5 wrote and checked the texts after a provider fallback |
| Reviewing the issue, PR and page texts | Gemini 4 Neon |

</details>

Written with AI assistance: AI models found, verified, fixed, reviewed and tested this and wrote this page, with nothing done by hand.
