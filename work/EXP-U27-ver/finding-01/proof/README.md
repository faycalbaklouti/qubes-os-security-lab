# qubes-core-admin: a temporary firewall rule stays enforced after a suspend (live test, with the fix)

**Result: confirmed on stock Qubes OS 4.3.2, and fixed by a small change in qubesd.** A temporary firewall rule
(`expire=`, "Allow full access for N min" in Qube Settings) stayed in the firewall qube after a suspend for as long
as it had left when the system went to sleep, after `qvm-firewall list` had stopped showing it. With the fix dom0
removed it from the firewall qube's QubesDB 0.9 s after the wake-up. With the stock package installed again,
it stayed again.

| Arm | Time asleep (S3) | Rule A had left when the system went to sleep | Rule A left the firewall qube's QubesDB (read in dom0) | Rule A left the firewall qube's nftables | Packets only rule A allowed, reaching the upstream qube after A's end | Rule B (ends 60 s after the wake-up) left QubesDB |
|---|---|---|---|---|---|---|
| Baseline: stock 4.3.53-1, lab A | 237.6 s | 192.1 s | 191.4 s after the wake-up | 191.5 s after the wake-up | 1829 UDP, 366 TCP SYN | 132.8 s after its end |
| With the fix: 4.3.53-3.u27v, lab B | 247.9 s | 201.3 s | 0.9 s after the wake-up | 29.6 s after the wake-up | 17 UDP, 4 TCP SYN | 0.0 s after its end |
| Stock 4.3.53-1 again, lab B | 234.0 s | 187.4 s | 187.1 s after the wake-up | 217.0 s after the wake-up | 417 UDP, 83 TCP SYN | 129.1 s after its end |

Evidence tier: live, two instances of a nested Qubes OS 4.3.2 lab (Xen in KVM, KSM on at L0). The results that
carry the claim differ by minutes; nothing here rests on sub-second timing. Not run on real hardware.

Who is affected: a qube that the user restricts with firewall rules and that holds a temporary exception when the
system is suspended. The Qubes documentation says the firewall fully protects against unintentional leaks by
non-malicious software ("Data leaks", type 3); during that time it does not, and whatever runs in the qube needs
nothing else. The qube gets no more network time than the user granted; it gets the rest of it after the wake-up,
while dom0 shows the rule as ended.

## Check it yourself, and a workaround

```
# dom0; <qube> has firewall rules and sits behind sys-firewall
qvm-firewall <qube> add --before 0 accept expire=+300
systemctl suspend                     # wake the machine more than 5 minutes later
qvm-firewall <qube> list              # the temporary rule is no longer listed
qubesdb-multiread -d sys-firewall /qubes-firewall/$(qvm-prefs <qube> ip)/
```

On an affected system the last command still prints `0000 = action=accept` for the time the rule had left when the
system went to sleep. Workaround until the fix is installed: after a wake-up run `qvm-firewall --reload <qube>`.
In `runs/reverted-stock-labB/` that command removed the entry within 0.3 s.

## What is tested

- Rule A is what Qube Settings writes for "Allow full access for N min": `accept` with an end time. Rule B is
  `accept dst4=198.51.100.78/32` with a later end time. Both sit on top of the client's permanent rules,
  `accept udp 203.0.113.10:9999` and `drop`.
- Topology: client qube, firewall qube (runs `qubes-firewall`), upstream qube (provides network to the firewall
  qube). All three are AppVMs on a clone of `fedora-44-xfce`.
- The client sends ten rounds per second: one UDP packet to the allowed address, one to 198.51.100.77 (allowed
  only by rule A), one to 198.51.100.78 (allowed by A or B), and every fifth round one TCP SYN to
  198.51.100.77:80. Every packet uses a new socket, so each is a new flow. The payload carries a sequence number.
- The upstream qube captures with tcpdump (`upstream.pcap`) and decodes the same packets from an `AF_PACKET`
  socket; dom0 stamps each decoded line (`arrivals.log`). `pcap-check.txt` in each run compares the two records.
- dom0 logs every change of: what `qvm-firewall --raw <client> list` shows (`fwlistwatch.log`), the client's
  entries in the firewall qube's QubesDB (`qdbwatch.log`), and the client's nftables chain in the firewall qube
  (`nftwatch.log`). `tick.log` records the sleep that dom0's kernel booked (CLOCK_BOOTTIME minus CLOCK_MONOTONIC).
- The run: add both rules (A for 300 s, B for 405 s), wait 40 s, `systemctl suspend` in dom0 with an RTC alarm
  set for 45 s after rule A's end, observe for 300 s after the wake-up. `runs/*/L0.log` shows QEMU reporting the
  lab as `suspended` until the alarm woke it.

A run counts when QEMU reported `suspended` until the wake-up, dom0 booked that sleep, and rule A was still
active when the system went to sleep. Every S3 run below counts.

## The three arms

| Arm | Package | Run folder |
|---|---|---|
| Baseline | stock `qubes-core-dom0-4.3.53-1.fc41` as installed from the 4.3.2 image | `runs/baseline-stock-labA/` |
| Patched | `qubes-core-dom0-4.3.53-3.u27v.fc41`, built from tag v4.3.53 plus the commit | `runs/final-patched-labB/` |
| Reverted | the signed stock package installed again (`rpm -K`: digests signatures OK, `rpm -V` clean) | `runs/final-reverted-stock-labB/` |

The test for the three arms is the column "Rule A left the firewall qube's QubesDB": late by the time the rule
had left with the stock package, gone at the wake-up with the fix, late again after the revert.

### Key lines

Stock (baseline); rule A had 192.1 s left when the system went to sleep:

```
tick.log         1797223060.386 RESUMED slept=237.613 last_tick_before_sleep=1797222821.925 wall_step=238.461
fwlistwatch.log  1797223061.065 action=accept dst4=198.51.100.78/32 expire=1797223119;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
qdbwatch.log     1797222774.506 0000 = action=accept;0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
qdbwatch.log     1797223251.825 0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
```

dom0 stopped listing rule A right after the wake-up. The firewall qube kept `0000 = action=accept` for another
191.4 s.

With the fix:

```
tick.log         1797235025.023 RESUMED slept=247.875 last_tick_before_sleep=1797234776.657 wall_step=248.366
fwlistwatch.log  1797235029.390 action=accept dst4=198.51.100.78/32 expire=1797235082;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
qdbwatch.log     1797234678.124 0000 = action=accept;0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
qdbwatch.log     1797235025.945 0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
qdbwatch.log     1797235082.033 0001 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0002 = action=drop;policy = drop;
```

Stock again (reverted); rule A had 187.4 s left when the system went to sleep and stayed in QubesDB for
187.1 s after the wake-up:

```
tick.log         1797236247.042 RESUMED slept=233.970 last_tick_before_sleep=1797236012.557 wall_step=234.486
fwlistwatch.log  1797236247.687 action=accept dst4=198.51.100.78/32 expire=1797236305;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
qdbwatch.log     1797235900.301 0000 = action=accept;0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
qdbwatch.log     1797236434.109 0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
qdbwatch.log     1797236539.071 0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0001 = action=drop;policy = drop;
```

## What the fix does not remove

With the fix, 17 UDP packets and 4 TCP SYNs that rule A no longer allowed still reached the upstream qube,
the last one 25.6 s after the wake-up. dom0 had removed the rule from the firewall qube's QubesDB after 0.9 s;
the firewall qube's nftables followed after 29.6 s (`nftwatch.log`). The fix cannot shorten that part: it acts in
dom0, before the qubes are resumed, and the firewall qube applies the change once it runs again.

Lab B made that part long. From the moment dom0 asked the qubes to suspend, each qube there spent about half of its
CPU time in hardware interrupts and most of the rest waiting for a CPU (`top-e2e-u27v-fw.log` and
`top-e2e-u27v-c1.log` in `runs/final-patched-labB/`: 46 to 52 % `hi`, 37 % `st`), and it stayed that way after the
wake-up (`vcpu-snap.log`: every qube vCPU used about 13 s of CPU per 20 s, against 1 to 2 s before the request). qubesd
logged `qubes.SuspendPost timed out after 60 seconds` for all three qubes
(`runs/patched-long-rule-list-labB/journal-qubesd-tail.txt`), and the client sent 2.2 probe rounds per second
instead of 10 (`logs/send-rate.txt`; lab A after its wake-up: 9.7). dom0 itself was idle. Why the qubes of this
lab instance react to the suspend request like that was not investigated; lab A did not show it. The earlier patched
runs in lab B needed 30.6 s, 39.3 s and 24.5 s for this step. Without any suspend the same firewall qube applies an
update within 0.1 s (`runs/plain-patched-labB/`).

How long this window is on real hardware was not measured.

On 4.3.53 the old timer still fires later and saves the same rules once more. That is what every expiry already
does.

## Earlier runs, made with a first form of the commit

The first form of the commit selected the qubes with a `getattr` test instead of the two `isinstance` lines; the
two calls it makes are the same. Package `qubes-core-dom0-4.3.53-2.u27v`. These runs came first and give the same
result for the QubesDB column:

| Arm | Time asleep (S3) | Rule A had left when the system went to sleep | Rule A left the firewall qube's QubesDB (read in dom0) | Rule A left the firewall qube's nftables | Packets only rule A allowed, reaching the upstream qube after A's end | Rule B (ends 60 s after the wake-up) left QubesDB |
|---|---|---|---|---|---|---|
| first form of the fix (4.3.53-2.u27v) | 214.1 s | 167.5 s | 1.0 s after the wake-up | 30.6 s after the wake-up | 47 UDP, 9 TCP SYN | 0.1 s after its end |
| first form of the fix, first run | 132.5 s | 85.8 s | 0.8 s after the wake-up | 39.3 s after the wake-up | 52 UDP, 11 TCP SYN | 0.2 s after its end |
| first form of the fix, client with 82 rules | 211.7 s | 165.3 s | 0.9 s after the wake-up | 24.5 s after the wake-up | 32 UDP, 6 TCP SYN | 0.1 s after its end |
| stock again after it (workaround run at 100 s) | 227.1 s | 181.5 s | 101.8 s after the wake-up | 117.0 s after the wake-up | 245 UDP, 48 TCP SYN | 42.9 s after its end |

In the last row the test ran the workaround 101.6 s after the wake-up; that is what removed the rule there.

## Must keep working

| Behaviour | Check | Result |
|---|---|---|
| A temporary rule whose end is still ahead at the wake-up keeps working and ends on time | rule B in `runs/final-patched-labB/`: 107 packets to 198.51.100.78 passed between the wake-up and its end, QubesDB entry removed 0.0 s after its end | pass |
| Permanent rules after the resume | `runs/final-patched-labB/`: 1072 packets of the allowed flow after the wake-up; 0 forbidden packets in the last 236 s of the run | pass |
| Suspend and resume complete | the three qubes are `Running` after the wake-up (`states-after-resume.txt`); the capture and probe kept working | pass |
| A qube whose `firewall.xml` cannot be parsed does not stop the resume | a halted qube with a truncated `firewall.xml`: qubesd logged `Failed to expire firewall rules: Premature end of data in tag rule` for it and went on (`journal-qubesd-firewall.txt`); the file was left untouched | pass |
| A temporary rule without any suspend ends at its end time (first form of the commit) | `runs/plain-patched-labB/`: rules of 40 s and 70 s left QubesDB and nftables within 0.1 s of their end; stock for comparison: `runs/plain-stock-labB/` | pass |
| A client with a long rule list (82 rules; first form of the commit): its update for the still-suspended firewall qube (83 QubesDB entries, 5455 bytes of text) is larger than the 4096-byte QubesDB vchan ring and has to queue in dom0; the resume still completes | `runs/patched-long-rule-list-labB/`: rule A left QubesDB 0.9 s after the wake-up, the three qubes are `Running`, rule B stayed valid (156 packets passed) and left QubesDB 0.1 s after its end | pass |
| Unit tests | `checks/build.log`: `qubes.tests.api_internal` and `qubes.tests.firewall` pass with the fix | pass |

## Unit tests and build

`checks/build.log` has the six unit arms: the new test fails on `main` and on the head of
QubesOS/qubes-core-admin#999 without the fix and passes with it on `main`, on v4.3.53 and on #999's head.
`checks/real-save-check.log` runs the two lines of the hook against a real `Firewall` object on the same three
trees. `checks/lint.log`: `black --check -l 80` and `pylint` with the repository's `.pylintrc` are clean on the two
changed files. `checks/cmp-rpm.txt` compares the built package with the signed stock one: `qubes/api/internal.py`,
its test, one man page and the `.pyc` files differ; scriptlets and requirements are identical. The package was
built with `rpmbuild --nodeps` from the repository's spec in a Fedora 41 container. `checks/first-form/` has the
same logs for the first form of the commit.

## Versions

- dom0: Qubes OS 4.3.2, `qubes-core-dom0` 4.3.53-1 (the newest build in the `current` repository; `security-testing`
  has none), Xen 4.19.6-7, kernel 6.18.64-1. `logs/repo-compare.log` compares every installed Qubes package with
  `current` and `security-testing`: the kernel packages are one build behind (6.18.66-2). The list was taken while
  the first patched package was installed, so `qubes-core-dom0` appears in it too. Neither the bug nor the fix
  depends on the kernel version.
- Qubes: `qubes-core-agent` and `qubes-core-agent-networking` 4.3.48-1.fc44, nftables 1.1.6-2.fc44, systemd 259.10-1.fc44.
- The timer code and `SuspendPost` are the same text in v4.3.53 and on `main` e4f81ba1
  (`logs/firewall-timer-identity.txt`); the fix was written on `main` and cherry-picks cleanly onto v4.3.53 and
  `release4.3`.

## Not covered

- Real hardware.
- A wall-clock step while a temporary rule is active (for example a clock correction through the clock qube). The
  timer has the same blind spot there; the fix only acts on resume.
- Lab A's capture file could not be copied out before that lab was removed. Its run keeps the decoded per-packet
  log and tcpdump's packet count (8199, the same as the log). The lab B runs have their pcap files.
- `runs/patched-first-run-labB/upstream.pcap` ends with 711 zero bytes: the qube was stopped while tcpdump was
  still writing.

## Files

- `patch/`: the commit on `main` and the same commit on v4.3.53 (used for the package). `patch/first-form/`: the
  first form.
- `checks/`: unit-test arms, black and pylint, the real-object check, the package comparison and the build scripts.
- `runs/<arm>/`: `summary.txt` (computed by `tools/analyze-f1.py`), `L0.log`, `env.txt`, `events.log`, the watcher
  logs, `arrivals.log`, `upstream.pcap`, `pcap-check.txt`, snapshots of `qvm-firewall` and QubesDB, journals. The two
  `final-*` runs also have `vcpu-snap.log` (CPU time of every vCPU every 5 s) and `top` logs of the qubes (a log
  that is empty could not be fetched: the qube did not answer in time).
- `tools/`: every script used (probe, sniffer, watchers, drivers, analyzers). `tools/first-runs/` has the earlier
  polling watchers used for the baseline and the first patched run, `tools/extra-run/` and `tools/final-run/` the
  additions for the later runs.
- `logs/`: package swaps with hashes, lab boot ids, the repository comparison, the client's send rate per run, the
  host's view of lab B after a wake-up.
- `traces.md`: the main logs of the three arms and the checks in folded blocks. `traces-all.md`: every run's logs.
  In `traces.md` the test's working directory is written `/root/u27v`; the files under `runs/` are verbatim.
