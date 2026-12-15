# CTAP proxy 2.0.8: a qube that may use the key's PIN can also set or change it, and requests have no size limit

A qube can manage the security key's PIN as soon as it may use the PIN service of the CTAP proxy. It can set a PIN on a key that has none, and change a PIN it knows. It can also spend the PIN retries, three each time the key is plugged in. The service is `ctap.ClientPin`. In the USB qube, the four services of the proxy also read a request of any size into memory, and they end with an error on an empty request. Both passes of the audit showed the PIN part and the empty request on Qubes OS 4.3.2 with `qubes-ctap` 2.0.8 and a software key, on 14 December 2026. They measured the request size on the info service only.

Neither is a Qubes OS security issue, and the [audit](../../docs/audits/exp-u44-2026-12-14.md) rates both low.

- The PIN part is the known [QubesOS/qubes-issues#11131](https://github.com/QubesOS/qubes-issues/issues/11131), which the project lead opened in September 2026 with priority minor. A maintainer [removed the `security` label](https://github.com/QubesOS/qubes-issues/issues/11131#issuecomment-5746223792) there, because it "applies only to the security of Qubes OS, whereas this is only about the security of external hardware keys". [QubesOS/qubes-app-u2f#44](https://github.com/QubesOS/qubes-app-u2f/pull/44) proposes a way to deny the two PIN management commands by policy. By default Qubes OS 4.3.2 denies the service to every qube.
- The request part is denial of service only, by a qube that the policy already allows. The project doesn't count that as a security issue. Its [XSA tracker](https://www.qubes-os.org/security/xsa/) says so for Xen advisories: "we do not classify mere denial-of-service (DoS) attacks as affecting the security of Qubes OS".

The first pass rated the two together as medium. The second pass lowered that for the reasons above. It also narrowed one claim: changing the PIN needs the current PIN.

## The PIN commands

Both client qubes may call `ctap.ClientPin` on the USB qube. The key starts without a PIN.

| Step | First pass | Second pass |
|---|---|---|
| `work-a` sets a PIN | status `0x0`, the key then reports `clientPin: True` | same |
| `work-b` registers a CTAP2 credential without the PIN | `0x36`, PIN required | `0x36` |
| `work-a` changes the PIN and gives the current one | `0x0` | `0x0` |
| `work-a` changes the PIN and gives a wrong current PIN | not run | `0x31`, PIN invalid |
| `work-a` asks for a PIN token with wrong PINs: three, then three, then two, with the key plugged in again in between | retries 8 down to 0, last status `0x32`, PIN blocked | same |
| The correct PIN after that | `0x32` | `0x32` |

From the second pass:

```text
F01_GETINFO rc=0 status=0x0 options={'rk': True, 'up': True, 'clientPin': False}
F01_SET_PIN rc=0 st=0x0 body={} err=''
F01_GETINFO rc=0 status=0x0 options={'rk': True, 'up': True, 'clientPin': True}
F01_VICTIM_MC_NOPIN rc=0 status=0x36
--- 1b. changePIN WITHOUT knowing current PIN vs WITH knowing current PIN ---
F01_CHANGE_PIN cur='000000' new='556677' rc=0 st=0x31 body={}
F01_CHANGE_PIN cur='112233' new='445566' rc=0 st=0x0 body={}
```

Logs: [first pass, test 4](logs/first-pass/test4_clientpin_and_modinfo.log), [second pass](logs/second-pass/03_finding01_live.log).

What this means, and where it stops:

- A key that gets its PIN from a qube asks for a PIN the user doesn't know. A key whose retries are used up refuses every PIN. The CTAP specification leaves one way out of both, a [reset of the key](https://fidoalliance.org/specs/fido-v2.1-ps-20210615/fido-client-to-authenticator-protocol-v2.1-ps-20210615.html#authenticatorReset), which invalidates the credentials on it. The test ran no reset.
- Setting a PIN works only on a key without one. The specification makes a key refuse the command when it has a PIN (["Setting a New PIN"](https://fidoalliance.org/specs/fido-v2.1-ps-20210615/fido-client-to-authenticator-protocol-v2.1-ps-20210615.html#settingNewPin)). The test did not try that case.
- Changing the PIN needs the current PIN. A qube into which the user types the PIN knows it.
- Wrong PINs can't be stopped for a qube that may give the PIN. The issue says so, and the project lead calls this part "not really avoidable" there. After three wrong PINs in a row the key answers `0x34` until it is plugged in again, so a qube alone gets the key from eight retries to five. The [specification](https://fidoalliance.org/specs/fido-v2.1-ps-20210615/fido-client-to-authenticator-protocol-v2.1-ps-20210615.html#changingExistingPin) gives the reason: "malware running on the platform should not be able to block the device without user interaction". Reaching zero took two replugs. The test stood in for them with a signal to the software key.
- The software key approves every request by itself. So the runs don't show what a hardware key asks of the user. The steps that the specification lists for setting and changing a PIN contain no user presence check.

## Request size and empty requests

| Request | First pass | Second pass |
|---|---|---|
| 64 MiB to `ctap.GetInfo` | read in full, answer `6a80` after 2.40 s, peak memory of the service process 363,116 kB | read in full, `6a80` after 2.08 s, 363,108 kB |
| An empty request to each of the four services | exit status 1, no answer | same |

```text
F01_STREAM64 sent_mb=64 broken=False rc=0 out=6a80 dt=2.08s
MAX_VMHWM_KB=363108
MAX_VMRSS_KB=320356
```

363,108 kB is about 355 MiB. The figure is the peak resident memory of the service process (`VmHWM` of `qctap-get-info`), sampled while the request ran. The last sample is back at 35,612 kB, so the memory is released when the request ends. The test machine is bare metal with KSM off, so page merging did not lower the figure.

Both passes measured only the `ctap.GetInfo` service. The source shows the same unlimited read in all four: each calls `sys.stdin.buffer.read()` once ([PIN](https://github.com/QubesOS/qubes-app-u2f/blob/c3e581b080c4315a3d311bdc4d5ac873cfcfa796/qubesctap/sys_usb/qctap_client_pin.py#L36-L37), [info](https://github.com/QubesOS/qubes-app-u2f/blob/c3e581b080c4315a3d311bdc4d5ac873cfcfa796/qubesctap/sys_usb/qctap_get_info.py#L36-L37), [register](https://github.com/QubesOS/qubes-app-u2f/blob/c3e581b080c4315a3d311bdc4d5ac873cfcfa796/qubesctap/sys_usb/qctap_make_credential.py#L38-L40), [sign](https://github.com/QubesOS/qubes-app-u2f/blob/c3e581b080c4315a3d311bdc4d5ac873cfcfa796/qubesctap/sys_usb/qctap_get_assertion.py#L45-L48)). The parser then takes the first byte of the request without checking that there is one ([`protocol.py`, line 168](https://github.com/QubesOS/qubes-app-u2f/blob/c3e581b080c4315a3d311bdc4d5ac873cfcfa796/qubesctap/protocol.py#L168)). The logs show the exit status of the empty request, not its traceback.

Not shown: an out-of-memory condition in the USB qube, several requests at once, and how much memory the USB qube had in the test.

Logs: [first pass, 64 MiB](logs/first-pass/test5c_rss_real64.log), [first pass, empty requests](logs/first-pass/test5_malformed_oversized_twotokens.log), [second pass](logs/second-pass/03_finding01_live.log).

## Am I affected, and what to do

In dom0, list every policy line that names the service:

```sh
grep -rn 'ctap.ClientPin' /etc/qubes/policy.d/
```

Qubes OS 4.3.2 writes no such line. Global Config 4.3.26 doesn't add one when the proxy is enabled for a qube ([details](../QubesOS__qubes-desktop-linux-manager__global-config-ctap-policy/README.md)). If a line allows a qube, that qube can do what this page shows.

The same question, asked from a client qube, with the name of your USB qube in place of `USB_QUBE`:

```sh
qrexec-client-vm USB_QUBE ctap.ClientPin </dev/null; echo $?
```

`Request refused` and `126` mean that the policy denies the call. `1` means that it is allowed: the service got the empty request and ended with the error described above. With an `ask` rule, dom0 shows a confirmation prompt first. The refusal is on line 42 of the [first-pass access log](../QubesOS__qubes-app-u2f__access-control-and-key-handle-scoping/logs/first-pass/test123_allowed_denied_scoping.log) and on line 24 of the [second-pass access log](../QubesOS__qubes-app-u2f__access-control-and-key-handle-scoping/logs/second-pass/02_clean_and_scoping.log). The `1` is on lines 62 to 65 of the [second-pass log](logs/second-pass/03_finding01_live.log) of this folder, and on lines 7 to 10 of the [first-pass log of the empty requests](logs/first-pass/test5_malformed_oversized_twotokens.log).

What to do: allow `ctap.ClientPin` only for qubes that you would also let manage the key's PIN. This has a cost. Without the rule, the qube can't give the PIN through the proxy. In the test, a key with a PIN refused a CTAP2 registration that came without the PIN (`0x36`). If `ctap.GetInfo` is allowed and `ctap.ClientPin` is not, a client may still offer the PIN and then fail, because of a [bug in the client proxy](../QubesOS__qubes-app-u2f__proxy-and-parser-errors/README.md).

Version 2.0.8 can't take rules for single PIN commands, because the client sends the call without an argument. They need [QubesOS/qubes-app-u2f#44][pr44]. Global Config on `main` lists such rules as errors when their source is `@anyvm` and they are in the policy file of its U2F tab ([details](../QubesOS__qubes-desktop-linux-manager__global-config-ctap-policy/README.md)).

One more measure follows from the specification and was not tested here: set a PIN on the key yourself before a qube may use it. A qube then can't set one.

## A change that was tested and not sent upstream

The first pass wrote a change and built it into a test package, `qubes-ctap-2.0.8-2.patched1.fc44`. With it the USB qube refuses `setPIN`, `changePIN` and unknown PIN subcommands before it opens a key. It reads at most 7610 bytes of a request, and it answers an empty request with an error status. The change is [`patch-tested/clientpin-subcommands-and-request-size.diff`](patch-tested/clientpin-subcommands-and-request-size.diff), on qubes-app-u2f `c3e581b`.

| Check | Official 2.0.8-1, before and again after | Test package |
|---|---|---|
| `setPIN` on a key without a PIN | `0x0` both times | `0x1`, invalid command |
| `changePIN` with the current PIN | `0x0` both times | `0x1` |
| Empty request to the info, PIN and register services | exit 1 and no answer, both times | exit 0, answer `6a80` |
| 64 MiB to the info service | read in full, peak 363,116 kB; not run again after | pipe closed after 1 MiB, peak 36,348 kB |

With the test package these still worked:

- the info request and the retry counter,
- a PIN token for the right PIN,
- a WebAuthn registration and sign-in with PIN, which the `Fido2Server` class of python-fido2 verified,
- a U2F registration and sign-in,
- the refusal of one client qube that asks for the credential of the other.

Logs: [before and after](logs/first-pass/three_arm_and_webauthn.log), [64 MiB after](logs/first-pass/three_arm_part2_webauthn_and_f2.log), [normal use after, and the official package again](logs/first-pass/three_arm_part2c_and_f2.log).

Limits of this change:

- It answers an oversized CTAP2 request with the two-byte U2F status `6a80`, where a CTAP2 client expects one byte. The official package answers a request it can't parse the same way. [Advisory 50](../../advisories/02-outside-threat-model-worth-fixing/50-LOW-linux-utils-utf8-unpacker-qrexec-u2f-split-gpg2-and-rpm-oxide.md) has a patch for that.
- It can't be applied together with the change of the [proxy and parser proof](../QubesOS__qubes-app-u2f__proxy-and-parser-errors/README.md). Both add the same check for an empty request at the same place ([patch-apply-check.txt](logs/patch-apply-check.txt)). The second pass found the same with the patch files of the first pass ([06_patch_apply_check.log](logs/second-pass/06_patch_apply_check.log)).
- Wrong PINs still use up the retries.
- It refuses the two commands for every caller. [QubesOS/qubes-app-u2f#44][pr44] goes another way: the client names the PIN command in the qrexec argument, and the policy decides. The two don't combine.

The 18 unit tests of the change pass, and the test suite of the repository passes with them (91 tests). The run of those tests on the unchanged tree stopped at an import error, because the test file imports a function that the change adds ([pytest_before_after.log](logs/first-pass/pytest_before_after.log)). So the unit tests give no before-result. The live run on the official package, in the table above, is the before-result.

Nobody at the project has reviewed this change. It was written for the test.

## Upstream state and earlier pages of this tracker

On 14 December 2026:

- [QubesOS/qubes-issues#11131][i11131] was open, with type Feature, priority minor and no assignee. [QubesOS/qubes-app-u2f#44][pr44] was open. A maintainer approved it on 1 December 2026.
- The audit read the titles of the 41 issues with the label `C: CTAP/U2F proxy` and of the 29 pull requests of the repository. None of them names the request size or the empty request. The five open pull requests don't touch the read or the first-byte check.
- The request part stays in this tracker. It was found by code analysis, the audit found no user report of it, and the project lead [asked](https://www.mail-archive.com/qubes-devel@googlegroups.com/msg06016.html) that user-reported problems come first.

This tracker described both parts before, without a live run:

- [Advisory 25](../../advisories/02-outside-threat-model-worth-fixing/25-LOW-qvm-template-u2f-and-defense-in-depth.md) has the PIN commands from source review and unit tests, and a [patch](../../patches/verified/core-python/h07-qubes-app-u2f-ctap-main.patch) that refuses them in the request parser. It calls them medium in a narrow context and says that a qube can change the PIN. The runs here show the precondition, and the answer of the maintainers on the issue makes it low.
- The [page on components of past bulletins](../../audit/tcb/historical-qsb-gap-components.md) has both parts from the source, as its finding 04.
- The [first review notes](../../audit/phase2/usb-u2f.md) have the empty request, as F4.

## Setup

The setup is the same as in the [access control proof](../QubesOS__qubes-app-u2f__access-control-and-key-handle-scoping/README.md): bare-metal Qubes OS 4.3.2 with Xen 4.19.6, and Fedora 44 qubes with `qubes-ctap-2.0.8-1.fc44` and `python3-fido2-2.2.1-1.fc44`. KSM was off, and the key was software, in the USB qube. The first pass swapped the package in the test qubes and put the official one back at the end. The `rpm` output of each swap is in the logs. The second pass used fresh qubes with the official package only.

## How to reproduce

Set up the four qubes as in the access control proof, with the PIN and info services allowed for both client qubes. The scripts are in [its `scripts/` folder](../QubesOS__qubes-app-u2f__access-control-and-key-handle-scoping/scripts/).

In the USB qube, as root, start a key without a PIN:

```sh
python3 swtoken.py --log /tmp/swtoken-pin.jsonl
```

In `work-a`, set a PIN. Expected: the key reports no PIN, the command returns status 0, and the key then reports a PIN (`clientPin: True`).

```sh
python3 t4_clientpin.py get_info
python3 t4_clientpin.py set_pin 2 999999
python3 t4_clientpin.py get_info
```

In `work-b`, register without the PIN. Expected: `status=0x36`.

```sh
python3 t4_clientpin.py victim_register_no_pin
```

In `work-a`, change the PIN, first with a wrong current PIN and then with the right one. Expected: `status=0x31` for the first command and `status=0x0` for the second.

```sh
python3 t4_clientpin.py change_pin 2 000000 888888
python3 t4_clientpin.py change_pin 2 999999 888888
```

In `work-a`, give wrong PINs. After each of the first two commands, send `SIGHUP` to the software key, which stands for a replug. Expected: the retries count down to 0, and the last status is `0x32`.

```sh
python3 t4_clientpin.py wrong_pins 3
python3 t4_clientpin.py wrong_pins 3
python3 t4_clientpin.py wrong_pins 2
```

For the request size, start the sampler in the USB qube:

```sh
python3 rss_probe.py /tmp/rss.txt 8 &
```

Then send the request from `work-a`. Expected: the whole request is sent, and the peak in `/tmp/rss.txt` (`MAX_VMHWM_KB`) is near 363000.

```sh
python3 stream64.py 64
```

For the empty request, in `work-a`. Expected: `rc=1` three times.

```sh
python3 arm_checks.py empty_check ARM1
```

Neither pass kept the dom0 script that ran these steps. The second pass used its own client scripts, which were not kept. Its log lines name each step.

## Not tested

- A hardware key, and a browser.
- [QubesOS/qubes-app-u2f#44][pr44] itself. It was not installed.
- Debian and Whonix templates.

## Names in the logs

As in the access control proof: role names for the qubes, `<lab-host>` for the host, `Test` in key labels. Three more strings were changed here, because each carried an internal name:

- The policy file that denied the PIN service in one check is `28-test-nopin.policy`.
- The two test packages have `patched1` and `patched2` in their release tags.
- In the second-pass patch check the host is `<lab-kvm-host>`, and two paths are cut down to `first-pass/...`.

The two lines of the trailer check in that log end in `<co-author line removed>`. They quoted a tool co-author line from the commit messages of the first pass. The diffs published here are the patches without their commit messages.

## Files

- `logs/first-pass/test4_clientpin_and_modinfo.log`: the PIN steps, and the GetInfo check of the proxy and parser proof (section 4e).
- `logs/first-pass/test5_malformed_oversized_twotokens.log`: empty and malformed requests. Its last section is a memory sampler that failed to start.
- `logs/first-pass/test5c_rss_real64.log`: the 64 MiB measurement.
- `logs/first-pass/three_arm_and_webauthn.log`: the official package, then the test package. It ends where the memory sampler failed.
- `logs/first-pass/three_arm_part2_webauthn_and_f2.log`: the 64 MiB request with the test package. It ends where a helper of the normal-use test failed.
- `logs/first-pass/three_arm_part2c_and_f2.log`: normal use with the test package, the official package again, and the after-run of the proxy and parser proof.
- `logs/first-pass/pytest_before_after.log`: the unit tests.
- `logs/second-pass/03_finding01_live.log`: the second pass.
- `logs/second-pass/06_patch_apply_check.log`: the second pass's check of the patch files.
- `logs/patch-apply-check.txt`: the check of the two published diffs, made for this page.
- `patch-tested/clientpin-subcommands-and-request-size.diff`: the tested change.

[i11131]: https://github.com/QubesOS/qubes-issues/issues/11131
[pr44]: https://github.com/QubesOS/qubes-app-u2f/pull/44

Models used: finding by Claude Opus 5.5, verification by Gemini 4 Neon, tested patch by Claude Opus 5.5, checks by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5.

Written with AI assistance.
