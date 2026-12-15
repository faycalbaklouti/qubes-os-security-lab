# CTAP proxy 2.0.8: access control and per-credential scoping held in a live test

A qube without a policy rule could not reach the security key through the CTAP proxy. A qube that may use the key could not sign with a credential that another qube registered, even when it put that credential into its own request. The proxy refused requests that came through the wrong service, and CTAP2 commands it does not offer, before they reached the key.

These are the checks of the [CTAP and U2F proxy audit](../../docs/audits/exp-u44-2026-12-14.md) that found no problem. Two passes ran them on 14 December 2026, on Qubes OS 4.3.2 with `qubes-ctap` 2.0.8, each with four fresh qubes and a software security key. The second pass repeated most checks and got the same results. The table marks the ones it did not repeat. This folder also holds that software key and the client scripts. The three other proofs of the proxy use them.

## Result

Two client qubes, `work-a` and `work-b`, may use the key, and each registered one U2F and one CTAP2 credential. The key is in `usb-qube`. A third client qube, `unpermitted`, has no policy rule.

| Check | Result |
|---|---|
| `unpermitted` calls each of the four services | `Request refused`, exit 126, all four |
| `unpermitted` asks through the HID device of the proxy | status `6985` |
| `work-a` calls with a credential of `work-b` as the service argument | `Request refused`, exit 126 |
| `work-a` uses its own argument and puts only the credential of `work-b` in the allow list | CTAP2 error `01` |
| The same with the credential of `work-b` in front of its own | an assertion for its own credential |
| `work-a` uses its own U2F argument with the key handle of `work-b` | status `6985` |
| A sign request sent to `u2f.Register` | error `01` |
| A sign request sent to the info or the PIN service, and a register or PIN request sent to the info service | error `01`, first pass only |
| A sign request without allow list, sent with a credential argument | error `01` |
| `u2f.Authenticate` called without an argument | exit 126 |
| CTAP2 reset, credential management and configuration (`0x07`, `0x0a`, `0x0d`) | status `6a80` |

The software key writes one line per request it receives. In both passes that log has no entry for a request that the table shows as refused. The last row in the first pass is the exception: that run printed a count of the lines and not the log. The count went from 15 to 19 over a block of requests that has two PIN requests which the proxy passes on. Each of those leaves two lines, an info request and the PIN command. For the two-credential allow list the log shows that the proxy passed on only the caller's own credential:

```text
{"ts": 1797250451.0, "token": "VER Tok1", "event": "ctap2_ga_ok", "pin_set": false, "pin_retries": 8, "boot_retries": 3, "rp_id": "ver.test", "cred_hash": "9ec994c8a579218205e839fb37dd8350", "allow_hashes": ["9ec994c8a579218205e839fb37dd8350"], "uv": false, "up": true}
```

Calls from `unpermitted` left the key's operation count unchanged: 21 before and after them in the first pass, and 11 in the second.

Logs: [first pass](logs/first-pass/test123_allowed_denied_scoping.log), [second pass](logs/second-pass/02_clean_and_scoping.log). The first pass logged its reset, credential management and configuration requests in section 5b of [its test 5 log](../QubesOS__qubes-app-u2f__clientpin-and-request-size/logs/first-pass/test5_malformed_oversized_twotokens.log).

## One limit of the scoping

A qube that may register can learn whether a credential belongs to the key, if it already knows that credential's ID. One client qube sent a register request with a credential of the other in the exclude list, and got error `19` (credential excluded). It can't sign with that credential. This is not counted as a finding: the caller must already know the ID of the other credential, and the CTAP specification defines this answer for a credential in the exclude list. The first pass recorded it as an observation, and the second pass did not repeat it.

## Where the guarantees come from

Read in the source of [qubes-app-u2f at `c3e581b`](https://github.com/QubesOS/qubes-app-u2f/tree/c3e581b080c4315a3d311bdc4d5ac873cfcfa796), which differs from the v2.0.8 tag only in its CI file.

- dom0 denies a qrexec call that no policy rule allows. The dom0 package of the proxy installs no policy on Qubes OS 4.2 and later ([spec file](https://github.com/QubesOS/qubes-app-u2f/blob/c3e581b080c4315a3d311bdc4d5ac873cfcfa796/rpm_spec/qubes-ctap-dom0.spec.in#L28-L40)).
- After a registration the USB qube asks dom0 to allow `u2f.Authenticate` with the hash of the new credential as argument, for the registering qube only. That is the `60-registered-arguments.policy` file in the logs.
- The service in the USB qube checks that the request has the type its service name stands for, and that the argument is among the hashes of the allow list. Then it cuts the allow list down to that one credential ([`protocol.py`, lines 199 to 210](https://github.com/QubesOS/qubes-app-u2f/blob/c3e581b080c4315a3d311bdc4d5ac873cfcfa796/qubesctap/protocol.py#L199-L210)).
- The request parser knows four CTAP2 commands: get info, make credential, get assertion and client PIN ([`ctap2.py`, lines 118 to 126](https://github.com/QubesOS/qubes-app-u2f/blob/c3e581b080c4315a3d311bdc4d5ac873cfcfa796/qubesctap/ctap2.py#L118-L126)).

The audit also read the proxy for shell injection and found none. The client and the USB qube start `qrexec-client-vm` with an argument list ([client](https://github.com/QubesOS/qubes-app-u2f/blob/c3e581b080c4315a3d311bdc4d5ac873cfcfa796/qubesctap/client/qctap_proxy.py#L71-L74), [USB qube](https://github.com/QubesOS/qubes-app-u2f/blob/c3e581b080c4315a3d311bdc4d5ac873cfcfa796/qubesctap/sys_usb/qctap_make_credential.py#L69-L73)). The [four service files](https://github.com/QubesOS/qubes-app-u2f/tree/c3e581b080c4315a3d311bdc4d5ac873cfcfa796/qubes-rpc) are a fixed `exec` line each, and the [package script](https://github.com/QubesOS/qubes-app-u2f/blob/c3e581b080c4315a3d311bdc4d5ac873cfcfa796/post-install.d/30-qubes-ctap.sh) sets two fixed feature names.

The client proxy refuses to start when its target is the qube it runs in. It compares the target with its own host name and stops with "Can't proxy CTAP messages circularly" ([`qctap_proxy.py`, lines 59 to 62](https://github.com/QubesOS/qubes-app-u2f/blob/c3e581b080c4315a3d311bdc4d5ac873cfcfa796/qubesctap/client/qctap_proxy.py#L59-L62)). This is read from the source and was not run.

`QubesOS/qubes-python-fido2` at `66d505e` is Debian packaging only. Its Makefile checks the upstream tarball with `gpgv` against the key file in the repository before it uses it, and the repository carries no patches. On Fedora 44 the library comes from Fedora (`python3-fido2-2.2.1-1.fc44` in the test).

## Setup

Bare-metal Qubes OS 4.3.2 with four app qubes on a Fedora 44 template. The package versions:

```text
dom0     Xen 4.19.6, qubes-core-dom0-4.3.53-1.fc41, qubes-core-qrexec-dom0-4.3.15-1.fc41,
         qubes-desktop-linux-manager-4.3.26-1.fc41
qubes    kernel 6.18.66-2.qubes.fc41, qubes-ctap-2.0.8-1.fc44, python3-fido2-2.2.1-1.fc44,
         fido2-tools-1.16.0-5.fc44
```

The second pass checked the installed proxy package with `rpm -V qubes-ctap`. Its [environment log](../QubesOS__qubes-desktop-linux-manager__global-config-ctap-policy/logs/second-pass/01_env_and_f03.log) has the result as `RPM_V_CLEAN` and does not print the command.

On 14 December 2026 these Qubes OS packages were the newest in the `current` repository of Qubes OS 4.3. The testing repository had a newer `qubes-core-dom0`, 4.3.55-1, which was not tested. The listing is in [repo-versions.txt](logs/repo-versions.txt).

Kernel samepage merging (KSM) was off in dom0. The headers of the [first-pass access log](logs/first-pass/test123_allowed_denied_scoping.log) and of the [second-pass environment log](../QubesOS__qubes-desktop-linux-manager__global-config-ctap-policy/logs/second-pass/01_env_and_f03.log) record `KSM=0`, and both passes ran on the same boot. KSM merges identical memory pages, so with it off it could not affect the memory figure in the [request size proof](../QubesOS__qubes-app-u2f__clientpin-and-request-size/README.md) or the timing in the [two-key proof](../QubesOS__qubes-app-u2f__two-keys-register-wait/README.md).

The security key is software. [`scripts/swtoken.py`](scripts/swtoken.py) creates a HID device in the USB qube through `/dev/uhid`. It answers U2F and CTAP2 requests with real P-256 keys, a PIN with retry counters, and PIN protocols 1 and 2. It approves every request by itself. A `--delay` option makes it answer late, and other options make it leave out the PIN protocol list or behave like a Nitrokey 3 on U2F requests.

## How to reproduce

1. On Qubes OS 4.3.2 create four app qubes from a Fedora 44 template that has the three packages above. Name one of them `usb-qube`. For each of the other three, run `qvm-service --enable CLIENT_QUBE qubes-ctap-proxy` in dom0, with the name of the qube in place of `CLIENT_QUBE`, and start the qube. The proxy talks to a qube named `sys-usb` by default, and the scripts use the first proxy device they find. So in each of the three, run `sudo systemctl stop qubes-ctapproxy@sys-usb.service` and then `sudo systemctl start qubes-ctapproxy@usb-qube.service`. The [documentation](https://doc.qubes-os.org/en/r4.3/user/security-in-qubes/ctap-proxy.html#non-default-usb-qube-name) has the permanent form of this for a template.
2. In dom0, allow the proxy for two of the client qubes with a policy like the one below. Give the third client qube no rule.
3. In the USB qube, as root: `python3 swtoken.py --log /tmp/swtoken.jsonl`.
4. In the first client qube: `python3 t123_client.py test1_allowed_a`. Keep the `STATE_A=` line.
5. In the second: `python3 t123_client.py test1_register_b`. Keep the `STATE_B=` line.
6. In the qube without a rule, run `python3 t123_client.py test2_denied 'STATE_A_JSON'`. Put the JSON of the `STATE_A=` line in place of the placeholder.
7. In the first client qube, run `python3 t123_client.py test3_scoping 'STATE_A_JSON' 'STATE_B_JSON'`, with the JSON of both lines.

The policy for step 2, with the same three lines for `work-b`:

```text
u2f.Register    *  work-a  usb-qube  allow
ctap.GetInfo    *  work-a  usb-qube  allow
ctap.ClientPin  *  work-a  usb-qube  allow
policy.RegisterArgument  +u2f.Authenticate  usb-qube  @anyvm  allow target=dom0
```

This policy is put together from the calls that worked in the logs and from the rule that Global Config writes for argument registration. It is not the policy file of the test, because neither pass kept the dom0 script that created the qubes, wrote the policy and started these steps. The commands of step 1 come from the documentation and the unit files of the package for the same reason. The second pass used its own client scripts, which were not kept either. Its log lines name each check.

The scripts call the USB qube by the name `usb-qube`.

## Not tested

Hardware keys, a browser, and Debian or Whonix templates.

## Other things visible in these logs

The first-pass log also shows three problems of the proxy. Line 14 is a U2F registration with `P1=0x00` that fails. That is case 3 of the [proxy and parser proof](../QubesOS__qubes-app-u2f__proxy-and-parser-errors/README.md), and it is new in this audit. Lines 20 and 22 are CTAP2 answers with the wrong HID command byte (`RAW_CMD_0x83`), and on line 18 python-fido2 refuses such an answer with `INVALID_COMMAND`. Line 19 is a registration without `rp.name` that gets no answer. The [audit notes](../../docs/audits/exp-u44-2026-12-14.md#open-upstream-issues-seen-in-the-runs) list these two as known upstream issues, [QubesOS/qubes-issues#10981](https://github.com/QubesOS/qubes-issues/issues/10981) and [QubesOS/qubes-issues#11162](https://github.com/QubesOS/qubes-issues/issues/11162).

The last section of that log ("BONUS 1c") ran before the deny rule it needs was in place and shows nothing. The check that counts is section 4e of the [test 4 log](../QubesOS__qubes-app-u2f__clientpin-and-request-size/logs/first-pass/test4_clientpin_and_modinfo.log).

## Names in the logs

The test machine is shared, so the qubes had unique names there. Every file here has role names instead:

- `usb-qube`: the qube with the key.
- `work-a` and `work-b`: the two client qubes that may use the key.
- `unpermitted`: the client qube without a policy rule.

The host name is `<lab-host>`. Labels of test keys start with `Test` where they carried an internal name. Nothing else in the logs and scripts was changed. The section titles of the second-pass logs use three other names for the client qubes:

- `VMA` is `work-a`,
- `Victim B` is `work-b`,
- `VMD` is `unpermitted`.

Both passes ran on the same boot of the same machine, as the `BOOT_ID` in the log headers shows.

## Files

- `logs/first-pass/test123_allowed_denied_scoping.log`: normal use, the qube without a rule, and the scoping checks.
- `logs/first-pass/test5c_rss_and_9001.log`: the `fido2-token -L` check for [QubesOS/qubes-issues#9001](https://github.com/QubesOS/qubes-issues/issues/9001). The memory sampler of this run failed. The figure that counts is in the request size proof.
- `logs/second-pass/02_clean_and_scoping.log`: the second pass of the same checks.
- `logs/second-pass/07_cleanup.log`: the test system after the second pass, with no test qube and no test policy left.
- `logs/repo-versions.txt`: the newest package versions in the three Qubes OS 4.3 repositories on 14 December 2026.
- `scripts/swtoken.py`: the software key.
- `scripts/t123_client.py`: normal use, the qube without a rule, the scoping checks and the info check.
- `scripts/t4_clientpin.py`: the PIN commands.
- `scripts/t5_malformed_two_tokens.py`: empty and malformed requests, and the checks with two keys.
- `scripts/arm_checks.py`: the checks of the runs with the test packages.
- `scripts/stream64.py` and `scripts/rss_probe.py`: the large request and the memory sampler.
- `scripts/webauthn_e2e.py`: a registration and a sign-in that a WebAuthn server class verifies.
- `scripts/repo-versions.sh`: the repository check.

Models used: testing by Claude Opus 5.5, verification by Gemini 4 Neon, repository check by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5.

Written with AI assistance.
