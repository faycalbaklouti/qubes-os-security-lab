# Defensive patches for the xfwm4 title, the stubdomain vchan code and the Linux GUI agent

This folder holds 10 small patches for defects in three Qubes OS repositories, with 6 standalone test harnesses. Three patches share one harness, two share another, and `03c` has none. Every test fails on the current upstream code and passes with the patches. Nothing here has been sent to the upstream projects.

None of the defects lets an untrusted qube break out of its qube. The peers involved (`qubes-guid`, dom0, the GUI domain) are more trusted than the code that misbehaves, so these are reliability and hardening fixes. The table says who hits each one.

## What each patch does

| # | Repository at base commit | What went wrong | Who hits it | Patch |
|---|---|---|---|---|
| 1 | `qubes-desktop-linux-xfce4-xfwm4` at `4ff19c6e6061` | `getQubesVmName()` never freed what `XGetWindowProperty()` returned, read the property in two requests that could disagree, and did not check the type or length. A failed read showed the title prefix of dom0 windows. | dom0 or GUI domain running xfwm4 | `01` |
| 2 | `qubes-gui-agent-xen-hvm-stubdom` at `9c7c0302c40b` | `read_data()` looped forever when `libvchan_read()` returned 0. `write_data(vchan, NULL, 0)` passed NULL to `memcpy()`. A negative `libvchan_buffer_space()` moved the buffer offset out of the buffer. | HVM qube whose GUI daemon goes away | `02a`, `02b` |
| 3a | `qubes-gui-agent-linux` at `da90c4ff73e9` | The `_XEMBED_INFO` handler ignored docked windows, which it is meant for, took failure of `XGetWindowProperty()` for success, and read 32 bit items as `int`. | Qube with tray icons | `03a` |
| 3b | same | The PulseAudio sink gave an unchecked `libvchan_buffer_space()` to `pa_sink_render()`. | Qube with audio | `03b` |
| 3c | same | The PulseAudio source setup set the card on the sink data instead of the source data. | Qube with audio | `03c` |
| 3d | same | `qubes-gui-runuser` called `exit()` in a signal handler. | Session start and stop | `03d` |
| 3e | same | `pam_getenvlist()` and `strdup()` results were not checked. | Session start, out of memory only | `03e` |
| 3f | same | A systemd environment entry without `=` made the session start fail, and entries read before an error were leaked. | Session start | `03f` |
| 3g | same | `qubes-set-monitor-layout` took a longer mode name as proof that its mode existed. | Multi-monitor qube | `03g` |

### Patch 1: the VM name in the window title

xfwm4 in the Qubes build is a stack of patch files on the upstream tarball, so the fix is a new patch file, `0010`, with its `Patch9` line in the spec file and its line in `series-debian.conf`. The patch reads `_QUBES_VMNAME` in one request of at most 64 bytes, accepts only an 8 bit `STRING` value, frees the buffer, and uses the existing `[ERROR Reading VM name?!] ` prefix for anything else. A window without the property still gets `[dom0] `, or the name on the root window in a GUI domain, as before.

The test runs the real `getQubesVmName()` code (cut out of the patched `client.c` with `awk`) on a real X server, with 11 cases. One of them removes the property between the two requests of the old code.

### Patch 2: the stubdomain vchan helpers

`02a` treats a read of 0 bytes as an error, like `write_data_exact()` next to it does, so the stubdomain exits when the peer is gone. `02b` returns early for an empty append, and exits with the usual vchan error message for a negative buffer space.

The test links the real `txrx-vchan.c` and `double-buffer.c` against a scripted `libvchan`. Each case runs in its own process, and a case that does not end in two seconds counts as a hang.

### Patch 3a: `_XEMBED_INFO` of docked windows

The comment says the handler ignores windows that are not docked, but the code returned for docked ones. With the fix, a docked tray icon is mapped or unmapped when its `_XEMBED_INFO` flags change, as the XEMBED specification says. This is a visible behavior change for tray icons, so it deserves a look in a live session.

### Patch 3b and 3c: PulseAudio module

`03b` returns from `process_sink_render()` when there is no space, like `write_to_vchan()` already does for a full vchan. `03c` is a one word fix. It has no test of its own, see below.

### Patch 3d to 3f: `qubes-gui-runuser`

Three commits: `_exit()` in the handler, error exits for the two unchecked allocations, and warn and skip for a systemd entry without `=` (plus freeing the entries that were read but not merged when reading the reply fails half way).

### Patch 3g: `qubes-set-monitor-layout`

The check `grep -q $mode_name` matched `QB1920x1080` when `QB1920x108` was wanted, so the mode was never created and adding it to the output failed. It now matches the name at the start of a line followed by a space. The script has 16 `shellcheck` findings before and 15 after.

## Test results

Each test runs against the original code and against the patched code, with AddressSanitizer and UndefinedBehaviorSanitizer where the code is C.

| Test | Before | After |
|---|---|---|
| `xfwm4-vmname-harness.c` | 7 of 11 cases wrong, 235 bytes leaked | all right, no leak |
| `stubdom-vchan-harness.c` | 4 of 6 cases fail (one hang) | all pass |
| `vmside-xembed-harness.c` | 2 of 7 cases wrong, 1 byte leaked | all pass |
| `pulse-sink-render-harness.c` | 2 of 3 cases wrong | all pass |
| `runuser-harness.c` | 4 of 5 cases wrong | all pass |
| `monitor-layout-test.sh` | 1 of 4 cases wrong | all pass |

Decisive lines from `verification.log`:

```
FAIL property removed during the read   got "[(null)] " want "[work] "
FAIL empty value                        got "[dom0] " want "[ERROR Reading VM name?!] "
FAIL read: peer closes after 4 bytes: killed by signal 14 (hang)
FAIL docked, flags say mapped                     window is unmapped, want mapped
FAIL vchan failed (negative space)      returned 0, render calls 1 (length 18446744073709551615), written 64
FAIL systemd entry without '=' is dropped: exit 1
FAIL SIGTERM before a child exists: exit 0, stderr "ATEXIT-RAN
FAIL new mode when a longer one exists: no xrandr call matching '--newmode QB800x600 '
```

`verify.sh` runs all of this from the base commits and the numbered patch files, and exits 0 when 33 checks pass. It needs network access, the build tools listed at its top and `xvfb-run`.

## How the patches fit with other open work

- Patch `01` adds its `Patch9` and series lines at the same place as the two open xfwm4 pull requests that also add a `0010` patch (`#26` and `#27`). The patch files do not touch each other: `verify.sh` applies the new `0010` patch after each of them without fuzz. The spec and series lines do conflict as text with each of them (`interplay.log`), as those two already do with each other. Whichever is merged second needs the trivial rename to `0011` and `Patch10`.
- The earlier patches for the stubdomain (`send_wmhints`), and for the Linux GUI agent (icon sender, clipboard, reconnect) apply on top of these without conflict (`interplay.log`).

## Left out, and not tested

- `output_max` in `qubes-set-monitor-layout`: with more monitors than `DUMMY` outputs, real `xrandr` only warns and ignores an unknown output, and I could not show that the valid outputs are lost. No patch.
- `qubes-keymap.sh`: `echo "$KEYMAP"+` cannot be taken for an option, and the unquoted `$KEYMAP_VARIANT` is how `-variant x` becomes two arguments. The input comes from dom0. No patch.
- `03c` (source card) has no test: it needs a running PulseAudio core. It compiles with the vendored 16.1 headers. Whether a source attached to the card changes profile or port handling was not checked.
- `03e` covers `pam_getenvlist()` returning NULL in the test, but not a failing `strdup()`.
- No live Qubes OS run: not on dom0 with the patched xfwm4, not with a real stubdomain or a real tray icon. The harnesses use a real X server (Xvfb) for xfwm4 and `vmside.c`, and scripted vchan, D-Bus and PAM calls elsewhere.
- Only the 4.18.0 tarball and the xfwm4 patch stack of the base commit were tested, not the 4.20 branch.

## Files

- `01-*.patch`, `02a-*.patch`, `02b-*.patch`, `03a-*.patch` to `03g-*.patch`: one commit each, in the order of the table. Author and committer are `faycalbaklouti`.
- `trees.json`: base commit, and the commit and tree of each patch.
- `*-harness.c`, `monitor-layout-test.sh`, `stubs/`, `stubdom-stubs/`: the tests.
- `verify.sh`, `verification.log`, `style-check.log`, `style-check-r2.log`, `interplay.log`.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Initial discovery and proof-of-concept code | Gemini 4 Neon |
| Patches, test harnesses, commit messages and this README | Claude Sonnet 5.5 |
| Cross-family review of the patches, their shape, the test harnesses and `verify.sh` | Gemini 4 Carbon |

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote the patches, the tests and this text and ran every test listed above, and Gemini 4 Carbon reviewed them, but no person has reviewed them or run them on a Qubes OS system yet.
