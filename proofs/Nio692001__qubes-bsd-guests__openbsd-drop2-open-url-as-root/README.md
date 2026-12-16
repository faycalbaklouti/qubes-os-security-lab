# OpenBSD template, tester drop 2: `qvm-open-in-vm` with a URL fails when root runs it

In an OpenBSD app qube of drop 2, root can't send a URL to another qube with the Qubes tool for it. `qvm-open-in-vm` stops with `doas: Operation not permitted` and exit code 1, while the normal user gets past that step. For a file, the same tool checks for root and makes the call directly, but the URL path sends every caller through `doas`, whose rules name only the user.

Root rarely needs this path, and no boundary is crossed (`[bug:low]`).

## Setup

| | |
|---|---|
| Package | `qubes-template-openbsd-8-8.0.2-1`, SHA-256 `c72c80da...fde8`, Qubes agent 0.1.6.20 |
| First run | Qubes OS 4.3.2 in a KVM virtual machine, `qubes-core-dom0` 4.3.53-1, `qubes-core-admin-client` 4.3.36-1, Xen 4.19.6-7 |
| Second run | another Qubes OS 4.3.2 system in a KVM virtual machine with the same packages |
| Qubes | an OpenBSD app qube from the drop 2 template, and a Fedora 44 qube as its net qube, which got a recording `qubes.OpenURL` handler and a policy line for the test |

KSM was on at both KVM hosts. Nothing here depends on timing.

## How to reproduce

In dom0, with an OpenBSD app qube and a target qube that the qrexec policy lets it send URLs to, here `obsd-app` and `test-net`:

```sh
qvm-run -p -u root obsd-app /usr/local/bin/qvm-open-in-vm test-net https://example.com/test-from-root
qvm-run -p -u user obsd-app /usr/local/bin/qvm-open-in-vm test-net https://example.com/test-from-user
```

## Observation

First run, from [app-qube-continued.log](../Nio692001__qubes-bsd-guests__openbsd-drop2-live-checks/logs/app-qube-continued.log), lines 37 to 44:

```text
$ qvm-run -p -u root obsd-app /usr/local/bin/qvm-open-in-vm test-net https://example.com/from-root
doas: Operation not permitted
[rc=1]
$ qvm-run -p -u user obsd-app /usr/local/bin/qvm-open-in-vm test-net https://example.com/from-user
[rc=0]
$ qvm-run -p -u root test-net cat /tmp/openurl-seen.txt 2>&1 || echo NO_URL
https://example.com/from-user
[rc=0]
```

Second run, from [drop2-app-qube-checks.log](../Nio692001__qubes-bsd-guests__openbsd-drop1-inbound-ssh/logs/drop2-app-qube-checks.log), lines 88 to 94:

```text
$ qvm-run -p -u root obsd-app /usr/local/bin/qvm-open-in-vm test-net https://example.com/test-from-root
doas: Operation not permitted
[rc=1]
$ qvm-run -p -u user obsd-app /usr/local/bin/qvm-open-in-vm test-net https://example.com/test-from-user
2026-12-15 06:19:25.458 qrexec-client-vm[7247]: /qubes/agents/qubes-core-qrexec/libqrexec/vchan_timeout.c:46:qubes_wait_for_vchan_connection_with_timeout: vchan connection timeout
2026-12-15 06:19:25.460 qrexec-client-vm[7247]: /qubes/agents/qubes-core-qrexec/agent/qrexec-agent-data.c:375:handle_data_client: Data vchan connection failed
```

| Caller | First run | Second run |
|---|---|---|
| root | `doas: Operation not permitted`, exit code 1, no call made | the same |
| user | URL arrived in the target qube, exit code 0 | passed `doas`, then the qrexec data connection to the Fedora qube timed out |

## Cause

[`qvm-open-in-vm`](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/openbsd/agent/qubes-vm-agent/overlay-0618/usr/local/bin/qvm-open-in-vm) at the drop 2 commit sends a URL through `doas` on [lines 77 to 80](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/openbsd/agent/qubes-vm-agent/overlay-0618/usr/local/bin/qvm-open-in-vm#L77-L80), for any user. The test for root comes after that, on [lines 82 to 84](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/openbsd/agent/qubes-vm-agent/overlay-0618/usr/local/bin/qvm-open-in-vm#L82-L84), and serves only the file path. The [rule set](https://github.com/Nio692001/qubes-bsd-guests/blob/7824c4da4eaa4ec72137f46003bce1b0fcde88e0/openbsd/agent/qubes-vm-agent/overlay-0618/usr/local/share/qubes/doas.conf.qubes#L16) lets only `user` run the URL wrapper. Both files in the image are the same as at the tag ([parity check](../Nio692001__qubes-bsd-guests__openbsd-drop2-live-checks/logs/static-source-and-parity.log)).

## What would help

For root, the URL path could call directly, as the file path does. No change was written or tested.

## What was not tested

- A disposable as the target, `qvm-open-in-dvm`, and a file instead of a URL as root.
- The cause of the data connection timeout in the second run.

## Files

The scripts for the two logs linked above are [app-qube-continued.sh](../Nio692001__qubes-bsd-guests__openbsd-drop2-live-checks/scripts/app-qube-continued.sh) and [drop2-app-qube-checks.sh](../Nio692001__qubes-bsd-guests__openbsd-drop1-inbound-ssh/scripts/drop2-app-qube-checks.sh). Qube names in the logs are role names.

Models used: finding by Gemini 4 Neon, verification by Claude Opus 5.5, text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
