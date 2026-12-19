# qubes-core-admin#1047: first listing against later listings, at 8 to 30 running qubes

This page backs the second results table of [QubesOS/qubes-core-admin#1047](https://github.com/QubesOS/qubes-core-admin/pull/1047) ("Speed up PCI and block device listings"). Ben Grande asked whether some listings are slow only on the first run, and how listings behave with 10, 20 and 30 running qubes. On this branch, only the PCI listing keeps a cache, and creating it costs 60 to 130 ms on the first listing after a qubesd restart. The larger effect is the number of running qubes: `qvm-block ls` on main grows from 1.96 s with 8 running qubes to 7.6 s with 30, and on this branch from 0.37 s to 0.89 s.

## Results

Medians, min-max in brackets. "Creating cache" is the first listing after a qubesd restart (20 restarts per build and qube count). "With cache" is 20 later listings after each of two restarts (40 in all). Each block listing builds its own attachment map, and main has no PCI cache, so there the two columns compare the first listing with later ones.

| Running qubes | Listing | main, creating cache | main, with cache | this PR, creating cache | this PR, with cache |
|---|---|---|---|---|---|
| 8 | `qvm-block ls` | 1961 ms (1896-2061) | 1940 ms (1862-2549) | 370 ms (346-441) | 347 ms (332-368) |
| 8 | `qvm-pci ls` | 1014 ms (966-1092) | 991 ms (960-1124) | 838 ms (796-897) | 772 ms (732-875) |
| 10 | `qvm-block ls` | 2103 ms (2012-2236) | 2047 ms (1955-2135) | 365 ms (346-400) | 349 ms (327-380) |
| 10 | `qvm-pci ls` | 997 ms (963-1098) | 968 ms (929-1118) | 814 ms (784-839) | 754 ms (736-852) |
| 20 | `qvm-block ls` | 3700 ms (3513-3836) | 3641 ms (3517-3835) | 521 ms (453-574) | 492 ms (437-522) |
| 20 | `qvm-pci ls` | 1130 ms (1084-1169) | 1106 ms (1057-1138) | 910 ms (886-957) | 813 ms (785-834) |
| 30 | `qvm-block ls` | 7581 ms (6654-7893) | 7724 ms (6952-7925) | 886 ms (773-1044) | 944 ms (688-1060) |
| 30 | `qvm-pci ls` | 1415 ms (1369-1904) | 1400 ms (1328-1461) | 1013 ms (982-1140) | 880 ms (848-901) |

qubesd restart until the Admin API answers, 42 restarts per build and qube count:

| Running qubes | main | this PR |
|---|---|---|
| 8 | 1025 ms (983-1183) | 724 ms (680-846) |
| 10 | 1044 ms (999-1143) | 706 ms (663-740) |
| 20 | 1430 ms (1349-1558) | 809 ms (768-847) |
| 30 | 2263 ms (1957-2388) | 963 ms (904-1022) |

Every listing printed the same output on both builds ([results/summary.txt](results/summary.txt), last section). The median of each qubesd start's 20 later listings is in the same file.

### Attach and detach at 30 running qubes

`qvm-block attach` and `qvm-block detach` of a USB storage device of sys-usb to a qube, 3 cycles per start and two starts per build. Meanwhile a second loop called `qvm-ls --raw-list` back to back.

| | main | this PR |
|---|---|---|
| `qvm-block attach` | 2558 ms (2398-2832) | 745 ms (606-934) |
| `qvm-block detach` | 4200 ms (3148-5326) | 2647 ms (1701-3540) |
| longest concurrent `qvm-ls`, idle | 165 ms | 146 ms |
| longest concurrent `qvm-ls`, during attach and detach | 3335 ms | 3209 ms |

So this check shows faster attaching but not a shorter stall for other clients. `qvm-usb attach` and the GUI widgets were not tested, because the USB proxy in this boot's sys-usb listed no devices (`qvm-usb ls` printed nothing). On main's build, longer attach series crashed the kernel of the qube twice, with `kernel BUG at drivers/block/xen-blkfront.c:1904!` in `negotiate_mq` ([results/guest-f4-panics.txt](results/guest-f4-panics.txt)). Those runs are kept in `results/attach-attempt1/` and `results/attach-attempt2/` and are not counted. The counted runs started the qube afresh for each start.

## Setup

- Nested Qubes OS 4.4.1 (R4.4 development), Xen 4.22.0, PV dom0, 8 vCPUs, 24 GiB. The host has KSM off, and the guest RAM can't be merged.
- 50 USB storage devices, emulated behind USB hubs and passed to sys-usb with its xHCI controller (`method/usb-devices.py`). `qvm-block ls` shows their block devices in sys-usb. `qvm-pci ls` shows 22 lines.
- 38 qubes are defined at every count. The base scene is dom0, sys-net, sys-firewall, sys-usb and four AppVMs, three of which have a sys-usb block device attached (`method/setup44.sh`), plus one paused preloaded disposable. The extra running qubes are standalone HVM qubes without an OS (128 MiB, no net qube, no GUI qube) that wait at the firmware screen. They are real Xen domains that libvirt and qubesd see as running. Counts include dom0. The device-model stubdomains are not counted.
- The four AppVMs and sys-firewall have maxmem 1000 MiB. A first attempt with 4000 MiB stopped at 17 of 20 running qubes for lack of memory. Its results for 8 and 10 running qubes are in `results/attempt1/` and are not counted.
- Builds: qubes-core-dom0 from main fb2b66d8 and from this branch, tree 2cd6633452328da91302d525adca556e6f17c4a5, both built with the repository's spec (`method/build-core-dom0-r44.sh`).
- The stock package was restored after the runs. Its file check then shows only the usual mode change of /var/run/qubes (`results/SWAP.log`).

## Method

`method/run3.sh` runs four blocks per running-qubes count, alternating main, this branch, main, this branch. Each block runs `method/bench3.py`:

1. 10 times: restart qubesd, time until `qvm-ls` answers, wait 5 s, time the first `qvm-block ls`.
2. 10 times the same with `qvm-pci ls`, so each command is the first listing of its qubesd process.
3. One more restart, one untimed listing of each command, then 20 timed listings of each, alternating.

Nothing lists PCI devices between the restart and the timed listing. The wait loop calls only admin.vm.List, and no GUI client runs in dom0. `method/summarize3.py` pools the samples. `method/attach3.sh` and `method/attach3.py` ran the attach check.

## Commits and unit tests

The four PCI commits are squashed into "ext/pci: cache PCI devices and their attachments", with Ben Grande as co-author. The block commit's message gained `Fixes QubesOS/qubes-issues#10569` and `Fixes QubesOS/qubes-issues#9902`. The other seven commits are unchanged, and the final tree is the same as on the previous head ([commits/range-diff.txt](commits/range-diff.txt), [commits/heads-and-trees.txt](commits/heads-and-trees.txt)). The device and adminvm unit tests pass at every commit of the series ([unit/modules-per-commit.log](unit/modules-per-commit.log)).

Written with AI assistance: Claude Opus 5.5 squashed the commits, wrote their messages, ran the measurements and wrote this page; GPT 6.3 Astra reviewed the plan and the commit series; nothing was checked by hand.
