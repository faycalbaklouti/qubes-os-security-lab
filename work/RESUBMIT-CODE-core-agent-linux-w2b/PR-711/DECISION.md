# QubesOS/qubes-core-agent-linux#711: decision

**Rewrite.** The posted head 672cdac4 (3 files, +263 -2) is replaced by one commit, d11c2dec
(tree 326210b1f00e0d154cb0dccb7fa69bab8de226b1, 1 file, +11 -1). Claude Fable 5.2 decided this and wrote the commit
as code author on 14 Dec; this file was written by Claude Opus 5.5 from the lane notes after a provider fallback.

## Why the posted code doesn't stay

- It adds a 225-line test file of mocked `subprocess` calls and its spec entry. The test restates the command lines
  the script builds (C4.5), and this script's history has no unit test; behaviour across qubes is tested live or in
  qubes-core-admin's integration tests (guide, section 3).
- In the script it adds a helper, a pipe into nft, a branch for a missing conntrack binary that all three packagings
  already require, and an unrelated change of the `dns` argument. None of that is needed for the bug (C3.2, C3.3).

## Owner and the change

`install_firewall_rules()` in network/qubes-setup-dnat-to-ns is the only writer of the `dnat-dns` chain, so it owns
the stale entries that the rule change leaves behind. The commit runs nft with `subprocess.check_call()` instead of
replacing the process, and then deletes the UDP and TCP port 53 conntrack entries for each Qubes DNS address. Both
streams of conntrack are discarded and its status is ignored, as `conntrack_drop()` in qubesagent/firewall.py does
(d8fb3534). The deletion comes after the load, so no new query can recreate the old mapping in between.

One place per idea: `conntrack -D` call sites in Python are 1 on base and 2 on head. The new one deletes by
destination and port for every client; `conntrack_drop()` needs a source address and would need a new interface.

## Council

RCALW2B-711: plan round 1 blocking (answered), patch round 2 blocking (answered: stderr discarded, Debian run added),
patch round 3 clean, shape round 4 clean on tree 326210b1 (Claude Opus 5.5 and Gemini 4 Carbon said ship). PLAN.md
has the options and the decision record; each round has its RESPONSES.md.

## Tests and proof

- `./run-tests` (35 tests) and CI's shellcheck line pass on main and on the commit (ci-logs/pr711-d11c2dec.txt).
- Live on bare-metal Qubes OS 4.3.2 with packages built as shipped: released package, the commit, a control build of
  v4.3.48; NetworkManager as the trigger; a Debian 13 net qube with a .deb. Proof folder for publication:
  proof-for-publish/QubesOS__qubes-core-agent-linux__711-dns-conntrack/.

## Size

`git diff --shortstat` against main: posted head 3 files changed, 263 insertions(+), 2 deletions(-); this commit 1 file
changed, 11 insertions(+), 1 deletion(-).

## Not part of this PR

- The script asks resolved again and ignores the `dns` argument it is given. That is not this bug; it is a tracker
  note (TRACKER-NOTES.md).
