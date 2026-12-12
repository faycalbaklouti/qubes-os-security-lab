# Qube Settings: OK after Apply starts a new "Allow full access" period (live run, stock package)

Result: with the shipped qubes-manager 4.3.25-1, ticking "Allow full access for 1 min", clicking Apply, waiting until the minute has passed and then clicking OK saves a new `accept` rule with a fresh 1-minute expiry. The net qube applies it. This folder is the proof for an issue report; no fix is proposed here.

Tier: live, bare-metal Qubes OS 4.3.2, stock package, real window opened with `qubes-vm-settings`, real pointer clicks on the dom0 X display.

## Environment

| Item | Value |
|---|---|
| Qubes OS | 4.3.2 (R4.3), bare metal |
| Xen | 4.19.6 (`xen-4.19.6-7.fc41`) |
| dom0 kernel | 6.18.64-1.qubes.fc41.x86_64 |
| qubes-manager | 4.3.25-1.fc41 (the shipped package, signed with key 1c3d9b627f3fada4; `rpm -V qubes-manager` empty) |
| python3-qubesadmin / qubes-core-admin-client | 4.3.36-1.fc41 |
| qubes-core-dom0 | 4.3.53-1.fc41 |
| Test qube | `work-test`, AppVM on fedora-44-xfce, running, IP 10.137.0.70 |
| Net qube | `test-netvm`, AppVM, `provides_network=True`, `qubes-firewall` service on, running, no uplink |

Both qubes were created for the run and removed afterwards. Upstream `main` (55a87fe) has the same `apply_rules()` code; it was not run live here (main is 4.4.0 and needs newer dom0 packages than 4.3.2 has).

## What was done

`raw/issue-run.sh` drives the run; `raw/k3.sh` holds the helpers. As root in dom0:

1. Firewall of `work-test` set with `qvm-firewall`: accept 192.0.2.10, dns, icmp, drop. An IP is used instead of a host name because the net qube has no DNS. The first attempt with `qubes-os.org` made `qubes-firewall` in the net qube fail to resolve and block everything (`raw/attempt1-hostname-rule-netvm-could-not-resolve.log`), so the net qube view showed nothing useful.
2. `qubes-vm-settings --tab firewall work-test` started as the desktop user on `:0`.
3. Pointer clicks with `xdotool mousemove --window <id> X Y click 1` on the real window (coordinates read from a screenshot of the same window): tick "Allow full access for", click into the minutes box, Ctrl+A, `1`, click Apply.
4. Wait 75 s with the window open, then click OK.
5. Reopen Qube Settings, take a screenshot, click Cancel.

After each step: `qvm-firewall work-test list` (plain table; the time left is in the EXPIRE column, e.g. `+55s`), after OK also `qvm-firewall --raw work-test list`, and in the net qube `nft list table ip qubes-firewall`.

## Result

| Time (UTC) | Step | `qvm-firewall work-test list` | Net qube chain `qbs-10-137-0-70` |
|---|---|---|---|
| 10:25:24 | before | 4 rules, no EXPIRE | no plain `accept` |
| 10:25:41 | after Apply, 1 min | extra `accept`, EXPIRE `+55s` | plain `accept` present |
| 10:26:56 | 75 s later, window open | extra rule gone | plain `accept` gone |
| 10:27:03 | after OK | **new `accept`, EXPIRE `+54s`** (`--raw`: `expire=1797071278`) | **plain `accept` present again** |
| 10:27:11 | reopened Qube Settings: box ticked, "0 min" | | |

Full verbatim output: `raw/issue.log` (commands and output) and `raw/full-run.log` (same plus every click, key press and screenshot with timestamps).

## Screenshots

Captured with `gm import -window root` as the desktop user and cropped to the Qube Settings window. Each one was looked at.

| File | Shows |
|---|---|
| `screenshots/issue-1-ticked-1-minute.png` | "Allow full access for" ticked, 1 min, before Apply |
| `screenshots/issue-2-after-apply.png` | the same window after Apply (unchanged, still ticked) |
| `screenshots/issue-4-reopened.png` | reopened after OK: box ticked, "0 min" |

The capture taken just before OK (`issue-3-before-ok`) is not included. Another test's window covered the screen at that moment, so it doesn't show Qube Settings. The OK click itself went to Qube Settings: the log shows the window closed at 10:27:03 and the new rule saved.

## Clean-up

`work-test` and `test-netvm` removed (`qvm-check` reports both gone). qubes-manager was never changed: `rpm -q` 4.3.25-1.fc41 and `rpm -V` empty before and after. During the run the screensaver was inhibited, `xset s off -dpms` was set, and notifications were set to do-not-disturb; all three were restored (`xset s 300 300 +dpms`, inhibitor stopped, the do-not-disturb property removed again).

## Not covered

- A second Apply (instead of OK) after the period ended. The code path is the same `apply_rules()` call, but this run only clicked OK.
- Traffic from the qube. The net qube has no uplink, so the effect is shown in its nftables rules, not with packets.
- Upstream `main` (4.4.0) live; only the unchanged code was compared.
