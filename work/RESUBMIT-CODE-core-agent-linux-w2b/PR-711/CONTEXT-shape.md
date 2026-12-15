# Context for the shape review: QubesOS/qubes-core-agent-linux#711, final tree

The artifact is `0001-network-delete-DNS-conntrack-entries-when-DNS-server.patch`: the one commit (d11c2dec) that
would replace the PR's single commit (672cdac4). It sits on main 573c5c05. Its tree is
326210b1f00e0d154cb0dccb7fa69bab8de226b1. This is the tree that would ship. Claude Fable 5.2 wrote the commit.

`git diff --shortstat` against main: posted head 3 files changed, 263 insertions(+), 2 deletions(-); this commit
1 file changed, 11 insertions(+), 1 deletion(-).

Council record before this round: plan round 1 (blocking, answered), patch round 2 (blocking, answered: conntrack's
stderr discarded, Debian run added), patch round 3 (clean). The answers are in round-1/2/3-RESPONSES.md here, and
CONTEXT-patch-r3.md has the tree's test and live results. Read them.

## Read-only material on this host

- The tree: /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/work/pr711 (commit d11c2dec). The base:
  /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/work/repo (main 573c5c05). Don't edit either.
- The touched function in full: network/qubes-setup-dnat-to-ns, `install_firewall_rules()`, lines 84-161.
- The four callers of the script: network/qubes-nmhook, network/setup-ip, vm-systemd/network-proxy-setup.sh and the
  /etc/dhclient.d link (Makefile line 246).
- The other conntrack callers: `conntrack_drop()` in qubesagent/firewall.py lines 200-204 and `conntrack_purge()` in
  network/vif-route-qubes lines 51-57.
- Live logs: /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/out/PR-711/logs/live/.

## Mechanical gate (style-check --kind shape, on this tree)

No failure, no warning; 12 changed non-test code lines. `--kind commit-msg`: no failure, no warning.
