# EXP-U5-01 verdict: real on stable 4.3.53, already fixed upstream (core-admin 4.3.54 in r4.3 current-testing). No issue, no PR.

What is true: on stable qubes-core-dom0 4.3.53, changing the netvm of a running qube calls create_qdb_entries(),
which fires domain-qdb-create; qubes-gui-daemon's mic.py removes /audio-input-config/<qube> on that event, so dom0
shows the mic as detached and `qvm-device mic detach` fails while pacat-simple-vchan keeps recording (perf3bm logs
from the EXP-U5 lane, boot_id ef0697c8, verbatim in EXP-U5/finding-01/poc/).

Why no submission:
- qubes-core-admin ee08419b7d ("vm: update only network QDB entries on netvm change", Fixes qubes-issues#9892,
  cherry-pick of main 8590cb585b) is on release4.3 and in tag v4.3.54. updates-status#7105 shows core-admin v4.3.54
  uploaded to r4.3 current-testing on 12 Dec 12:57 UTC. After it, on both main and release4.3, the only caller of
  create_qdb_entries() is QubesVM.start() (plus DispVM's override, which only extends it). So domain-qdb-create once
  again fires only at qube start, which is exactly what mic.py assumes. No other path removes the entry on a running qube.
- The mic.py move to domain-spawn is then pure defence against a future caller. A maintainer would see it as
  churn in a lifecycle hook that is currently correct, with a 37-line test, for a bug that is fixed in testing.
  "Less PRs, but more quality" -> not sent.
- The other half (pacat-simple-vchan keeps rec_allowed when the config key disappears) is fail-open but has no
  remaining trigger; noted only, not worth a PR now. Our open gui-daemon#198/#200 touch the same file; don't pile on.

Maintainer-view check of the proposed mic.py patch (for the record): domain-spawn fires before start_qubesdb() and
create_qdb_entries() in QubesVM.start(), so cleaning the AudioVM's entries there is correct for start/restart;
property-set:audiovm handling is unaffected; no regression found, it is simply not needed.

Priority had it been unfixed: [bug:mid] (needs a dom0 user action; the qube cannot trigger it; privacy-relevant UI
desync). Not [sec:*]: no attacker-controlled trigger.

Live state check of stock 4.3.53 vs upstream 4.3.54 RPM on the nested lab: see mic-live.log (if present).
