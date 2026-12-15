# Context for the patch round: revision of QubesOS/qubes-core-agent-linux#711

The artifact is `0001-network-delete-old-DNS-connections-when-DNS-servers-change.patch`: the one commit (1a5422e0)
that would replace the PR's single commit (672cdac4, +263 -2). It sits on main 573c5c05. Its tree is
cc8e4c85e0a400d1741fa85400c6fdfa0fd53550. Claude Fable 5.2 wrote it.

`git diff --shortstat` against main: posted head 3 files changed, 263 insertions(+), 2 deletions(-); this commit
1 file changed, 10 insertions(+), 1 deletion(-).

## Read-only material on this host

- The tree: /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/work/pr711 (commit 1a5422e0). The base:
  /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/work/repo (main 573c5c05). Don't edit either; search them as you like.
- The touched function in full: network/qubes-setup-dnat-to-ns, `install_firewall_rules()`, lines 84-160. The
  change is lines 151-160.
- PLAN.md (the version after the plan round, with the decision record) and round-1-RESPONSES.md (the answer to
  every point of round 1).
- Two lab runs made for those answers, on bare-metal Qubes OS 4.3.2 with the released qubes-core-agent 4.3.48:
  /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/out/PR-711/logs/exp-unchanged-mapping.log (entries of an unchanged
  mapping deleted by hand: the UDP socket and the open TCP connection go on; conntrack's exit status is 0, 1 or 2)
  and logs/exp-networkmanager-qube.log (SELinux types of nft, conntrack and the dispatcher hook).
- The posted PR: /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/snap/PR-711.txt and
  /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/snap/QubesOS__qubes-core-agent-linux__711.diff. No person has
  reviewed or commented on it. The issue: snap/ISSUE-11376.txt.

## What the commit does

`install_firewall_rules()` loaded the new rules by replacing the process with nft. It now runs nft with
`subprocess.check_call()` and the same arguments, and then deletes the UDP and TCP port-53 connections to each
Qubes DNS address with `conntrack -D`. conntrack's stdout (the deleted entries) is discarded, its stderr is not,
and its exit status isn't checked because it is 1 when nothing matched.

## Results on this tree

- CI's test job commands in a Fedora 44 container: `./run-tests` 35 tests pass and CI's shellcheck line is clean
  over 113 files, on main and on this commit
  (/srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/work/ci/logs/main-573c5c05.txt and pr711-1a5422e0.txt).
- RPMs build from v4.3.48 (control) and from v4.3.48 plus this change with the upstream spec. The script is
  identical on v4.3.48, release4.3 and main (sha256 446823d3...), and the changed script has the same sha256 on
  both bases (54ee6f77...).
- The released package on the lab, with the scenario of the plan: after the DNS server changes, the client's UDP
  socket and TCP connection keep reaching the old server (22 of 22 queries and 22 of 22 messages in the phase
  after the switch), and the same happens when a second NetworkManager connection with its own DNS server comes up
  (26 queries and 24 messages to the old server; no SELinux denial).
- Not done yet when this round started: the same runs with the patched and the control package, the Debian
  package, and the remaining items of the plan's list. They run on the lab while this round is read. A problem
  found there changes the code and brings a new round.

## Mechanical gate

`style-check --kind commit-msg`: no failure, no warning. `style-check --kind shape`: no failure, no warning; size
11 changed non-test code lines.
