# Context for patch round 3: revision of QubesOS/qubes-core-agent-linux#711

The artifact is `0001-network-delete-DNS-conntrack-entries-when-DNS-server.patch`: the one commit (d11c2dec) that
would replace the PR's single commit (672cdac4, +263 -2). It sits on main 573c5c05. Its tree is
326210b1f00e0d154cb0dccb7fa69bab8de226b1. Claude Fable 5.2 wrote it.

`git diff --shortstat` against main: posted head 3 files changed, 263 insertions(+), 2 deletions(-); round 2's commit
1 file changed, 10 insertions(+), 1 deletion(-); this commit 1 file changed, 11 insertions(+), 1 deletion(-).

## What changed since round 2

- Code: `stderr=subprocess.DEVNULL` on the conntrack call, and the comment above the loop. Nothing else.
- Commit message: written again as the three critics asked.
- Verification: packages rebuilt from this commit, every live run repeated, a Debian package added.

round-2-RESPONSES.md answers every point of round 2; PLAN.md has the decision record. Read both.

## Read-only material on this host

- The tree: /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/work/pr711 (commit d11c2dec). The base:
  /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/work/repo (main 573c5c05). Don't edit either; search them as you like.
- The touched function in full: network/qubes-setup-dnat-to-ns, `install_firewall_rules()`, lines 84-161. The change
  is lines 151-161.
- The merged precedent for conntrack's output: commit d8fb3534 in the base repository, and `conntrack_drop()` in
  qubesagent/firewall.py lines 200-204.
- The live logs: /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/out/PR-711/logs/live/ (`summary-tables.md` is made
  from them by work/lab711/summ.py). The runs of round 2's commit are in logs/second-try-stderr-visible/.
- The scenario scripts: /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/work/lab711/.

## What the commit does

`install_firewall_rules()` loaded the new rules by replacing the process with nft. It now runs nft with
`subprocess.check_call()` and the same arguments, and then deletes the UDP and TCP port-53 conntrack entries for each
Qubes DNS address with `conntrack -D`. Both output streams of conntrack are discarded, as `conntrack_drop()` does,
and its exit status isn't checked because it is 1 when nothing matched.

## Results on this tree

- CI's test job commands in a Fedora 44 container: `./run-tests` 35 tests pass and CI's shellcheck line is clean
  over 113 files, on main and on this commit (work/ci/logs/main-573c5c05.txt, pr711-d11c2dec.txt).
- `style-check --kind commit-msg`: no failure, no warning. `--kind shape`: no failure, no warning, 12 changed
  non-test code lines.
- Packages: RPMs and a .deb built from v4.3.48 plus this commit with the repository's spec and debian/ directory;
  control RPMs from v4.3.48 alone. The script is identical on v4.3.48, release4.3 and main (sha256 446823d3...);
  the changed script has sha256 aa458b95... in the tree, in both packages and in the qubes.
- Live, bare-metal Qubes OS 4.3.2 (KSM off): client qube, net qube, uplink qube with two stand-in DNS servers, OLD
  and NEW. Each cell is what the servers received from one client socket in a phase, as OLD / NEW.

| Fedora 44 net qube, client socket | Package | second server added | DNS = NEW | no DNS |
|---|---|---|---|---|
| UDP to the primary Qubes DNS address | released 4.3.48 | 19 / 0 | 22 / 0 | 34 / 0 |
| | with this commit | 21 / 0 | 0 / 23 | 0 / 0 |
| | control build | 18 / 0 | 23 / 0 | 33 / 0 |
| UDP to the secondary address | released 4.3.48 | 19 / 0 | 22 / 0 | 34 / 0 |
| | with this commit | 0 / 21 | 0 / 23 | 0 / 0 |
| TCP to the primary address, port 53 | released 4.3.48 | 19 / 0 | 22 / 0 | 34 / 0 |
| | with this commit | 21 / 0 | reset by the new server | - |

- When only the secondary address gets a new server, the UDP socket and the TCP connection to the primary address
  go on. `net.netfilter.nf_conntrack_tcp_loose` is 1 in the tested Fedora and Debian qubes (tcp-loose.log). The TCP
  client sends plain bytes to port 53, not DNS messages.
- New sockets after each change, with this commit: 4 of 4 answers on both addresses after the first two changes,
  0 of 3 with no DNS, 6 of 6 after DNS is set back.
- Other traffic is the same in all arms: a UDP socket straight to OLD port 53 (100 of 100 answers), a TCP
  connection straight to OLD port 8080 (100 of 100 echoes), a UDP socket to port 5353 of a Qubes DNS address.
- Exit status: 0 after a change, 100 when nothing changed, 1 with a traceback when nft fails. With a stand-in
  conntrack that fails, the status is 0 and the new rules are loaded (failing-conntrack.log).
- conntrack's lines in the net qube's journal, start included: 0 in every arm.
- NetworkManager on Fedora 44 with SELinux enforcing (nm-*.log): a second connection with its own DNS server comes
  up while a UDP socket and a TCP connection are open. Released and control: 24 / 0 on both after the change. With
  this commit: UDP 0 / 24, the TCP connection is reset. 0 SELinux denials in all three.
- Debian 13 net qube, where the script reads /etc/resolv.conf: released package (4.3.47, the same script) 23 / 0
  with DNS = NEW and 33 / 0 with no DNS on both UDP sockets; with the .deb of this commit 0 / 23 and 0 / 0, the
  same pattern as on Fedora (dns-debian-stock.log, dns-debian-patched.log).

## Not run

- A Whonix gateway with a workstation behind it (the lab time did not allow it). Named as not run.
- An integration test in qubes-core-admin (lane note only, see PLAN.md).

## Who wrote what

Code and commit message: Claude Fable 5.2 (commit d11c2dec). This context file: Claude Opus 5.5 after a
provider fallback; it describes the tree and the logs and adds no code.
