7e36b1be0d28bd3f44f7c76c99f39a6a165f0ff4
# qubes-core-admin: a net qube keeps a qube's old firewall rules after the qube leaves (live test, with the fix)

**Result: confirmed on stock Qubes OS 4.3.2.** When a qube stops or moves to another net qube, its old net qube keeps the firewall rules that qubesd published for the qube's address. Those rules then apply to the next qube that connects to it with that address, until qubes-firewall has loaded the rules of that qube. In this test the DNS server answered hostname lookups after a set delay of 2.5 to 10 seconds. On a bare-metal Qubes OS 4.3.2 system, 235 to 435 packets that the client's current rules block left the net qube per case, over 2.2 to 4.0 seconds. With the change in qubesd, none did in those four cases. They still did when qubes-firewall stayed busy the whole time the client was away (L1). With the stock package installed again, they got through again.

| Case | Stock 4.3.53-1 | 4.3.53 with the fix | Stock 4.3.53-1 again |
|---|---|---|---|
| F2-1, control: a net qube that never saw the address (hostname rule, 2.5 s lookup) | 0 | 0 | 0 |
| F2-2: rules tightened behind another net qube, then moved back (hostname rule, 2.5 s lookup) | 262 in 2.42 s | 0 | 262 in 2.42 s |
| F2-3: the same with address rules, while qubes-firewall resolves another qube's hostname rule (3 s) | 286 in 2.65 s | 0 | 297 in 2.75 s |
| F2-4: rules tightened while the qube was halted, then `qvm-start` (hostname rule, about 10 s lookup) | 428 in 3.99 s | 0 | 435 in 4.04 s |
| F2-5: qube removed, a new qube gets its address (hostname rule, 2.5 s lookup) | 242 in 2.24 s | 0 | 235 in 2.18 s |
| L1, not fixed: the qube leaves and comes back while qubes-firewall is busy the whole time | 246 in 2.28 s | 242 in 2.24 s | 244 in 2.26 s |
| V1, IPv6 on both net qubes (IPv4 and IPv6 packets together) | 848 in 5.78 s | 0 | not run |
| V2, the second net qube without IPv6 (IPv4 and IPv6 packets together) | 361 in 2.73 s | 0 | not run |
| D1, a Debian 13 net qube | 264 in 2.44 s | 0 | not run |

Each count is the number of the client's packets to 198.51.100.77 and 198.51.100.78, which its rules block in every case, that left the net qube and reached the upstream qube. The IPv6 rows also count its packets to 2001:db8::77, which the rules block too. The time is the one between the first and the last of them. In L1 the client has no rules left, so its packets to 203.0.113.10 are blocked as well. The count leaves them out, and `counts.txt` lists them as `ok`.

Evidence tier: live, on one bare-metal Qubes OS 4.3.2 system, with KSM off in dom0 (`/sys/kernel/mm/ksm/run` is 0). The results differ by seconds. Nothing here rests on sub-second timing.

## Who is affected

Any qube that the user restricts with firewall rules, behind a net qube that runs qubes-firewall (`sys-firewall` in a default installation). The Qubes documentation says the Qubes firewall "can fully protect against" unintentional leaks by non-malicious software ([Data leaks](https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html#types-of-data-leaks), type 3). For a while after the qube starts or comes back, it doesn't. Whatever runs in the qube needs to control nothing but its own traffic.

The net qube must still be running and must hold less strict rules for the qube's address. That is the case after the user tightens the rules of a halted qube or of a qube behind another net qube. It is also the case after the user removes a qube and a new qube gets its address: new qubes take the lowest free number, and the address follows from it. The old rules stay in force as long as qubes-firewall needs to load the new ones: the DNS lookups of `dsthost=` rules, or the updates of other qubes that it handles first. With fast lookups the window is short: with a 0.1 s lookup (FAST-1 to FAST-5), no blocked packets passed in five runs on either package.

## Am I affected?

In dom0, for a qube `work` that is halted and last used `sys-firewall`:

```sh
qubesdb-multiread -d sys-firewall /qubes-firewall/$(qvm-prefs work ip)/
```

On an affected system this prints the rules `work` had when it last ran, even after you changed them. In `workaround-check.txt` the qube had the default rules, was shut down, and got stricter rules while halted:

```text
0000 = action=accept
policy = drop
```

With the fix installed, once the qube has stopped, the command prints only `policy = drop`, unless another running qube behind that net qube has the same address (`traces/patched/f2/events.log`, F2-4: `while halted, fw1 QubesDB for 10.137.0.11: policy = drop; chain on fw1: [reject with icmp admin-prohibited; ]`).

## Workaround

Restart the old net qube before a qube connects with that address again. Do it after you tighten the rules of a halted qube or of a qube behind another net qube, and after you remove a qube. A restarted net qube holds no rules for addresses whose qubes aren't running. The restart interrupts the network of the qubes behind it for a moment.

`workaround-check.txt` shows it on stock packages: after the restart the command above printed nothing, the net qube had no chain for the address, and when the qube started it got its new rules (`0000 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999`, `0001 = action=drop`).

## What is tested

- Qubes: `client` and `client2` (AppVMs), `fw1`, `fw2` and `fw-debian` (net qubes that run qubes-firewall), and `upstream`, which gives network to the net qubes. All on `fedora-44-xfce`, except `fw-debian` on `debian-13-xfce`.
- Every 20 ms the client sends one UDP packet to 203.0.113.10:9999, which its strict rules allow, and one each to 198.51.100.77 and 198.51.100.78, which they block. It sends the same for IPv6 to 2001:db8::10, which they allow, and 2001:db8::77, which they block. Every fifth round it also sends a TCP SYN to 198.51.100.77:80, which they block. Each packet uses a new socket, so each is a new flow (`scripts/probe.py`).
- `upstream` decodes these packets on its interfaces from the net qubes (`scripts/sniff.py`), and dom0 stamps each line (`arrivals.log`). A packet counted there has left the net qube.
- `upstream` also answers the test hostnames, with a set delay per name (`scripts/dnsd.py`). A `dsthost=` lookup takes 0.1 s, 2.5 s, 3 s or about 10 s. An nftables rule in `upstream` sends the DNS queries of the net qubes there.
- `count.py` counts the packets between the `BEGIN` and `END` marks of each case in `events.log`. `events.log` also holds the entries of the client in the QubesDB of the net qube, and its nftables chain, before, during and after each case.
- The cases are in `scripts/10-f2.sh` (F2-1 to F2-5, L1), `scripts/25-ipv6.sh`, `scripts/26-debian.sh` and `scripts/12-fast.sh`. `scripts/52-all-fix.sh` runs all of them for each package under the host lock, and `scripts/30-swap.sh` installs a package and checks it with `rpm -V`.
- To run them, copy the contents of `scripts/` to `/root/e2e/run` in dom0 (`D` in `scripts/lib.sh`), with the stock and the test package in `rpms/` there and the test package's file name in `rpms/PATCHED-NAME`. `00-setup.sh` creates the test qubes, then `52-all-fix.sh` runs the cases.

## The three arms

| Arm | Package | Folder |
|---|---|---|
| Stock | `qubes-core-dom0-4.3.53-1.fc41`, the signed package from the Qubes repository | `traces/stock-before/` |
| With the fix | `qubes-core-dom0-4.3.53-2.fix.fc41`, built from tag v4.3.53 plus the commit | `traces/patched/` |
| Stock again | the signed stock package installed again (`rpm -K`: digests signatures OK, `rpm -V` clean) | `traces/stock-after/` |

`swap.log` has both package swaps with the hashes. With the fix installed, `qubes/vm/mix/net.py` had sha256 `e2c678b9578fb2aae6a6ac452583565b1feb261fceb059e98e839bc80f9c6e38`. `job.log` is the whole run, from 14:31 to 15:34 UTC on 15 Dec 2026.

### Key lines

F2-4 with the stock package: the client is halted with strict rules, and the net qube still has its old ones:

```text
F2-4: while halted, fw1 QubesDB for 10.137.0.11: 0000 = action=accept;policy = drop; chain on fw1: [accept; reject with icmp admin-prohibited; ]
F2-4: chain on fw1 1 s after qvm-start returned: [accept; reject with icmp admin-prohibited; ]
F2-4: chain on fw1 10 s after qvm-start returned: [ip daddr 203.0.113.10 udp dport 9999 accept; reject with icmp admin-prohibited; reject with icmp admin-prohibited; ]
```

The same case with the fix:

```text
F2-4: while halted, fw1 QubesDB for 10.137.0.11: policy = drop; chain on fw1: [reject with icmp admin-prohibited; ]
F2-4: chain on fw1 1 s after qvm-start returned: [reject with icmp admin-prohibited; ]
F2-4: chain on fw1 10 s after qvm-start returned: [ip daddr 203.0.113.10 udp dport 9999 accept; reject with icmp admin-prohibited; reject with icmp admin-prohibited; ]
```

## What the fix does not remove

In L1, qubes-firewall in `fw1` is busy with the hostname rule of another qube (a 3 s lookup) while the client moves to `fw2`, gets stricter rules there and comes back. qubesd publishes the drop-all rules for `fw1` when the client leaves, but qubes-firewall only reads them after the lookup. So the old chain of the client is still in place when it comes back: 242 blocked packets in 2.24 s with the fix. Closing this needs a change in qubes-firewall on top of the qubesd one.

Rules that were published before the fix is installed stay until the qube stops again or the net qube restarts.

## Must keep working

All of these passed on the stock package and with the fix (`traces/*/regress*/results.txt`):

| Behaviour | Result with the fix |
|---|---|
| A running qube: open rules, rules tightened at run time, restart with address and hostname rules, poweroff from inside | pass (R01 to R05) |
| Moving a running qube to another net qube, to none and back, a reset to the default, a change while paused | pass (R06, R10, R11, R15) |
| A net qube restarted under a running client, and qubes-firewall restarted in the net qube | pass (R07, R13, R16) |
| Clients and disposables stopped 0.2 to 1.0 s into their net qube's shutdown: no traceback, no disposable left | pass (R08, R08b, R16) |
| A disposable on this net qube | pass (R09, S06) |
| Two qubes with one manually set address: used in turn, and the first one stopped while the second runs | pass (R12, S02c, S03) |
| A qube with `net.fake-ip`, an HVM with a stubdomain interface | pass (S04, S05) |

Fast lookups (FAST-1 to FAST-5) repeat F2-2 with a 0.1 s lookup. They are a comparison, not a check that passes or fails: no blocked packets passed in any of the five runs, on either package.

The qubesd journal is not in this folder: on this shared host it also logs other people's qubes. Each run counts its lines with a traceback or a QubesDB error in `events.log`. Every run counted 0, except the second regression list. There, case S01 (a netvm change while the old net qube shuts down) logs the same unhandled exception with the stock package and with the fix, shown in `traces/*/regress2/s01-journal-excerpt.txt`. The netvm change takes effect anyway, and S01's check afterwards passes.

## Unit tests and CI

`unit/A0-main-with-new-tests.txt`, `unit/A1-this-commit.txt` and `unit/A2-fix-reverted.txt`: the two new tests in `TC_00_NetVMMixin` fail on `main` and with the fix reverted, and pass with it. `unit/mutants.txt`: each of eleven one-change mutants of the fix fails at least one of them. `unit/ci/`: local equivalents of the test and lint commands in `.gitlab-ci.yml`, run on this tree in a Fedora 41 container, not the project's CI. pylint, mypy and black pass. In this container the unit suite fails or errors on the same 50 tests as on `main` (`failed-ids.txt`, `failed-ids-main.txt`). The commit is in `patch/`.

## Versions

- dom0: Qubes OS 4.3.2 with `qubes-core-dom0` 4.3.53-1, Xen 4.19.6 and kernel 6.18.64-1 (`host.txt`). 4.3.53-1 is the newest build in `current`, and `security-testing` had none on 14 Dec 2026.
- Net qubes: `qubes-core-agent-networking` 4.3.48-1.fc44, the newest in `current` and `security-testing`, with nftables 1.1.6 and Python 3.14 (`setup-state.txt`). `fw-debian` has 4.3.47-1+deb13u1 with the same `firewall.py` (`traces/*/debian/fwdeb-packages.txt`).
- The fix is one commit on `main` (fb2b66d8). It applies unchanged to v4.3.53, which the test package was built from, and to `release4.3` (`patch/merge-check.txt`). It conflicts with QubesOS/qubes-core-admin#1011 in `qubes/vm/mix/net.py` (the same file).

## Not covered

- qubes-mirage-firewall.
- Cases where the rules can still stay behind, none of them run:
  - a start that fails after the rules were published
  - an address changed by hand on a running qube
  - `ipv6` switched off on a running qube before it stops
  - a qube that stops while qubesd isn't running

## Files

- `traces/<arm>/<case group>/`: `events.log`, `counts.txt` or `results.txt`, `arrivals.log`, the snapshots of QubesDB and nftables per case, and the DNS server's log.
- `scripts/`: every script used. `workaround-check.sh` and `workaround-check.txt`: the check and the workaround above.
- `swap.log`, `job.log`, `host.txt`, `setup-state.txt`, `upstream-dns-setup.txt`: the package swaps, the whole run, dom0's versions, the qubes and their packages, and the DNS redirection in `upstream`.
- `unit/`, `patch/`: unit tests, CI, the commit and the merge checks.

In these files the test qubes have role names, and the build tag of the test package is written `fix`. Nothing else was changed.

Models used: finding by Claude Opus 5.5 and Gemini 4 Neon, verification by Gemini 4 Neon, Claude Fable 5.2 and Claude Opus 5.5, patch by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.
