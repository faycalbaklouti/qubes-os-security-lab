# qubes-core-admin#1042: drop-all rules written in property-set:netvm, tested on Qubes OS 4.3.2

[QubesOS/qubes-core-admin#1042](https://github.com/QubesOS/qubes-core-admin/pull/1042) makes qubesd replace a qube's firewall rules in its old net qube with drop-all rules when the qube shuts down or changes its net qube. Without it, the next qube that connects there with the same address gets the old, less strict rules until qubes-firewall has loaded its own. This page covers the revision of 17 Dec 2026. On a net qube change, qubesd now saves the qube's addresses in `property-pre-set:netvm` and writes the rules in `property-set:netvm`, as ben-grande asked for pre-event handlers on [#1029](https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4959664519). The earlier live test of the first version is on [its own page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/README.md).

## Result

With the stock package, packets to blocked addresses left the net qube in every case below. With the fix none did, except in L1, the limit the PR states: there, qubes-firewall is busy with another qube during the whole time the qube is away. The counts are packets that left the net qube towards blocked addresses (`blocked_via`, from `count.py`).

| Case | Stock, before | With the fix | Stock, after |
|---|---|---|---|
| F2-1 control: first connection to a net qube that never had the address | 0 | 0 | 0 |
| F2-2 moved to fw2, tightened there, back to fw1 | 262 | 0 | 264 |
| F2-3 moved away with address rules, back while fw1 handles another qube | 295 | 0 | 294 |
| F2-4 tightened while halted, then started | 409 | 0 | 415 |
| F2-5 a new qube gets the address of a deleted one | 251 | 0 | 247 |
| L1 leaves and returns while qubes-firewall is busy (stated limit) | 247 | 237 | 240 |
| V1 IPv6, both net qubes with IPv6 | 829 | 0 | not run |
| V2 IPv6, moved away to a net qube without IPv6 | 364 | 0 | not run |

So the F2-2 to F2-5 cases leaked 247 to 415 packets each with the stock package, in both stock runs, and none with the fix. IPv6 alone (`b6`) was 206 in V1 and 71 in V2 with the stock package, and 0 with the fix.

The decisive lines (`live/*/f2/counts.txt`, `live/*/ipv6/counts.txt`):

```text
stock, before:
F2-4                         ok=527 b77=186 b78=186 syn=37 ok6=0 b6=0 vifs=vif953.0 senders=1 blocked_from=+7.26s blocked_to=+11.08s span=3.82s blocked_via=vif953.0:409
V2-second-net-qube-without-ipv6 ok=518 b77=133 b78=133 syn=27 ok6=444 b6=71 vifs=vif1038.0,vif1042.0 senders=1 blocked_from=+0.44s blocked_to=+3.15s span=2.71s blocked_via=vif1038.0:364
with the fix:
F2-4                         ok=325 b77=0 b78=0 syn=0 ok6=0 b6=0 vifs=vif1044.0 senders=1
V2-second-net-qube-without-ipv6 ok=386 b77=0 b78=0 syn=0 ok6=376 b6=0 vifs=vif1129.0,vif1133.0 senders=1
```

`b77` and `b78` count IPv4 packets to the two blocked addresses, `syn` TCP SYNs to one of them, and `b6` IPv6 packets to the blocked IPv6 address.

## Normal use

The regression checks passed with both packages: 18 cases in `regress`, 11 in `regress2` and 6 in `regress3`. They cover restarts, poweroff from inside, moves and a net qube restarted under its client. They also cover a netvm change while paused, a reset to the default and two qubes with one manually set IP. The rest are `net.fake-ip`, an HVM with a stubdomain, a disposable, and qubes stopped while their net qube shuts down. In the stock-after run, `regress2` and `regress3` ran again and passed. Every run of `regress2` reports 2 qubesd journal lines with an error, with the stock package as with the fix. They come from the preloaded disposables of the test template, which fail to start on this host with both packages (case S06b, not run).

## Unit tests and CI

The tests are in their own commit. Only `qubes/tests/vm/mix/net.py` ran, in the repository's Fedora 41 test container (`unit/*/tests.log`):

```text
main's code with these tests:
2 failed, 14 passed, 1 skipped, 1 warning
the PR's previous version (8cde6933) with these tests:
2 failed, 14 passed, 1 skipped, 1 warning
this branch:
16 passed, 1 skipped, 1 warning
```

On main, `test_147_netvm_change_firewall` and `test_181_shutdown_firewall` fail. On the previous version, they fail on two cases it didn't handle. One is a change that a later pre-set handler refuses. The other is a net qube change of a qube that stopped before the shutdown events ran. The previous version's run used its fix commit d70f1eb0, whose `qubes/vm/mix/net.py` is the same as in 8cde6933.

The repository's CI commands (the unit tests, pylint, mypy and black) ran on main and on each commit, one run at a time (`ci/*/`):

| Run | Unit tests | pylint, mypy, black |
|---|---|---|
| main fb2b66d8 | 14 failed, 1072 passed, 126 skipped, 3 xfailed, 1 warning, 36 errors | all pass |
| the fix commit 370d5942 | 14 failed, 1072 passed, 126 skipped, 3 xfailed, 1 warning, 36 errors | all pass |
| the tests commit fe27dd89 | 14 failed, 1075 passed, 126 skipped, 3 xfailed, 1 warning, 36 errors | all pass |

The failures and errors are the same 50 test IDs in all three runs. They are storage and pool tests that need `mkfs` tools, loop devices or LVM, which the container lacks.

## How the live test ran

- Host: bare-metal Qubes OS 4.3.2 with Xen 4.19.6 and dom0 kernel 6.18.66. Its dom0 runs without KSM (`/sys/kernel/mm/ksm/run` is 0), so page merging doesn't change the timing of these runs. Every log records boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd. Packages: `live/host.txt`. Net qubes: fedora-44-xfce with qubes-core-agent-networking 4.3.48-1.fc44 and nftables 1.1.6 (`live/setup-state.txt`).
- Packages: stock qubes-core-dom0 4.3.53-1 (signed, `rpm -K` OK), then 4.3.53-2.setb, which is v4.3.53 with the fix commit of this branch cherry-picked unchanged (`patch/rpm-build.txt`), then the stock package again. With the fix installed, `qubes/vm/mix/net.py` had sha256 `ded097f882623c39c16562137eeec540208ca60baa7b5d98159955fb192075a0`. After the stock package was restored, `rpm -V` was clean (`live/swap.log`).
- Test qubes: an upstream qube, two net qubes `fw1` and `fw2` behind it, and clients behind them, all throwaway and removed at the end (`live/cleanup.log`). Every 20 ms a client sends one UDP packet to an address its strict rules allow and one to each of two addresses they block, and the same for IPv6. The upstream qube counts what leaves the net qubes. It also answers the test hostnames with a set delay, so a `dsthost=` lookup takes 2.5 to about 10 seconds. The scripts are the ones on the [earlier page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0a6f3771ae9c2db42aa18239c4da698ec317a71c/proofs/QubesOS__qubes-core-admin__stale-firewall-rules/README.md), with the qube names, the package name and the checked line of the change adjusted.
- The Debian net qube case didn't run: this host has no debian-13-xfce template (`live/*/debian/`). qubes-mirage-firewall wasn't tested.

## Overlap with the move PR

The draft PR that moves the detach of the old net qube to `property-set:netvm` (from the same review on #1029) conflicts with this branch in `qubes/vm/mix/net.py`. Whichever is merged second gets rebased, and on the combined tree the drop-all write goes right after the moved detach.

## Files

- `patch/`: the two commits as patches, and the package build log.
- `unit/`: the three unit runs.
- `ci/`: one folder per CI run, with the commit, the exit code of each command, the failing test IDs, the tool versions and the pylint, mypy and black output.
- `live/`: the whole live run. `job.log` is the run, `swap.log` the package swaps, and `stock-before/`, `patched/` and `stock-after/` hold each case's `events.log`, `arrivals.log` and `counts.txt`.

Written with AI assistance: AI models found the bug, wrote the patch and this page and ran the tests, with no check by hand.
