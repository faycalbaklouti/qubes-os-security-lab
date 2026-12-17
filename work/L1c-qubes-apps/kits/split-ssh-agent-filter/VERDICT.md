# qubes-app-linux-split-ssh: clients of a shared agent can wipe/lock/add keys

Recommendation: ISSUE_ONLY, `[low priority]` yes (design question with a ready patch). Open the PR only if
a maintainer asks for the filter. If the judge wants to cut issue volume too: DO_NOT_SEND is defensible
(availability-only impact between clients of one agent, opt-in package, workaround = one agent per client).

## Design question answered
- Upstream README (main b7082e9): "the qrexec policy in dom0 decides which client may reach which
  agent. A compromised client can use a key for as long as the policy allows, but it cannot read or copy
  the key itself." It does not promise isolation between clients that share one agent, and the service
  deliberately forwards the raw agent protocol (`exec socat - UNIX-CONNECT:$sock`). This is the normal
  OpenSSH agent-forwarding property (any holder of the socket can use every agent operation).
- So it is not a broken documented guarantee. It is a hardening gap that Qubes treated as worth closing in
  sibling tools: split-gpg2 filters agent commands (QSB-124 was a bypass of that filter) and QSB-084 covered
  a split-gpg client deleting/generating keys. Here the effect is non-persistent (keys reload from
  `~/.ssh/identities.d/<agent>` when the agent restarts).
- Attacker: a compromised client qube allowed by policy to reach agent X. Gain: availability loss for other
  clients of X (remove-all, lock), and injecting its own key into X (no confidentiality or integrity break
  demonstrated: other clients would only offer an extra key). No key disclosure. No code execution:
  OpenSSH 9.9+ restricts PKCS#11 provider paths (`-P` allow-list default) and loads them in
  ssh-pkcs11-helper; not claimed.
- Package: opt-in, new (1.1.0, Oct 2026). Duplicates: none (qubes-issues #1962 explore split-ssh,
  #11101 pcscd user; repo has only PRs #1, #2).

## Evidence (tier: container harness with the real qubes.SshAgent script; not live)
- `tests/split-ssh-e2e.sh`: Fedora 44, openssh-clients 10.2p1, socat <public-ip>; agent `work` in
  /run/split-ssh; two client sockets that run `qubes.SshAgent` per connection.
- `logs/pre-fix.log` (main b7082e9): client A `ssh-add -D` + `ssh-add -x` -> client B "no identities",
  signing fails.
- `logs/post-fix.log` (tracker commits 3+4 on b7082e9): both refused, B still lists and signs.

## Patch (prepared, not recommended as a PR unless asked)
`patch/0001..0003` = commits 3, 4 and 5 of the tracker's `frontiers/qubes-app-linux-split-ssh-main.patch`
(filter, session-bind extension, one-line error instead of a traceback), applied unchanged on b7082e9
(author reset; tracker Co-authored-by trailers kept in the patches, dropped in commit-msg.txt).
New ~110-line Python file + packaging. `logs/post-fix.log` was run with all three.

## Other split-ssh patches in the tracker (DO_NOT_SEND)
| Patch | Content | Verdict |
|---|---|---|
| frontiers 1/5 | `ssh-agent -P ""` (no PKCS#11 providers) | DO_NOT_SEND: breaks vault-side PKCS#11 users (see qubes-issues#11101 for such setups); the filter already blocks client-side provider loading |
| frontiers 2/5, saturation/s6 qubes-app-linux-split-ssh-main.patch | create key/forwarder dirs as the user instead of root `install -o` | DO_NOT_SEND: user vs root inside the same qube (passwordless root by default), not a boundary |
| frontiers 5/5 | filter prints a one-line error instead of a traceback | part of the filter patch above (only meaningful with it) |
