# Firewall and net qubes from the minimal templates, in normal use and five failures

Firewall qubes from the Debian 13 and Fedora 44 minimal templates enforce client IPv4 and IPv6 rules like full templates. In normal use every allowed test flow arrived upstream and no forbidden packet did. As on full templates, only two of five failures let forbidden packets through: failed starts and restarts of `qubes-firewall`.

A failed start is one case of the open request [QubesOS/qubes-issues#2248](https://github.com/QubesOS/qubes-issues/issues/2248), recorded on a full template in [the forwarding record](../QubesOS__qubes-core-agent-linux__forwarding-waits-for-firewall/README.md). Restarts are part of [QubesOS/qubes-issues#11352](https://github.com/QubesOS/qubes-issues/issues/11352), recorded in [the #11352 record](../QubesOS__qubes-issues__11352/README.md). Both are low-priority bugs (`bug:low`), and no qube behind the firewall qube can cause either failure.

The tests ran on bare-metal Qubes OS 4.3.2 with KSM off, which matters because restart counts depend on timing. They also settle the traffic test that the [template comparison](../QubesOS__templates__debian-minimal-gnome-comparison/README.md#minimal-templates-as-a-firewall-qube) left inconclusive.

## Results

| Case | Template | Allowed packets upstream | Forbidden packets upstream: IPv4 / IPv6 |
|---|---|---|---|
| Normal use, firewall qube | `debian-13-minimal` | 60 of 60 | 0 / 0 |
| Normal use, firewall qube | `fedora-44-minimal` | 60 of 60 | 0 / 0 |
| F1: `qubes-firewall` fails at start | `debian-13-minimal` | 889 | 662 / 631 in 30.2 s |
| F1: `qubes-firewall` fails at start | `fedora-44-minimal` | 885 | 658 / 631 in 30.0 s |
| F2: `systemctl restart qubes-firewall`, three times | `debian-13-minimal` | 711 | 2 / 3 |
| F2: `systemctl restart qubes-firewall`, three times | `fedora-44-minimal` | 717 | 7 / 7 |
| F3: client starts while the firewall qube boots | both | 357 and 360 | 0 / 0 |
| F3b: running client keeps sending while the firewall qube boots | both | 449 and 424 | 0 / 0 |
| F4: `qvm-shutdown --force` of the firewall qube, then start | both | 404 and 389 | 0 / 0 |
| F5: `qvm-kill` of the firewall qube, then start | both | 385 and 315 | 0 / 0 |

In normal use the client sent ten rounds of six allowed flows and sixteen kinds of forbidden traffic. The allowed flows were TCP and UDP to one IPv4 and one IPv6 address, plus DNS over UDP and TCP to the Qubes DNS address. The forbidden traffic covered other ports on the allowed hosts, a forbidden host, DNS to a forbidden server, and ICMP, each for IPv4 and IPv6. In F1 to F5 the client continuously sent about ten rounds per second of three allowed and six forbidden packet types.

In F1 the firewall qube kept `qubes-firewall` in its restart loop, and forwarding was on for IPv4 and IPv6 without the firewall tables. These lines are from its state 15 seconds after the start, in [`logs/failures/d13min-F1-qfw-fail-start-state.txt`](logs/failures/d13min-F1-qfw-fail-start-state.txt):

```text
activating active active active
ip_forward=1 ipv6_forward=1
table ip qubes table ip6 qubes table inet qubes-nat-accel
Dec 15 03:02:37 fw-d13 qubes-firewall[892]: qubesagent.firewall.RuleApplyError: nft failed: b'tst: injected nft failure for qubes-firewall\n'
```

The first line gives the states of four services, starting with `qubes-firewall`. The forbidden packets of F1 and F2 are in the text renderings of the captures, for example [`logs/failures/d13min-F1-qfw-fail-start-pcap.txt`](logs/failures/d13min-F1-qfw-fail-start-pcap.txt).

In F3 and F3b, `qubes-firewall` waited 10 or 12 seconds in a user script before it reported ready. `qubes-network` turned forwarding on only after that, as the journal in [`logs/failures/d13min-F3-boot-race-state.txt`](logs/failures/d13min-F3-boot-race-state.txt) shows. In F4 the console log shows the firewall qube stopping `qubes-network`, which turns forwarding off, before it stops `qubes-firewall`. In F5 the firewall qube was destroyed immediately. No forbidden packet arrived after restart.

## Net qubes with a client connected directly

One net qube per template ran `qubes-firewall` for a directly connected client. Their uplink was a veth pair into a network namespace inside the net qube, which held the test addresses and counted every packet that reached it. The client sent five rounds of the same flows as in normal use above.

| Net qube from | TCP and UDP to the allowed hosts, IPv4 and IPv6 | DNS to the Qubes DNS address, UDP and TCP | Forbidden packets |
|---|---|---|---|
| `debian-13-minimal` | 5 of 5 each | 5 of 5 each | 0 |
| `fedora-44-minimal` | 5 of 5 each | 0 of 5 each | 0 |

In the Fedora run the DNS queries stayed in the net qube, probably because the namespace gave its systemd-resolved no DNS server. DNS forwarding remains untested there.

## Setup

| | Version |
|---|---|
| dom0 | Qubes OS 4.3.2, `qubes-core-dom0` 4.3.53, Xen 4.19.6-7, kernel 6.18.64-1 |
| `debian-13-minimal` | template 4.3.0-202607181310 with `qubes-core-agent-networking` 4.3.48-1+deb13u1, `nftables` 1.1.3-1 |
| `fedora-44-minimal` | template 4.3.0-202607140136 with `qubes-core-agent-networking` 4.3.48-1.fc44, `iproute` 6.17.0-2.fc44, `nftables` 1.1.6-2.fc44 |
| Qube kernel | 6.18.64-1.qubes.fc41 |

The [documentation for minimal templates](https://doc.qubes-os.org/en/latest/user/templates/minimal-templates.html) names `qubes-core-agent-networking` as the package a firewall qube needs, plus `iproute` on Fedora. Clones of the two templates got those packages from the Qubes repositories, with security-testing enabled.

The firewall test used three throwaway qubes:

- `client`, from the Debian 13 Xfce template, behind a firewall qube with the Qubes `ipv6` feature on
- `fw-d13` or `fw-f44`, the firewall qube under test, from a clone of a minimal template
- `uplink`, from `fedora-44-xfce`, the net qube of the firewall qube, with no network of its own

`uplink` held the test addresses on a dummy interface, answered on the allowed ports, and captured with tcpdump. The rules of `client` allowed TCP port 8080 and UDP port 9999 to 203.0.113.10 and to 2001:db8:113::10, and DNS. Everything else was dropped. [`scripts/setup-from-session.sh`](scripts/setup-from-session.sh) holds these steps.

F1 made nft fail for the Qubes firewall service only, with a wrapper at `/usr/local/sbin/nft` that checks a flag file. F3 and F3b added a script under `/rw/config/qubes-firewall.d/` that sleeps. The other cases used the plain commands in the table. Counts come from `uplink` captures, counting duplicate tcpdump entries once.

## Not tested

- Full templates. The forwarding record and the #11352 record cover them.
- A failure of `qubes-firewall` that wasn't injected.
- A real uplink for the net qube runs. Their namespace is synthetic, and the Fedora run covers no DNS.
- A repeat of these tests. The second audit run only rechecked the counts against the raw summaries.

## Files

- [`logs/steady/`](logs/steady/): normal use. The `*-fw-inspect.txt` files hold the state of each firewall qube, and `*-cli-inspect.txt` that of the client. The folder also holds the probe results and the text renderings of the captures, and the two `netvm-*-fw-inspect.txt` files hold the state of the net qubes.
- [`logs/failures/`](logs/failures/): F1 to F5, with [`failures-summary.json`](logs/failures/failures-summary.json) holding all counts.
- [`logs/extra/`](logs/extra/): F3b and the two net qube runs.
- [`logs/dom0.meta`](logs/dom0.meta): dom0 versions and the KSM setting.
- [`logs/full-capture-sha256.txt`](logs/full-capture-sha256.txt): the hashes of the captures, which aren't published.
- [`scripts/`](scripts/): the test scripts, the probe, the responder of `uplink` and the setup steps.

The files name the test qubes by role, as above, and the two template clones are `template-d13min` and `template-f44min`. A short tag in file names, flag files and network namespaces reads `tst`, and work directories were replaced the same way. Nothing else changed. Adjust the names in scripts that select qubes by name.

Models used: tests by Gemini 4 Neon, count check by Claude Opus 5.5, text of this page by Claude Opus 5.5.

Written with AI assistance.
