# RCALW2B-711 round 1 (plan): answers

Author of the answers: Claude Fable 5.2, 14 Dec 2026. Result of the round: blocking, 6 points (GPT 6.3 Astra 3,
Gemini 4 Carbon 3; Claude Opus 5.5: ready after the non-blocking changes; Gemini 4 Neon returned nothing and counts
as not done). All four critics chose option A. No code existed in this round, so there is no shortstat to compare.

Two runs on the lab answer points below. Both used the released qubes-core-agent 4.3.48 on bare-metal Qubes OS 4.3.2
(dom0 boot_id 2b9452b8, KSM off, SELinux enforcing in the net qube, conntrack-tools 1.4.9):

- `logs/exp-unchanged-mapping.log`: with the rules unchanged, the conntrack entries of a UDP socket and of an open
  TCP connection to 10.139.1.1 port 53 were deleted by hand. Both went on: 25 of 25 UDP queries and 25 of 25 TCP
  messages reached the same server after the deletion, the client saw no error, and the entries came back (again
  offloaded). The same log shows how conntrack reports: exit status 0 and "1 flow entries have been deleted" when
  it deleted something, exit status 1 and "0 flow entries have been deleted" when nothing matched, exit status 2 and
  an error text for a bad argument. All of it goes to stderr; the deleted entries go to stdout.
- `logs/exp-networkmanager-qube.log`: in a net qube that runs NetworkManager, `nft` and `conntrack` have the same
  SELinux type (`iptables_exec_t`), the hook is labelled `NetworkManager_dispatcher_script_t` and nm-dispatcher runs
  as `NetworkManager_dispatcher_t`.

## GPT 6.3 Astra

- BLOCKING 1, A deletes the flows of an unchanged mapping too, compare old and new rules per address: **rejected.**
  The first run above shows that deleting such flows interrupts nothing: UDP and an open TCP connection continue
  through the same rule. So there is nothing to preserve by comparing, and the comparison would add parsing of the
  rule strings. Claude Opus 5.5 and Gemini 4 Carbon both say the maintainers would take the plain loop. The case
  stays in the live check: a change of the secondary address only, with a UDP socket and a TCP connection open to
  the primary one, which must go on.
- BLOCKING 2, A hides every failure to remove stale entries: **accepted, fixed in the owner without a branch.** Only
  conntrack's stdout (the list of deleted entries) is discarded. Its stderr stays visible, so a real error shows up
  in the journal; the exit status is not checked because it is 1 whenever nothing matched (second half of the first
  run above). This differs from `conntrack_drop()` in firewall.py, which discards both.
- BLOCKING 3, plan an integration test in qubes-core-admin now: **rejected for now, with the reason.** It would be a
  new submission to another repository for a bug without a demonstrated security impact, and the user stopped new
  non-security submissions on 14 Dec. The pointer (qubes/tests/integ/network.py, whose `configure_netvm()` already
  runs this script at lines 218-224) stays in the lane's facts for a maintainer who asks; it is not a visible fact.
  The regression evidence is the live run in three arms. The two behaviours of the posted unit tests that are
  observable (exit status 100 without a change, a failing nft reported) are in the live check list.
- NON-BLOCKING, keep the cleanup in `install_firewall_rules()` after the load: agreed.
- NON-BLOCKING, `subprocess.call()` plus an explicit exit instead of `check_call`: **rejected.** `check_call` is one
  line, exits 1 like nft does, and gives the visible exception the guide quotes for this script ("better get an
  exception that is easy to find, than _silently_ break DNS", section 7, #593). Opus and Carbon chose it. The
  argument vector stays `["nft", "--", ...]` as on main; no pipe.
- NON-BLOCKING, reuse the command pattern inline, no helper: agreed.
- NON-BLOCKING, keep the second lookup, IPv6 and the missing-binary branch out; Debian's package is `conntrack`:
  agreed, wording fixed in the plan.
- NON-BLOCKING, B's cost is overstated (`runpy.run_path()`, the `qubesdb` stub exists): agreed, wording fixed. B
  stays rejected because asserting the command line restates the code.
- NON-BLOCKING, make the live checks discriminate: accepted. Added: a run that changes nothing must leave the open
  flows in place; another port on a Qubes DNS address; port 53 on another address; a second TCP connection made
  after the first switch, so the removal step is tested on a live connection.
- NON-BLOCKING, distinguish trees and packaging: accepted. `./run-tests` and CI's shellcheck line on main and on the
  commit; hashes of the script in the release, in the reviewed tree and in the installed package.
- NON-BLOCKING, prose of the plan (five quoted constructions): the plan's Problem and Owner paragraphs are
  rewritten; the commit message is written from the final diff.

## Gemini 4 Carbon

- BLOCKING 1, Debian must be tested with a built package, not a copied script: **accepted.** A .deb of
  qubes-core-agent is built from v4.3.48 plus the commit for trixie and installed in a debian-13-xfce clone. If
  that build can't be made to work, the item says so and names the copied script as what stands in.
- BLOCKING 2, the dispatcher path under SELinux needs an open offloaded flow and a denial check: **accepted.** The
  scenario for it exists and was run once on the released package (not yet filed): a second NetworkManager
  connection with its own DNS server comes up while the uplink keeps its address, a UDP socket and a TCP connection
  are open and offloaded, and the journal is searched for `avc:  denied` lines since the start.
- BLOCKING 3, no plan for the commit message and the facts; the test-location remark must not be a visible fact:
  **accepted.** Added as the "Text" section of the plan. The remark is marked for the lane notes only.
- NON-BLOCKING, code decisions: agreed. `subprocess.DEVNULL` qualified (no new import), no `--family ipv4`, the
  `--` kept, `/etc/dhclient.d/qubes-setup-dnat-to-ns.sh` named as the fourth entry point.
- NON-BLOCKING, trade-offs: agreed on `check_call` and on the plain loop. conntrack's stderr stays visible (GPT's
  point 2), which is one step more open than `conntrack_drop()`.
- NON-BLOCKING, verification: both CI commands named; shortstat before and after recorded; the start of the net
  qube with no flows (the script runs from qubes-network.service) is read from the journal; item 4 split into an
  open flow on another port and a direct port-53 flow to another address.
- NON-BLOCKING, prose faults in PLAN.md: fixed in the rewritten paragraphs; none of the quoted constructions goes
  into the commit message.

## Claude Opus 5.5

- NON-BLOCKING, offloaded flows: accepted; the scenario prints the client's entries with their `[OFFLOAD]` flag
  before and after each change.
- NON-BLOCKING, SELinux under the dispatcher: accepted, see Carbon's point 2.
- NON-BLOCKING, the proxy start path and Whonix: the start path is checked (journal of the net qube's first run).
  A Whonix gateway run needs a networked lab with Tor; it is done if a lab slot allows and otherwise named as not
  run. The added calls come after the same nft load Whonix gets today and need the `conntrack` binary its package
  already depends on.
- NON-BLOCKING, one line on the accepted trade-off: added, now with the run that shows the cut doesn't happen.
- NON-BLOCKING, the test location with its line numbers: checked on qubes-core-admin main a9419362 (lines 218-224)
  and recorded.
- NON-BLOCKING, a step for the text: added ("Text" section).
- NON-BLOCKING, keep `--`: agreed.

## Gemini 4 Neon

Returned an empty answer; counted as not done. Gemini 4 Carbon ran as the spare.

## Decision

Option A, with conntrack's stderr left visible. Recorded at the end of PLAN.md.
