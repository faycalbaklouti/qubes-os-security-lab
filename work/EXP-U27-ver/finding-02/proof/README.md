# qubes-core-agent-linux: forwarding is enabled although qubes-firewall failed to start (live test, with a fix)

**Result: confirmed on stock Qubes OS 4.3.2, and fixed by a 13-line change.** When `qubes-firewall` fails to start in
a net qube, `qubes-network` still turns IP forwarding on. The `qubes-firewall` tables do not exist then, so
everything a client's firewall rules forbid passes for as long as the service keeps failing. With the change,
forwarding stays off until the firewall is up and then comes up by itself. With the stock files written back, the
packets pass again.

No qube behind the net qube can cause this. The start has to fail inside the net qube itself: a missing Python
module (QubesOS/qubes-issues#9238), a failing `nft`, a broken update. It is one case of the open request
QubesOS/qubes-issues#2248 (fail closed when a firewall service fails). No security impact beyond that is claimed.

| Arm | Files in the template | Forbidden packets that reached the upstream qube (UDP .77 / UDP .78 / TCP SYN) | Allowed flow | `ip_forward` | `qubes-firewall` tables |
|---|---|---|---|---|---|
| Baseline | stock `qubes-core-agent-networking` 4.3.48-1 | 516 / 516 / 104 in 65.4 s; 426 / 426 / 85 in 47.8 s (2 runs) | 516; 426 | 1 | missing |
| Patched | the two changed files | 0 / 0 / 0 in 44.9 s; 0 / 0 / 0 in 45.8 s (2 runs) | 0; 0 (forwarding off) | 0 | missing |
| Reverted | the stock files again | 417 / 417 / 83 in 45.9 s | 417 | 1 | missing |

Evidence tier: live, nested Qubes OS 4.3.2 lab (Xen in KVM, KSM on at L0). The result is whether packets pass at
all, not a timing. The changed files were installed over the packaged ones in a clone of the `fedora-44-xfce`
template; the RPM was not rebuilt, and a Debian template was not tested.

## What is tested

- Topology: client qube, firewall qube (runs `qubes-firewall`), upstream qube (provides network to the firewall
  qube). The client's rules are `accept udp 203.0.113.10:9999`, then `drop`.
- The client sends ten rounds per second: one UDP packet to the allowed address ("allowed flow"), one to
  198.51.100.77, one to 198.51.100.78, and every fifth round a TCP SYN to 198.51.100.77:80. The last three are
  forbidden by its rules. Every packet uses a new socket.
- The upstream qube captures with tcpdump (`upstream.pcap`) and decodes the same packets from an `AF_PACKET` socket;
  dom0 stamps each decoded line (`arrivals.log`). `pcap-check.txt` in each run compares the two records.
- The start failure: a `sitecustomize.py` in the firewall qube's `/usr/local` makes `import qubesdb` fail in
  `/usr/bin/qubes-firewall` only, while a flag file exists (`tools/sitecustomize.py`). The daemon exits before it
  creates its tables and before it reports READY, like a `qubes-firewall` with a missing Python module. With the
  flag set to `once`, only the first start fails.
- One run: the client is sending; the firewall qube is shut down and started again with the flag set. "The
  window" runs from the return of `qvm-start` until the test repairs the service 45 to 65 s later: it removes the
  flag, restarts `qubes-firewall`, starts `qubes-network`, and observes 13 s more. Snapshots of the service states,
  `ip_forward` and the nft tables are taken inside the firewall qube after boot, 20 s and 40 s later, and after the
  repair (`fw-state-*.txt`).

Run names: `stock` = packaged files, `final` = this change, `reverted2` = the packaged files written back after it.
The runs named `reviewed`, `requires` and `reverted` belong to two alternatives that were tested first and are not
proposed (last section).

## The change

`vm-systemd/network-proxy-setup.sh` does not enable forwarding while `qubes-firewall.service` is `failed` or waiting
for its automatic restart, and `vm-systemd/qubes-network.service` gets `Restart=on-failure` and `RestartSec=5s`, the
two lines `qubes-firewall.service` already has (`patch/`). A service that is turned off, was never started or was
stopped by hand is `inactive`, and nothing changes for it. The journal of the firewall qube in run `f2-final-once`
shows the sequence when only the first start fails:

```
07:31:28.325835 systemd[1]: qubes-firewall.service: Main process exited, code=exited, status=1/FAILURE
07:31:28.359543 systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
07:31:28.503519 network-proxy-setup.sh[617]: qubes-firewall has failed, not enabling IP forwarding
07:31:28.509323 systemd[1]: Failed to start qubes-network.service - Qubes network forwarding setup.
07:31:33.043230 systemd[1]: qubes-firewall.service: Scheduled restart job, restart counter is at 1.
07:31:33.044339 systemd[1]: qubes-network.service: Scheduled restart job, restart counter is at 1.
07:31:33.288822 systemd[1]: Started qubes-firewall.service - Qubes firewall updater.
07:31:33.296862 systemd[1]: Starting qubes-network.service - Qubes network forwarding setup...
07:31:33.548814 systemd[1]: Finished qubes-network.service - Qubes network forwarding setup.
```

## Runs with the stock files and with the change

Counts are packets that reached the upstream qube, from `arrivals.log`, between the events dom0 logged
(`tools/f2-readme-tables.py` prints these tables from the run folders).

### `qubes-firewall` fails on every start

| Run | Files | Window (s) | Allowed flow | Forbidden: UDP .77 / UDP .78 / TCP SYN | `ip_forward` 40 s after boot | `qubes-firewall` tables | `qubes-firewall` / `qubes-network` |
|---|---|---|---|---|---|---|---|
| `f2-stock-always-1` | stock | 65.4 | 516 | 516 / 516 / 104 | 1 | missing | activating (auto-restart) / active (exited) |
| `f2-stock-always-2` | stock | 47.8 | 426 | 426 / 426 / 85 | 1 | missing | activating (auto-restart) / active (exited) |
| `f2-final-always` | this change | 44.9 | 0 | 0 / 0 / 0 | 0 | missing | activating (auto-restart) / activating (auto-restart) |
| `f2-final-always-2` | this change | 45.8 | 0 | 0 / 0 / 0 | 0 | missing | activating (auto-restart) / activating (auto-restart) |
| `f2-reverted2-always` | stock again | 45.9 | 417 | 417 / 417 / 83 | 1 | missing | activating (auto-restart) / active (exited) |
| `f2-stock-always-1` (lab C) | stock | 46.7 | 419 | 419 / 419 / 84 | 1 | missing | activating (auto-restart) / active (exited) |
| `f2-stock-always-2` (lab C) | stock | 61.9 | 421 | 421 / 421 / 84 | 1 | missing | activating (auto-restart) / active (exited) |

### Only the first start fails; systemd restarts `qubes-firewall` 5 s later

| Run | Files | Forbidden from the firewall qube's start to the end of the window: UDP .77 / UDP .78 / TCP SYN | Allowed flow in the window | `ip_forward` / `qubes-network` 40 s after boot |
|---|---|---|---|---|
| `f2-stock-once` | stock | 4 / 4 / 1 | 445 | 1 / active (exited) |
| `f2-final-once` | this change | 0 / 0 / 0 | 403 | 1 / active (exited) |

### No failure injected (normal boot)

| Run | Files | Window (s) | Allowed flow | Forbidden: UDP .77 / UDP .78 / TCP SYN | First allowed packet after `qvm-start` returned |
|---|---|---|---|---|---|
| `f2-stock-none` | stock | 46.3 | 405 | 0 / 0 / 0 | 2.9 s |
| `f2-final-none` | this change | 45.9 | 423 | 0 / 0 / 0 | 2.3 s |
| `f2-stock-none` (lab C) | stock | 46.2 | 424 | 0 / 0 / 0 | 2.3 s |

### Stop, start, restart, reload, crash and rule changes on a normally booted firewall qube

Each cell: allowed flow, then UDP .77 / UDP .78 / TCP SYN counted in the step, then forwarding and the `qubes-firewall` tables at the snapshot taken in the step.

| Step | stock (`f2-stock-mkw`) | this change (`f2-final-mkw`) |
|---|---|---|
| 0 normal: both services up | 79 allowed, 0 / 0 / 0; forwarding on, tables present | 78 allowed, 0 / 0 / 0; forwarding on, tables present |
| 1 systemctl restart qubes-firewall | 93 allowed, 1 / 1 / 0; forwarding on, tables present | 95 allowed, 3 / 3 / 1; forwarding on, tables present |
| 2 systemctl reload qubes-firewall | 82 allowed, 0 / 0 / 0; forwarding on, tables present | 83 allowed, 0 / 0 / 0; forwarding on, tables present |
| 3 crash: kill -9 of the qubes-firewall main process | 129 allowed, 0 / 0 / 0; forwarding on, tables present | 128 allowed, 0 / 0 / 0; forwarding on, tables present |
| 3 after the automatic restart | 59 allowed, 0 / 0 / 0; forwarding on, tables present | 58 allowed, 0 / 0 / 0; forwarding on, tables present |
| 4 rule change while running: accept 198.51.100.78 added | 69 allowed, 0 / 67 / 0 | 69 allowed, 0 / 68 / 0 |
| 4 rule removed again | 70 allowed, 0 / 2 / 0 | 70 allowed, 0 / 2 / 0 |
| 5 systemctl stop qubes-firewall (stopped by hand) | 101 allowed, 95 / 95 / 19; forwarding on, tables missing | 100 allowed, 95 / 95 / 19; forwarding on, tables missing |
| 5 systemctl start qubes-firewall | 115 allowed, 9 / 9 / 2; forwarding on, tables present | 112 allowed, 7 / 7 / 1; forwarding on, tables present |

### `systemctl restart qubes-network` while `qubes-firewall` is stopped by hand

Each cell: allowed flow, then UDP .77 / UDP .78 / TCP SYN counted in the step, then forwarding and the `qubes-firewall` tables at the snapshot taken in the step.

| Step | stock (`f2-stock-netrestart`) | this change (`f2-final-netrestart`) |
|---|---|---|
| 0 normal: both services up | 78 allowed, 0 / 0 / 0; forwarding on, tables present | 78 allowed, 0 / 0 / 0; forwarding on, tables present |
| 1 systemctl stop qubes-firewall (stopped by hand) | 88 allowed, 84 / 83 / 17; forwarding on, tables missing | 85 allowed, 79 / 79 / 16; forwarding on, tables missing |
| 2 systemctl restart qubes-network while qubes-firewall is stopped | 101 allowed, 101 / 102 / 21; forwarding on, tables missing | 103 allowed, 103 / 103 / 20; forwarding on, tables missing |
| 3 systemctl start qubes-firewall | 157 allowed, 6 / 6 / 1; forwarding on, tables present | 158 allowed, 7 / 7 / 1; forwarding on, tables present |

### `qubes-firewall` service turned off for the net qube (`qvm-features <qube> service.qubes-firewall ''`)

| Run | Files | Seconds observed after `qvm-start` returned | Allowed flow | UDP .77 / UDP .78 / TCP SYN | State 15 s after boot: `qubes-firewall` / `qubes-network` / `ip_forward` |
|---|---|---|---|---|---|
| `f2-stock-disabled` | stock | 23.3 | 171 | 171 / 171 / 34 | inactive (dead) / active (exited) / 1 |
| `f2-final-disabled` | this change | 20.2 | 168 | 168 / 168 / 34 | inactive (dead) / active (exited) / 1 |

## Reading the tables

- Baseline. With stock files and a failing start, the forbidden packets pass at the full rate of the probe for the
  whole window, in every run and in both labs. `qubes-network` is `active`, `ip_forward` is 1 and the
  `qubes-firewall` tables do not exist.
- Patched. Nothing passes, forbidden or allowed: forwarding is off. After the test's repair step the allowed flow is
  back and nothing forbidden passes.
- Reverted. With the stock files written back (same sha256 as packaged; `rpm -V` reports only a changed
  modification time), the packets pass again.
- When only the first start fails, the stock files let forbidden packets pass until systemd has restarted
  `qubes-firewall` 5 s later. In `f2-stock-once` that was 4 / 4 / 1 packets, because the client was reconnected only
  shortly before the restart. With the change, forwarding waits for the firewall and comes up without anyone
  touching it.
- At the end of every run the test restarts `qubes-firewall` by hand to restore the normal state. When the service
  was running before that restart, a few probe rounds pass during it, with stock and changed files alike
  (`all-runs.md`, column "during the repair restart"). Stopping the service deletes its tables; that is the
  behaviour reported in QubesOS/qubes-issues#11352, and this change does not touch it.
- In the step tables each event is logged just before its command runs, so the first second of a step still shows
  the state before it. In step 4 the UDP .78 packets are allowed by the rule that was added.

## Must keep working (checked with the changed files)

| Behaviour | Run | Result |
|---|---|---|
| Normal boot: forwarding on, rules enforced, no extra delay | `f2-final-none` | pass: 423 allowed and 0 forbidden packets in 45.9 s; first allowed packet 2.3 s after `qvm-start` returned (stock: 2.9 s) |
| First start fails, the automatic restart succeeds: forwarding comes up by itself | `f2-final-once` | pass: 0 / 0 / 0 forbidden packets, 403 allowed in the window; first allowed packet 4.1 s after `qvm-start` returned |
| `systemctl restart qubes-firewall` keeps forwarding on | `f2-final-mkw` step 1 | same as stock |
| `systemctl reload qubes-firewall` | step 2 | pass, nothing forbidden passes |
| The running daemon is killed (`kill -9`): the tables stay, nothing forbidden passes, systemd restarts it | step 3 | pass, same as stock |
| A rule change in dom0 while everything runs is applied | step 4 | pass |
| `systemctl stop qubes-firewall` by hand leaves forwarding on (the behaviour decided in QubesOS/qubes-issues#3269) | step 5 | unchanged from stock |
| `systemctl start qubes-firewall` after that: rules enforced again | step 5 | pass |
| `systemctl restart qubes-network` while `qubes-firewall` is stopped by hand still enables forwarding | `f2-final-netrestart` | unchanged from stock |
| A net qube with the `qubes-firewall` service turned off still forwards, without rules | `f2-final-disabled` | unchanged from stock |
| The qube still boots when the service keeps failing (`qvm-start` returns 0, qrexec works) | `f2-final-always`, `f2-final-always-2` | pass: `qvm-start` took 44.9 and 37.2 s (stock: 38.0 and 43.9 s) |

## Two alternatives that were tested and are not proposed

Tables for both: `alternatives.md`.

`Requires=qubes-firewall.service` in `qubes-network.service` was the original patch of this finding (two lines;
Whonix-Gateway's own network unit does this with `whonix-firewall`). It keeps forwarding off when the start fails
(`f2-requires-always`), and it closes the short window during `systemctl restart qubes-firewall`. But after
`systemctl stop qubes-firewall` forwarding goes off, and `systemctl start qubes-firewall` does not bring it back:
`qubes-network` stays inactive until someone starts it (`f2-requires-mkw`, step 5). In QubesOS/qubes-issues#3269 the
maintainers decided that an intentional stop leaves the network usable. And when only the first start fails, the
firewall recovers 5 s later but forwarding stays off until `qubes-network` is started by hand (`f2-requires-once`).

A stricter check, "do not forward while the service is enabled for the qube but not active" (runs `reviewed`), gives
the same results as the proposed change in every case above except one: after `qubes-firewall` was stopped by hand,
`systemctl restart qubes-network` fails and forwarding stays off until the firewall is started again
(`f2-reviewed-netrestart`). A unit that was disabled inside the qube would have the same effect. The proposed
change reacts only to a failed start, which is the case #3269 left open.

## Versions

- Template: clone of `fedora-44-xfce`, `qubes-core-agent` and `qubes-core-agent-networking` 4.3.48-1.fc44 (the newest
  build in the Qubes 4.3 repositories for Fedora 44), nftables 1.1.6-2.fc44, systemd 259.10-1.fc44. The two files are
  identical between v4.3.48 and `main` 573c5c05 (`logs/source-identity.log`).
- dom0: Qubes OS 4.3.2, `qubes-core-dom0` 4.3.53-1, Xen 4.19.6-7, kernel 6.18.64-1 (`logs/repo-compare.log`).
- File hashes (sha256, first 8 digits) as recorded inside the firewall qube in every `fw-state-*.txt`:

| Files | `qubes-network.service` | `network-proxy-setup.sh` | `rpm -V qubes-core-agent-networking` |
|---|---|---|---|
| stock, before any install (`f2-stock-none`, `f2-stock-always-1`) | `bfeab72b` | `3d7afd15` | clean |
| stock content written back (`f2-reverted2-always`, `f2-reverted-always` and the other stock runs) | `bfeab72b` | `3d7afd15` | `.......T.` for both files: only the modification time differs |
| this change (`final`) | `71b960aa` | `8a881c9e` | only these two files differ |
| stricter check (`reviewed`) | `71b960aa` | `49b9080d` | only these two files differ |
| `Requires=` (`requires`) | `0d2a4c54` | `3d7afd15` | the unit differs; the script shows only a changed modification time |

The installed script is the packaged one plus the added lines; the packaged file differs from the repository file
only in its first line, which the RPM build rewrites (`logs/f2-install-form.log`, `logs/f2-final-branch.log`).

## Not covered

- The package was not rebuilt; a Debian template was not tested (the two files are the same there).
- Other ways for the start to fail (`nft` failing, a start timeout) were not injected. The check does not depend on
  the cause: it looks at the unit's state.
- A boot with the unit disabled or masked inside the qube was not run. The unit is `inactive` then, the state the
  runs `f2-final-netrestart` and `f2-final-disabled` cover.
- A crash after a successful start is a different case and already fails closed (step 3).
- `Restart=on-failure` on a `Type=oneshot` unit needs systemd 244 or later. The test template has 259; a template
  with an older systemd was not tested (Debian 12 has 252).
- sys-whonix was not tested. By its unit files it uses its own network unit and script, so the change does not
  reach it.

## Files

- `patch/`: the commit on `main` 573c5c05. `files/`: the stock and changed files as installed, and those of the two
  alternatives.
- `runs/`: lab B, one folder per run with `phases.txt`, `summary.txt`, `events.log`, `fw-state-*.txt`, `arrivals.log`,
  `upstream.pcap`, `pcap-check.txt`, `env.txt`. `runs-second-lab/`: three stock runs from a second lab instance.
- `all-runs.md`: one line per run with every count and state. `alternatives.md`: the tables for the two
  alternatives. `tools/`: the injector, probe, sniffer, drivers and the scripts that print the tables. `logs/`: the
  sequence logs, template states before and after each install, the capture checks, the daemon's start-up order.
- `traces.md`: the main logs of the three arms in folded blocks. `traces-all.md`: every run's phases and state
  snapshots. In `traces.md` the test's working directory is written `/root/u27v`; the files under `runs/` are
  verbatim.
