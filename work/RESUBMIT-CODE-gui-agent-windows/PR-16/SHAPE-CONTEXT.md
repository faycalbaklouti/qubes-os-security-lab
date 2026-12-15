# Shape round context: QubesOS/qubes-gui-agent-windows#16

PR: https://github.com/QubesOS/qubes-gui-agent-windows/pull/16 ("vchan-handlers: ignore keycodes outside the keymap tables [bug:low]")
Base: master e32cf3a072f760793d6d1440830a6216ca95faf8 (unchanged since 2026-12-08). Head: dc8ae589b996051196587172613a72ddc943ce24, one commit.
Tree under review: 28c40f8126bcf6c951ca34147380ec7ff86e199d (`git rev-parse HEAD^{tree}` of the head). The artifact is `git format-patch -1` of that commit.

Source trees to search (exported copies, read only; please don't write there):
- base: /srv/lanes/RESUBMIT-CODE-gui-agent-windows/work/critic-src/base
- head: /srv/lanes/RESUBMIT-CODE-gui-agent-windows/work/critic-src/pr16
- qubes-gui-protocol.h (qubes-gui-common main): /srv/lanes/RESUBMIT-CODE-gui-agent-windows/work/critic-src/qubes-gui-common-include

## The bug

HandleKeypress() passes the 32-bit keycode of MSG_KEYPRESS to SynthesizeKeycode(), which indexes the 256-entry
g_KeycodeToScancode and g_KeycodeName tables (gui-agent/xorg-keymap.h) without a bounds check. The GUI daemon is
trusted, so this is hardening against a malformed message, not a security fix. Before reaching SynthesizeKeycode(),
HandleKeypress() may also toggle CapsLock with SendInput(); afterwards it checks for the SAS key combination.

## What the maintainer asked for (omeg, 10 Dec 2026; he approved this head at 16:19 the same day)

- Review body, CHANGES_REQUESTED, https://github.com/QubesOS/qubes-gui-agent-windows/pull/16#pullrequestreview-6283644424 :
  "Input source is gui daemon, so the impact is limited. As defense in depth it's a good catch.
  The check should be in `HandleKeypress()` though to eliminate any other processing in case of invalid key code."
- Approval, https://github.com/QubesOS/qubes-gui-agent-windows/pull/16#pullrequestreview-6283802579 (no text). The first
  version had the same check inside SynthesizeKeycode(); it is in the tracker at
  patches/verified/saturation/s7-windows-tools-pvdrivers/qubes-gui-agent-windows.patch.
- Since then only our comment of 14 Dec on a red CI job (a Windows builder vchan timeout while building another component).

## Owner note (qubes-code-quality C1.2)

1. Owner: HandleKeypress(), where MSG_KEYPRESS from the GUI daemon enters the agent (as the maintainer asked).
2. Reused: ARRAYSIZE() on the table itself (used elsewhere in the repository), the handlers' warn-and-ignore idiom
   (HandleConfigure(): "Ignoring invalid resolution", HandleServerData(): "got unknown msg type %d, ignoring").
3. Siblings: HandleButton() logs an unknown button; HandleConfigure() ignores an invalid size; both return ERROR_SUCCESS.
4. Places this patch changes: one block in HandleKeypress() right after VchanReceiveBuffer().

Counts: `keycode >= ARRAYSIZE(...)` 0 places on base, 1 on head. 6 changed non-test lines.

## Must keep working (C1.5)

Every valid keycode (8-255 from X11) still reaches CapsLock sync, SynthesizeKeycode() and the SAS check as before.
Build: MSVC /W4 /WX, C17, no new warning. The repository has no unit tests; verification is the EWDK build and a live
Windows qube.
