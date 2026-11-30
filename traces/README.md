# Traces: the recorded console output behind the findings

Each trace exists in two forms with the same content:

- a **`.txt`** file you can read in the browser, and
- a **`.cast`** file you can replay in a terminal with [asciinema](https://asciinema.org).

Play one from a clone of this repository:

```bash
asciinema play traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.cast
```

For traces 01 to 04, the `.cast` files were generated from the `.txt` files. They carry exactly the same text, replayed line by line with evenly spaced timing. They are not screen recordings of the original session, and their timing is not the original timing. Read the `.txt` file when you want to check a detail.

## Index

| # | What it shows | Where it was recorded | Read | Replay |
|---|---|---|---|---|
| 01 | A qube whose only firewall rule is `drop` reaches the network after `qubes-firewall` is stopped or restarted, and reaches nothing once the workaround is installed. Packet captures taken inside `sys-net`. | Live Qubes OS 4.3.2 lab, updated from `current` and `security-testing` | [`.txt`](01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt) | [`.cast`](01-live-qubes-firewall-stop-and-restart-race-tcpdump.cast) |
| 02 | Split-GPG: the test suite passing after the fix, including the checks that `--trusted-key` and unsafe trust models are refused. | Build of the patched source on the lab host, real GnuPG 2.4.4 | [`.txt`](02-split-gpg-stack-oob-and-trustdb-poisoning.txt) | [`.cast`](02-split-gpg-stack-oob-and-trustdb-poisoning.cast) |
| 03 | Clipboard: an excerpt of the test harness log before and after the fix. | Sanitizer build of the dom0 GUI daemon source on the lab host | [`.txt`](03-gui-daemon-stale-clipboard-and-memory-leak.txt) | [`.cast`](03-gui-daemon-stale-clipboard-and-memory-leak.cast) |
| 04 | dom0 memory manager: the installed code raising `OverflowError` on a 310-digit value. | dom0 of the live Qubes OS 4.3.2 lab | [`.txt`](04-qmemman-310-digit-dom0-freeze.txt) | [`.cast`](04-qmemman-310-digit-dom0-freeze.cast) |
| 05 | VPN guide #35168 (namespace kill switch): client traffic leaves outside the tunnel after the VPN qube's net qube is changed; 0 leaked lines with the fix. | Live Qubes OS 4.3.2 lab, second pass; `tcpdump` in sys-net | [`.txt`](05-live-vpn-guide-35168-namespace-kill-switch-after-netvm-change.txt) | [`.cast`](05-live-vpn-guide-35168-namespace-kill-switch-after-netvm-change.cast) |
| 06 | VPN guide #19141, GUI firewall method: DNS queries and a ping leak with the tunnel stopped; 0 with the fail-closed setup. | Live lab, second pass | [`.txt`](06-live-vpn-guide-19141-gui-firewall-method-tunnel-stopped.txt) | [`.cast`](06-live-vpn-guide-19141-gui-firewall-method-tunnel-stopped.cast) |
| 07 | The same as 06, after a restart of the VPN qube. | Live lab, second pass | [`.txt`](07-live-vpn-guide-19141-gui-method-after-vpn-qube-restart.txt) | [`.cast`](07-live-vpn-guide-19141-gui-method-after-vpn-qube-restart.cast) |
| 08 | VPN guide #19141, strict command-line method: no leak with the tunnel stopped. | Live lab, second pass | [`.txt`](08-live-vpn-guide-19141-strict-command-line-method.txt) | [`.cast`](08-live-vpn-guide-19141-strict-command-line-method.cast) |
| 09 | Preloaded disposables keep the old firewall after their template's firewall is tightened; the old workaround fails and the corrected one works. | Live lab, second pass; `tcpdump` in sys-net and the test server's log | [`.txt`](09-live-preloaded-disposables-keep-old-firewall.txt) | [`.cast`](09-live-preloaded-disposables-keep-old-firewall.cast) |
| 10 | A named disposable loses its template's firewall rule after `qubesd` restarts; a rule saved on the disposable itself stays. | Live lab, second pass | [`.txt`](10-live-named-disposable-firewall-after-qubesd-restart.txt) | [`.cast`](10-live-named-disposable-firewall-after-qubesd-restart.cast) |

Traces 01, 04 and 05 to 10 come from the running Qubes system. Traces 02 and 03 come from test builds of the source code.

Traces 05 to 10 were added in the second review pass (30 November 2026). They are terminal recordings made with asciinema in the live lab; each `.txt` file is the same output with carriage returns removed. In trace 05 the lab's throwaway WireGuard keys are replaced by `<redacted>`.

## How to read trace 01

This is the console log of an automated test driver. It records the commands that were run inside qubes (lines starting with `Running '...' on sys-net`) and their output. It does not echo every command the driver ran in dom0.

Tested versions, from the header: `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-qrexec-dom0-4.3.15-1.fc41`, `xen-runtime-4.19.6-6.fc41` in dom0, and `qubes-core-agent-networking-4.3.48-1.fc44`, `nftables-1.1.6-2.fc44` in `sys-firewall`.

Path of the traffic: `personal` -> `sys-firewall` -> `sys-net`. The address `10.0.2.15` is `sys-net`'s own address in the lab network; all traffic leaves with it. `198.51.100.77` is a documentation address used as the target of the test packets.

| Lines | Step | Result |
|---|---|---|
| 6-12 | Service running, `personal` has the single rule `drop` | `0 packets captured` |
| 13-40 | After `qubes-firewall` was stopped. The rule list still shows `drop`. | 2 ping requests, 1 UDP test packet and a full HTTP exchange (`HTTP/1.1 200 OK`) leave `sys-net` |
| 41-48 | An unrelated connection that was already open and matched the broad `tcp port 80` filter | Not part of the test |
| 49-61 | Workaround installed, service stopped again | `0 packets captured` |
| 63-90 | Service restarted repeatedly while a test packet is sent every 50 ms | `9 packets captured` |
| 92-108 | A user firewall script that fails to install its kill switch | `qubes-firewall` still reports `active`; 1 test packet and an HTTP request get out |
| 110-165 | A drop rule added by hand while a connection is already established | All 28 packets still leave; the rule's counter stays at 0 |
| 167-210 | Extra checks | The IPv6 rule table as loaded in the firewall qube, then two errors from dom0: the memory-manager `OverflowError`, and a crash of `qrexec-policy-exec --path` |
| 211-232 | End of run | List of the lab's qubes, and a harmless timeout message from the driver |

Things to know:

- `PING: BLOCKED` at line 17 means the ping got no reply. The requests themselves did leave `sys-net` (lines 27-28).
- The step at lines 92-108 is labelled with forum guide #21172. The trace does not record the script that was run, so it is not proof about that guide. See [the guide audit](../advisories/03-community-vpn-guides-leaks/02-HIGH-popular-forum-netvm-guides-ranked-by-views.md#a-note-on-the-live-capture).
- Section headings inside the trace use short labels from the first audit pass. `F1` is the firewall stop and restart leak, `F2` the failed user script, `F7` the established-connection fast path, `F9` the IPv6 rule file, and `M1` the memory manager.

What it supports: [firewall advisory](../advisories/02-outside-threat-model-worth-fixing/05-LOW-qubes-firewall-stop-and-restart-ip-leak.md), [dom0 denial-of-service advisory](../advisories/02-outside-threat-model-worth-fixing/06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md), and the test steps in [WORKAROUNDS.md](../advisories/WORKAROUNDS.md).

## How to read trace 02

- **Part 1 (lines 4-10)** is a three-line summary of what happens before the fix. It is not console output. The verbatim output from before the fix is in [`patches/split-gpg-evidence.md`](../patches/split-gpg-evidence.md).
- **Part 2 (lines 12-44)** is the verbatim output of `make -C src clean check` on the patched source (commit `1c1abb1`): the build, one memory test, and 13 trust-option checks, all `PASS`.

What it supports: [Split-GPG advisory](../advisories/02-outside-threat-model-worth-fixing/07-LOW-split-gpg-vault-crash-and-trust-poisoning.md).

## How to read trace 03

This is an excerpt of the log printed by the clipboard test harness, first on the unpatched source and then on the patched source. Most lines are the daemon's own messages as the tests feed it late replies. The file ends in the middle of a line. For the full before and after results, use [`patches/gui-daemon-evidence.md`](../patches/gui-daemon-evidence.md).

What it supports: [clipboard advisory](../advisories/02-outside-threat-model-worth-fixing/04-MEDIUM-gui-daemon-stale-clipboard-injection.md).

## How to read trace 04

- **Part 1 (lines 4-10)** is the command and its output in dom0 of the live lab, on the installed package `qubes-core-dom0-4.3.53`.
- **Part 2 (lines 12-13)** is a one-line summary of the behaviour after the fix. It is not console output.

What it supports: [dom0 denial-of-service advisory](../advisories/02-outside-threat-model-worth-fixing/06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md).
