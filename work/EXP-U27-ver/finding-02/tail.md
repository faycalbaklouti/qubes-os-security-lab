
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
| Normal boot: forwarding on, rules enforced, no extra delay | `f2-final-none` | pass: @NONE@ |
| First start fails, the automatic restart succeeds: forwarding comes up by itself | `f2-final-once` | pass: @ONCE@ |
| `systemctl restart qubes-firewall` keeps forwarding on | `f2-final-mkw` step 1 | same as stock |
| `systemctl reload qubes-firewall` | step 2 | pass, nothing forbidden passes |
| The running daemon is killed (`kill -9`): the tables stay, nothing forbidden passes, systemd restarts it | step 3 | pass, same as stock |
| A rule change in dom0 while everything runs is applied | step 4 | pass |
| `systemctl stop qubes-firewall` by hand leaves forwarding on (the behaviour decided in QubesOS/qubes-issues#3269) | step 5 | unchanged from stock |
| `systemctl start qubes-firewall` after that: rules enforced again | step 5 | pass |
| `systemctl restart qubes-network` while `qubes-firewall` is stopped by hand still enables forwarding | `f2-final-netrestart` | unchanged from stock |
| A net qube with the `qubes-firewall` service turned off still forwards, without rules | `f2-final-disabled` | unchanged from stock |
| The qube still boots when the service keeps failing (`qvm-start` returns 0, qrexec works) | `f2-final-always`, `f2-final-always-2` | pass: `qvm-start` took @BOOT_REVIEWED@ s (stock: @BOOT_STOCK@ s) |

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
