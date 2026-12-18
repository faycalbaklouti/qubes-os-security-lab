# QubesOS/qubes-core-admin#1036: a temporary firewall rule stays enforced after a suspend (live test with the fix)

After resume, the firewall qube kept a temporary rule for as long as it had left at suspend. Meanwhile `qvm-firewall list` in dom0 had stopped showing it. Such a rule comes from `expire=` in `qvm-firewall`, or from "Allow full access for N min" in Qube Settings. With the fix, dom0 removed the rule from the QubesDB of the firewall qube 0.9 s after the wake-up. Reinstalling the stock package brought the bug back. The bug was confirmed on stock Qubes OS 4.3.2. The fix is in qubesd. The decisive log lines are [below](#key-lines), and each run has its own folder under [runs/](runs/).

The fix is QubesOS/qubes-core-admin#1036, still open on 18 Dec 2026. Its description links [the live test of the commits that ship](../QubesOS__qubes-core-admin__1036-r3/README.md) instead of this page. This page tested a backport of the commit to `v4.3.53` as it was on 14 Dec.

Systems A and B (`labA` and `labB` in folder names) ran Qubes OS 4.3.2 nested under KVM. KSM was on at the KVM host, but the results that carry the claim differ by minutes, and nothing here rests on sub-second timing. Nothing ran on real hardware.

## Who is affected

A qube that the user restricts with firewall rules, and that holds a temporary exception when the system is suspended. The Qubes documentation says that the firewall fully protects against unintentional leaks by non-malicious software ("Data leaks", type 3). During that time it does not, and whatever runs in the qube needs nothing else. The qube gets no more network time than the user granted. It gets the rest of that time after the wake-up, while dom0 shows the rule as ended.

## Result

Rule A expires during sleep. Rule B expires 60 s after wake-up.

| | Stock | Fix | Stock again |
|---|---|---|---|
| Package | 4.3.53-1 | 4.3.53-3.u27v | 4.3.53-1 |
| System | A | B | B |
| Time asleep (S3), s | 237.6 | 247.9 | 234.0 |
| Time left on rule A at suspend, s | 192.1 | 201.3 | 187.4 |
| Rule A left the QubesDB of the firewall qube (read in dom0), s after the wake-up | 191.4 | 0.9 | 187.1 |
| Rule A left the nftables of the firewall qube, s after the wake-up | 191.5 | 29.6 | 217.0 |
| Packets allowed only by rule A that reached the upstream qube after A expired | 1829 UDP, 366 TCP SYN | 17 UDP, 4 TCP SYN | 417 UDP, 83 TCP SYN |
| Rule B left QubesDB, s after its end | 132.8 | 0.0 | 129.1 |

The QubesDB row determines the result.

## Check it yourself, and a workaround

```sh
# dom0; <qube> has firewall rules and sits behind sys-firewall
qvm-firewall <qube> add --before 0 accept expire=+300
systemctl suspend                     # wake the machine more than 5 minutes later
qvm-firewall <qube> list              # the temporary rule is no longer listed
qubesdb-multiread -d sys-firewall /qubes-firewall/$(qvm-prefs <qube> ip)/
```

On an affected system, the last command still prints `0000 = action=accept` for the time the rule had left when the system went to sleep. Until the fix is installed, run `qvm-firewall --reload <qube>` after a wake-up as a workaround. In `runs/reverted-stock-labB/`, that command removed the entry within 0.3 s.

## What is tested

- Rule A is what Qube Settings writes for "Allow full access for N min": `accept` with an end time. Rule B is `accept dst4=198.51.100.78/32` with a later end time. Both sit on top of the permanent rules of the client, `accept udp 203.0.113.10:9999` and `drop`.
- Topology: a client qube, a firewall qube that runs `qubes-firewall`, and an upstream qube that provides network to the firewall qube. All three are app qubes on a clone of `fedora-44-xfce`.
- The client sends ten rounds per second. Each round sends one UDP packet to the allowed address, one to 198.51.100.77, which only rule A allows, and one to 198.51.100.78, which A or B allows. Every fifth round also sends one TCP SYN to 198.51.100.77:80. Every packet uses a new socket, so each one is a new flow, and the payload carries a sequence number.
- The upstream qube captures with tcpdump (`upstream.pcap`) and decodes the same packets from an `AF_PACKET` socket. dom0 stamps each decoded line (`arrivals.log`), and `pcap-check.txt` in each run compares the two records.
- dom0 logs changes to:
  - what `qvm-firewall --raw <client> list` shows, in `fwlistwatch.log`
  - the entries of the client in the QubesDB of the firewall qube, in `qdbwatch.log`
  - the nftables chain of the client in the firewall qube, in `nftwatch.log`
- `tick.log` records the sleep that the kernel of dom0 booked, as CLOCK_BOOTTIME minus CLOCK_MONOTONIC.
- The run adds both rules, A for 300 s and B for 405 s, and waits 40 s. Then it runs `systemctl suspend` in dom0, with an RTC alarm set for 45 s after the end of rule A, and observes for 300 s after the wake-up. `runs/*/L0.log` shows QEMU reporting the system as `suspended` until the alarm woke it.

A run counts if QEMU reported `suspended` until wake-up, dom0 recorded the sleep and rule A was active at suspend. Every S3 run on this page counts.

## The three runs

- Baseline: the stock `qubes-core-dom0-4.3.53-1.fc41`, as installed from the 4.3.2 image, in `runs/baseline-stock-labA/`.
- Patched: `qubes-core-dom0-4.3.53-3.u27v.fc41`, built from the tag v4.3.53 plus the commit, in `runs/final-patched-labB/`.
- Reverted: the signed stock package installed again, in `runs/final-reverted-stock-labB/`. `rpm -K` reported digests signatures OK, and `rpm -V` was clean.

### Key lines

Stock, the baseline. Rule A had 192.1 s left when the system went to sleep:

```text
tick.log         1797223060.386 RESUMED slept=237.613 last_tick_before_sleep=1797222821.925 wall_step=238.461
fwlistwatch.log  1797223061.065 action=accept dst4=198.51.100.78/32 expire=1797223119;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
qdbwatch.log     1797222774.506 0000 = action=accept;0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
qdbwatch.log     1797223251.825 0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
```

dom0 stopped listing rule A right after the wake-up. The firewall qube kept `0000 = action=accept` for another 191.4 s.

With the fix:

```text
tick.log         1797235025.023 RESUMED slept=247.875 last_tick_before_sleep=1797234776.657 wall_step=248.366
fwlistwatch.log  1797235029.390 action=accept dst4=198.51.100.78/32 expire=1797235082;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
qdbwatch.log     1797234678.124 0000 = action=accept;0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
qdbwatch.log     1797235025.945 0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
qdbwatch.log     1797235082.033 0001 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0002 = action=drop;policy = drop;
```

Stock again, after the revert. Rule A had 187.4 s left when the system went to sleep, and it stayed in QubesDB for 187.1 s after the wake-up:

```text
tick.log         1797236247.042 RESUMED slept=233.970 last_tick_before_sleep=1797236012.557 wall_step=234.486
fwlistwatch.log  1797236247.687 action=accept dst4=198.51.100.78/32 expire=1797236305;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
qdbwatch.log     1797235900.301 0000 = action=accept;0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
qdbwatch.log     1797236434.109 0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
qdbwatch.log     1797236539.071 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;
```

## What the fix does not remove

With the fix, 17 UDP packets and 4 TCP SYNs that rule A no longer allowed still reached the upstream qube. The last one arrived 25.6 s after the wake-up. dom0 had removed the rule from the QubesDB of the firewall qube after 0.9 s, and the nftables of the firewall qube followed after 29.6 s (`nftwatch.log`). The fix cannot shorten that part. It acts in dom0, before the qubes are resumed, and the firewall qube applies the change once it runs again.

System B made that part long. From the moment dom0 asked the qubes to suspend, each qube there spent about half of its CPU time in hardware interrupts and most of the rest waiting for a CPU. The top logs of the firewall qube and of the client show 46 to 52 % `hi` and 37 % `st`. They are `top-e2e-u27v-fw.log` and `top-e2e-u27v-c1.log`, in the folder of the final patched run. It stayed that way after the wake-up. In `vcpu-snap.log`, every vCPU of a qube used about 13 s of CPU per 20 s, against 1 to 2 s before the request.

qubesd logged `qubes.SuspendPost timed out after 60 seconds` for all three qubes (`runs/patched-long-rule-list-labB/journal-qubesd-tail.txt`). The client sent 2.2 probe rounds per second instead of 10 (`logs/send-rate.txt`), against 9.7 on system A after its wake-up. dom0 itself was idle. The cause was not investigated. Only system B showed this.

The earlier patched runs on system B needed 30.6 s, 39.3 s and 24.5 s for this step. Without any suspend, the same firewall qube applies an update within 0.1 s (`runs/plain-patched-labB/`). How long this window is on real hardware was not measured.

On 4.3.53 the old timer still fires later and saves the same rules once more. That is what every expiry already does.

## Earlier runs, made with a first form of the commit

The first form used `getattr` instead of the two `isinstance` lines to select qubes. Both forms make the same two calls. Its package was `qubes-core-dom0-4.3.53-2.u27v`. These earlier runs give the same QubesDB result.

| | First form | First run | 82 rules | Stock again |
|---|---|---|---|---|
| Time asleep (S3), s | 214.1 | 132.5 | 211.7 | 227.1 |
| Time left on rule A at suspend, s | 167.5 | 85.8 | 165.3 | 181.5 |
| Rule A left the QubesDB of the firewall qube (read in dom0), s after the wake-up | 1.0 | 0.8 | 0.9 | 101.8 |
| Rule A left the nftables of the firewall qube, s after the wake-up | 30.6 | 39.3 | 24.5 | 117.0 |
| Packets allowed only by rule A that reached the upstream qube after A expired | 47 UDP, 9 TCP SYN | 52 UDP, 11 TCP SYN | 32 UDP, 6 TCP SYN | 245 UDP, 48 TCP SYN |
| Rule B left QubesDB, s after its end | 0.1 | 0.2 | 0.1 | 42.9 |

The second and third columns also use the first form: its first run and a client with 82 rules. The last column is the stock package again after it, the workaround run at 100 s. The test ran the workaround 101.6 s after wake-up. It removed the rule.

## Must keep working

Every check passed.

| Behaviour | Check and result |
|---|---|
| A rule still valid at wake-up keeps working and expires on time | rule B in `runs/final-patched-labB/`: 107 packets to 198.51.100.78 passed between the wake-up and its end, and its QubesDB entry was removed 0.0 s after its end |
| Permanent rules after the resume | `runs/final-patched-labB/`: 1072 packets of the allowed flow after the wake-up, and 0 forbidden packets in the last 236 s of the run |
| Suspend and resume complete | the three qubes are `Running` after the wake-up (`states-after-resume.txt`), and the capture and the probe kept working |
| A qube whose `firewall.xml` cannot be parsed does not stop the resume | a halted qube with a truncated `firewall.xml`: qubesd logged `Failed to expire firewall rules: Premature end of data in tag rule` for it and went on (`journal-qubesd-firewall.txt`), and the file was left untouched |
| Without suspend, a temporary rule expires on time (first form of the commit) | `runs/plain-patched-labB/`: rules of 40 s and 70 s left QubesDB and nftables within 0.1 s of their end. The stock run for comparison is `runs/plain-stock-labB/` |
| A client with a long rule list completes the resume (82 rules, first form of the commit) | `runs/patched-long-rule-list-labB/`: rule A left QubesDB 0.9 s after the wake-up, the three qubes are `Running`, and rule B stayed valid (156 packets passed) and left QubesDB 0.1 s after its end |
| Unit tests | `checks/build.log`: `qubes.tests.api_internal` and `qubes.tests.firewall` pass with the fix |

That client's update to the suspended firewall qube has 83 QubesDB entries and 5455 bytes of text. That is larger than the QubesDB vchan ring of 4096 bytes, so the update has to queue in dom0.

## Unit tests and build

`checks/build.log` has the six unit test runs. The new test fails on `main` and on the head of QubesOS/qubes-core-admin#999 without the fix. It passes with the fix on `main`, on v4.3.53 and on the head of #999. `checks/real-save-check.log` runs the two lines of the hook against a real `Firewall` object on the same three trees.

The lint log, [checks/lint.log](checks/lint.log), shows `black --check -l 80` and pylint with the `.pylintrc` of the repository clean on the two changed files. `checks/cmp-rpm.txt` compares the built package with the signed stock one. `qubes/api/internal.py`, its test, one man page and the `.pyc` files differ, and the scriptlets and requirements are identical. The package was built with `rpmbuild --nodeps` from the spec of the repository in a Fedora 41 container. `checks/first-form/` has the same logs for the first form of the commit.

## Versions

- dom0: Qubes OS 4.3.2 with `qubes-core-dom0` 4.3.53-1, Xen 4.19.6-7 and kernel 6.18.64-1. That package was the newest build in the current repository, and security-testing had none.
- [logs/repo-compare.log](logs/repo-compare.log) compares every installed Qubes package with the current and security-testing repositories. The kernel packages are one build behind (6.18.66-2). The list was taken while the first patched package was installed, so `qubes-core-dom0` appears in it too. Neither the bug nor the fix depends on the kernel version.
- Qubes: `qubes-core-agent` and `qubes-core-agent-networking` 4.3.48-1.fc44, nftables 1.1.6-2.fc44, systemd 259.10-1.fc44.
- The timer code and `SuspendPost` are the same text in v4.3.53 and on main at e4f81ba1, as [logs/firewall-timer-identity.txt](logs/firewall-timer-identity.txt) shows. The fix was written on `main`, and it cherry-picks cleanly onto v4.3.53 and `release4.3`.

## Not covered

- Real hardware.
- A step of the wall clock while a temporary rule is active, for example a clock correction through the clock qube. The timer has the same blind spot there, and the fix acts only on resume.
- The capture file of system A could not be copied out before that system was removed. Its run keeps the decoded log of each packet and the packet count of tcpdump (8199, the same as the log). The runs on system B have their pcap files.
- `runs/patched-first-run-labB/upstream.pcap` ends with 711 zero bytes, because the qube was stopped while tcpdump was still writing.

## Files

- [patch/](patch/): the commit on `main` and the same commit on v4.3.53, which the package used. [patch/first-form/](patch/first-form/) has the first form.
- [checks/](checks/): the unit test runs, black and pylint, the check against a real object, the package comparison and the build scripts.
- [runs/](runs/): one folder per run. The `summary.txt` in each is computed by `tools/analyze-f1.py`. The other files are `L0.log`, `env.txt`, `events.log`, the watcher logs, `arrivals.log`, `upstream.pcap`, `pcap-check.txt`, snapshots of `qvm-firewall` and QubesDB, and journals. The two final runs also have `vcpu-snap.log`, the CPU time of every vCPU every 5 s, and `top` logs of the qubes. A `top` log that is empty could not be fetched, because the qube did not answer in time.
- [tools/](tools/): every script used, the probe, the sniffer, the watchers, the drivers and the analyzers. `tools/first-runs/` has the earlier polling watchers of the baseline and of the first patched run. `tools/extra-run/` and `tools/final-run/` have the additions for the later runs.
- [logs/](logs/): the package swaps with their hashes and the boot ids of both systems. It also has the comparison of repositories, the send rate of the client per run, and the view of system B from its host after a wake-up.
- [traces.md](traces.md): the main logs of the three runs and the checks, in folded blocks. It writes the working directory of the test as `/root/u27v`, while the files under `runs/` are unedited.
- [traces-all.md](traces-all.md): the logs of every run.

Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier steps by models this record does not name.

Written with AI assistance.
