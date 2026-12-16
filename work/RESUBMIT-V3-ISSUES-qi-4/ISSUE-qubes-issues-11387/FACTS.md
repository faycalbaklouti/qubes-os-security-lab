# Facts for QubesOS/qubes-issues#11387 (body rewrite)

Title (unchanged): Gentoo overlay checks any tag on the commit instead of the requested tag [sec:low]

- What breaks: the Gentoo overlay's source check (`qubes_verify_sources_git` in eclass/qubes.eclass) accepts a trusted signature on any tag that points at the commit of the requested tag, instead of checking the requested tag itself.
- Security grounds (kind sec, priority low; confirmed by the cross-family kind review): attacker = whoever controls the Git server a Gentoo build fetches Qubes sources from (the ebuilds fetch from github.com over HTTPS by default). What they control: the tags and commits served. Effect/boundary: they can serve an older signed release under the version tag an ebuild asks for, and the check accepts it, so Portage could build and install older code under the requested version (rollback). Limit: they can only pick among versions the Qubes developers signed; the older commit must carry a signed tag. Precondition: only Portage builds from the Gentoo overlay; neither R4.3 template repository lists a Gentoo template (https://yum.qubes-os.org/r4.3/templates-community/rpm/ and https://yum.qubes-os.org/r4.3/templates-community-testing/rpm/). What was shown: outside Portage, in a plain clone of the core agent sources, the stock check accepted `v4.2.38` after it was moved, unsigned, to the commit of `v4.2.26` (run 16 Dec 2026).
- Release: R4.3, Gentoo overlay `release4.2` at b166e17 (its newest release branch).
- Steps (run exactly as written on 16 Dec 2026, Ubuntu 24.04, Git 2.43, GnuPG 2.4.4):
  1. Clone the core agent sources and the Gentoo overlay:
```sh
git clone -q https://github.com/QubesOS/qubes-core-agent-linux
git clone -q -b release4.2 https://github.com/QubesOS/qubes-gentoo
```
  2. In the core agent clone, point the tag `v4.2.38` at the commit of the older release `v4.2.26`:
```sh
cd qubes-core-agent-linux
git tag -f v4.2.38 'v4.2.26^{commit}'
```
  3. Run the overlay's check on `v4.2.38` with a throwaway GnuPG home:
```sh
GNUPGHOME=$(mktemp -d) QUBES_OVERLAY_DIR=../qubes-gentoo bash -c 'die() { echo "die: $*"; exit 1; }; . "$QUBES_OVERLAY_DIR"/eclass/qubes.eclass; qubes_verify_sources_git v4.2.38; echo rc=$?'
```
- Expected: the check fails for the moved tag `v4.2.38`.
- Actual (16 Dec run):
```text
gpg: inserting ownertrust of 6
rc=0
```
  The same run shows `git cat-file -t v4.2.38` = `commit` (not a signed tag object) and `git tag --points-at=v4.2.38` = `v4.2.26`, `v4.2.38`.
- Cause pointer (one permalink): https://github.com/QubesOS/qubes-gentoo/blob/b166e1731e5b38e12c57035559d253662f65448b/eclass/qubes.eclass#L13-L22
- Fix: QubesOS/qubes-gentoo#41 (open). It carries the explanation. With its head (e122cb9) the same check stops with `die: Tag header mismatch for v4.2.38 (got '')!` and still accepts the genuine signed tag when it is checked out.
- Scope change, one sentence at most: this issue is only about the tag check. QubesOS/qubes-gentoo#41 also fixes a separate problem: a `gentoo-minimal` net qube passes no client traffic (it fails closed, so it is not a security issue). The earlier body described it; the PR carries it now.
- Proof page for this run (steps, logs, model for each step): PROOF_URL (write this placeholder exactly; the publisher replaces it).
- Dropped on purpose: the live NetVM table (its rows came from an earlier version of the PR), the harness fold with the wrong "FIREWALL FAIL-OPEN" label, test caveats about the 2023 Portage tree.
- Disclosure sentence facts: an AI agent found the bug, ran the steps and wrote this text; nothing was checked by hand by a person.

Format: QubesOS/qubes-issues, an edit in place of our own open issue. Use the six template headings exactly, nothing else: ### Qubes OS release, ### Brief summary, ### Steps to reproduce, ### Expected behavior, ### Actual behavior, ### Additional information. Expected and Actual are observations, one line each plus the decisive output lines. Additional information points (cause, fix link, proof, workaround, limitation), it doesn't narrate. At most one <details> fold with the decisive lines of the observed trace; full logs stay on the proof page. No mentions (the issue is already open). No lab host or lab qube names, no lane or audit IDs, no model names except in the last line. The body ends with exactly one line of the form `Written with AI assistance: <what the AI did and what was checked by hand>.` and has no other model line; the proof page lists the model for each step.
