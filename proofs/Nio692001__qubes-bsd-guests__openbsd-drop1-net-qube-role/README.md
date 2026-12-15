# OpenBSD template, tester drop 1: the net qube code is in the template, and the documents say it is not in this drop

The template ships the net qube code, starts it when a qube is set to provide network, and tells dom0 that it enforces firewall rules. The release documents say that role is not part of drop 1. A tester who tries it gets a net qube that dom0 trusts to enforce `qvm-firewall` rules.

In one short test the role enforced one rule, and both test requests failed right after its firewall agent was killed. The test found no bypass. So this is a mismatch between documents and image, tagged `[bug:low]`, and not a security claim.

## Setup

| | |
|---|---|
| Package | `qubes-template-openbsd-8-8.0.1-1.noarch.rpm`, SHA-256 `5feb8e4c...90e2` |
| First run | Qubes OS 4.3.2 in a KVM virtual machine, dom0 with `qubes-core-dom0-4.3.53`. The template had been updated before this test (35 base patches). |
| Second run | Bare-metal Qubes OS 4.3.2 with the same packages, where qubes have no network |
| Qubes | An OpenBSD qube with `provides_network` set, a Linux net qube as its uplink, and one Linux app qube behind it |

KSM was on at the KVM host in the first run, so its timing is not representative. The OpenBSD net qube needed 166 seconds to start there. KSM was off on bare metal.

## What the documents say, and what the image holds

| Document | Text |
|---|---|
| `docs/PARITY.md` | "Network qube role", "Not in drop 1". "qvm-firewall enforcement", "Not in drop 1". |
| `docs/TESTER-GUIDE.md`, known issues | "using this template as `sys-net` or `sys-firewall` is not part of this drop" |
| `docs/TESTER-GUIDE.md`, security finding 2 | Re-attaching the uplink could replace the firewall ruleset. "That code is not used by this template". |

The image, read without booting ([image inspection log](../Nio692001__qubes-bsd-guests__openbsd-drop1-base-errata/logs/first-run-02-image-inspection.log), section "net qube code that is in the image"):

```text
r/rrw-r--r-- 0:0 25712 /usr/local/lib/qubes-agent/qubesagent/firewall.py
r/rrwxr-xr-x 0:0 7750 /usr/local/lib/qubes-agent/qubes-firewall-pf
r/rrwxr-xr-x 0:0 12211 /usr/local/sbin/qubes-xnb-net
r/rrwxr-xr-x 0:0 8600 /usr/local/sbin/xnb-proxyarp
etc/rc.local:11:(/usr/local/sbin/qubes-setup-network; /usr/local/sbin/qubes-xnb-net) > /dev/null 2>&1 &
```

The template's feature script asks dom0 for three features whenever `qubes-xnb-net` and `qubes-firewall-pf` are installed ([source](https://github.com/Nio692001/qubes-bsd-guests/blob/2394eb61fc8ed344264e222c86eb3087f40e5c7c/openbsd/agent/qubes-vm-agent/files/etc/qubes/post-install.d/10-qubes-agent-features.sh#L18-L19)). dom0 grants them. After the template's first complete boot, the feature list of the template has these lines, among others, in both runs:

```text
supported-service.qubes-firewall            1
supported-service.qubes-network             1
qubes-firewall                              1
```

## How to set up the test

In dom0 of a test system, with a net qube named `test-net` as the uplink and a Linux qube named `linux-test` as the client:

```sh
qvm-create --template openbsd-8 --label orange obsd-net
qvm-prefs obsd-net memory 2048
qvm-prefs obsd-net qrexec_timeout 900
qvm-prefs obsd-net provides_network True
qvm-prefs obsd-net netvm test-net
qvm-start obsd-net
qvm-prefs linux-test netvm obsd-net
qvm-firewall linux-test list
```

The rest of the test is in [scripts/first-run-net-qube-test.sh](scripts/first-run-net-qube-test.sh). It is kept as it ran on a throwaway test system. Don't run it on a system you use: it creates and removes qubes with fixed names and resets the firewall rules of one of them.

## The test

After each step the Linux client sent two HTTPS requests with `curl`. One went to the address that the rule was about to allow, a web server of the OpenBSD project. The other went to a second public address. The log is [first-run-20-net-qube-test.log](logs/first-run-20-net-qube-test.log).

| Step | Allowed address | Other address |
|---|---|---|
| default rules, accept everything | 200 | 301 |
| one `accept` rule for the first address on TCP port 443, then `drop` | 200 | failed |
| firewall agent killed, right after | failed | failed |
| 12 seconds later, after the net qube script restarted the agent | 200 | failed |
| 25 seconds after the uplink was taken away and given back | failed | failed |

Every failed request ended with curl exit code 7, which means that `curl` could not connect. The script discards the messages that `curl` prints.

The net qube's log when the role started:

```text
Dec 14 12:59:41 openbsd-8 qubes-xnb-net: gateway 10.137.0.28 , uplink xnf0 10.137.0.28 , pf loaded, forwarding on, firewall agent
Dec 14 12:59:41 openbsd-8 qubes-xnb-net: qubes-firewall agent not running: its rules flushed, starting it
```

So the rule was enforced in this test, and both requests sent right after the kill failed. After the uplink came back, the uplink interface `xnf0` was down and had no address, and there was no default route:

```text
xnf0: flags=8802<BROADCAST,SIMPLEX,MULTICAST> mtu 1500
	lladdr 00:16:3e:5e:6c:00
	index 6 priority 0 llprio 3
	media: Ethernet manual
```

Both requests of the client failed at that check, 25 seconds after the uplink was given back. The script made no later request. The log shows the first twelve lines of the main ruleset after the uplink change, and they are the same as before. The client's own rules still held the accept rule and the final block. They had lost the two lines that named the old gateway address.

## The second run

On bare metal the role started the same way. Forwarding was on, the firewall agent ran, and the client was attached. After the uplink was taken away and given back, `xnf0` was again down with no default route.

That run cannot show enforcement. Its test connections aimed at ports on the Linux net qube itself, and all of them failed, the allowed one included. A Linux net qube probably rejects connections from its clients to itself, so those results say nothing about the OpenBSD qube's rules.

The second run also read the source of the firewall agent. For a client's IPv6 address the agent applies no rules and returns ([`apply_rules`](https://github.com/Nio692001/qubes-bsd-guests/blob/2394eb61fc8ed344264e222c86eb3087f40e5c7c/openbsd/agent/base/qubes-firewall-pf#L137-L139), with the comment "not ported yet").

The test above ran with the Qubes `ipv6` feature off. In that state the net qube script emits a rule that drops all IPv6 from clients, and with the feature on it does not ([line 81](https://github.com/Nio692001/qubes-bsd-guests/blob/2394eb61fc8ed344264e222c86eb3087f40e5c7c/openbsd/agent/base/qubes-xnb-net#L81)). A later rule rejects what the rules of the agent did not pass ([lines 88 to 89](https://github.com/Nio692001/qubes-bsd-guests/blob/2394eb61fc8ed344264e222c86eb3087f40e5c7c/openbsd/agent/base/qubes-xnb-net#L88-L89)). So the source suggests that client IPv6 would be blocked and not forwarded unfiltered. That was read for this page and not tested. `docs/PARITY.md` lists "IPv6 for clients" as "yes (lab)".

## Tester drop 2

Drop 2 was read from its image and source, and not booted ([drop 2 check](../Nio692001__qubes-bsd-guests__openbsd-drop2-image-check/README.md)). The mismatch remains. The net qube programs are in the image. `rc.local` starts the net qube script after the network setup script. The feature script still asks for `qubes-firewall=1` when the net qube script and the firewall agent are installed. `docs/PARITY.md` of drop 2 lists the role and firewall enforcement as "Not in drop 2".

The firewall agent grew from 7,750 to 9,073 bytes. Its header comment says that it now applies the rules under a client's IPv6 address. The release notes say that the project's own finding about firewall rules on network re-attach is fixed. None of this was run.

## What was not tested

More than one client, rules by host name, IPv6 and the `ipv6` feature, spoofed source addresses, traffic aimed at the net qube itself, load, and a restart of the net qube after the uplink change.

## What would help

The documents can say what the image does. The code is installed and starts when `provides_network` is set. It has had little testing, and in the first run's test both requests of the client failed 25 seconds after an uplink change. The sentence in security finding 2 needs the same correction.

Whether the feature script should send `qubes-firewall=0` until the role is supported is a decision for the project. That would match what the documents say today. Neither change was built or tested.

One tester in the [forum thread](https://forum.qubes-os.org/t/freebsd-openbsd-opnsense-and-redox-os-as-qubes-4-3-guests-near-parity-with-a-linux-qube-looking-for-testers/44607) already wrote that they want to try an OpenBSD net qube.

## Files

- [logs/first-run-20-net-qube-test.log](logs/first-run-20-net-qube-test.log) and [scripts/first-run-net-qube-test.sh](scripts/first-run-net-qube-test.sh): the test above.
- [first-run-12-template.log](../Nio692001__qubes-bsd-guests__openbsd-drop1-checks-that-held/logs/first-run-12-template.log), last section: the features dom0 granted after the first boot.
- [second-run-04-bare-metal-complete.log](../Nio692001__qubes-bsd-guests__openbsd-drop1-checks-that-held/logs/second-run-04-bare-metal-complete.log), tests 2 and 4.

Qube names in the logs are role names. [How the logs were prepared](../Nio692001__qubes-bsd-guests__openbsd-drop1-checks-that-held/README.md#how-the-logs-were-prepared) lists every change.

Models used: finding by Claude Fable 5.2, verification by Gemini 4 Neon, drop 2 check by Claude Fable 5.1 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.
