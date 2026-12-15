# Lane L1b: upstream kits for four verified findings (firewall, GUI daemon, builder)

Nothing was posted. Three kits are queued for the judges (`JUDGE-QUEUE/items/L1b-*.json`); one is not
recommended for submission.

| Item | Still on upstream main? | Duplicate? | Attacker | Evidence | Recommendation | Kit |
|---|---|---|---|---|---|---|
| i-2: IPv6 `proto=` rules bypassed with an extension header | yes (573c5c0, release4.3) | no | root in a qube behind an IPv6-enabled net qube with "drop X, then accept" rules | live bare metal before/after + netns + 4 distro nft versions + unit | PR only, `[bug:low]` (judge may consider `sec:low`) | `kits/i-2/` |
| i-5: qubes-firewall stop/restart deletes the tables (qubes-issues#11352) | yes | the issue is open (needs diagnosis); our diagnosis comment is there, no maintainer reply | none (root or admin in the net qube; fail-open contrary to the docs) | live bare metal: stock 1 + 6 packets out, fix 0 + 0, accept works | PR `Fixes #11352`, no new comment, `[bug:mid]` | `kits/i-5/` |
| i-6: MSG_MAP on MapNotify leaks 4 stack bytes | yes (4d8c251, release4.3) | no; none of the 23 open gui-daemon PRs touches it | any qube with a tray icon | live bare metal: main build sends `0xbcb79b5a`, fix 0; shipped 4.3.20 sent 0 (same bug in its code) | PR only, `[bug:low]`; judge to weigh against our 9 open gui-daemon PRs | `kits/i-6/` |
| i-9: builderv2 host git runs repo-config helpers | only in `qb package diff` | no | a compromised fetch cage, which already controls the built source | harness: real git 2.43 / 2.54 + real builderv2 code | DO_NOT_SEND (no small fix; needs an already-compromised cage) | `kits/i-9/` |

Proofs (tracker permalinks):
- i-5: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1bca1699f44e89f52caecb24a08283c9d90481fc/proofs/QubesOS__qubes-issues__11352/README.md
- i-2: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9a2d096a0c060caea4774f7903480d92276a06fe/proofs/QubesOS__qubes-core-agent-linux__ipv6-meta-l4proto/README.md
- i-6: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be2b217d16c8034e13092e296e7d5425d28f157d/proofs/QubesOS__qubes-gui-daemon__mapnotify-map-info/README.md

Tracker corrections proposed (`TRACKER-CORRECTIONS.md`):
- Advisory 24: the header needs CAP_NET_RAW, so the attacker is root in the qube, not "an unprivileged process".
- Advisory 53 / README PC-chain 5: `get_version()` and `get_source_commit_hash()` do not run `.git/config` helpers
  (fsmonitor, filter.clean, diff.external, textconv tested); only `qb package diff` does.
- Advisory 23 splits into three verdicts: MapNotify leak (kit i-6); stale `_NET_FRAME_EXTENTS` (still present, not
  sent: low impact, area just reworked upstream); AudioVM mic state (still present, needs its own review).

Environment notes: the main AWS nested lab's dom0 stopped answering during this lane (both transports), so the
live runs moved to perf3bm (bare metal, KSM off). On perf3bm, `qvm-start-daemon` skips every qube because
`app.local_name` is the host name; `kits/i-6` works around it with `start_gui.py`. Another lane's qubesd
restarts disrupted two runs; those logs are kept with names saying so, and the final runs held `LOCK` shared.
