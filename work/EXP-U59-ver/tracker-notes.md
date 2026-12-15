# EXP-U59-ver tracker notes

Non-security results and data for items we already hold. Under the 14 Dec decision nothing here becomes a PR, issue or mail. Written by Claude Opus 5.5 (EXP-U59-ver) from the logs in `logs/`; the audit lane EXP-U59 ran on Gemini 4 Neon.

## EXP-U59-01: sys-whonix brings up its uplink when the Whonix firewall and its lockdown both fail

Confirmed live, not security, `[bug:low]`, tracker only. When `nft` fails for the Whonix firewall loader at boot, `firewall_lockdown()` fails too, and `qubes-network-uplink@eth0` still gives eth0 its address and default route: on Qubes-Whonix nothing makes the uplink wait for a working Whonix firewall, because `qubes-iptables` is switched off there and `whonix-firewall.service` only has `Wants=network-pre.target`. Programs in sys-whonix then send traffic outside Tor (18 of 18 probes as root and `user` in each failing run). Workstations behind it send nothing (0 in every run, also with `nft` broken for qubes-firewall), and their check through the gateway's usual SOCKS address times out. It reproduces with the template's packages (A1, A3) and with `whonix-firewall` 3:19.5-1, `qubes-whonix` 1:25.7-1 and `qubes-core-agent-networking` 4.3.48 (C1). A typo in the firewall configuration is caught by the lockdown (A2). Records: `logs/lab/arms-table.md` and the per-run files next to it.

No attacker can cause it: the precondition is a broken `nft` inside sys-whonix, which no workstation, upstream net qube or network peer controls. It is already requested upstream in https://github.com/QubesOS/qubes-issues/issues/2248 (general, open, `security` label for the class) and Whonix task T875 (https://forums.whonix.org/t/18563), and the comment in whonix-firewall's `networking.service.d/30_whonix-gw-firewall-fail-closed.conf` names the Qubes gap. Our https://github.com/Whonix/whonix-firewall/pull/23 covers a different step (the lockdown on a failed restart).

Workaround, tested live: a drop-in `/etc/systemd/system/qubes-network-uplink@.service.d/50_whonix-firewall-fail-closed.conf` in the gateway template with `After=whonix-firewall.service` and `ConditionPathExists=!/run/anon-firewall/failed.status` keeps eth0 unconfigured in the same failure (B1: 0 of 18 probes, the uplink unit skipped by its condition). It leaves a normal boot and both runtime firewall restarts alone (B0, B0r), because it adds no `Requires=`, the part Whonix disabled in its own attempt. The marker lasts until reboot.

Tracker folder: `proof-for-publish/Whonix__qubes-whonix__uplink-without-firewall/` (README written by Claude Opus 5.5).

## F1: a minimal-template net qube forwards traffic without qubes-firewall (qubes-issues#2248)

The finder measured that a `debian-13-minimal` or `fedora-44-minimal` net qube whose `qubes-firewall` fails at start forwards client traffic that the client's firewall rules forbid: 1,293 and 1,289 forbidden packets in about 30 s, IPv4 and IPv6 (`logs/04-f1-f2-duplicates.txt`, from the finder's bare-metal logs). This is the case already tracked as https://github.com/QubesOS/qubes-issues/issues/2248 and verified on full templates by EXP-U27-ver. The minimal templates run the same `network-proxy-setup.sh`, so they add coverage, not a new bug.

For the held item `JUDGE-QUEUE/items/EXP-U27-ver-forwarding-waits-for-firewall-pr.json`: its patch already stops before both the IPv4 and the IPv6 forwarding write, so it covers the IPv6 half of these numbers too. If that item is ever reworked, the minimal-template and IPv6 numbers can go into its proof, and its patch still carries a `Co-authored-by: sisyphus-dev-ai` trailer, which the user dropped on 14 Dec. I did not re-run F1.

## F2: `systemctl restart qubes-firewall` leaks a few packets on minimal templates (qubes-issues#11352)

Three restarts leaked 5 packets on `debian-13-minimal` and 14 on `fedora-44-minimal` in the finder's run. This is https://github.com/QubesOS/qubes-issues/issues/11352 (filed by a user on 9 Dec, open) and tracker advisory `02-outside-threat-model-worth-fixing/05-LOW-qubes-firewall-stop-and-restart-ip-leak.md`; the queue already has its items (`logs/04-f1-f2-duplicates.txt`). Minimal templates behave like full ones. Not re-run.

## Whonix 18 coverage for EXP-U40-01 and EXP-U40-03

Both Whonix 18 templates ship the Debian 13 `libqubes-pure0` file-name allow-list with 116,248 code points (the EXP-U40-01 case), and both have `drop_unsolicited_na = 1` from `80-qubes.conf`, so EXP-U40-03 (Fedora only) doesn't apply to them. Checked in the finder's raw inventories (`logs/05-parity-spotcheck.txt`). EXP-U40-ver already rated both `[bug:low]`, tracker only.

## Scope data for EXP-U12-01 (qubes-open runs `.desktop` files)

Re-checked live on `whonix-workstation-18` (`qubes-core-agent` 4.3.46-1+deb13u1, `xdg-utils` 1.2.1-2): `qubes-open` on a `.desktop` file chose FeatherPad as a text editor and the file did not run (`logs/lab/postchecks.txt`), matching the finder. The lab has no display, so FeatherPad itself didn't start; the decision path doesn't depend on that. EXP-U12-01 was shown on the Xfce templates, and the Whonix 18 workstation is not affected; worth one line in the EXP-U12-ver items if their text is ever reworked.
