# Facts: QubesOS/qubes-gui-daemon#191 (revision of 16 Dec 2026)

Title: `xside: allocate sizeof(long) per -p cardinal value [bug:low]` (the commit subject plus the tag; the old title was "gui-daemon: fix -p cardinal parsing in parse_cmdline_prop").
Kind: bug, low. No security claim: the option comes from dom0's own command line.

## Symptom (visible)

- `qubes-guid -p NAME=c:v1,v2,...` sets a CARDINAL property on every window of the qube. With a list of 1000 values, qubes-guid aborts in `malloc()` before it shows any window of that qube.
- Who: a dom0 user or script that starts qubes-guid with a `c:` property. The normal KDE start through `qvm-start-daemon` passes a string property (`s:`), not a CARDINAL one.

## Cause (visible)

- `parse_cmdline_prop()` stores the values in an array of `long`, as Xlib expects for format-32 properties, but allocates 4 bytes per value. On 64-bit systems it writes 8 bytes for each value, so it writes past the end of the allocation.

## Change (visible)

- One line: allocate `sizeof(*value_c)` per value, as the atom branch next to it allocates `sizeof(Atom)`.

## Limit (visible, one sentence)

- An empty item (`c:1,,2`) still ends qubes-guid through the existing `assert()`, as before; that is a separate question, so this PR is related to the issue, not its fix.

## Verification (Testing fold)

- Where: Qubes OS 4.3.2 on real hardware, Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, KSM off. dom0 RPMs built from `main` (4d8c2519), from this change, then `main` again, installed over the stock 4.3.20 set, which was restored at the end (`rpm -V` clean). Throwaway qube on fedora-44-xfce with qubes-gui-agent 4.3.21.
- How: qubes-guid started by hand for the qube with the arguments `qvm-start-daemon` uses plus `-f` and `-p`, then a window opened in the qube and the property read with `xprop`.
- Before (`main`), 1000 values: no window; `Fatal glibc error: malloc.c:2599 (sysmalloc): assertion failed`, exit 134. `main` again: the same.
- After (this change), 1000 values: the window is shown and `_RV3_CARD(CARDINAL)` has 1000 values.
- 3 values (`c:7,8,9`): `_RV3_CARD(CARDINAL) = 7, 8, 9` with all three builds.
- Empty item (`c:1,,2`): `parse_cmdline_prop: Assertion 'i == nelements' failed.`, exit 134, with all three builds (unchanged).
- Regression: with this change, a normal start through `qvm-start-daemon` (no `-p`) shows the qube's window.
- Build: RPMs from `rpm_spec/gui-daemon.spec.in` with the Makefile's `-Werror`, 0 compiler warnings.
- Not tested: a KDE session (the only in-tree user of `-p`, with `s:`).
- Proof: PROOF_URL (full log `logs/t191v3.log`, the qubes-guid output of each case, the scripts).

## Decisive lines (trace folds)

The test qube is called `test` here (its lab name is replaced).

Command (as the desktop user in dom0):
`qubes-guid -f -N test -c 0xcc0000 -i ... -l 1 -q -C /var/run/qubes/guid-conf.<domid> -d <domid> -p "_RV3_CARD=c:$(seq -s, 1 1000)"`

main:
```
-- case A: 1000 values
   no window of test on :0
     Fatal glibc error: malloc.c:2599 (sysmalloc): assertion failed: ...
     exit=134
```

this change:
```
-- case A: 1000 values
   window 16777611 of test is shown; _RV3_CARD has 1000 values: _RV3_CARD(CARDINAL) = 1, 2, 3, 4, 5, ...
-- normal start by qvm-start-daemon (no -p)
   window 16777611 of test is shown
```

## References

- Related to QubesOS/qubes-issues#11330
