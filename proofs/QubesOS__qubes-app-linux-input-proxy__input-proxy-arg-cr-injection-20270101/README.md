# input-proxy-arg: a carriage return in a USB serial number spoofs the physical port

A malicious USB keyboard, mouse or tablet controls its serial number, so it can put a carriage return in it and make dom0 see it on a different physical port. With per-port allow rules, the keystrokes reach dom0 without a prompt. This page holds the proof: the fix, the test, the live run on Qubes OS 4.3.2 and the limits of what was tested.

Issue: QubesOS/qubes-issues#QUBES_ISSUE_NUM. Fix: QubesOS/qubes-app-linux-input-proxy, commit "Allow only safe characters in qrexec argument". Rating: `[sec:mid]`.

## Security grounds

| Question | Answer |
|---|---|
| Attacker | Someone with a malicious USB keyboard, mouse or tablet and physical access to an untrusted port. `sys-usb` is not compromised. |
| What they control | The USB serial number string (`iSerialNumber`, shown as `UNIQ=` in the `uevent` file). |
| Boundary | The per-port `qubes.InputKeyboard`, `qubes.InputMouse` and `qubes.InputTablet` policy in dom0, and the port shown in the dom0 confirmation prompt. |
| Precondition | Per-port allow rules (QubesOS/qubes-issues#3604) give silent keystroke injection into dom0. Systems that use `ask` get port spoofing in the prompt. A blanket `deny` stays denied. |
| Shown | On Qubes OS 4.3.2 with an emulated USB keyboard: a spoofed keyboard on a denied port was allowed before the fix and denied after it. |

## Cause

The kernel copies the USB serial number into the `UNIQ=` line of the `uevent` file without escaping. In `qubes-rpc/input-proxy-arg`, `grep` splits lines only at a newline, so a carriage return survives into the environment file. systemd also ends an `EnvironmentFile=` line at a carriage return. A serial such as `s1\rQREXEC_ARG=+usb-...` therefore adds a second `QREXEC_ARG=` assignment that replaces the real argument, including the physical port. With `\rTARGET_DOMAIN=sys-gui` the target domain changes, and an empty `\rQREXEC_ARG=` removes the argument.

## Fix

The fix replaces every character outside `[A-Za-z0-9_.-]` in the port, product and serial with `_`. The helper sets `LC_ALL=C` so the ranges are ASCII. The new rule covers the old `:` replacement, so ordinary arguments stay the same. After the fix, a literal `+` or a non-ASCII character in a serial becomes `_`, so a policy rule that matches such a serial needs updating. The test is in its own commit.

| Commit | SHA (unsigned, before OpenPGP signing) | Tree |
|---|---|---|
| Base | `7d6ceb87f1b25bdff97811a91fc508f9fe783544` | `2d54dac9b66637e1c4c1c242e79f06bc391e4b9b` |
| Fix: Allow only safe characters in qrexec argument | `354c9110cb70b871bcab9bfd8f0473f5b1a799e7` | `8155ab8ae8bdc322d6ddbe694342a35bebc90b11` (`8155ab8ae8bd`) |
| Test: tests: check input-proxy-arg output as systemd reads it | `0e7f1e3cebdf4bb56cccb00ce16caa26c0388be9` | `98170008e60021b3950594473c1d1fa8855cd377` (`98170008e600`) |

The signed commits get new SHAs. The trees stay the same, so compare trees.

## Live run on Qubes OS 4.3.2

Packages in the run:

| Package | Version |
|---|---|
| `qubes-input-proxy-sender` | `1.0.46-1.fc44` |
| `qubes-input-proxy-receiver` | `1.0.47-1.fc41` |
| `qubes-core-qrexec-dom0` | `4.3.15-1.fc41` |
| `qubes-core-dom0` | `4.3.53-1.fc41` |
| `systemd` | `259.8-1.fc44` |

The log records `dom0_ksm=0` and `outer_host_ksm=0`, so page merging was off in dom0 and on the outer host. The package check `rpm -V` was clean at three points: before the fixed helper went in, after the stock helper came back, and at the end. The log shows each result as a `CLEAN` line. The stock helper has sha256 `518cccb79ac9e36ccc53e328d2575b700df9cdb446789cd86d7fd391f67cd446` and the fixed one `c4957f605a064eddf0807413920bb6c7db2e3038f9e21eeaaae9813323b5bc03`.

A guest qube has a keyboard emulated through `/dev/uhid` on port `-2`, which the test policy denies. Its serial number is `s1`, a carriage return, and then a fake argument that names the allowed port `-1`. The fake argument is `QREXEC_ARG=+usb-0000_00_14.0-1+3-46a-c077-111+GOOD`.

| Phase | Device | Result in dom0 |
|---|---|---|
| 1A Before (stock helper) | Spoofed keyboard on denied port `-2` | Allowed. The policy sees port `-1` and dom0 receives the key events. |
| 2A After (fixed helper) | Same spoofed keyboard | Denied. No input device is created in dom0 and the sender service fails. |
| 2B Regression (fixed helper) | Legitimate keyboard on allowed port `-1`, serial `GOOD` | Allowed, key events arrive. |
| 3A Reversal (stock helper restored) | Same spoofed keyboard | Allowed again, so the bypass returns. |

Decisive lines from `live-qubes-4.3.2-uhid.log`:

```
1A Before:
GUEST_UEVENT_PHYS: PHYS="usb-0000:00:14.0-2/input0"
DOM0_RECEIVED_EV_KEY=[(194, 1), (194, 0)]
Jan 01 19:14:48 dom0 qrexec-policy-daemon[4982]: qrexec: qubes.InputKeyboard+usb-0000_00_14.0-1+3-46a-c077-111+GOOD: untrusted -> dom0: allowed to dom0

2A After:
DOM0_UINPUT_DEVICE=NONE
GUEST_SVC_ACTIVE=failed
Jan 01 19:14:59 dom0 qrexec-policy-daemon[4982]: qrexec: qubes.InputKeyboard+usb-0000_00_14.0-2+3-dead-beef-111+s1_QREXEC_ARG__usb-0000_00_14.0-1_3-46a-c077-111_GOOD: untrusted -> dom0: denied [...]

2B Regression:
DOM0_RECEIVED_EV_KEY=[(194, 1), (194, 0)]
Jan 01 19:15:08 dom0 qrexec-policy-daemon[4982]: qrexec: qubes.InputKeyboard+usb-0000_00_14.0-1+3-46a-c077-111+GOOD: untrusted -> dom0: allowed to dom0

3A Reversal:
GUEST_RPM_V_RESTORED=CLEAN
DOM0_RECEIVED_EV_KEY=[(194, 0), (194, 1)]
Jan 01 19:15:19 dom0 qrexec-policy-daemon[4982]: qrexec: qubes.InputKeyboard+usb-0000_00_14.0-1+3-46a-c077-111+GOOD: untrusted -> dom0: allowed to dom0
```

The log line in 2A is cut before the test policy file name.

## Unit test with systemd

The test `tests/test-input-proxy-arg.sh` runs the helper on a fake sysfs device. It expands the output with `systemd-run`, the way the sender units do. The test needs root, `unshare` and a running systemd.

| Run | Ordinary cases | Carriage return cases | Exit |
|---|---|---|---|
| Base commit | 3 of 3 pass | 0 of 3 pass | 1 |
| Last commit | 3 of 3 pass | 3 of 3 pass | 0 |

On the base commit, the carriage return replaced the port and product, cleared the argument, or changed the target domain:

```
FAIL cr-qrexec-arg:
  expected: qubes.InputKeyboard+usb-0000_00_14.0-2+3-dead-beef-111+s1_QREXEC_ARG__usb-1-1_3-46a-c077-111_GOOD /dev/input/event99 dom0
  got:      qubes.InputKeyboard+usb-1-1+3-46a-c077-111+GOOD /dev/input/event99 dom0
FAIL cr-empty-qrexec-arg:
  expected: qubes.InputKeyboard+usb-0000_00_14.0-2+3-dead-beef-111+s1_QREXEC_ARG_ /dev/input/event99 dom0
  got:      qubes.InputKeyboard /dev/input/event99 dom0
FAIL cr-target-domain:
  expected: qubes.InputKeyboard+usb-0000_00_14.0-2+3-dead-beef-111+s1_TARGET_DOMAIN_sys-gui /dev/input/event99 dom0
  got:      qubes.InputKeyboard+usb-0000_00_14.0-2+3-dead-beef-111+s1 /dev/input/event99 sys-gui
rc=1
```

On the last commit all six cases pass (`rc=0`). Both `bash -n` and `shellcheck` are clean on the helper and the test. The command `git diff --check` is clean across both commits.

## Limits of this proof

- The live run emulated the keyboard through `/dev/uhid`. No physical USB device was plugged in.
- The existing `qubesinputproxy/tests.py` suite did not run, because it needs a Qubes test dom0. The change does not touch C code.
- The silent dom0 keystroke injection was shown live. The prompt port spoofing (`ask` policy) follows from the same argument and was not shown on a live prompt.
- The live run used a per-port test policy. A system with the default blanket `deny` stays denied both before and after the fix.
- A literal `+` or non-ASCII character in a serial now becomes `_`, so exact policy matches on such serials change.

## Files

- [`0001-Allow-only-safe-characters-in-qrexec-argument.patch`](0001-Allow-only-safe-characters-in-qrexec-argument.patch): the fix
- [`0002-tests-check-input-proxy-arg-output-as-systemd-reads-.patch`](0002-tests-check-input-proxy-arg-output-as-systemd-reads-.patch): the test
- [`live-qubes-4.3.2-uhid.log`](live-qubes-4.3.2-uhid.log): the full live run
- [`code-review.md`](code-review.md): the code review record, rounds 1 and 2

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Initial bug hunt | Gemini 4 Neon and Gemini 4 Carbon |
| Adversarial verification | Gemini 4 Carbon |
| Priority judge | GPT-6.3 Astra |
| Fix and test, rounds 1 and 2 | Claude Sonnet 5.5 |
| Code review, rounds 1 and 2 | GPT-6.3 Astra |
| Live `/dev/uhid` harness | Gemini 4 Neon |
| Issue, PR and proof page text | Claude Sonnet 5.5 |
| Text review | Gemini 4 Neon |

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote the code and text, GPT-6.3 Astra reviewed the code, and Gemini 4 Neon (with Carbon on bug verification) reviewed the text, with no hand check.
