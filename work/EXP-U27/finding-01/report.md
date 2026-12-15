# finding-01: a temporary firewall exception stays in force for as long as the machine slept, while dom0 shows it as ended

Status: confirmed live three times on stock Qubes OS 4.3.2 packages (runs 1, 3c and 5), leaking again after reverting to stock (run 5). The first version of the fix (c4edcb23, check after the qubes are resumed) ended the rule on time when its end was still ahead at the wake-up (run 4), but left a 29.5 s window when the end had passed during the sleep (run 6), because qubesd resumes every qube before that check ran. The revised fix (eda02065) runs the check before any qube is resumed: in run 7 (rule end 71 s before the wake-up) the rule left the firewall qube's QubesDB 0.5 s after the resume handler started, before any qube sent again, and only 24 forbidden UDP rounds (2.4 s of sending) got out while the just-resumed firewall qube applied the change, against 312 with the first version (run 6) and 441 on stock (run 1). Proposed kind and priority for the priority judge: `[sec:low]`. Evidence tier: live nested Qubes OS 4.3.2 lab (KVM, KSM on at L0; no timing claim beyond the order of events). Not posted anywhere.

## What breaks

A temporary firewall exception (Qube Settings "Allow full access for N min", or `qvm-firewall <qube> add --before 0 accept expire=+<seconds>`) is ended by a timer in qubesd. That timer counts only the time the machine is awake: it uses the event loop clock, `CLOCK_MONOTONIC`, which stops during suspend. dom0 itself decides "expired" by the wall clock. So every suspend while such a rule is active moves the real end of the exception back by the time spent asleep, up to the time the rule had left when the machine went to sleep. From the rule's end time on, `qvm-firewall <qube> list` and Qube Settings no longer show it, while the firewall qube keeps enforcing `accept` for that qube.

## Who is affected

Anyone who gives a qube temporary network access and suspends the machine before that access ends. Temporary access is a stock feature (Qube Settings, Firewall rules tab, "Allow full access for N min"); suspend is the normal laptop lid-close path. No setting outside the defaults is needed.

Example: give a qube 30 minutes, suspend after 5 minutes, open the laptop the next morning. dom0 shows the access as ended, but the qube has unrestricted network access for another 25 minutes. With a shorter sleep the extension equals the sleep: run 3c slept 6 minutes while 7 were left, dom0 hid the rule on time, and the firewall qube kept it for 6 more minutes.

Attacker: code running in the qube that was given temporary access, for example a qube the user normally restricts because it handles untrusted data. It keeps network access the user believes revoked and that every dom0 tool shows as revoked, for at most the time the rule had left at suspend. Nothing outside that qube is needed.

Not affected: qubes without `expire=` rules. Permanent rules are not affected by suspend (every run below).

## Code path

qubes-core-dom0 4.3.53 (file copy in `../raw/code/dom0/usr__lib__python3.13__site-packages__qubes__firewall.py`); the same code is on qubes-core-admin `main` d6f47cb4.

- `Firewall.save()` (`qubes/firewall.py` 597-640) writes the rules, fires `firewall-changed` (the net qube's QubesDB is rewritten) and schedules the end with `loop.call_later(expire_when.total_seconds(), self._expire_rules)` (lines 634-640). asyncio's `loop.time()` is `time.monotonic()`, which does not advance while the system is suspended.
- `Expire.expired` (243-244) compares with `datetime.datetime.now()`. `Rule.api_rule` (383-386) returns `None` for an expired rule, so `qvm-firewall list` and Qube Settings stop showing it at the wall-clock end time. `qdb_entries()` (642-659) also skips expired rules, so any reload after the end time drops the rule; without one, the net qube keeps the last rule set it got.
- `_expire_rules()` (590-595) is `load()` plus `save()`. It runs only from that timer.
- `internal.SuspendPost` (`qubes/api/internal.py` 391-470 on `main`) resumes the qubes and runs `qubes.SuspendPostAll`; nothing re-checks the timers.

The firewall qube never sees the end time: `Expire.rule` is `None`, so the rule reaches QubesDB as a plain `action=accept`.

## Proof (live)

Setup: `e2e-u27-c1` (PVH) behind firewall qube `e2e-u27-fwa`, permanent rules `accept dst4=203.0.113.10/32 proto=udp dstports=9999` then `drop`. The test adds `accept expire=+N` on top, suspends dom0 to S3 with `systemctl suspend`, wakes it with QMP `system_wakeup` from the L0 host, and keeps `c1` sending marked packets 10 times per second: UDP to the allowed target, and UDP, ICMP, DNS (to the Qubes resolver and to another one) and TCP SYNs to targets its permanent rules forbid. `e2e-u27-up`, the qube above the firewall qube, logs every marked packet that arrives (raw socket, before netfilter). A watcher logs every change of `/qubes-firewall/10.137.0.27/0000` in fwa's QubesDB, and a loop in dom0 logs `qvm-firewall e2e-u27-c1 list` every 5 s. The VPN client `e2e-u27-vc` (behind the WireGuard qube) sends the same probes throughout. Scripts: `poc/scripts/`, `poc/README.md`.

### Results

Times are relative to the QMP `system_wakeup` on L0 ("resume"). The rule end is the whole-second end time `qvm-firewall` stores. Packet counts are marked packets from `c1` to forbidden targets that reached the upstream qube after the rule's end time (`poc/<run>/window3.txt`, produced by `poc/window3.py`).

| Run | `qubes-core-dom0` | In S3 (L0) | Sleep booked by dom0 | Rule end | dom0 stops showing the rule | Firewall qube drops the rule | Forbidden packets after the rule end (UDP / DNS Qubes / DNS other / TCP SYN) | Last one after the rule end |
|---|---|---|---|---|---|---|---|---|
| 1 | 4.3.53-1 (stock) | 300 s | 303.6 s | 263.3 s before resume | first check after resume (+6.3 s) | +40.9 s = end + 304.2 s | 441 / 454 / 446 / 83 | 312.6 s (upstream qube's clock) |
| 3c | 4.3.53-1 (stock) | 360 s | 363.8 s | +49.0 s | +51.7 s | +413.0 s = end + 364.0 s | 3640 / 3640 / 3640 / 728 | 363.9 s |
| 4 | 4.3.53-2.u27 (fix) | 360 s | 363.4 s | +48.0 s | +50.7 s | +48.1 s = end + 0.1 s | 0 / 0 / 0 / 0 | none |
| 5 | 4.3.53-1 (stock again) | 360 s | 364.1 s | +48.0 s | +51.1 s | +242.5 s = end + 194.5 s, by the workaround at +242.2 s | 1945 / 1945 / 1945 / 389 | 194.5 s (stopped by the workaround) |
| 6 | 4.3.53-2.u27 (first fix c4edcb23, superseded) | 480 s | 486.0 s | 71.3 s before resume | +7.2 s | +34.1 s = rule end + 105.4 s | 312 / 309 / 306 / 61 | 107.7 s |
| 7 | 4.3.53-3.u27 (revised fix eda02065) | 480 s | 484.7 s | 71.0 s before resume | +5.4 s | +3.3 s = rule end + 74.3 s, 0.5 s after `internal.SuspendPost` began | 24 / 24 / 24 / 5 | 77.2 s (2.4 s of sending after the wake-up) |

In every stock run the firewall qube kept the rule until its end time plus the time dom0 spent asleep (run 5 was cut short by the workaround). The first version of the fix dropped the rule at its end time when that end was still ahead at the wake-up (run 4), but not when it had passed during the sleep (run 6): the check ran only after every qube had been resumed, see Fix. With the revised fix the rule left QubesDB before any qube ran again, and the 24 forbidden rounds in run 7 are the time the just-resumed firewall qube took to apply that change (see Fix).

"Sleep booked by dom0" is how much `CLOCK_BOOTTIME` minus `CLOCK_MONOTONIC` grew across the suspend (`clocks.txt`). That difference is the time the monotonic clock, and with it the timer, did not see.

### Which runs count

A run counts only if (a) QEMU on L0 reported the lab VM `suspended` until the QMP wake-up, (b) dom0 booked that time as sleep (`clocks.txt`), and (c) the temporary rule was active when the suspend began.

| Run | Counted | Why |
|---|---|---|
| 1, 3c, 5 (stock), 4 and 6 (first fix), 7 (revised fix) | yes | all three conditions; L0 logs `poc/<run>/t4-*-L0.log` |
| 2 | no | qubesd failed to pause `sys-whonix`, dom0 booked 3 s of sleep (`poc/run2-stock/INVALID-RUN.md`) |
| 3, 3b | no | the lab woke immediately (`raw/l0/t4/t4-s3-expire-3-stock-L0.log`, `t4-s3-expire-3b-stock-L0.log`) |

In this nested lab only the first suspend after a dom0 boot held, so the driver (`raw/l0/scripts/chain4.sh`) rebooted the lab dom0 before runs 3c, 4 and 5. Each run's L0 log records the boot.

### Run 3c in detail (`poc/run3c-stock/`)

- With the temporary rule, before suspend, fwa's QubesDB for c1 has `0000 = action=accept`, `0001 = action=accept dst4=203.0.113.10/32 proto=udp dstports=9999-9999`, `0002 = action=drop` (`qdb-e2e-u27-fwa-with-temp.txt`).
- At 17:34:28Z, 4 s after the wake-up, dom0's `qvm-firewall list` shows rule 0 with `+44s` left. At 17:35:15Z it no longer lists it (`qvm-firewall-view.log`).
- fwa's QubesDB still had `0000 = action=accept` at 17:39:02Z (`qdb-e2e-u27-fwa-after-resume.txt`), while `qvm-firewall e2e-u27-c1 list` showed only the two permanent rules (`qvm-firewall-e2e-u27-c1-after-resume.txt`). Rule 0000 disappeared at 17:41:17.03Z on dom0's clock (`d0watch-fwa-qdb.log`) and 17:41:17.09Z on fwa's (`qdbwatch-e2e-u27-fwa.log`).
- The last forbidden UDP, DNS and TCP packets from c1 reached the upstream qube at 17:41:16.9Z (`summary.txt`: `last after 'dom0 reachable after resume' +134.45s`), 0.1 s before the rewrite. Raw arrivals: `sniff.log`, `upstream-vif.pcap`.
- ICMP to the forbidden host continued to the end of the observation. That is a different, already reported problem: established ICMP flows survive a rule tightening (tracker advisory 07-MEDIUM, QubesOS/qubes-issues#11321, PR QubesOS/qubes-core-agent-linux#704). It is not counted here.
- The VPN client's packets all arrived inside the tunnel (`timeline.txt`, `e2e-u27-vc ... tunnel`).

Run 1 (`poc/run1-stock/`) is the case where the end time passes during the sleep: dom0 hid the rule at its first check after the wake-up, and the firewall qube kept it for another 40.9 s of awake time. Run 1 did not record the package version itself; `poc/run1-stock/PACKAGE-NOTE.md` shows it was the stock package.

## Fix

`patch/0001-api-internal-expire-temporary-firewall-rules-after-r.patch` (QubesOS/qubes-core-admin, base `main` d6f47cb4, commit eda02065, author faycalbaklouti, unsigned so the judge can sign it; bundle `patch/qubes-core-admin-expire-after-suspend.bundle`). In `internal.SuspendPost`, before any qube is resumed, run the expiry check the timer would run, for every qube whose loaded firewall has rules with `expire=`:

```python
        # Timers ending temporary (expire=) firewall rules count only the
        # time the system was awake. Drop rules that expired during sleep
        # before any qube runs again, instead of after the time that was
        # left before suspending.
        for vm in self.app.domains:
            firewall = getattr(vm, "_firewall", None)
            if firewall is None or not any(r.expire for r in firewall.rules):
                continue
            try:
                # pylint: disable=protected-access
                firewall._expire_rules()
            except Exception as e:  # pylint: disable=broad-except
                vm.log.warning("Failed to expire firewall rules: %s", str(e))
```

`_expire_rules()` saves the rules without the expired ones, which rewrites the net qube's QubesDB, and schedules a new timer for the nearest remaining end time. If the end time passed during the sleep, the rule leaves QubesDB while every qube is still paused; the write goes to the net qube's `qubesdb-daemon` in dom0, and `qubes-firewall` applies it as soon as the net qube runs again. If the end time is still ahead, the new timer fires at the right moment. Only qubes whose `Firewall` object is loaded can have a pending timer, because timers are scheduled only in `Firewall.save()` on the cached `vm._firewall` (`qubes/vm/mix/net.py` 289, 779-783). The broad `except` follows the pattern `suspend_pre` uses in the same file (`qubes/api/internal.py` line 378 on `main`): one unreadable `firewall.xml` should not stop the resume handling of every other qube.

Why before the resume. The first version (c4edcb23, kept in `patch/superseded-c4edcb23/` with its package) ran the same check after `await asyncio.wait(coros)`, that is after every qube had been resumed. It passed run 4, where the end was still ahead at the wake-up, but not run 6, where the end had passed during the sleep: `qubes-suspend.service` began its stop (the `internal.SuspendPost` call) at 20:11:27.6Z, c1's first packet after the wake-up reached the upstream qube at 20:11:28.3Z, and the check rewrote fwa's QubesDB only at 20:11:57.1Z, after the slowest qube had resumed (`poc/run6-patched/dom0-journal-suspend.txt`, `sniff.log`, `d0watch-fwa-qdb.log`). 312 forbidden UDP rounds passed in between. The unit test now also asserts that the check runs before any `resume()`; that assertion fails on c4edcb23 and passes on eda02065. Run 7 with this version (rule end 71 s before the wake-up, `poc/run7-patched3/`): `internal.SuspendPost` began at 20:38:52.86Z, the rule left fwa's QubesDB at 20:38:53.34Z (dom0 clock, `d0watch-fwa-qdb.log`), and c1's first packet after the wake-up reached the upstream qube at 20:38:53.82Z (upstream qube's clock, `sniff.log`). fwa's own QubesDB showed the change at 20:38:54.84Z (fwa's clock, `qdbwatch-e2e-u27-fwa.log`) and the last forbidden packet arrived at 20:38:56.20Z. So 24 rounds (2.4 s of sending) passed in the time the just-resumed firewall qube needed to apply the change. Closing that remainder too would need resuming the net qubes, and waiting for `qubes-firewall` in them, before the other qubes; that is a larger change and was not tried.

Open style points for the maintainer-view review: the rest of `internal.py` skips dom0 with `isinstance(vm, qubes.vm.adminvm.AdminVM)`, while this loop uses `getattr(vm, "_firewall", None)` (dom0 has no `NetVMMixin`, hence no `_firewall`). The loop also reaches into `_firewall` and `_expire_rules()`, so a small public method on `Firewall` could replace the protected access. Either change needs the unit arms and the live patched run repeated, because the evidence above is for commit eda02065 exactly.

Interplay with our open PR QubesOS/qubes-core-admin#999 (same timer, lost on qubesd restart): #999 changes `_expire_rules()` to return `(expired, nearest)` without saving, so on top of #999 the call must be `firewall._on_expire_timer()`. That variant is `patch/variant-on-pr999/` (commit 9dcbc938 on #999's head cbb0d313, same placement; the superseded baab1f24 is in `patch/superseded-c4edcb23/`). Whichever lands second needs the matching variant.

### Unit tests and build (Fedora 41 container)

| Tree | `qubes/tests/api_internal.py` | `qubes/tests/firewall.py` |
|---|---|---|
| `main` d6f47cb4 + the new test only | 1 failed (the new test), 4 passed | |
| with the fix eda02065 | 5 passed | 53 passed, 2 xfailed |
| first version c4edcb23 (check after the resume loop) + the new test | 1 failed (the ordering assertion, line 257), 4 passed | |
| fix reverted, test kept | 1 failed (the new test), 4 passed | |
| #999 head cbb0d313 + variant 9dcbc938 | 5 passed; #999's head with only the variant's test: 1 failed | the same 6 `TC_11` failures as #999's head alone: #999's new tests need a `file` storage pool this container lacks (`patch/logs/unit-pr999-head-firewall.log`) |

Logs: `patch/logs/unit-suspend-fix-v3.log`, `patch/logs/unit-suspend-fix-on-999-v3.log`. black 24.4.2 `-l 80`: no changes. Package `patch/qubes-core-dom0-4.3.53-3.u27.fc41.noarch.rpm`, built with `rpmbuild --nodeps` (the container lacks GraphicsMagick, python3-dbus and python3-xen, which only the spec's `BuildRequires` list) from the repo spec on v4.3.53 plus the commit (clean cherry-pick 24d8fcaf), sha256 19b5419c8b2b8a4ca57962d1317cec5c3cfef4a151c432cc520bb586c1e8af61 (`patch/logs/build-suspend-fix-v3.log`). Stock package for the stock and reverted runs: the signed `qubes-core-dom0-4.3.53-1.fc41` from the r4.3 `current` repository, sha256 a76c08f55a98059aa13224a491a986562439e34df736c0f7a021eb7d692b3db6 (`rpm -K`: digests signatures OK, `raw/l0/chain.log`). Package swaps: `raw/l0/scripts/swap-core-dom0.sh`, logged in `raw/l0/chain.log` with `rpm -V`.

### Must keep working (checked with the patched package)

| Behaviour the changed path also serves | Check | Result |
|---|---|---|
| A temporary rule without any suspend still ends at its end time | revised package, `poc/regression-plain-expire-patched3/`: `expire=+45` added 20:42:30.04Z, stored end 20:43:15Z; fwa dropped rule 0000 at 20:43:15.45Z (`qdbwatch-e2e-u27-fwa.log`), last forbidden packet 44.8 s after the rule was added (`timeline.txt`). First version: `poc/regression-plain-expire-patched/` | pass |
| Suspend and resume still complete; every qube resumes | run 7: c1, fwa, up, the VPN qube and its client all passed traffic after the wake-up (`timeline.txt`). `qubes-suspend.service` hit systemd's 45 s stop timeout in this run (46.5 s), as it did with the stock package in run 1 (45.8 s); runs 3c to 6 took 28 to 37 s (`dom0-journal-suspend.txt` in each run folder) | pass; the timeout comes from this nested lab's slow per-qube resume hooks and happens on stock too |
| Permanent rules unchanged by the resume step | run 7: c1's allowed UDP kept arriving after the wake-up (1541 + 38 arrivals) | pass |
| VPN path through a suspend | run 7: every `e2e-u27-vc` packet arrived inside `wg0` (1541 + 50 after the wake-up) | pass |
| Whonix path through a suspend | run 1 (stock): nothing from `e2e-u27-ws` arrived in the clear. The Whonix pair was stopped for runs 3c to 7 after run 2 (`poc/run2-stock/INVALID-RUN.md`); the fix does not touch any qube without `expire=` rules | not re-run with the fix |
| Unit tests of the touched module and of the firewall model | see the table above | pass |

## Related: a wall-clock step has the same effect (one run; this patch does not cover it)

The same timer also ignores wall-clock steps. In `raw/runs/t4-clockback-3600/` (lane folder) c1 got `accept expire=+120`, then dom0 ran `qvm-sync-clock` while the clockvm (`sys-net`) answered `qubes.GetDate` with a time 3600 s in the past. When the timer fired at the right monotonic time, `save()` compared the stored end time with dom0's now-wrong clock, kept the rule and scheduled the next check 3600 s later. After the honest clock came back, `qvm-firewall list` stopped showing the rule while fwa's QubesDB still had `0000 = action=accept`. Forbidden packets from c1 kept arriving until the test's own cleanup, 104.2 s after the rule's real end (by the code, about an hour). Details: `../covered-clean.md` section 4b.

This needs a compromised clockvm, which already sees all traffic of the qubes behind it, or a large benign clock correction while a temporary rule is active, so no security claim is made for it, and it was run once. The fix above hooks only `internal.SuspendPost`. A general fix would re-check temporary rules after any wall-clock change, or cap the timer at a short interval so that `save()` re-evaluates the end time every minute or so. That is a design choice for the maintainer-view review; it was not implemented or tested here.

## Am I affected, workaround, verify

Am I affected (dom0, right after a resume): compare what dom0 shows with what the net qube enforces for each qube that has a temporary rule.

```
grep -l 'name="expire"' /var/lib/qubes/appvms/*/firewall.xml
qvm-firewall <qube> list
qvm-run -p -u root <netvm> "qubesdb-multiread /qubes-firewall/$(qvm-prefs <qube> ip)/"
```

Affected if `qvm-firewall` no longer lists the temporary rule but the net qube still has an `action=accept` entry that the list does not show. Run 3c shows exactly that state (`poc/run3c-stock/qvm-firewall-e2e-u27-c1-after-resume.txt` against `qdb-e2e-u27-fwa-after-resume.txt`).

Workaround: after resuming, push the rules again; the reload skips expired rules.

```
qvm-firewall --reload <qube>
```

Verify: run the `qubesdb-multiread` command again; the extra `action=accept` entry is gone. In run 5 (stock), `qvm-firewall --reload e2e-u27-c1` at resume +242.2 s removed rule 0000 from fwa's QubesDB 0.3 s later (`poc/run5-stock/qdb-e2e-u27-fwa-after-workaround.txt`, `window3.txt`), and no forbidden packet reached the upstream qube after it.

## Duplicate check (13 Dec 2026)

- QubesOS/qubes-issues#11319 (ours, open) and PR QubesOS/qubes-core-admin#999 (ours, open): the same timer is lost when qubesd restarts. #999 keeps `loop.call_later` and does not cover suspend; see "Fix" for how the two fit together.
- QubesOS/qubes-issues#1173 ("Temporarily allowing full access does not revoke it after the time runs out", closed as completed 2020-01-12): the issue today's timer comes from. In the part of the thread GitHub renders, marmarek moved the reload into a qubesd process (2018-02-06, issuecomment-363603230); suspend is not mentioned there. The remaining 14 timeline items were not read (API rate limit), so the judge should re-check.
- Searched qubes-issues for "suspend firewall rule expire", "resume full access", "firewall timer suspend" and "expire monotonic": no match. Tracker: no advisory or proof covers suspend.

## Files

- `poc/README.md`: how the runs were made and how to rerun them; `poc/scripts/`: the drivers and dom0 test functions; `poc/window3.py`, `poc/seqwindow.py`, `poc/window.py`: the analyzers.
- `poc/run1-stock/`, `poc/run3c-stock/`, `poc/run4-patched/`, `poc/run5-stock/`, `poc/run6-patched/` (first fix), `poc/run7-patched3/` (revised fix): every file of the counted runs; `poc/run2-stock/` with `INVALID-RUN.md`; `poc/regression-plain-expire-patched/` (first fix) and `poc/regression-plain-expire-patched3/` (revised fix).
- `patch/`: the revised fix eda02065, its bundle, the variant on #999 (9dcbc938), the built package, unit-test and build logs; `patch/superseded-c4edcb23/`: the first version and its package (runs 4 and 6).
- `planned/`: PR title and body, optional issue text (for the judges; not posted).
- LFS candidates (binary, not committed by this lane): `poc/*/upstream-vif.pcap`.