# QubesOS/qubes-core-agent-linux#711: decision

**Rewrite, reusing commit d11c2dec of lane RESUBMIT-CODE-core-agent-linux-w2b unchanged.** The posted head 672cdac4
(3 files, +263 -2) was written by Gemini 4 Carbon (RESUBMIT-ATTRIB), so it can't ship. d11c2dec (tree
326210b1f00e0d154cb0dccb7fa69bab8de226b1, 1 file, +11 -1) was written by Claude Fable 5.2 in lane
RESUBMIT-CODE-core-agent-linux-w2b: transcript /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/attempt-2/out.jsonl on
aws2, where the turns that write the conntrack loop carry model claude-fable-5-2 (lines 5405, 52476, 52550, 52867,
75561, 112333, 113041). Its earlier queue item was held only because its last shape round lacked an independent
verdict; this lane ran that round again (clean).

Decided by Claude Opus 5.5 (this lane), 16 Dec 2026.

## Owner and the change

`install_firewall_rules()` in network/qubes-setup-dnat-to-ns is the only writer of the `dnat-dns` chain, so it owns
the conntrack entries that a rule change leaves stale. nft now runs with `subprocess.check_call()` and the UDP and
TCP port 53 entries of each Qubes DNS address are deleted afterwards; conntrack's output is discarded and its status
ignored, as `conntrack_drop()` in qubesagent/firewall.py does since d8fb3534. `conntrack -D` call sites in Python: 1
on base, 2 on head (the existing one deletes by source address for one client). conntrack is required by all three
packagings. Callers keep exit 0, 100 (unchanged rules, before nft runs) and non-zero.

## Tests

No unit test: the script has no test fixture here, and a mocked-subprocess test only restates the command lines.
Proof: the live runs of lane w2b on this exact tree (bare-metal Qubes OS 4.3.2: released package, the commit, control
build, NetworkManager trigger, Debian 13 .deb). Repeated here: `./run-tests` 35 OK and shellcheck clean on main and
on d11c2dec (16 Dec). Commit layout: one commit, nothing to split.

## Size

`git diff --shortstat` against main: posted head 3 files changed, 263 insertions(+), 2 deletions(-); final 1 file
changed, 11 insertions(+), 1 deletion(-).

## Council

RESUBMIT-V3-core-agent-linux-2-PR-711: round 1 plan (Gemini 4 Neon, blocking on the text plan, all accepted), round
2 shape on tree 326210b1 (GPT 6.3 Astra: ship, clean). Body: RESUBMIT-V3-core-agent-linux-2-PR-711-body.
Earlier record: COUNCIL/RCALW2B-711 rounds 1-4.

## Title

Changes with the subject: `network: delete DNS conntrack entries when DNS servers change [bug:mid]`.
