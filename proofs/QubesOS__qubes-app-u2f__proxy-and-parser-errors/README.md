# CTAP proxy 2.0.8: four error-handling bugs in the client proxy and the request parser

Four small bugs in the CTAP proxy 2.0.8 break requests from a qube that may use the key. The client gets no answer, the proxy refuses a valid request, or the info answer lists PIN support that the qube may not use. None of the four lets a qube reach a key or a credential it should not reach, and the [audit](../../docs/audits/exp-u44-2026-12-14.md) rates them low. All four were reproduced on Qubes OS 4.3.2 with the official package, in two passes on 14 December 2026.

| # | What goes wrong | Where |
|---|---|---|
| 1 | The PIN service is denied for a qube, and the proxy is meant to hide PIN support from clients in that qube. It doesn't: the info answer still lists the PIN protocols. If the key lists none, the info request gets no answer at all. | client proxy |
| 2 | A CTAP2 request that the proxy can't parse gets no answer. The client waits until its own timeout. | client proxy |
| 3 | A U2F registration with `P1` set to `0x00`, the value that the U2F specification gives, is refused with status `6A80`. | request parser |
| 4 | A sign request whose allow list has a malformed entry ends the service in the USB qube with a Python error and no answer. The key is not reached. | request parser, USB qube |

Three of these four bugs already had a patch in this tracker, from source review and unit tests. Only the refused U2F registration is new. This proof adds the run on a live system for the other three. No open upstream pull request changes the four places. [#42][pr42] and [#43][pr43] remove one trigger of case 2.

Case 1 needs a policy that allows `ctap.GetInfo` and denies `ctap.ClientPin` for the qube. Global Config 4.3.26 writes a rule for neither service, so on Qubes OS 4.3.2 that is a setup the user made by hand.

## Observed on the official package

| Check | Result |
|---|---|
| 1. Info request, PIN service denied, key lists PIN protocols | The list is still in the answer. |
| 1. The same with a key that lists none | No answer, and `KeyError: 6` in the proxy log. |
| 2. CTAP2 command `0x07` sent to the HID device of the proxy | No answer, and a `CtapError` in the proxy log. Second pass only. |
| 2. A register request without `rp.name` | No answer. First pass only. |
| 3. A U2F registration by python-fido2, which sends `P1=0x00` | Refused with status `6A80`. The same request with `P1=0x03` works. |
| 4. An allow list with an entry without ID, or with a number as ID | Exit 1 and no answer. The key is not reached. |

Both passes got these results, except where the table says otherwise. For case 1 the logs print the list as `key_0x06= [2, 1]` and `val_0x06=[2, 1]`. For case 4 the second pass counted the operations of the key: 1 before and 1 after.

The ends of the three tracebacks in the proxy log of the second pass, for cases 3, 1 and 2:

```text
ValueError: 0 is not a valid U2F_AUTH
2026-12-14 12:14:07,675 ctap.request APDU parsing error: 27264
2026-12-14 12:14:07,675 ctap.request return InvalidRequest(WRONG_DATA)
```

```text
  File "/usr/lib/python3.14/site-packages/qubesctap/client/qctap_proxy.py", line 143, in _modify_info
    del resp_dict[0x06]
        ~~~~~~~~~^^^^^^
KeyError: 6
```

```text
  File "/usr/lib/python3.14/site-packages/qubesctap/protocol.py", line 230, in raise_error
    raise err
fido2.ctap.CtapError: CTAP error: 0x6A80 - UNKNOWN
```

For case 4 the journal of the USB qube has `TypeError: object supporting the buffer API required` for the entry with a number as ID. The `KeyError` for the entry without an ID is in the unit-test log, not in a journal excerpt.

Logs:

- second pass: [all four cases](logs/second-pass/04_finding02_live.log).
- first pass: [normal use, lines 14 to 22](../QubesOS__qubes-app-u2f__access-control-and-key-handle-scoping/logs/first-pass/test123_allowed_denied_scoping.log), [info request, section 4e](../QubesOS__qubes-app-u2f__clientpin-and-request-size/logs/first-pass/test4_clientpin_and_modinfo.log) and [allow list, section 5b](../QubesOS__qubes-app-u2f__clientpin-and-request-size/logs/first-pass/test5_malformed_oversized_twotokens.log).

## Causes, read from the source

Read in [qubes-app-u2f at `c3e581b`](https://github.com/QubesOS/qubes-app-u2f/tree/c3e581b080c4315a3d311bdc4d5ac873cfcfa796).

1. The proxy [removes the PIN protocol list](https://github.com/QubesOS/qubes-app-u2f/blob/c3e581b080c4315a3d311bdc4d5ac873cfcfa796/qubesctap/client/qctap_proxy.py#L132-L147) from the parsed answer. But the response wrapper [sends the cached original bytes](https://github.com/QubesOS/qubes-app-u2f/blob/c3e581b080c4315a3d311bdc4d5ac873cfcfa796/qubesctap/protocol.py#L381-L382), so the client gets the list anyway. The removal uses `del`, which fails when the key sent no list.
2. The HID emulation [catches the U2F error type only](https://github.com/QubesOS/qubes-app-u2f/blob/c3e581b080c4315a3d311bdc4d5ac873cfcfa796/qubesctap/client/hidemu.py#L305-L322). A CTAP2 error leaves the handler as an exception, and the handler writes no answer.
3. The register parser [accepts for the P1 byte only the three values of a sign request](https://github.com/QubesOS/qubes-app-u2f/blob/c3e581b080c4315a3d311bdc4d5ac873cfcfa796/qubesctap/ctap1.py#L281-L285). The [U2F specification](https://fidoalliance.org/specs/fido-u2f-v1.2-ps-20170411/fido-u2f-raw-message-formats-v1.2-ps-20170411.html) lists `0x00` for a registration. A comment in the code says that Chromium sends a value there.
4. The parser hashes the allow list [outside the block that catches parse errors](https://github.com/QubesOS/qubes-app-u2f/blob/c3e581b080c4315a3d311bdc4d5ac873cfcfa796/qubesctap/protocol.py#L205-L206).

## A change that was tested and not sent upstream

The first pass wrote one change for all four and built it into a test package, `qubes-ctap-2.0.8-2.patched2.fc44`. The change is [`patch-tested/proxy-and-parser-errors.diff`](patch-tested/proxy-and-parser-errors.diff), on `c3e581b`.

| Check | Official 2.0.8-1 | Test package |
|---|---|---|
| 1. Info request, key lists PIN protocols | list in the answer | list gone |
| 1. Info request, key lists none | no answer | answered, status `0x0` |
| 2. CTAP2 command `0x07` | no answer | CTAP2 error `01` |
| 3. U2F registration with `P1=0x00` | `6A80` | registered |
| 4. Malformed allow list | exit 1, no answer | exit 0, answer `01` |

In case 1 the PIN service is denied for the qube. In case 2 the answer of the test package has the CBOR command byte, `rcmd=0x90` in the log.

The five unit tests of the change fail on the unchanged tree and pass with it, and the test suite of the repository passes with them (78 tests).

Logs: [after-run](../QubesOS__qubes-app-u2f__clientpin-and-request-size/logs/first-pass/three_arm_part2c_and_f2.log), from the line `FINDING 02 LIVE VERIFICATION` on, and [unit tests](../QubesOS__qubes-app-u2f__clientpin-and-request-size/logs/first-pass/pytest_before_after.log).

Limits of this change and of its test:

- The official package was put back after the run, and the checks were not repeated on it.
- For case 1 the tracker has a more careful patch. It also handles an info answer that is an error, which this change does not (found by the second pass in the source, not run).
- It can't be applied together with the change of the [PIN and request size proof](../QubesOS__qubes-app-u2f__clientpin-and-request-size/README.md), because both add the same check for an empty request.
- Nobody at the project has reviewed it. It was written for the test.

## Earlier patches in this tracker

| Bug | Earlier patch | Described in |
|---|---|---|
| 1 | [`h07-qubes-app-u2f-ctap-main.patch`][r1] | [advisory 25][r2] |
| 2 and 4 | [`s6 qubes-app-u2f-main.patch`][r3] | [advisory 41][r4] |
| 3 | none | new in this audit |

The first pass reported all four as new. The second pass corrected that.

## Upstream state

On 14 December 2026 the repository had five open pull requests, [#40](https://github.com/QubesOS/qubes-app-u2f/pull/40), [#42][pr42], [#43][pr43], [#44](https://github.com/QubesOS/qubes-app-u2f/pull/44) and [#45](https://github.com/QubesOS/qubes-app-u2f/pull/45). The audit read their diffs. None changes the four places above. [#42][pr42] and [#43][pr43] make the register request without `rp.name` parse, which removes that one trigger of case 2. The failure of that register request is reported in [QubesOS/qubes-issues#11162](https://github.com/QubesOS/qubes-issues/issues/11162).

These bugs stay in this tracker. They were found by code analysis, and the project lead [asked](https://www.mail-archive.com/qubes-devel@googlegroups.com/msg06016.html) that user-reported problems come first.

## Setup

As in the [access control proof](../QubesOS__qubes-app-u2f__access-control-and-key-handle-scoping/README.md): bare-metal Qubes OS 4.3.2, Fedora 44 qubes with `qubes-ctap-2.0.8-1.fc44` and `python3-fido2-2.2.1-1.fc44`, a software key in the USB qube. KSM was off, and nothing here depends on timing or memory.

## How to reproduce

Set up the qubes as in the access control proof. The scripts are in [its `scripts/` folder](../QubesOS__qubes-app-u2f__access-control-and-key-handle-scoping/scripts/).

Run the commands below in `work-a`. The policy file of case 1 goes in dom0, and the software key runs in the USB qube.

Case 3. Expected: a line with `(default p1=0x00) FAILED: APDU error: 0x6A80`, then success with `p1=0x03`.

```sh
python3 t123_client.py test1_allowed_a
```

Case 1. First add a policy file in dom0 that sorts before the allow rules and denies the PIN service for `work-a`. Expected: `has_key_0x06_pin_protocols= True`. Then start the software key again with `--no-pin-protocols` and repeat. Expected: `NO_REPLY_TIMEOUT`, and `KeyError: 6` in the log of the proxy.

```sh
python3 t123_client.py modify_info_check
```

Case 4, with the hash of a credential of `work-a` in place of `CRED_HASH`. Expected: `rc=1` for the two allow list cases with a missing and a non-bytes ID.

```sh
python3 t5_malformed_two_tokens.py malformed CRED_HASH
```

Case 2. On the official package the run of case 3 above already shows it: its register request without `rp.name` prints `NO_REPLY_TIMEOUT`. The check below sends command `0x07` to the HID device and waits three seconds for an answer. Without one it stops with `HUNG!`. The script takes the same `CRED_HASH` as case 4. Before `0x07` it sends a U2F registration with `P1=0x00`, so on the official package it stops earlier, at case 3.

```sh
python3 arm_checks.py f2_checks CRED_HASH
```

The logs have the name of the policy file of case 1 and the denial it caused, not its content. Neither pass kept the dom0 script that ran these steps. The second pass used its own client scripts, which were not kept.

## Not tested

- A hardware key, and a browser. Which browsers send `P1=0x00` for a U2F registration was not checked. python-fido2 2.2.1 sends it.
- Debian and Whonix templates.

## Names in the logs

As in the access control proof: role names for the qubes, and nothing else changed in the log of this folder. The test package named on this page has `patched2` in its release tag in place of an internal name. The log that shows it is in the PIN and request size folder.

## Files

- `logs/second-pass/04_finding02_live.log`: all four cases on the official package, with the proxy log and the journal of the USB qube.
- `patch-tested/proxy-and-parser-errors.diff`: the tested change.

The first-pass logs for this proof are in the two folders linked above, where each log is stored once.

[r1]: ../../patches/verified/core-python/h07-qubes-app-u2f-ctap-main.patch
[r2]: ../../advisories/02-outside-threat-model-worth-fixing/25-LOW-qvm-template-u2f-and-defense-in-depth.md
[r3]: ../../patches/verified/saturation/s6-ipc-unpacker-usb-auth/qubes-app-u2f-main.patch
[r4]: ../../advisories/02-outside-threat-model-worth-fixing/41-MEDIUM-OPTIN-yubikey-pam-firewall-ipv6-rdnss-qfile-unpacker-qrexec-and-u2f.md
[pr42]: https://github.com/QubesOS/qubes-app-u2f/pull/42
[pr43]: https://github.com/QubesOS/qubes-app-u2f/pull/43

Models used: finding by Claude Opus 5.5, verification by Gemini 4 Neon, tested patch by Claude Opus 5.5, checks by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5.

Written with AI assistance.
