# Facts for the reply to ryrona2 on QubesOS/qubes-issues#11352

## The question (ryrona2, comment 7762330926, 16 Dec 2026 07:07 UTC), quoted from GitHub

> > When qubes-firewall starts on the first try, it creates its tables before qubes-network turns forwarding on. At shutdown, qubes-network turns forwarding off before qubes-firewall deletes its tables.
>
> Okay, so forwarding is off by default!
>
> I assume the service startup and shutdown order is mandated by systemd Before/After unit directives, not just by chance? But Requires is missing?
>
> Sounds like an easy fix to make it super-robust also against service startup errors.
>
> But assuming startup errors cannot happen, everything already works as intended and documented? At no point can forwarding still be enabled while firewall rules are missing? Manually tampering with the service does not count, as if an attacker has compromised sys-firewall, they can do anything with the firewall anyway.

ryrona2 is a community member, not a maintainer. The thread's reporter (emanruse) said they won't discuss with AI-assisted posters; a Qubes team member (andrewdavidwong) quoted the docs: the Qubes firewall "is not intended to be a leak-prevention mechanism". Neither is addressed in this reply.

## What our earlier comments already said (link them, don't repeat them)

- Comment 7695607994 (https://github.com/QubesOS/qubes-issues/issues/11352#issuecomment-7695607994): with `qubes-firewall.service` made to fail at start, every forbidden packet got through, because "`qubes-network.service` is ordered after it but doesn't require it"; #2248 is the fail-closed request.
- Comment 7752658628 (https://github.com/QubesOS/qubes-issues/issues/11352#issuecomment-7752658628): the start and stop order inside the firewall qube (the sentence ryrona2 quotes); a failed start still turns forwarding on and blocked IPv4 packets get through (injected failure); apart from failed starts no blocked IPv4 packet got through during start-up or shutdown in the tests; dom0 guarantees neither order between qubes; a stop or restart by hand deletes the tables while forwarding stays on. Its testing fold says no IPv6 traffic was sent and no real system shutdown was tested.
- The test record both rest on: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/43e924645ef1119e4a3bb3b0aa8558bf539245a3/proofs/QubesOS__qubes-issues__11352__start-up-and-shutdown/README.md (its results table has numbered rows; row numbers below refer to it).

## Code facts (qubes-core-agent-linux, upstream main 573c5c057134b6966c2d507e671d7f55dfbd5e1b; these files are byte-identical to v4.3.48, the version in Qubes OS 4.3.2 that the tests ran)

1. The order comes from one unit directive: `Before=qubes-network.service` in `qubes-firewall.service`, line 5. The same unit has `Type=notify-reload` (line 8), so systemd counts `qubes-firewall` as started only when the daemon reports ready. https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/vm-systemd/qubes-firewall.service#L5-L8
2. The daemon reports ready (line 354) right after `init()` has created its tables (line 350) and the `qubes-firewall.d` hooks and user script have run (lines 351-353). https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/qubesagent/firewall.py#L350-L354 The forward chain of those tables has `policy drop`, and traffic from the qubes behind it reaches the per-qube rules through `jump qubes-forward`, which starts empty. https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/qubesagent/firewall.py#L650-L680
3. The daemon loads each qube's own rules only after it has reported ready (lines 358-360). https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/qubesagent/firewall.py#L354-L360 So forwarding can be on before a qube's rules are loaded; until they are, that qube's forwarded packets fall through to the default drop (fact 2).
4. Forwarding is off until `qubes-network` turns it on: its start script writes 1 to `ip_forward` (line 19; IPv6 forwarding in lines 21-24 when the qube has an IPv6 gateway). https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/vm-systemd/network-proxy-setup.sh#L19-L24 Its stop script (the unit's `ExecStop`) writes 0 to both. https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/vm-systemd/network-proxy-stop.sh#L3-L7 Nothing else in the repository sets forwarding in the qube's own network stack (git grep on main). The one other write, in `network/vif-qubes-nat.sh` line 64, is inside the per-qube namespace used for `net.fake-ip`; the end of that pair in the qube's own stack keeps the vif name (lines 7-10, 59-60), so its traffic still goes through the same forwarding switch and the `vif*` rules. Package upgrades don't restart `qubes-firewall`: the RPM spec uses only `%systemd_post`/`%systemd_preun` for it (rpm_spec/core-agent.spec.in lines 727, 760), Debian builds with `dh_systemd_start --no-restart-on-upgrade` (debian/rules line 40), and the Arch hooks only enable it (archlinux/PKGBUILD-networking.install lines 25-34).
5. Neither unit has `Requires=`, `BindsTo=`, `Wants=` or `PartOf=` on the other; each is only `WantedBy=multi-user.target`. No other unit or drop-in in the repository ties them (git grep on main). https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/vm-systemd/qubes-network.service
6. `qubes-firewall.service` has `Restart=on-failure` and `RestartSec=5s` (lines 10-11). https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/vm-systemd/qubes-firewall.service#L10-L11
7. The daemon deletes its tables when its main loop ends (lines 363-405), which happens after SIGTERM (handler, line 696); the QubesDB binding raises an exception rather than returning nothing when its connection breaks (qubes-core-qubesdb main ec6e8299, python/qubesdb.c, `qdbpy_read_watch()` and `none()`). A SIGKILL or an exception leaves the tables in place (no try/finally, lines 690-698). https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/qubesagent/firewall.py#L682-L698

## systemd facts (systemd.unit(5), Before=/After=, https://www.freedesktop.org/software/systemd/man/latest/systemd.unit.html#Before=)

8. "When two units with an ordering dependency between them are shut down, the inverse of the start-up order is applied." So the same `Before=` line also sets the stop order: `qubes-network` stops first, and its stop script turns forwarding off before `qubes-firewall` gets SIGTERM and deletes its tables.
9. "for service units start-up is considered completed for the purpose of Before=/After= when all its configured start-up commands have been invoked and they either failed or reported start-up success", and these settings are "independent of and orthogonal to the requirement dependencies as configured by Requires=, Wants=, Requisite=, or BindsTo=". So `qubes-network` starts after a failed `qubes-firewall` too.

## Run facts (bare-metal Qubes OS 4.3.2, stock packages, Fedora 44 qubes, IPv4 traffic; from the test record above)

10. Delayed starts: forwarding was still off and `qubes-network` had not run while the qube behind the firewall qube was already sending (row 2: 5 runs, 0 / 0 / 0 blocked packets through).
11. Shutdown order: the firewall qube's console shows "Stopped qubes-network.service" before "Stopping qubes-firewall.service" in all 46 recorded shutdown sequences.
12. Failed start, injected before the tables exist (rows 8 and 9): `qubes-network` finished 0.07 s after the failure with forwarding on. In row 8 (fails once) systemd's retry made `qubes-firewall` ready 5.2 s after `qubes-network` had finished, and blocked packets arrived during that gap (133 / 133 / 27). In row 9 (fails on every start) every blocked packet got through until the run ended (1768 / 1768 / 353). Failing closed there is the open request QubesOS/qubes-issues#2248.
13. Nothing failing, no stop by hand: no blocked packet got through in 16 starts of a qube while its firewall qube was booting, 23 forced stops, poweroffs and kills of the firewall qube, and 18 restarts of it (rows 1, 4, 6; already reported in comment 7752658628).
14. After the daemon was up: 3 SIGKILLs (row 11) and a crash on every start for about 30 s on a malformed rule, after the daemon had reported ready (row 12), kept the tables and let no blocked packet through; 10 `systemctl reload` (row 13) let none through.
15. A qube switched to a firewall qube that never served it got the default drop until its rules loaded (row 14: 5 runs, 0 / 0 / 0).
16. One case lets blocked packets through with nothing failing and nobody touching the service: a firewall qube that still holds older, less strict rules for the qube's address applies them until `qubes-firewall` has loaded the current ones. That is our open pull request QubesOS/qubes-core-admin#1042 ("Block a qube's address in the netvm it leaves"), which has the cases and the test results (on stock 4.3.2, blocked packets passed for 2.2 to 5.8 s when `dsthost=` lookups were slow).
17. Not tested: IPv6 traffic, a real system shutdown (said in comment 7752658628's testing fold).

## What the reply must and must not do

- Answer, in this order and in one or two plain sentences each: (a) yes, it's set by a unit directive, which one, with the main permalink; that it also sets the stop order; that forwarding is off until `qubes-network` turns it on; (b) there's no `Requires=` or `BindsTo=`, and what a failed start does to forwarding, linking comment 7695607994 or 7752658628 instead of re-telling it; (c) whether forwarding can be on while rules are missing when nothing fails: facts 3, 14, 15 and the one exception in fact 16, scoped to what was tested.
- Address it to @ryrona2, like our earlier replies in this thread. Plain prose, no headings, no lists, no bold.
- No promise of a PR, no design proposal (don't suggest adding `Requires=` or anything else), no security claim. Don't argue with anyone in the thread. Don't repeat the earlier comments; link them.
- Every number and claim in the reply must be in these facts and on a linked page.
- End with exactly this line: `Written with AI assistance (code reading and reply by Claude Opus 5.5, review by GPT 6.3 Astra).`
