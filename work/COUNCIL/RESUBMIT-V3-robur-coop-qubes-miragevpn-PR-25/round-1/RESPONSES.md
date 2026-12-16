# Round 1 responses (author: Claude Opus 5.5)

Shortstat against `origin/main` before the round (PR head f9fcab55): `2 files changed, 3 insertions(+), 3 deletions(-)`. After the round (602c9b12): `2 files changed, 3 insertions(+), 3 deletions(-)`. Tree unchanged: `24db84bbb48fc349623af4167d55e1b7b50f6aa4` before and after.

## BLOCKING

1. First commit fails the hash check. Accepted (fixed in the owner, no new branch). The two commits are squashed into one commit carrying both the code and `qubes-miragevpn.sha256` (layout 2). The repository's precedent is a separate `update hashsum` commit, but the user's standing rule of 15 Dec says every commit passes the repository's checks on its own, and a merged PR keeps its commits, so the intermediate tree would fail CI's comparison in history. One commit describes one logical change. The tree is the same as before (`24db84bb`).

2. Proof reuse condition. Accepted in part.
   - Accepted: tree equality is now checked directly, not inferred from the hash line. `git rev-parse HEAD^{tree}` of the final commit 602c9b12 and of the tested PR head f9fcab55 both give `24db84bbb48fc349623af4167d55e1b7b50f6aa4`, and `git diff --exit-code f9fcab55 602c9b12` is empty. A proof addendum page (proof-for-publish/robur-coop__qubes-miragevpn__25-rework/README.md) records this, names the original tested revision f9fcab55, links the original logs at tracker 64c342320, and keeps the freshness caveat.
   - Rejected: a new Podman build or a repeated live run. The source tree is byte-identical to the tree that was built twice with the project's Dockerfile (both `d984370d...`) and tested on bare metal; the build is pinned (base image digest, Debian snapshot, opam-repository commit, miragevpn pin), so a rebuild of the same tree adds no information. The body claims only the Docker build; upstream CI runs both workflows on the push. aws3 and aws4 were unreachable (ssh timeout) and e2e1 answered CAPACITY WAIT, so a heavy rebuild would also land on the shared lane host.

3. Commands and attribution in the folds. Accepted in part.
   - Accepted: each plain fold names what was run: the probe script `raw/ovpn_client_probe.py` in the client qube (linked) and, for the build, the project's Dockerfile build plus CI's `sha256sum` comparison command. The run files record the script but not its exact command line, so the fold names the script rather than inventing a command line.
   - Accepted: the per-step model list will be on the linked page. The pipeline writes the 'Models used for each step' table from the queue item's `models` field into the proof page before the pre-judge; the addendum page is the item's `proof`, so the table lands there.

## NON-BLOCKING

1. Rationale for rejecting B and C. Accepted. PLAN.md's decision section now prefers A under C2.1 and C3.1 (the client path already uses the same bind; the two paths keep their caches differently, a `ref` and the fold accumulator saved into `t.oc_fragments` by `ovpn_loop`). The misstated C3.2 reason is dropped.
2. Commit message opens with implementation details. Accepted. New body opens with the symptom ("Client qubes lose UDP replies that arrive through the tunnel as IPv4 fragments."), then the cause in present tense, then the imperative fix; the internal harness note is gone; `Fixes #24` last.
3. Impact broader than shown. Accepted. Commit message and facts say "UDP replies that arrive through the tunnel as IPv4 fragments"; "every client qube" is gone from the text facts.
4. Visible checksum sentence repeats the diff. Accepted. The checksum goes into the Testing and verification fold, with the two reply sizes, the regression results and the exclusions.
5. QubesOS conventions attributed to this repository. Accepted. PLAN.md's decision cites the repository's own log (lowercase imperative subjects: 5cd8457, 464d177, "update hashsum") and treats the title suffix, disclosure and folds as our submission rules, not robur's preference.
