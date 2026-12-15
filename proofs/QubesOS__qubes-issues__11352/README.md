# qubes-issues#11352: a stopped or restarting qubes-firewall doesn't fail closed as documented

A firewall qube forwards the packets of the qubes behind it without applying their rules while its firewall service is stopped or restarting. The [firewall documentation](https://doc.qubes-os.org/en/latest/user/security-in-qubes/firewall.html#where-are-the-rules) says that a stopped service fails closed. With the patch in this folder, none of the test packets passed while the service was stopped or restarting.

No attacker is involved, since stopping or restarting the service takes root in the firewall qube. So this is a mismatch between the documentation and the service. Whether the code or the documentation should change is for the maintainers to decide. Until 14 December 2026 this page described the result as a leak. That reading was wrong, and the measurements are unchanged.

Both records here are from Qubes OS 4.3.2 on physical hardware. The logs of the first one are [`fw05-before.txt`](fw05-before.txt) and [`fw05-after.txt`](fw05-after.txt).

Issue: [QubesOS/qubes-issues#11352](https://github.com/QubesOS/qubes-issues/issues/11352), filed by emanruse. The audit's [reply on the issue](https://github.com/QubesOS/qubes-issues/issues/11352#issuecomment-7687829732) gives the corrected reading, and [advisory 05](../../advisories/02-outside-threat-model-worth-fixing/05-LOW-qubes-firewall-stop-and-restart-ip-leak.md) is the tracker page for it. No pull request had been opened when checked on 15 December 2026.

## First record: shipped package against a patched RPM

Advisory 05 cites this record, and so does the audit's comment on `QubesOS/qubes-issues#11352`.

With the shipped `qubes-core-agent-4.3.48`, stopping the service deletes its nftables tables. The command is `systemctl stop qubes-firewall` in the firewall qube, and the deleted tables are the `qubes-firewall` ones. A qube whose only `qvm-firewall` rule is `drop` then gets its packets forwarded upstream. A burst of `systemctl restart` also lets packets through.

The patch is [`0001-qubes-firewall-keep-forwarding-filtered-while-the-se.patch`](0001-qubes-firewall-keep-forwarding-filtered-while-the-se.patch), with 2 files and 16+/4-. With it, the tables stay in place on stop, with their `policy drop` forward chain, so new connections are dropped. `init()` replaces the tables in one nft transaction.

### Result

The client qube has the single rule `drop`. It sends to `198.51.100.77`: UDP 53531 and a TCP SYN to port 80. `tcpdump` in the upstream qube counts what arrives.

| Step | shipped 4.3.48 | patched |
|---|---|---|
| A. service running | 0 packets | 0 packets |
| B. after `systemctl stop qubes-firewall` | **6 packets** | 0 packets |
| C. `systemctl start` again | 0 packets | 0 packets |
| D. 5x `systemctl restart` while sending every 20 ms | **8 packets** | 0 packets |
| E1. regression: rule `accept`, service running | 6 packets | 6 packets |
| E2. regression: rule `drop` again | 0 packets | 0 packets |

The patched package is `4.3.48-1.b2b.fix05`. The 6 packets of step B are all 3 UDP and 3 SYN packets that were sent. In step B, dom0 still lists the `drop` rule: `qvm-firewall <client> list`.

An extra check is in `fw05-extra-*.txt`. After `kill -9` of the service, it comes back through `Restart=on-failure`. The shipped package then adds a second copy of the base rules and of every `jump` in the existing tables. With the patch the tables are replaced, so there are no duplicates. This is a side effect, not a leak.

### Trade-off

With the patch, a stopped `qubes-firewall` blocks new connections from all qubes behind the firewall qube. Established ones keep working through `ct state established,related accept`. That is what the [firewall documentation](https://doc.qubes-os.org/en/latest/user/security-in-qubes/firewall.html#where-are-the-rules) already says: "If the service is stopped ... the firewall will fail closed". To lift all filtering on purpose, a user would now have to delete the tables by hand.

### Environment

- Qubes OS 4.3.2 on physical hardware, with Xen 4.19.6 and dom0 kernel 6.18.66-2.qubes.fc41.
- dom0 has `qubes-core-dom0-4.3.53-1.fc41`. The dom0 boot_id is `ef0697c8-6fe4-404b-a5cb-a2e10a927de9`.
- KSM was off. The packet counts during the restarts depend on the timing of the probes.
- Topology: client qube -> firewall qube -> upstream qube. The firewall qube provides network, with `qubes-firewall` enabled by Qubes OS. The upstream qube provides network and runs `tcpdump` on all interfaces.
- All three are from clones of `fedora-44-xfce`. `tcpdump-4.99.6-3.fc44` was added to the clone for the capture.
- Stock: the shipped `qubes-core-agent-4.3.48-1.fc44`. Its `firewall.py` has md5 `afb7ff8bb317bc5d9b07bda09a6d7b70`.
- Patched: `qubes-core-agent-4.3.48-1.b2b.fix05.fc44`. It was built from tag `v4.3.48` (`e1cf5585`) plus the patch. The build used `rpm_spec/core-agent.spec.in` in a `fedora:44` container.
- The patched package was installed in a second template clone with `rpm -Uvh --oldpackage`. Its `firewall.py` has md5 `e9725c868dda55e83dc31b5bcfa48265`.
- The patch applies unchanged to `main` (`573c5c05`).
- Unit tests: on `v4.3.48` + patch, `qubesagent/test_firewall.py` passes 22/22. The log is [`unit-firewall.txt`](unit-firewall.txt).
- [`unit-main.txt`](unit-main.txt) ran on `main` with this patch and a second commit, the IPv6 fix of [another record](../QubesOS__qubes-core-agent-linux__ipv6-nexthdr-padn/README.md). With both, the tests pass 22/22. Unpatched `main` fails three of the updated tests. Two belong to this patch: `test_006_init` and `test_007_cleanup`. The third, `test_003_prepare_rules6`, belongs to the IPv6 commit.

### Files

- [`fw05-before.txt`](fw05-before.txt) and [`fw05-after.txt`](fw05-after.txt): steps A-E.
- [`fw05-extra-before.txt`](fw05-extra-before.txt) and [`fw05-extra-after.txt`](fw05-extra-after.txt): the crash-restart check.
- [`0001-qubes-firewall-keep-forwarding-filtered-while-the-se.patch`](0001-qubes-firewall-keep-forwarding-filtered-while-the-se.patch): the patch.
- [`setup-fw.sh`](setup-fw.sh) and [`run-fw05.sh`](run-fw05.sh): the setup and the main run.
- [`run-fw05-extra.sh`](run-fw05-extra.sh) and [`send.py`](send.py): the extra check and the sender.
- [`build.sh`](build.sh): fetches the sources and applies the patches.
- [`runbuilds.sh`](runbuilds.sh): starts one Fedora container per package.
- [`inner.sh`](inner.sh): builds the RPM inside that container.

### Not covered

- Only IPv4 was captured. The patch handles the `ip6` table the same way, and the unit tests cover that.
- The interaction with [QubesOS/qubes-core-agent-linux#680](https://github.com/QubesOS/qubes-core-agent-linux/pull/680) was not tested. That PR sets `KillMode=mixed` and also tests the `cleanup()` input. Whichever merges second needs a one-line test update.

All throwaway qubes were removed afterwards.

## Second record: the same test with the change applied to the installed file

This record was published on 12 December 15:33 UTC under the same folder name (`1bca169`), and it replaced the files of the first record until 14 December 2026. Both records are here now. Its files are the dom0 script, the log of part A, and the `netns-*` and `unittest-*` files.

It is the end-to-end record for the fix on branch `i5-stop-keep-drop` of `QubesOS/qubes-core-agent-linux`. The base is `main` 573c5c057134b6966c2d507e671d7f55dfbd5e1b. It names the patch `0001-qubes-firewall-keep-forwarding-blocked-while-stopped.patch`. A file of that name is not in this folder. The log shows the diff that was applied.

### Result

The run was on 12 December 2026, with Qubes OS 4.3 on physical hardware and real Xen. The table counts UDP packets from a qube that reached the stand-in uplink qube.

| Step | stock 4.3.48 | with the fix |
|---|---|---|
| rule `accept`, service running (normal use) | 1 | 1 |
| rule `drop`, service running | 0 | 0 |
| rule `drop`, `systemctl stop qubes-firewall` | **1** | 0 |
| rule `drop`, service started again | 0 | 0 |
| rule `drop`, 5 restarts during 12 s of 50 ms probes | **6** | 0 |
| rule `accept` again after the restarts (regression) | 1 | 1 |

After `systemctl stop`, the stock code has deleted both tables of the service. They are `table ip qubes-firewall` and `table ip6 qubes-firewall`. With the fix both tables stay, as `nft list tables` in the log shows. `qubes-firewall` logged no warnings in either run.

### Environment

- Qubes OS 4.3.2 on physical hardware, with dom0 kernel `6.18.66-2.qubes.fc41` and KSM off. The packet counts during the restarts depend on the timing of the probes.
- dom0 packages: `qubes-core-dom0-4.3.53-1.fc41` and `xen-runtime-4.19.6-7.fc41`.
- Test qubes: three throwaway app qubes on `fedora-44-xfce`. The template has `qubes-core-agent-networking-4.3.48-1.fc44` and `nftables-1.1.6-2.fc44`.
- Topology: client -> net qube running `qubes-firewall` -> stand-in uplink qube. The uplink qube counts arriving packets with an nft counter in prerouting.
- The machine has no real network for qubes, so nothing left it.
- The installed `qubesagent/firewall.py` has md5 `afb7ff8bb317bc5d9b07bda09a6d7b70`. It was byte-identical to upstream `main` 573c5c0 and `release4.3`.
- The fix was applied to that file inside the net qube. The log shows the diff. The net qube's root volume is discarded when it shuts down.

### Files

- [`e2e-fw.sh`](e2e-fw.sh): the script that ran in dom0. It has parts A and B, and part A is this issue.
- [`e2e-fw-partA.log`](e2e-fw-partA.log): the full output of the run behind the table above (part A). Part B of that same run was disrupted by another test that restarted qubesd. It is published separately, for the IPv6 item.
- [`netns-pre-fix.log`](netns-pre-fix.log) and [`netns-post-fix.log`](netns-post-fix.log): the same scenario in network namespaces, as supporting evidence. They call the real `init()` and `apply_rules()` against nft 1.0.9. Then they call `cleanup()` with the same nft. The script is [`netns_stop_restart.py`](netns_stop_restart.py).
- [`unittest-pre-fix.log`](unittest-pre-fix.log): the upstream unit tests on `main`, with the updated test file. Two of the 22 tests fail: `test_006_init` and `test_007_cleanup`.
- [`unittest-post-fix.log`](unittest-post-fix.log): the same 22 tests of `qubesagent/test_firewall.py` pass with the fix.

### Not covered

- An RPM built from the branch was not installed. The changed lines were applied to the installed file, and the log shows the diff.
- Debian templates were not run end to end. They use the same Python file and the same nft rules.
- [QubesOS/qubes-issues#10859](https://github.com/QubesOS/qubes-issues/issues/10859), an error message on stop on Fedora 43, was not reproduced or addressed.

Models used: tests by Claude Opus 5.5 (first record) and an unrecorded model, text by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

Written with AI assistance.
