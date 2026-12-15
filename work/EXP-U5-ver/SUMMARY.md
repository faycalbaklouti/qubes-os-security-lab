# EXP-U5-ver summary (12 Dec)

| ID | Verdict | Action |
|---|---|---|
| EXP-U5-01 mic state cleared on netvm change | Real on stable core-dom0 4.3.53, but already fixed upstream: core-admin ee08419b7d (#9892) is in v4.3.54, in r4.3 current-testing since 12:57 UTC (updates-status#7105). After it, create_qdb_entries() runs only at start, which is what mic.py assumes. | None. No issue or PR (VERDICT-01.md). |
| EXP-U5-02 features-request over 64 KiB kills admin.Events clients | Confirmed live with built RPMs: stock listener and qvm-start-daemon die with LimitOverrunError; core-admin filter: both survive and qubesd still handles the request; client reconnect fix: both survive. | Proof at tracker 9b9992e. New PR queued for qubes-core-admin only ([bug:mid] proposed). Client fix kept as an offer. |
| EXP-U5-03 icon-receiver limit missing on release4.3 | Confirmed: 7ca6dd713b5a only on main; c094093 was picked as 2e88c4f; the cherry-pick applies cleanly. | One 2-sentence comment queued for qubes-issues#11202. |

Pending: mic-live.log (state check of stock 4.3.53 vs upstream 4.3.54 RPM) is queued on /root/e2e/LOCK, which
EXP-U7-ver has held since 17:22 UTC. That lane is stuck in qvm-run to sys-net with qubes-core-dom0 4.4.1-1.u7v84dc557e
still installed. mic.sh restores stock 4.3.53 and removes its qube on exit.

Lab notes: at 17:20 UTC qubesd on the lab dom0 would not start because the running qube u10v-att (EXP-U10 lane) had no
qubesdb-daemon (stale pid 86127). I started `qubesdb-daemon 55 u10v-att` as user and qubesd came back. My first run
(live-run1-aborted.log) is invalid because of this and is not used as evidence. perf3bm's desktop session has no
qvm-start-daemon, qui-domains or qui-clipboard running (likely still dead from an earlier lane's test).
