`qubes-guid -p NAME=c:v1,v2,...` sets a CARDINAL property on every window of the qube. With a long list, qubes-guid aborts in `malloc()` before showing any of the qube's windows.

`parse_cmdline_prop()` allocates 4 bytes per value but stores a `long`, as Xlib expects for format-32 properties. On 64-bit systems each value takes 8 bytes, so the loop writes past the end of the buffer. Allocate `sizeof(*value_c)` per value, as the adjacent atom branch does with `sizeof(Atom)`.

An empty item (`c:1,,2`) still aborts qubes-guid via `assert()`, so this PR doesn't fix the linked issue.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 on real hardware. I used dom0 RPMs built from `main` (4d8c2519) and from this change, with a throwaway qube based on fedora-44-xfce. For each build I ran qubes-guid directly with the `qvm-start-daemon` arguments plus `-f` and `-p`. Then I opened a window in the qube and read the property with `xprop`. With 1000 values, `main` shows no window and exits with a glibc malloc assertion, while this change shows the window with all 1000 values. Three values and a normal start through `qvm-start-daemon` work as before, and the empty item still hits the assert with every build. I didn't test a KDE session, which is the only in-tree user of `-p` and passes a string property. Full logs and scripts: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-gui-daemon__191-revision/README.md

</details>

<details><summary>Decisive lines</summary>

```
qubes-guid -f -N test -c 0xcc0000 -i ... -l 1 -q -C /var/run/qubes/guid-conf.<domid> -d <domid> -p "_RV3_CARD=c:$(seq -s, 1 1000)"
```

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

</details>

Related to QubesOS/qubes-issues#11330

Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 on real hardware, with nothing checked by hand.
