# qubes-gui-agent-linux, clipboard target validation: escape sequences and C1 controls reach XA_STRING and COMPOUND_TEXT clients

A compromised source qube can send escape sequences and bare carriage returns across the qube boundary to X11 applications in another qube. This happens when the user pastes its clipboard text into an application that requests `XA_STRING` or `COMPOUND_TEXT`. A libX11 test on the base commit confirmed the leak, since the destination agent validated clipboard bytes only for `UTF8_STRING`. The validator also accepted UTF-8 C1 controls and missed the 4-byte length of the `0xF4` case. The fix validates every text target, rejects UTF-8 C1 controls, fixes the length and converts validated UTF-8 for the two ICCCM targets.

The pull request stays a draft pending a live Qubes OS AppVM paste run. Reports: [QubesOS/qubes-issues#ISSUE_NUM](https://github.com/QubesOS/qubes-issues/issues/ISSUE_NUM) and [QubesOS/qubes-gui-agent-linux#PR_NUM](https://github.com/QubesOS/qubes-gui-agent-linux/pull/PR_NUM).

## Commits

| Commit | Tree |
|---|---|
| `de1c1cec0da98981792073f5da43ac31730299ee` | `00f7ccf4f2e958e6026d5242a0611b59c53e3734` |
| `cbef9327534d00bce3137d094d4ee94f65c6498d` | `43a62257c5d5e40169645992b4753b99bdcdc925` |

Subjects: `vmside: validate clipboard data for all text targets` and `Add clipboard target validation test`.

Base on `origin/main`: `da90c4ff73e9db5f6a25971af29737cce039d149`. The same clipboard validation code is on `origin/release4.3` at `c96eb6812ff5`.

## Result

| Check | Base plus test | Patched tree | Patched tree minus one fix |
|---|---|---|---|
| Strict GCC compile of production files | not run | clean | not run |
| Strict Clang compile of production files | not run | clean | not run |
| Xvfb with ASan and UBSan | abort, exit 134 | PASS, exit 0 | abort, exit 134 for each of two single-line reverts |
| libX11 round trip | raw ESC and bare CR preserved for both ICCCM targets | no C1, no ESC | not run |

The new test ran under Xvfb with ASan and UBSan against two trees: the base production sources plus the new test, and the patched tree plus the new test. Two single-line mutations of the patched tree, reverting the `0xF4` length and reverting the target conversion to a raw copy, each fail the test. On the base commit, a libX11 round trip kept raw ESC and bare CR bytes for both ICCCM targets. On the patched tree, the test decodes `A\303\233201~id` back to the same UTF-8 bytes on both ICCCM targets with no C1 control or raw ESC.

## Verification traces

Compiled in a Fedora 41 container with GCC 14.3.1 and Clang 19.1.7, against commits `de1c1cec` and `cbef9327`.

<details><summary>Strict production compile and test compile</summary>

```text
cd /work/repo/gui-agent
STRICT="-I/usr/local/include -I../include -I. -I/usr/include/vchan-xen $(pkg-config --cflags dbus-1 libpng) -g -Wall -Wextra -Werror -fPIC -Wmissing-prototypes -Wstrict-prototypes -Wold-style-declaration -Wold-style-definition"
for f in vmside.c encoding.c txrx-vchan.c error.c list.c clipboard-png.c; do gcc $STRICT -c "$f" -o "/tmp/$f.o" && echo "OK $f"; done
CLANGSTRICT="-I/usr/local/include -I../include -I. -I/usr/include/vchan-xen $(pkg-config --cflags dbus-1 libpng) -g -Wall -Wextra -Werror -fPIC -Wmissing-prototypes -Wstrict-prototypes -Wold-style-definition"
clang $CLANGSTRICT -c vmside.c -o /tmp/clang-vmside.o && echo "OK clang vmside.c"
clang $CLANGSTRICT -c encoding.c -o /tmp/clang-encoding.o && echo "OK clang encoding.c"
gcc $STRICT -c tests/test_clipboard_selection.c -o /tmp/test_strict.o && echo "OK strict test compile"
echo "EXIT:$?"
```

```text
OK vmside.c
OK encoding.c
OK txrx-vchan.c
OK error.c
OK list.c
OK clipboard-png.c
OK clang vmside.c
OK clang encoding.c
OK strict test compile
EXIT:0
```

</details>

<details><summary>Base production plus the new test</summary>

```text
LC_ALL=C.UTF-8 xvfb-run -a /tmp/test_base 2>&1; echo "EXIT:$?"
```

```text
test_base: tests/test_clipboard_selection.c:95: check_decoded: Assertion `!(*p == 0xC2 && p[1] >= 0x80 && p[1] <= 0x9F)' failed.
/usr/bin/xvfb-run: line 181:  1388 Aborted                 DISPLAY=:$SERVERNUM XAUTHORITY=$AUTHFILE "$@" 2>&1
EXIT:134
```

</details>

<details><summary>Patched tree plus the new test</summary>

```text
LC_ALL=C.UTF-8 xvfb-run -a /tmp/test_fix 2>&1; echo "EXIT:$?"
```

```text
Invalid clipboard data from VM
Invalid clipboard data from VM
Invalid clipboard data from VM
Invalid clipboard data from VM
Invalid clipboard data from VM
Invalid clipboard data from VM
Invalid clipboard data from VM
Invalid clipboard data from VM
Invalid clipboard data from VM
Invalid clipboard data from VM
Invalid clipboard data from VM
Invalid clipboard data from VM
Invalid clipboard data from VM
Invalid clipboard data from VM
Invalid clipboard data from VM
Invalid clipboard data from VM
Invalid clipboard data from VM
Invalid clipboard data from VM
Invalid clipboard data from VM
Invalid clipboard data from VM
Invalid clipboard data from VM
Invalid clipboard data from VM
Invalid clipboard data from VM
Invalid clipboard data from VM
clipboard selection validation: PASS
EXIT:0
```

</details>

<details><summary>Mutation: revert only the 0xF4 length</summary>

```text
LC_ALL=C.UTF-8 xvfb-run -a /tmp/test_mut1 2>&1; echo "EXIT:$?"
```

```text
test_mut1: tests/test_clipboard_selection.c:143: main: Assertion `is_valid_clipboard_string_from_vm( (unsigned char *)cases[i].text) == cases[i].valid' failed.
/usr/bin/xvfb-run: line 181:  1426 Aborted                 DISPLAY=:$SERVERNUM XAUTHORITY=$AUTHFILE "$@" 2>&1
EXIT:134
```

</details>

<details><summary>Mutation: revert the target conversion to a raw copy</summary>

```text
LC_ALL=C.UTF-8 xvfb-run -a /tmp/test_mut2 2>&1; echo "EXIT:$?"
```

```text
test_mut2: tests/test_clipboard_selection.c:95: check_decoded: Assertion `!(*p == 0xC2 && p[1] >= 0x80 && p[1] <= 0x9F)' failed.
/usr/bin/xvfb-run: line 181:  1444 Aborted                 DISPLAY=:$SERVERNUM XAUTHORITY=$AUTHFILE "$@" 2>&1
EXIT:134
```

</details>

## Not covered

- A live Qubes OS AppVM paste run. The test harness runs `process_xevent_selection_req()` under Xvfb against real libX11 and the patched agent sources. The PR stays a draft until the paste works in an AppVM.
- A full `make appvm` build and a packaged build through the Qubes builder. The build container lacks the qubesdb headers and library, so the build stops at `qubes-gui-runuser` and `qubes-gui`.

<details><summary>Files</summary>

- `0001-vmside-validate-clipboard-data-for-all-text-targets.patch`: the production fix for `gui-agent/vmside.c` and `gui-agent/encoding.c`.
- `0002-Add-clipboard-target-validation-test.patch`: the test in `gui-agent/tests/test_clipboard_selection.c`.
- `review-r2-gemini-neon.md`: the independent code and patch review by Gemini 4 Neon.

</details>

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery | Gemini 4 Carbon |
| Triage | Gemini 4 Neon |
| Fix, tests and prose | Claude Sonnet 5.6 |
| Code and prose review | Gemini 4 Neon |
| Check by hand | none |

</details>

Written with AI assistance: Gemini 4 Carbon found the issue, Gemini 4 Neon triaged and reviewed it, and Claude Sonnet 5.6 wrote the fix, tests and text, with no step checked by hand.
