# Plan: revision of QubesOS/qubes-core-agent-linux#711

(Version after the plan round. The version the critics read is in the council record, round 1, inputs.)

## Problem

A client that reuses a DNS socket can keep reaching the old resolver after the net qube changed or removed it.
netfilter looks at nat rules only for a new connection, and `qubes-setup-dnat-to-ns` replaces the rules without
touching the connections made under the old ones. Shown live on Qubes OS 4.3.2: 21 of 21 queries on one UDP socket
still went to the old server after the change. The issue (QubesOS/qubes-issues#11376) is ours, from code analysis,
and tagged `[bug:mid]`.

The posted head is +263 -2: 37 lines in the script and a new 225-line test file with its spec entry. The script
part has a helper, nft through a pipe, a branch for a missing `conntrack` binary and an unrelated use of the `dns`
argument.

## Owner

`install_firewall_rules()` in network/qubes-setup-dnat-to-ns is the only place that writes the chain `dnat-dns`. The
stale connections follow from that write, so removing them belongs right after it. The command pattern exists in
`conntrack_drop()` (qubesagent/firewall.py lines 200-204). Four entry points run the script: network/qubes-nmhook
(checks for status 100), network/setup-ip (passes errors on), vm-systemd/network-proxy-setup.sh (ignores the
result) and the `/etc/dhclient.d/qubes-setup-dnat-to-ns.sh` link.

## Options

- A. In the owner, after the rules are loaded: run nft with `subprocess.check_call()` instead of `os.execvp()`, with
  the same arguments, then delete the UDP and TCP port-53 conntrack entries for each Qubes DNS address with
  `conntrack -D`. About 10 changed lines, one file, no unit test.
- B. A plus a unit test of the script in a new qubesagent/test_*.py with its spec entry.
- C. Delete the connections in the callers when the script reports a change.
- D. Keep `os.execvp()` and delete before nft runs.

## Trade-offs

- A: smallest. An nft failure becomes a traceback and exit status 1, the status nft itself uses. The plain loop also
  deletes the connections of an address whose resolver stays the same. That costs nothing: with the rules
  unchanged, a UDP socket and an open TCP connection went on after their entries were deleted
  (logs/exp-unchanged-mapping.log). conntrack exits 1 when nothing matched, so its status says nothing. It prints a
  status line to stderr on every call, so both of its streams are discarded, as `conntrack_drop()` does; the
  deletion is best effort (changed after round 2, see the decision record).
- B: a test that mocks `subprocess` and asserts the conntrack command line restates the code. The behaviour needs
  two qubes.
- C: the same loop in four places.
- D: a query between the deletion and the rule change recreates the connection with the old mapping.

## Recommendation: A

This is my reading of the repository, not a maintainer's statement.

- The script's history has no unit test: 59736122, 08f9d2a3 (marmarek, +5 -4), 3dbe9c39, 01aa298f and 6473a285
  change only the script. 2256411a adds tests only for the firewall.py part it touches.
- The guide puts behaviour across qubes into the integration tests of qubes-core-admin (section 3, #659, #462).
- The guide quotes marmarek on this script: "better get an exception that is easy to find, than _silently_ break
  DNS" (section 7, #593).
- Commits here have a median of 9 changed lines (section 5).

## Left out on purpose

- The posted head's `dns_resolved = dns`. The function ignores its argument and asks resolved again; that is not
  this bug and becomes a tracker note.
- A branch for a missing `conntrack` binary. All three packagings of the networking package depend on it
  (rpm_spec/core-agent.spec.in line 342 `conntrack-tools`, debian/control line 166 `conntrack`,
  archlinux/PKGBUILD.in line 172 `conntrack-tools`), and firewall.py calls it without one.
- IPv6: the script handles IPv4 DNS only.
- An integration test in qubes-core-admin: a new submission to another repository, stopped for non-security work
  since 14 Dec. Lane note only: the place would be qubes/tests/integ/network.py, whose `configure_netvm()` already
  runs this script (lines 218-224 at a9419362).

## Must keep working (each checked live, before and after)

1. New client sockets get answers on both Qubes DNS addresses after each change.
2. Exit status 0 after a change and 100 when nothing changed. A run that changes nothing leaves open connections
   alone.
3. A failing nft is reported and gives a non-zero status.
4. The real trigger on Fedora with SELinux enforcing: a DNS change made through NetworkManager runs the dispatcher
   hook while an offloaded UDP flow and a TCP connection are open. Their entries go, the traffic follows the new
   rule, and the journal has no `avc:  denied` line.
5. Other traffic stays: a TCP connection to another port of the uplink, a UDP flow to port 53 of an address that
   is not a Qubes DNS address, and a flow to another port of a Qubes DNS address.
6. A change of the secondary address only: connections to the primary address go on.
7. The start of the net qube, where the script runs with no connections yet: no error in the journal.
8. A net qube on debian-13-xfce with a .deb built from the same commit.
9. A Whonix gateway, if a networked lab slot allows; otherwise named as not run.

## Verification plan

`./run-tests` and CI's shellcheck line on main and on the commit. RPMs built from v4.3.48 plus the commit and, as a
control, from v4.3.48 alone, both with the upstream spec; the script is identical on v4.3.48, release4.3 and main,
and its hash is recorded for the release, the reviewed tree and the installed package. Client, net qube and uplink
qube on bare-metal Qubes OS 4.3.2. Released package, patched package, control package: one UDP socket and one TCP
connection per Qubes DNS address across OLD, OLD plus NEW, NEW and no DNS, with the conntrack entries and their
`[OFFLOAD]` flag printed at each step and the queries counted per upstream server. Then the list above.
`git diff --shortstat` against main is recorded for the posted head and for the commit.

## Text

- Commit message: `network:` prefix, lowercase imperative summary within 63 characters, no title tag. The body gives
  the cause and the fix in a few lines wrapped at 72. `Fixes QubesOS/qubes-issues#11376` comes last.
- FACTS.md for the prose step: the symptom first in user terms, one example (the per-server counts of the three
  arms), the full traces for folds, the proof link, limits. Everything the posted text says about the old head is
  dropped: nft through a pipe, the reuse of the `dns` argument, the missing-binary branch, `pytest 5/5`, the
  namespace runs. The test-location remark is marked as not visible.

## Decision record

- Round 1 (plan), 14 Dec: blocking, 6 points. Claude Opus 5.5: ready after non-blocking changes. GPT 6.3 Astra and
  Gemini 4 Carbon: blocks submission. Gemini 4 Neon: empty answer, not done. All chose A.
- Decided: A. conntrack's stderr stays visible (accepted from GPT). No comparison of old and new rules per address
  (rejected with the run that shows nothing is cut). No integration test now (rejected with the reason above). A
  .deb is built for the Debian check, and the dispatcher check runs with open offloaded flows and a search for
  SELinux denials (accepted from Carbon). Every point is answered in round-1/RESPONSES.md.
- Round 2 (patch, commit 1a5422e0), 14 Dec: blocking, 4 points. GPT 6.3 Astra: the Debian run was missing. Gemini 4
  Neon and Claude Opus 5.5: conntrack's stderr puts status lines into the journal. Opus: the checkout had moved on
  during the round.
- Decided after round 2: conntrack's stderr is discarded too. The live runs showed four status lines in the journal
  at every start of a net qube and at every DNS change, and the repository removed this output from the firewall
  code after a user report (d8fb3534, "qubes-firewall: Suppress extraneous conntrack output",
  QubesOS/qubes-issues#9760). This reverses the round-1 decision that followed GPT. No filter that still prints
  real errors: that would be a new branch for a failure nobody has seen. The commit message was rewritten as the
  three critics asked. One tree goes forward: commit d11c2dec, tree 326210b1; the packages were rebuilt from it and
  every live run was repeated, with the Debian package and the wider socket coverage GPT asked for. Every point is
  answered in round-2/RESPONSES.md.
