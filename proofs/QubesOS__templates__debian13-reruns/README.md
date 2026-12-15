# Earlier results of this tracker, rerun on Debian 13

Debian 13 reproduced four earlier results that had been found on Fedora 44. Three of them have a record in this tracker. The fix proposed in [qubes-core-agent-linux#715][pr715] also works on Debian 13, and so does an alternative to the proposed firewall fix. The Debian builds covered ten of our open pull requests for qubes-core-agent-linux, each applied to `release4.3`, and all ten succeeded. Six of them were tested live in Debian 13 qubes and behaved as expected, within the limits listed below.

The earlier results came from tests on Fedora 44 templates. This record holds the Debian runs and the Fedora runs made beside them, and it adds no new finding.

| Earlier result | Its record | On Debian 13 |
|---|---|---|
| A `.desktop` file sent with `qubes.OpenInVM` runs its command in an Xfce qube | [proof][open-proof], [qubes-core-agent-linux#715][pr715] | the same: the command ran |
| The fix proposed in that pull request refuses such files | the same | the same: refused |
| A firewall qube forwards traffic that its rules forbid when `qubes-firewall` fails to start | [proof][fw-proof] | the same: 503 forbidden UDP packets and 51 TCP SYNs passed in about a minute |
| A `Requires=qubes-firewall.service` drop-in keeps forwarding off | an alternative in that proof | the same: nothing arrived after the restart |
| Two IPv6 limits stay at their maximum with `harden-network-interfaces` on | [list of results not sent][not-sent] | the same |
| `qrexec-client-vm` keeps waiting after the qube it talks to is killed | no record of its own; both runs are in [`qrexec-client-hang.log`](logs/misc/qrexec-client-hang.log) | the same, on Debian 13 and on Fedora 44 |
| A temporary firewall rule outlives a suspend | [proof][expire-proof], [qubes-core-admin#1036][pr1036] | not rerun, see below |

[open-proof]: ../QubesOS__qubes-core-agent-linux__qubes-open-desktop-entry/README.md
[fw-proof]: ../QubesOS__qubes-core-agent-linux__forwarding-waits-for-firewall/README.md
[expire-proof]: ../QubesOS__qubes-core-admin__expire-on-resume/README.md
[not-sent]: ../../docs/not-sent-accounting-2026-12-12.md
[pr715]: https://github.com/QubesOS/qubes-core-agent-linux/pull/715
[pr1036]: https://github.com/QubesOS/qubes-core-admin/pull/1036

## Setup

The live tests of the first run used one Qubes OS 4.3.2 system on bare metal, on 14 December 2026, with KSM off (`ksm_run=0` in `logs/setup/runner.log`). The package builds ran in a Debian trixie container. The `.theme` check of the second run ran on another Qubes OS 4.3.2 system, in a virtual machine with KSM on at its host. No result on this page depends on timing or memory accounting.

| Part | Versions |
|---|---|
| dom0 | `qubes-core-dom0` 4.3.53, `qubes-core-qrexec-dom0` 4.3.15, `qubes-core-admin-client` 4.3.36, Xen 4.19.6-7 |
| Debian 13 qubes | a clone of `debian-13-xfce`, updated to `qubes-core-agent` 4.3.48-1+deb13u1 and `qubes-core-qrexec` 4.3.15-1+deb13u1, with `nftables` 1.1.3-1 |
| Fedora 44 qubes | `fedora-44-xfce` with `qubes-core-agent` 4.3.48-1.fc44, `qubes-core-qrexec-vm` 4.3.15-1.fc44 and `nftables` 1.1.6-2.fc44 |
| Kernel in the qubes | 6.18.64-1.qubes.fc41 |

No dom0 package was changed. `rpm -V` of five dom0 packages printed the same four lines at 13:12 and at 13:34 UTC. The log doesn't repeat that check after the runs that followed 13:34, among them the last capture run.

## The firewall qube

An uplink qube without a net qube carries two test addresses. Behind it are one firewall qube from each template, and behind each of those one client. The rules of each client accept UDP to 203.0.113.10 port 9999 and reject everything else. About ten times per second the client sends one UDP packet to the allowed address and one to 198.51.100.77 port 5555. Every tenth round it also tries to open a TCP connection to that address on port 80. `tcpdump` 4.99.6 in the uplink qube records what arrives.

In normal operation each client sent for 8 seconds, one after the other. 68 allowed packets came from the Debian client and 66 from the Fedora client, and nothing forbidden arrived.

The rules of the two firewall qubes are the same. Before it compares the two walks, the script replaces qube addresses, interface names, rule handles and counters. After that, `nft list ruleset` differs only in the chain names, which carry the client address, and in how the two nft versions print one list ([`walk-diff.txt`](logs/net/walk-diff.txt)). The same file shows that `systemd-resolved` runs only in the Fedora qube, and it lists the kernel settings that differ. One of those settings is a [finding of its own](../QubesOS__qubes-core-agent-linux__drop-unsolicited-na-debian-only/README.md). The [template comparison](../QubesOS__templates__debian-minimal-gnome-comparison/README.md) explains the others.

### When qubes-firewall fails to start

A wrapper around `nft` in the Debian firewall qube makes every call from `qubes-firewall` fail while a flag file exists. The client keeps sending, and the firewall qube is restarted.

| Debian firewall qube | `qubes-firewall` / `qubes-network` | `ip_forward` | Forbidden UDP / TCP SYN that arrived | Allowed UDP that arrived |
|---|---|---|---|---|
| stock unit | activating / active | 1 | 503 / 51 | 511 |
| with the `Requires=` drop-in | activating / inactive | 0 | 0 / 0 | 7 |
| with the drop-in, normal boot without the failure | active / active | 1 | 0 / 0 | 252 |
| stock unit again | activating / active | 1 | 501 / 50 | 509 |

The forbidden packets of the first row arrived between 13:44:58 and 13:45:59. In the rows with a failed start, the tables that hold the client rules don't exist. The 7 allowed packets of the second row arrived within one second, before the firewall qube was restarted with the failure. After the restart nothing arrived.

The drop-in is the `Requires=` alternative of the earlier record, not the change that the record proposes. The proposed change was not run on Debian.

The log holds four runs of the test script, and three of them include this test. `tcpdump` was missing in the uplink qube during the first two, so only the last run, from 13:43:34, has packet counts. The service states are the same in all three.

### Two IPv6 limits

With the service `harden-network-interfaces` switched on for the Debian firewall qube, the two limits are not lowered:

```text
net.ipv6.max_hbh_length = 2147483647
net.ipv6.max_dst_opts_length = 2147483647
```

## Open in qube

A Fedora source qube sends each file with `qvm-open-in-vm` to a target qube that has an Xfce session. The command of the test desktop entry writes the output of `id` into a marker file in the target.

| File | Debian 13 Xfce, stock | Debian 13 Xfce, with the change of #715 | Fedora 44 Xfce, with the change |
|---|---|---|---|
| `report.desktop`, view only | the command ran | refused | refused |
| `report2.desktop`, for editing | the command ran | refused | refused |
| `REPORT.DESKTOP`, `report.kdelnk` | handed to the launcher dialog of the panel, nothing ran | refused | refused |
| `report.theme` | handed to the launcher dialog of the panel, nothing ran | the same as stock | the same as stock |
| `app.flatpakref`, `hello.txt` | opened in mousepad | opened in mousepad | opened in geany |

Stock Fedora 44 Xfce behaves like stock Debian in the first four rows. "Refused" means the dialog "Unable to handle mimetype of the requested file" and no marker. The stock Debian qube opened a shell script in vim without running it, a PDF file in atril and a PNG image in Firefox ESR. Those three files were not sent again with the change.

The change was tested as the `qubes-open` script of the pull request, copied into the target qube. Its checksum starts with `fff967ec`, which is the file in the Debian package built from the pull request.

The Debian log holds two runs, and the table uses the second. In the first, the marker files of the stock cases were still present when the cases with the change ran, as a note in `logs/setup/runner.log` says. So its rows for the two `.desktop` files with the change can't be used.

### A note on `.theme` files

The pull request refuses a file whose type is exactly `application/x-desktop`. For a `.theme` file, gio reports `application/x-theme` in both Xfce templates. Outside a desktop session, `xdg-mime` reports the same type on Debian 13 and `text/plain` on Fedora 44. With the change the file still reaches the dialog of the panel that offers to create a launcher, as it does without the change. Nothing ran in either case. This is a note for the next revision of that pull request. It is not a difference between the templates.

## The qrexec client

`qrexec-client-vm` calls a service in a second qube that sends data without end. Its output goes into a pipe whose other end sleeps for 3 seconds without reading and then exits. About 5 seconds later the test kills the second qube. 30, 60 and 90 seconds after the kill, the client is still there and has no exit status:

```text
   1052 S          01:40 poll_schedule_timeout.co qrexec-client-vm test-kb tst.Zero
no-exit-status-yet
```

The run with two Fedora 44 qubes on the same system ends the same way. Its section header in the log also says "on Debian qubes", but the lines below it show that both qubes were created from `fedora-44-xfce`. This is a reliability observation. No security claim is made for it.

## The open pull requests as Debian packages

Eleven trees were built with `dpkg-buildpackage -b` in a Debian trixie container, and all eleven builds succeeded. They are the stock `release4.3` branch (`e1cf5585`) and ten backports, each the changes of one pull request applied on top of that branch. The backports use the heads that the pull requests had on 14 December 2026, and [`logs/pr-debs/heads.txt`](logs/pr-debs/heads.txt) lists each head with its backport.

| Pull request | What the Debian check showed |
|---|---|
| #703, `qubes.ConnectUDP` | installed in two Debian qubes: 20 of 20 datagrams were answered through the forwarded port, and a port that the test policy denies was refused |
| #705, #709, #710, #711 | each build installed in a template clone and a firewall qube booted from it: the runtime files checked match the build, the four units checked are active, 68 allowed and no forbidden packets arrived |
| the same four builds | the three nft rule files of each build pass `nft -c` with nftables 1.1.3, and the DNS redirect rules for both Qubes DNS addresses are present |
| #710 in addition | the table `ip6 qbs-filter` is loaded with both chains set to drop |
| #715 | the table in "Open in qube" above |
| #704, #707, #712, #714 | built only |

The files in the packages built from #712 are identical to the stock build. That pull request is about Arch Linux.

Every list of failed units in the log names `qubes-sync-time`, including those of both stock firewall qubes. That unit sets the clock from the clock qube, and none of the four pull requests above touches it.

## Not rerun, and limits

- The temporary rule that outlives a suspend. The firewall qube has no expiry logic: `qubesagent/firewall.py` on `release4.3` doesn't contain the word "expire". Dom0 decides when a rule ends, so the template of the firewall qube can't change that result.
- Hostile file names over `qubes.OpenInVM`. The receiving tool, [`vm-file-editor`](https://github.com/QubesOS/qubes-core-agent-linux/blob/e1cf5585c03149ec9e331983515b0431779f2da0/qubes-rpc/vm-file-editor.c#L83-L128), refuses a name that contains a slash and replaces every other byte outside `[0-9A-Za-z._+@-]` before the file is opened. This was read in the source, which is the same for both distributions.
- The change that the firewall record proposes, and the pull requests #704, #707, #712 and #714 in a running Debian qube.
- For #709 the log shows the unit `qubes-mount-dirs` as active. Its listing of the mounts is empty, so the record doesn't show them.
- The GNOME and minimal templates. Open-in-qube runs there were not completed.

## Names in the logs

The test qubes had unique names on test systems that other tests share. The logs of the first run show them with the prefix `test-`, and the log of the second run with `check-`.

| Name in the logs | Role |
|---|---|
| `test-d13x` | clone of the Debian 13 Xfce template with the current packages |
| `test-d13x-fix`, `test-d13x-pr705`, `test-d13x-pr709`, `test-d13x-pr710`, `test-d13x-pr711` | clones of `test-d13x`: one with the `Requires=` drop-in, and one with the packages built from each pull request |
| `test-up`, `test-fwd`, `test-fwf` | uplink qube, Debian firewall qube, Fedora firewall qube |
| `test-cd`, `test-cf` | client behind the Debian and behind the Fedora firewall qube |
| `test-src`, `test-dst` | source and target of the open-in-qube runs |
| `test-ka`, `test-kb` | the two qubes of the qrexec and the UDP runs |
| `check-deb`, `check-fed` | the Debian 13 and the Fedora 44 qube of the `.theme` check of the second run |
| `tst`, `req`, `h1` | short tags in file names and test names |

The short tags in the last row replace tags of the same length, so the packet lengths in the captures still fit. Names of earlier audits in section headers were replaced by descriptive words. Host names were replaced as well. `runner.log` leaves out two lines that an unrelated test had written to the shared log. Nothing else was changed.

The two logs under `logs/misc/` are cut from one run log at its section headers.

## Files

- [`logs/net/net-run.log`](logs/net/net-run.log): the four runs of the firewall test script, with the package checks of #705 to #711.
- [`logs/net/`](logs/net/) `*.pcap.txt`: what the uplink qube captured in the last run, one file per test. `probe` is normal operation, and the `req-` files are the four rows of the table above.
- [`logs/net/walk-diff.txt`](logs/net/walk-diff.txt): the difference between the rules and settings of the two firewall qubes, which the `walk-*.txt` files beside it hold in full.
- [`logs/openinvm/`](logs/openinvm/): the open-in-qube runs for the Debian clone and for Fedora 44 Xfce.
- [`logs/misc/qrexec-client-hang.log`](logs/misc/qrexec-client-hang.log), [`logs/misc/connect-udp.log`](logs/misc/connect-udp.log): the qrexec client and the check of #703.
- [`logs/pr-debs/`](logs/pr-debs/): the eleven builds, the tested heads, and which files of each build differ from stock.
- [`logs/setup/`](logs/setup/): the runner log with the system identity and the package check of dom0, and the package list of the Debian clone before and after its update. It also holds the checksums of the 16 Debian packages that updated the clone.
- [`logs/second-pass/theme-mime-spot-check.log`](logs/second-pass/theme-mime-spot-check.log): a check of the second run on the type of a `.theme` file in Debian 13 and in Fedora 44. The output of both parts is cut off inside the listing of the handler file.
- [`scripts/`](scripts/): the scripts that drove the runs.

Models used: tests by Claude Opus 5.5, verification by Gemini 4 Neon, Claude Fable 5.2 and Claude Fable 5.1, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2, revision by Claude Fable 5.1 and Claude Opus 5.5.

Written with AI assistance.
