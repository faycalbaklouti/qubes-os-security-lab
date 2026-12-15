# RCALW2A-705 round 1 (plan): responses

Author: Claude Opus 5.5. Valid critics: GPT 6.3 Astra, Gemini 4 Neon; Gemini 4 Carbon timed out (not counted).
Outcome codes as in the skill.

`git diff --shortstat origin/main` before (posted head 64d6fd7d, written by Gemini 4 Carbon): 3 files changed,
76 insertions(+), 3 deletions(-). After (w2a-705, 2fb0ebf3): 3 files changed, 35 insertions(+), 2 deletions(-).

## Gemini 4 Neon, blocking

1. Misattributed non-objection; the 3 Dec design missing. Fixed: no maintainer has reviewed any group design;
   HW42's 16:38 reply retracted only his later-priority table. The 3 Dec design (accept policy, NetworkManager
   uplinks in group 1, `iifgroup 1 drop`) is now option 5 and rejected: it is a deny-list that stays open for every
   interface the hook doesn't tag (a wg-quick tunnel, an interface added by hand), while the drop policy fails
   closed; allow-lists over deny-lists (omeg, QubesOS/qubes-core-agent-windows#21).
2. nmcli reads the saved profile; guards, PATH, errors. Fixed in the owner: the hook asks NetworkManager for the
   settings applied to the device (Device.GetAppliedConnection over D-Bus). python3-dbus is already a dependency of
   qubes-core-agent (RPM Requires python3-dbus-python, Debian Depends python3-dbus), and qubes-setup-dnat-to-ns,
   which the same hook runs, imports dbus. The hook only acts on interfaces in group 0 or 3 (read from sysfs), so an
   empty or non-device argument and every other group are left alone, and Python runs only for those. Errors are not
   hidden: a failed lookup prints its traceback to the dispatcher's journal and counts as "not shared" (fails
   closed). PATH: `ip` is checked in the live dispatcher on Fedora 44 and Debian 13; a PATH line is added only if
   the live run shows it missing.
3. Dropping the trailing counter. The revision keeps the bare `counter` at the end of the chain, as every
   policy-drop chain in these files does; the plan text was wrong and is corrected.
4. Verification incomplete. Fixed in the plan: the same emulated net qube run on Debian 13 with the .deb; IPv6
   addresses on the emulated links and IPv6 forwarding cases; both directions between the two network cards;
   established replies. Docker: its forwarding rules loaded exactly as HW42 posted them on #11320, with a
   container namespace behind the bridge (outbound, replies, a published port without and with a custom-forward
   rule). Real Docker is not installed in the lab qubes (no package source there); that is a stated limit.

## Gemini 4 Neon, non-blocking

- Trade-offs: fixed (FACTS.md limits): one group 3 opens both families when either is shared; any bridge in
  group 0 is accepted, including one a user built around a network card; non-NetworkManager hotspots need
  custom-forward; qubes-ipv4.nft and qubes-ipv6.nft are config files, so an edited copy keeps the old rules on
  upgrade (rpmnew / dpkg prompt).
- Scope: fixed in FACTS.md: every qube loads the rules; in app qubes only containers forward, and the bridge rule
  covers them. #8222 was container outbound traffic ("Try any network operation like dnf update"), which the bridge
  rule keeps working.
- Sibling files: checked. Group 3 appears nowhere else in the repository (grep for "group 3"); antispoof matches
  only iifgroup 2, the flowtable only iifgroup 2 oifgroup 1, qubes-ipv6-disabled.nft already drops forwarding.
- openQA: build 202612141655 shows no new failure in the network or firewall suites; the Whonix update test passed
  on 12 Dec and timed out on 14 Dec at the same head; the USB, Windows and reboot tests do not involve forwarding.
  Nothing more is claimed.
- Commit message and body plan: fixed (message in PR-705/commit-msg.txt, style-check clean; body from FACTS.md).
- D0 in PLAN.md: internal.

## GPT 6.3 Astra, blocking

1. Profile instead of applied settings. Fixed (Neon 2).
2. Scope of the exceptions. Fixed partly: both limits are stated (Neon non-blocking 1). Rejected: separate groups
   per address family. NetworkManager routes a family through a hotspot only when that family is shared, so the
   extra accept has no traffic to match; splitting would double the rules and the hook for no case shown. A bridge
   that carries a network card cannot be told apart in nftables (no match on bridge members).
3. Ownership of group 3. Fixed partly: no Qubes code uses group 3; the hook moves only 0 to 3 and 3 to 0, so a group
   someone else set is never changed; a failed lookup fails closed and is logged. NetworkManager runs the
   dispatcher's scripts in event order, so the last event decides; the live run includes an up followed at once by
   a down.
4. Docker's own rules, published port. Fixed partly (Neon 4): Docker's rule set as posted by HW42; real Docker not
   run.
5. Upstream reproduction, live Debian, regression test. Fixed: the three network files are identical on main and
   v4.3.48; Debian live run added. A cross-qube regression test belongs in qubes-core-admin's integration tests:
   tracker note, not this PR.
6. openQA wording. Fixed: "passed on 12 Dec and timed out on 14 Dec at the same head; the cause is not known."

## GPT 6.3 Astra, non-blocking

- Chain order: kept (custom-forward, invalid, established, oifgroup 2 drop, then the accepts).
- Options 3 and 4: rejected for the reasons given (coverage, not code size).
- POSIX shell, existing DNS and proxy actions untouched, no suppressed errors: done.
- Counters: Neon's evidence (every policy-drop chain here ends with `counter`) decides; kept.
- Version and changelog untouched; one commit; no co-author trailer: done.

## Decision

Option 2 with the applied-settings lookup: forward policy drop with accepts for groups 2 and 3 and for local
bridges in group 0, and a hotspot block in qubes-nmhook that reads the applied settings over D-Bus.
