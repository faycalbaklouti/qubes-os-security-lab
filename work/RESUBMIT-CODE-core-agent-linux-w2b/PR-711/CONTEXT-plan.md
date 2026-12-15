# Context for the plan round: revision of QubesOS/qubes-core-agent-linux#711

The artifact is PLAN.md. No code of the revision exists yet. The author of the plan is Claude Fable 5.2.

Read-only material on this host:

- The repository at main 573c5c05: /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/work/repo. Don't edit it; search it
  as you like.
  - network/qubes-setup-dnat-to-ns (154 lines; `install_firewall_rules()` is lines 84-151, the nft call is line 151)
  - its callers: network/qubes-nmhook lines 7-19, network/setup-ip lines 181-185,
    vm-systemd/network-proxy-setup.sh line 18
  - the existing conntrack helpers: qubesagent/firewall.py lines 200-204 (`conntrack_drop()`),
    network/vif-route-qubes lines 51-57 (`conntrack_purge`)
  - the tests there are: qubesagent/test_*.py, run-tests, .gitlab-ci.yml
- The posted PR (head 672cdac4, +263 -2): its text, commit message and the only comment (Codecov) in
  /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/snap/PR-711.txt, its diff in
  /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/snap/QubesOS__qubes-core-agent-linux__711.diff. No person has
  reviewed or commented on it.
- The issue: /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/snap/ISSUE-11376.txt (opened by us; labels P: default,
  needs diagnosis, pr submitted, C: networking, affects-4.3; no comments).
- The earlier live proof of the posted head (bare-metal Qubes OS 4.3.2):
  https://github.com/faycalbaklouti/qubes-os-security-lab/blob/45bb8ffe83c50a19f3171df1a3eb1cefc30ea542/proofs/QubesOS__qubes-core-agent-linux__711/README.md

Standing decisions that frame the plan (not open for this round): the PR exists and is being brought in line with
the rules of 14 Dec as a revision; a judge decides later whether and when anything is pushed; the kind tag stays
`[bug:mid]` (a cross-family check found no demonstrated security impact).
