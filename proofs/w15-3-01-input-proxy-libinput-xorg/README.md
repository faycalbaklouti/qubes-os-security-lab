# Proof: a keyboard forwarded from sys-usb can make dom0's X server access memory out of bounds

A compromised sys-usb can send a keyboard to dom0 and make that device claim button codes that are neither keys nor mouse buttons. The libinput driver of dom0's Xorg turns some of those codes into negative button numbers, and the X server uses negative numbers as array indexes. With drag lock on, the driver also indexes its own arrays past their end.

Security grounds: the attacker is a compromised `sys-usb`. It controls which key and button codes the forwarded device claims and sends. The boundary is the one between the USB qube and dom0's Xorg. The precondition is that the service `qubes.InputKeyboard` is allowed from the USB qube to dom0, which the default policy of the package denies. The drag lock part also needs `DragLockButtons`, which dom0 does not set by default. Under sanitizers I showed negative button numbers reaching the X server, with three UBSan out-of-bounds reports, and a heap read 1,616 bytes past the 276-byte drag lock structure. A malicious USB device on a system without `sys-usb` may reach the same driver code without the receiver, which I did not test.

Priority is mid. The service is denied by default, dom0 sets no drag lock by default, and without drag lock the only out-of-bounds numbers I showed reaching the server are -11 to -1. I did not try to turn the out-of-bounds accesses into code execution.

The receiver fix is [QubesOS/qubes-app-linux-input-proxy#PR_NUM_PLACEHOLDER](https://github.com/QubesOS/qubes-app-linux-input-proxy/pull/PR_NUM_PLACEHOLDER), for [QubesOS/qubes-issues#11522](https://github.com/QubesOS/qubes-issues/issues/11522). It closes this path through `qubes.InputKeyboard`, but not for a device that skips the receiver. The two upstream bugs went without embargo to `xorg-security@lists.x.org` on 2026-12-29, with a patch for each (`XORG_MAIL_MSGID_PLACEHOLDER`), so the X.Org fixes are needed too.

| Item | Value |
| --- | --- |
| Receiver base | `main` of `qubes-app-linux-input-proxy` at `7d6ceb87f1b25bdff97811a91fc508f9fe783544` |
| Receiver fix commit | `d3a2051d5efa6c76c127e5c450c26c8dd57e7d3c` |
| Receiver test commit | `71236f3ca7083d96564f4832839799dfd6a8cbdf` |
| Receiver tree | `51a3585ebcb42ba08e2194218319039a4223d854` |
| Driver base | `master` of `xf86-input-libinput` at `4079b5e14090837b920af2c72f116690d82af851`, which is 1.5.0 plus 9 commits |
| Driver commit | `9193cbc4edc9eddde8600cd09c1921e5d4dfab07` |
| Driver tree | `c386ecb06fee87726384f4aeb5d4f93584e48acc` |
| Server base | `main` of `xserver` at `a31bf55ce1db7f6b9a7797fe8484a68798dcc5e8` |
| Server commit | `beca62fe8934f71b54d1696b6db2af47a1f6f00b` |
| Server tree | `d33b3ba84a9119ba38225dbfa72f3d22542e82a8` |

The four patches are in [`patches/`](patches/) and [`upstream-xorg/`](upstream-xorg/), with these sha256 sums:

```text
e703e675820f1a46c95c6679933b6ce7a0565efe9ba37b1b02bd5e9cdd4cc774  0001-Restrict-keyboard-to-key-codes.patch
fa07ec6adb044d0a643acfa1db257386daefbc2a02cb4a20bab1bdd7e05ed26d  0002-Add-test-for-keyboards-sending-non-mouse-buttons.patch
551819ca12cf3b601d47c3bda98da2e29af9f2ecda3f578c63682c3646c726c5  0001-Fix-out-of-bounds-accesses-with-unmapped-button-code.patch
d1dc7673ae910268750c989ab1fdf68a5b16a6aa80ac61819ceb45573c62645f  0001-dix-reject-negative-button-numbers-in-GetPointerEven.patch
```

The two receiver commits are not signed yet and have no issue line. Signing them and adding `Fixes QubesOS/qubes-issues#N` to the first one changes their hashes and leaves the tree as it is. The two X.Org patches are RFC patches without a sign-off, so a maintainer has to take them over.

## The fixes in short

The receiver. In `parse_options()`, `--keyboard` no longer sets every bit of the key bitmap. A loop now sets the codes from `KEY_ESC` up to just below `BTN_TRIGGER_HAPPY` and skips two ranges. With the code 0 and the top range, these are the codes that `--keyboard` no longer allows:

| Blocked under `--keyboard` | Codes |
| --- | --- |
| `KEY_RESERVED` | 0 |
| `BTN_MISC` up to just below `KEY_OK` | 0x100 to 0x15f |
| `BTN_DPAD_UP` up to just below `KEY_ALS_TOGGLE`, which includes `BTN_GRIPL` to `BTN_GRIPR2` | 0x220 to 0x22f |
| `BTN_TRIGGER_HAPPY` up to `KEY_MAX` | 0x2c0 to 0x2ff |

The options `--mouse` and `--tablet` already allow the buttons they need. With `--keyboard --mouse`, the only `BTN_*` codes left are the eight mouse buttons, whatever the order of the options. No code that names a key is removed, except `KEY_RESERVED`, which means no key. This was checked against the input headers of the host and of Linux master. Keys that a device sends as `BTN_TRIGGER_HAPPY1-40` are no longer forwarded under `--keyboard`. The change is 12 lines outside the tests, and the test is a separate commit.

The libinput driver has two hunks. `btn_linux2xorg()` maps the codes below `BTN_SIDE` that it has no case for to 0, which means no button, instead of letting the unsigned subtraction wrap around. `draglock_filter_button()` returns early for button numbers outside 1 to 32, so the filter functions never index their 33-entry arrays out of range. Neither hunk is enough alone: the harness below still fails 20 of 35 scenarios with only the first and 10 with only the second.

The server change is one line. `GetPointerEvents()` now refuses negative button numbers as it already refuses 256 and above. Button 0 stays allowed, because motion events use it.

## What each piece of evidence shows

| Evidence | Shows | Does not show |
| --- | --- | --- |
| Live run on Qubes OS 4.3.2 ([log](live-qubes-4.3.2.log)) | On a real dom0, the stock receiver forwards `BTN_0` and `BTN_TRIGGER_HAPPY1` and libinput reports them as pointer buttons. The patched receiver does not forward them, and mouse buttons, a key and a media key still arrive. | Any X server output, or the command lines of the run. |
| Forwarded device through libinput on Ubuntu 24.04 ([log](e2e-chain.log)) | For 13 codes, what libinput reports for the forwarded device with the base and the patched receiver. | The udev and libinput versions of dom0. |
| Integration tests ([log](integration-test.log)) | `test_045` fails on the base receiver and passes on the patched one, in a headless Xorg 21.1.23 with ASan and UBSan. | A Qubes VM, because `test_050` is skipped, and `TC_01_InputProxyExclude`, which was not run. |
| Forwarded device through Xorg ([log](manual-chain.log)) | An XI2 client receives the raw button -11 from the base receiver and not from the patched one. | The effect on dom0's own Xorg. |
| libinput driver harness ([log](verify-libinput.log)) | The real `xf86libinput.c` and `draglock.c` fail 30 of 35 scenarios before the patch and none after. | A live Xorg with the patched driver. |
| xserver test ([log](verify-xserver.log)) | A sanitizer Xorg 21.1.23 fails 3 of 6 scenarios before the patch and none after. | A server built from `main`, and the DGA route. |
| Receiver key code check and fuzzer ([check](verify_input_proxy.log), [fuzzer](fuzzer.log)) | The real receiver code forwards the expected codes for each option combination, and two libFuzzer builds run 20,000 times each without a finding. | A run in a Qubes VM. |
| Patch checks ([log](apply-check.log)) | `git apply --check` succeeds for all four patches on the base commits and on the 1.5.0 and 21.1.23 release versions. | A build of a distribution package. |
| Review of the three trees ([review](code-review.md)) | A review of the code and the trees by another model family, with the verdict ship. | Any run on Qubes OS. |

KSM was off during the live run on dom0. The sanitizer runs used an Ubuntu 24.04 host whose KSM state was not recorded, and their results do not depend on timing or memory accounting.

## Live run on Qubes OS 4.3.2

The full log of the run. It records the output only. The first block lists the package versions and the KSM state, the second shows the stock receiver and the third the patched receiver:

```text
KSM=0
qubes-input-proxy-receiver-1.0.46-1.fc41.x86_64
xorg-x11-drv-libinput-1.4.0-3.fc41.x86_64
xorg-x11-server-Xorg-21.1.23-3.fc41.x86_64
libinput-1.27.1-1.fc41.x86_64
=== LIVE BEFORE (stock dom0) (/usr/bin/input-proxy-receiver) ===
EVDEV: /dev/input/event4
  DEVNAME=/dev/input/event4
  ID_INPUT=1
  ID_INPUT_MOUSE=1
  ID_INPUT_KEY=1
-event4   DEVICE_ADDED                input-proxy-before-probe          seat0 default group1  cap:kp left scroll-nat scroll-button
 event4   POINTER_BUTTON              +0.000s	BTN_0 (256) pressed, seat count: 1
 event4   POINTER_BUTTON              +0.000s	BTN_0 (256) released, seat count: 0
 event4   POINTER_BUTTON              +0.000s	BTN_TRIGGER_HAPPY1 (704) pressed, seat count: 1
 event4   POINTER_BUTTON              +0.000s	BTN_TRIGGER_HAPPY1 (704) released, seat count: 0
 event4   POINTER_BUTTON              +0.000s	BTN_LEFT (272) pressed, seat count: 1
 event4   POINTER_BUTTON              +0.000s	BTN_LEFT (272) released, seat count: 0
 event4   POINTER_BUTTON              +0.000s	BTN_MIDDLE (274) pressed, seat count: 1
 event4   POINTER_BUTTON              +0.000s	BTN_MIDDLE (274) released, seat count: 0
 event4   POINTER_BUTTON              +0.000s	BTN_TASK (279) pressed, seat count: 1
 event4   KEYBOARD_KEY                +0.000s	KEY_A (30) pressed
 event4   KEYBOARD_KEY                +0.000s	KEY_A (30) released
 event4   KEYBOARD_KEY                +0.000s	KEY_VOLUMEUP (115) pressed
 event4   KEYBOARD_KEY                +0.000s	KEY_VOLUMEUP (115) released
 event4   POINTER_BUTTON              +0.000s	BTN_TASK (279) released, seat count: 0
=== LIVE AFTER + REGRESSION (patched) (/tmp/input-proxy-receiver-patched) ===
EVDEV: /dev/input/event4
  DEVNAME=/dev/input/event4
  ID_INPUT=1
  ID_INPUT_MOUSE=1
  ID_INPUT_KEY=1
-event4   DEVICE_ADDED                input-proxy-after-probe           seat0 default group1  cap:kp left scroll-nat scroll-button
 event4   POINTER_BUTTON              +0.000s	BTN_LEFT (272) pressed, seat count: 1
 event4   POINTER_BUTTON              +0.000s	BTN_LEFT (272) released, seat count: 0
 event4   POINTER_BUTTON              +0.000s	BTN_MIDDLE (274) pressed, seat count: 1
 event4   POINTER_BUTTON              +0.000s	BTN_MIDDLE (274) released, seat count: 0
 event4   POINTER_BUTTON              +0.000s	BTN_TASK (279) pressed, seat count: 1
 event4   KEYBOARD_KEY                +0.000s	KEY_A (30) pressed
 event4   KEYBOARD_KEY                +0.000s	KEY_A (30) released
 event4   KEYBOARD_KEY                +0.000s	KEY_VOLUMEUP (115) pressed
 event4   KEYBOARD_KEY                +0.000s	KEY_VOLUMEUP (115) released
 event4   POINTER_BUTTON              +0.000s	BTN_TASK (279) released, seat count: 0
RECEIVER STDERR: free(): invalid pointer
```

Before the fix, libinput reported `BTN_0` and `BTN_TRIGGER_HAPPY1` as pointer buttons of the forwarded device. After the fix, neither arrives, and the three mouse buttons, the letter key and the media key still do. The log shows each by name.

The last line is not caused by this change. With `-n`, the base code stores the option argument in `opt->name`. That is a pointer into the argument vector, and the base code frees it on exit, at lines 545 and 618 of `src/input-proxy-receiver.c` at the base commit. The `qubes.InputKeyboard` service does not pass `-n`. The patched receiver in this run was built for Fedora 41 from this code, with sha256 `a645075fe26a89dbe289347d57d24bd6095758ef03058f4143ea68351bf311ea`.

## Headless Xorg 21.1.23 with ASan and UBSan

These runs used an Ubuntu 24.04 host with Linux 6.8, udev 255, libinput 1.25.0 and the distribution's `xf86-input-libinput` 1.4.0. The server is Xorg 21.1.23 built from its release tag with ASan and UBSan, and without DGA and other optional extensions. Dom0 had the same upstream versions of Xorg and of the driver.

The integration tests are `TC_00_InputProxy` of the second receiver commit. The base receiver is the fix reverted:

| Test | base receiver | patched receiver |
| --- | --- | --- |
| `test_000_simple_mouse` | ok | ok |
| `test_010_mouse_deny_keyboard` | ok | ok |
| `test_020_mouse_keyboard_mouse_only` | ok | ok |
| `test_030_simple_keyboard` | ok | ok |
| `test_040_mouse_keyboard` | ok | ok |
| `test_045_keyboard_deny_other_buttons` | FAIL | ok |
| `test_050_mouse_late_attach` | skipped, needs a VM | skipped, needs a VM |
| `test_060_tablet` | ok | ok |

On the base receiver, `test_045` fails with `Received unexpected ['RawButtonPress', '-11', {}] event: buttons other than mouse should be denied`, and the server prints three UBSan reports for the index -11. On the patched receiver, the server prints none. Both runs end with one heap-use-after-free in `DeleteInputDeviceRequest`, which is in the unmodified server and not caused by this change. It appeared in all 8 runs that used the input proxy and in none of 4 control runs with plain uinput devices. The runs are in the [integration tests](integration-test.log), the [chain run](manual-chain.log), the [single tests](xorg-shutdown-single-tests.log) and the [control log](xorg-shutdown-control.log). I did not find the cause.

A script runs the chain by hand for one code: a source device, the sender and the receiver with `--keyboard --mouse`, Xorg, and an XI2 client that prints raw button events. For `BTN_0`:

| Run | The XI2 client receives | UBSan reports |
| --- | --- | --- |
| base receiver | raw press and release -11, then 1 | 3 |
| patched receiver | raw press and release 1 | 0 |
| base receiver, source device without `BTN_MIDDLE` | raw press and release 1 | 0 |

In the third run, libinput enables middle button emulation, and its filter drops `BTN_0` itself with the message `Button mask too small for BTN_0`. This is why the repository test claims `BTN_MIDDLE` on the source device.

A second check follows the forwarded device through libinput alone, on the same host, for 13 codes. A source device claimed each code in turn, and the table shows what libinput reported for the forwarded device:

| Code | Value | Base receiver | Patched receiver |
| --- | --- | --- | --- |
| `KEY_VOLUMEUP` | 0x73 | keyboard key | keyboard key |
| `KEY_MICMUTE` | 0xf8 | keyboard key | keyboard key |
| `BTN_RIGHT` | 0x111 | pointer button | pointer button |
| `BTN_TASK` | 0x117 | pointer button | pointer button |
| `BTN_0` | 0x100 | pointer button | no event |
| `BTN_9` | 0x109 | pointer button | no event |
| (no name) | 0x10a | pointer button | no event |
| `BTN_TRIGGER` | 0x120 | no pointer capability | no event |
| `BTN_DEAD` | 0x12f | no pointer capability | no event |
| `BTN_SOUTH` | 0x130 | no pointer capability | no event |
| `BTN_GEAR_UP` | 0x151 | pointer button | no event |
| `BTN_DPAD_UP` | 0x220 | no pointer capability | no event |
| `BTN_TRIGGER_HAPPY1` | 0x2c0 | no pointer capability | no event |

Where the table says no pointer capability, udev 255 tagged the forwarded device as a keyboard only, so those codes produce no pointer event on this host even with the base receiver. On the dom0 run above, libinput did report `BTN_TRIGGER_HAPPY1` as a pointer button. I did not find out why the two runs differ.

## xf86-input-libinput: 35 of 35

The harness compiles the real `xf86libinput.c` and `draglock.c` with ASan and UBSan, including the check for implicit integer sign changes. Only the libinput getters and `xf86PostButtonEvent()` are replaced. Each of the 35 scenarios runs in its own process:

- 7 codes, which the log names, each with drag lock off, in meta mode and in button pairs mode: 21 scenarios.
- `draglock_filter_button()` called with 6 button numbers (-11, -1, 33, 70, 277 and 437) in both modes: 12 scenarios.
- 2 general checks: the mapping of every 16-bit event code, and that the regular mouse buttons keep their numbers.

| Variant | Scenarios that fail |
| --- | --- |
| base `master` | 30 of 35 |
| only the `btn_linux2xorg()` hunk | 20 of 35 |
| only the `draglock_filter_button()` hunk | 10 of 35 |
| both hunks | 0 of 35 |

For `BTN_0`, UBSan reports `implicit conversion from type 'unsigned int' of value 4294967285 (32-bit, unsigned) to type 'int' changed the value to -11`. For button 437 in meta mode, ASan reports a read 1,616 bytes past the 276-byte `struct draglock`. The in-tree meson tests `test-bezier` and `test-draglock` pass 2 of 2 before and after.

## xserver: 6 of 6

The test posts a button number through an input driver of the sanitizer Xorg 21.1.23, once as released and once with the one-line change. An XI2 client listens for raw button events, and a following button 3 serves as a marker that shows the server is still running.

| Button | Before the change | After the change |
| --- | --- | --- |
| -11 | delivered to the client, 3 UBSan reports | refused with a `BUG` message |
| -1 | delivered to the client, UBSan reports at the same places | refused with a `BUG` message |
| -1000 | ASan heap-buffer-overflow in `set_button_down()`, the server stops | refused with a `BUG` message |
| 0 | dropped | dropped |
| 256 | refused with a `BUG` message | refused with a `BUG` message |
| 1 | delivered | delivered |

Both builds print one unrelated UBSan report at start-up in `randr/rrcrtc.c`, before any button is posted.

The log shows only the first 14 lines of sanitizer output per scenario, so for -11 and -1 it lists two of the three UBSan reports, at `mi/mieq.c:374` and `Xi/exevents.c:953`. The third, at `Xi/exevents.c:986`, appears in the integration test and chain logs for -11.

## Receiver key codes and fuzzer

A standalone C harness builds the real `src/input-proxy-receiver.c` with ASan and UBSan and lets a remote device claim every code. Its output is in [`verify_input_proxy.log`](verify_input_proxy.log). The patched receiver forwards these codes:

| Options | Codes forwarded |
| --- | --- |
| `-k` | 591 |
| `-k -m` and `-m -k` | 599 |
| `-k -t` | 610 |
| `-m -k -t` | 615 |
| `-m` | 8 |
| `-t` | 19 |
| `-m -t` | 24 |

All 47 checks pass on the patched receiver, and all 47 pass on the base receiver against the base expectations. With the expectations swapped, 8 checks fail in each direction, as they should. Two libFuzzer builds of the receiver, the repository harness and a variant that parses the options in every run, ran 20,000 times each and exited 0.

## Caveats

- The patched receiver was not run against dom0's own Xorg. The Xorg runs were on an Ubuntu 24.04 host, with the server built from the 21.1.23 tag, never from `main`.
- The libinput patch was checked on the 1.5.0 tarball and the xserver patch on `main` only with `git apply --check`. No live Xorg ran with the patched driver, and the tablet tool and scroll button callers of `btn_linux2xorg()` were only read.
- Drag lock was not run end to end. The harness feeds the button numbers to the real code, and the dom0 run shows that libinput reports `BTN_TRIGGER_HAPPY1` as a pointer button there.
- The sanitizer builds report the out-of-bounds reads. They do not report the writes of `set_button_down()` before the start of the two bit arrays, because those stay inside one allocation, so I read them in the code.
- The DGA route is open. When a DGA client holds the pointer grab, `xf86PostButtonEventM()` calls `DGAStealButtonEvent()`, which queues a button number without the range check. I did not patch or run it, because the test servers had DGA off.
- `test_050` is skipped because it needs a VM, and `TC_01_InputProxyExclude` was not run. No `qubes.tests.extra` run took place in dom0, no distribution package was built, and no CI or openQA ran.
- A USB device attached to dom0 without `sys-usb` does not pass through the receiver, so only the X.Org fixes cover it. I did not test that path.

## Files

- [`patches/`](patches/) holds the two receiver patches listed above.
- [`upstream-xorg/`](upstream-xorg/) holds the two X.Org patches listed above.
- [`live-qubes-4.3.2.log`](live-qubes-4.3.2.log) is the log of the run on dom0.
- [`integration-test.log`](integration-test.log) is the `TC_00_InputProxy` run, base and patched.
- [`manual-chain.log`](manual-chain.log) is the hand-run chain with an XI2 client.
- [`e2e-chain.log`](e2e-chain.log) is the forwarded device seen by libinput.
- [`verify-libinput.log`](verify-libinput.log) is the harness of the libinput driver, with the two single-hunk variants.
- [`verify-xserver.log`](verify-xserver.log) is the test of the sanitizer Xorg.
- [`verify_input_proxy.log`](verify_input_proxy.log) is the key code check of the receiver.
- [`fuzzer.log`](fuzzer.log) is the two libFuzzer runs.
- [`apply-check.log`](apply-check.log) is the `git apply --check` of all patches.
- [`xorg-shutdown-single-tests.log`](xorg-shutdown-single-tests.log) and [`xorg-shutdown-control.log`](xorg-shutdown-control.log) are the runs that show the shutdown report with and without the input proxy.
- [`code-review.md`](code-review.md) is the review of the three trees.

<details><summary>Models used</summary>

| Step | Model |
| --- | --- |
| Analysis | Gemini 4 Neon (52 replies) |
| Verification | Gemini 4 Carbon (28 replies) |
| Code and tests | Claude Sonnet 5.5 (257 replies), Claude Sonnet 5.6 (1 reply, and 2 other attempts returned errors with no output) |
| Code review during the fix | GPT-6.3 Astra (54 replies across two rounds, plus 1 refused attempt on round 3), Gemini 4 Neon (4 review runs on round 3, after that refusal) |
| Code and tree review | Gemini 4 Neon (15 replies) |
| Prose draft | Claude Sonnet 5.5 (146 replies, plus 1 refused attempt that failed with an error and ran again on the same model), Claude Sonnet 5.6 (2 attempts returned HTTP 503 with no output) |
| Prose review | Gemini 4 Neon (23 replies reviewing the draft, 9 replies verifying the revision) |
| Prose revision after the review | Claude Sonnet 5.5 (22 replies), Claude Sonnet 5.6 (1 reply that read the review and made the plan, plus 2 attempts that returned HTTP 503 with no output) |

The counts are the assistant replies that completed without an error in each step's session transcript, tool-call turns included. A request that failed with an error is not counted.

</details>

Written with AI assistance: Claude Sonnet 5.5 and 5.6 wrote the code, Sonnet 5.5 this page, GPT-6.3 Astra reviewed the code, Gemini 4 Neon both, Gemini 4 Carbon verified the bug, with no manual check.
