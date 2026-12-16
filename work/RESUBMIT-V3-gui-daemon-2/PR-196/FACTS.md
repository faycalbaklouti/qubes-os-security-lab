# Facts: QubesOS/qubes-gui-daemon#196 (revision of 16 Dec 2026)

Title: `xside: read _NET_WORKAREA from its start [bug:low]` (the commit subject plus the tag; the old title had the prefix `gui-daemon:`).
Kind: bug, low. No security claim.

One commit, `gui-daemon/xside.c`, 21 insertions, 11 deletions. (The PR's history is not part of the text: don't mention earlier versions.)

## Symptom (visible)

- A running qubes-guid exits, and all of that qube's windows disappear, when `_NET_CURRENT_DESKTOP` on the root window points past the end of `_NET_WORKAREA`.
- No affected window manager is known: xfwm4 4.18 doesn't produce the state when it switches from 4 workspaces to 1. The state was produced by setting the properties by hand.

## Cause (visible)

- `update_work_area()` requests `_NET_WORKAREA` starting at the current desktop's entry. When that offset is past the end of the property, the X server answers `BadValue`, and `x11_error_handler()` treats it as fatal.
- The function already keeps the old work area when `_NET_WORKAREA` is unusable ("Invalid _NET_WORKAREA property (window manager bug?)"), but this case never reaches that path.

## Change (visible)

- Request the property from offset 0 up to the current desktop's entry, and use that entry. When the property is too short, the existing path keeps the previous work area.
- Why not ignore `BadValue` in `x11_error_handler()`: it is global and would hide real errors of other requests, and the caller also exits on a failed read.

## Limit (visible, one sentence)

- At start-up qubes-guid has no previous work area yet, so a too-short property still ends it there (source reading).

## Verification (Testing fold)

- Run 1 (published proof): Qubes OS 4.3.2 on real hardware, KSM off. dom0 RPMs of `main` 4d8c2519 and of this commit's tree, installed over the stock 4.3.20 set and restored afterwards. qubes-guid for a test qube on a nested X server (Xephyr) without a window manager; `_NET_WORKAREA` with one entry, then `_NET_CURRENT_DESKTOP` set to 2. `main`: qubes-guid exits, `ErrorHandler: BadValue (integer parameter out of range for operation)`, `Major opcode: 20 (X_GetProperty)`, and the qube's window is gone. This change: qubes-guid keeps running and logs `nitems 4 (expected 12)` and "Using old values"; the window stays. Regression in run 1: on the real xfwm4 session with 4 workspaces, switching workspaces keeps qubes-guid running, and a maximized qube window stops at the panel (`1024x713` at `0,55`). Screenshots of the nested screen before and after the change, with both builds, on the proof page.
- Run 2 (16 Dec, same machine, no dom0 package change: qubes-guid from the same RPMs, unpacked and run directly): three different work areas `0,0,800,560`, `0,20,800,540`, `0,40,700,500`; current desktop set to 2; then `_NET_WORKAREA` cut to one entry while the desktop stays 2. This change kept running and logged "Using old values: x: 0, y: 40, width: 700, height: 500", desktop 2's entry, so it used the right entry of the three. `main` exited with the same `BadValue` at the cut, twice (`main`, then `main` again).
- Build: `-Werror`, 0 compiler warnings.
- Not tested: a real window manager that produces the state (none is known).
- Proof: run 1 https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-gui-daemon__196/README.md ; run 2 PROOF_URL.

## Decisive lines (trace folds)

Run 2, this change, after `_NET_WORKAREA` is cut to one entry with the current desktop at 2:
```
   qubes-guid alive: yes, qube windows on :17: 1
   Invalid _NET_WORKAREA property (window manager bug?):
      nitems 4 (expected 12)
   Using old values:
         x: 0
         y: 40
     width: 700
    height: 500
```
Run 2, `main`, same step:
```
   qubes-guid alive: no, qube windows on :17: 0
   ErrorHandler: BadValue (integer parameter out of range for operation)
                    Major opcode: 20 (X_GetProperty)
```

## References

- Fixes QubesOS/qubes-issues#11356
