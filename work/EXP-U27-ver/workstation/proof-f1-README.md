# qubes-core-admin: a temporary firewall rule stays enforced after a suspend (live test, with the fix)

**Result: confirmed on stock Qubes OS 4.3.2, and fixed by a small change in qubesd.** A temporary firewall rule
(`expire=`, "Allow full access for N min" in Qube Settings) stayed in the firewall qube for as long as the system
had slept, after `qvm-firewall list` had stopped showing it. With the fix the rule left the firewall qube's QubesDB
one second after the wake-up. With the stock package installed again, the rule stayed again.

| | Stock `qubes-core-dom0` 4.3.53-1 | With the fix (4.3.53-2.u27v) | Stock again |
|---|---|---|---|
| Time asleep (S3) | 237.6 s | 214.1 s | 227.1 s |
| Rule A had left when the system went to sleep | 192.1 s | 167.5 s | 181.5 s |
| Rule A removed from the firewall qube's QubesDB (read in dom0), after the wake-up | 191.4 s | 1.0 s | still there after 100 s; removed by the workaround at 101.6 s |
| Packets that rule A no longer allows, reaching the upstream qube after A's end | 1829 UDP, 366 TCP SYN | 47 UDP, 9 TCP SYN, the last one 27.2 s after the wake-up | 245 UDP, 48 TCP SYN |
| Rule B (ends 60 s after the wake-up) removed from QubesDB | 132.8 s late | on time (0.1 s) | 42.9 s late (by the workaround) |
| Lab | A | B | B |

Two more runs with the patched package gave the same result for that row: 0.8 s and 0.9 s
(`runs/patched-first-run-labB/`, `runs/patched-long-rule-list-labB/`).

Evidence tier: live, two instances of a nested Qubes OS 4.3.2 lab (Xen in KVM, KSM on at L0). The results that
carry the claim differ by minutes; nothing here rests on sub-second timing. Not run on real hardware.

Who is affected: a qube that the user restricts with firewall rules and that holds a temporary exception when the
system is suspended. Software in that qube needs nothing else. It gets no more network time than the user granted;
it gets the rest of it after the wake-up, while dom0 shows the rule as ended.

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
In the reverted arm below that command removed the entry within 0.3 s (`runs/reverted-stock-labB/`).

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
- The run: add both rules, wait 40 s, `systemctl suspend` in dom0 with an RTC alarm set for 45 s after rule A's
  end, observe for 260 to 300 s after the wake-up. `runs/*/L0.log` shows QEMU reporting the lab as `suspended`
  until the alarm woke it.

A run counts when QEMU reported `suspended` until the wake-up, dom0 booked that sleep, and rule A was still
active when the system went to sleep. All four S3 runs below count.

## The three arms

| Arm | Package | Run folder |
|---|---|---|
| Baseline | stock `qubes-core-dom0-4.3.53-1.fc41` as installed from the 4.3.2 image | `runs/baseline-stock-labA/` |
| Patched | `qubes-core-dom0-4.3.53-2.u27v.fc41`, built from tag v4.3.53 plus the commit | `runs/patched-labB/` (and `runs/patched-first-run-labB/`) |
| Reverted | the signed stock package installed again (`rpm -K`: digests signatures OK, `rpm -V` clean) | `runs/reverted-stock-labB/` |

The test for the three arms is the row "rule A removed from the firewall qube's QubesDB": late by the time that
was left with the stock package, gone at the wake-up with the fix, late again after the revert.

### Key lines

Stock (baseline). The system woke at 1797223060.4 after 237.6 s; rule A's end was 1797223014:

```
tick.log         1797223060.386 RESUMED slept=237.613 last_tick_before_sleep=1797222821.925
fwlistwatch.log  1797223061.065 action=accept dst4=198.51.100.78/32 expire=1797223119;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
qdbwatch.log     1797222774.506 0000 = action=accept;0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
qdbwatch.log     1797223251.825 0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
```

dom0 stopped listing rule A 0.7 s after the wake-up. The firewall qube kept `0000 = action=accept` for another
191 s, which is the 192 s the rule had left when the system went to sleep.

With the fix. The system woke at 1797226836.1 after 214.1 s; rule A's end was 1797226789:

```
tick.log         1797226836.101 RESUMED slept=214.055 last_tick_before_sleep=1797226621.515
qdbwatch.log     1797226837.071 0001 = action=accept dst4=198.51.100.78/32;0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
qdbwatch.log     1797226894.059 0001 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0002 = action=drop;policy = drop;
```

Rule A left QubesDB 1.0 s after the wake-up, and rule B left it at its own end time (1797226894).

Stock again (reverted). The system woke at 1797228062.1 after 227.1 s; rule A's end was 1797228016:

```
fwlistwatch.log  1797228062.537 action=accept dst4=198.51.100.78/32 expire=1797228121;action=accept proto=udp dst4=203.0.113.10/32 dstports=9999-9999;action=drop;
events.log       1797228163.703 workaround: qvm-firewall --reload e2e-u27v-c1
qdbwatch.log     1797228163.930 0002 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999;0003 = action=drop;policy = drop;
```

Rule A was still in QubesDB 101 s after the wake-up, when the test ran the workaround.

## What the fix does not remove

With the fix, 47 UDP packets and 9 TCP SYNs that rule A no longer allowed still reached the upstream qube, all
within 27.2 s of the wake-up. dom0 had removed the rule from the firewall qube's QubesDB after 1.0 s, but the
firewall qube, resumed at the same moment as its client, changed its nftables rules only 30.6 s after the wake-up
(`nftwatch.log`). The fix cannot shorten that part: it acts in dom0, before the qubes run again.

Lab B made that part long. From the suspend request to the end of each run its qubes burned CPU on every virtual
CPU: in `runs/patched-long-rule-list-labB/` each qube vCPU used about 110 s of CPU in the 172 s after the wake-up
(`diag-after-resume.txt`, `diag-resume-plus-100.txt`; host view in `logs/labB-after-resume-host-cpu.txt`), a qrexec
call into the client timed out in the first 15 s after the wake-up, and the client sent 2 to 4 probe rounds per
second instead of 10 (`logs/send-rate.txt`). dom0 itself was not affected. Lab A did not behave like this: after its wake-up the
client kept its 10 rounds per second. The three patched runs in lab B needed 30.6 s, 39.3 s and 24.5 s for this
step. Without any suspend the same firewall qube applies an update within 0.1 s (`runs/plain-patched-labB/`).

How long this window is on real hardware was not measured.

On 4.3.53 the old timer still fires later and saves the same rules once more (`qdbwatch.log` at 1797227003,
entries renumbered, same content). That is what every expiry already does.

## Must keep working (checked with the patched package)

| Behaviour | Check | Result |
|---|---|---|
| A temporary rule without any suspend ends at its end time | `runs/plain-patched-labB/`: rules of 40 s and 70 s left QubesDB and nftables within 0.1 s of their end; stock for comparison: `runs/plain-stock-labB/` | pass |
| A temporary rule whose end is still ahead at the wake-up keeps working and ends on time | rule B in `runs/patched-labB/`: 115 packets to 198.51.100.78 passed between the wake-up and its end, QubesDB entry removed 0.1 s after its end | pass |
| Permanent rules after the resume | 931 packets of the allowed flow after the wake-up; no forbidden packet in the last 237 s of the run | pass |
| Suspend and resume complete | the three qubes are `Running` after the wake-up (`states-after-resume.txt`); the capture and probe kept working | pass |
| A qube whose `firewall.xml` cannot be parsed does not stop the resume | a halted qube with a truncated `firewall.xml`: qubesd logged `Failed to expire firewall rules: Premature end of data in tag rule` for it and went on (`journal-qubesd-firewall.txt`); the file was left untouched | pass |
| A client with a long rule list (82 rules): its update for the still-paused firewall qube (83 QubesDB entries, 5455 bytes of text) is larger than the 4096-byte QubesDB vchan ring and has to queue in dom0; the resume still completes | `runs/patched-long-rule-list-labB/`: rule A left QubesDB 0.9 s after the wake-up, the three qubes are `Running`, rule B stayed valid (156 packets passed) and left QubesDB 0.1 s after its end | pass |
| Unit tests | `checks/build.log`: `qubes.tests.api_internal` and `qubes.tests.firewall` pass with the fix | pass |

## Unit tests and build

`checks/build.log` has the six unit arms: the new test fails on `main` and on the head of
QubesOS/qubes-core-admin#999 without the fix and passes with it on `main`, on v4.3.53 and on #999's head.
`checks/real-save-check.log` runs the two lines of the hook against a real `Firewall` object on the same three
trees. `checks/cmp-rpm.txt` compares the built package with the signed stock one: `qubes/api/internal.py`, its
test, one man page and the `.pyc` files differ; scriptlets and requirements are identical. The package was built
with `rpmbuild --nodeps` from the repository's spec in a Fedora 41 container.

## Versions

- dom0: Qubes OS 4.3.2, `qubes-core-dom0` 4.3.53-1 (the newest build in the `current` repository; `security-testing`
  has none), Xen 4.19.6-7, kernel 6.18.64-1. `logs/repo-compare.log` compares every installed Qubes package with
  `current` and `security-testing`: only the kernel packages are one build behind (6.18.66-2). Neither the bug nor
  the fix depends on the kernel version.
- Qubes: `qubes-core-agent` and `qubes-core-agent-networking` 4.3.48-1.fc44, nftables 1.1.6-2.fc44, systemd 259.10-1.fc44.
- The code under test is unchanged between v4.3.53 and `main` e4f81ba1 in the lines involved
  (`logs/source-identity.log`); the fix was written on `main` and cherry-picks cleanly onto v4.3.53 and `release4.3`.

## Not covered

- Real hardware.
- A wall-clock step while a temporary rule is active (for example a clock correction through the clock qube). The
  timer has the same blind spot there; the fix only acts on resume.
- Lab A's capture file could not be copied out before that lab was removed. Its run keeps the decoded per-packet
  log and tcpdump's packet count (8199, the same as the log). The three lab B runs have their pcap files.
- `runs/patched-first-run-labB/upstream.pcap` ends with 711 zero bytes: the qube was stopped while tcpdump was
  still writing.

## Files

- `patch/`: the commit on `main` and the same commit on v4.3.53 (used for the package).
- `checks/`: unit-test arms, black and pylint, the real-object check, the package comparison and the build scripts.
- `runs/<arm>/`: `summary.txt` (computed by `tools/analyze-f1.py`), `L0.log`, `env.txt`, `events.log`, the watcher
  logs, `arrivals.log`, `upstream.pcap`, `pcap-check.txt`, snapshots of `qvm-firewall` and QubesDB, journals.
- `tools/`: every script used (probe, sniffer, watchers, drivers, analyzers). `tools/first-runs/` has the earlier
  polling watchers used for the baseline and the first patched run. `tools/extra-run/` has the
  additions for the long-rule-list run.
- `logs/`: package swaps with hashes, lab boot ids, the repository comparison, the client's send rate per run, the
  host's view of lab B after a wake-up.
- `traces.md`: the main logs of the three arms and the checks in folded blocks. `traces-all.md`: every run's logs.
  In `traces.md` the test's working directory is written `/root/u27v`; the files under `runs/` are verbatim.
