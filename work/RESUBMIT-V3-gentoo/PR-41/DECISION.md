# PR-41 decision: rewrite, and narrow the PR to the security fix

Target: https://github.com/QubesOS/qubes-gentoo/pull/41, head `e122cb9e8a275d43650d4383d6d5c4b396b425f0` (read from GITHUB-SNAPSHOT taken 2026-12-16T03:03:15Z and with `git fetch origin pull/41/head`), base `release4.2` at `b166e1731e5b38e12c57035559d253662f65448b`. State: open, mergeable, not a draft, no comments, no reviews, no labels. Title: `qubes.eclass: verify requested tag directly and fix netvm [sec:low]`.

Decided by Claude Opus 5.5 (this lane, RESUBMIT-V3-gentoo), 2026-12-16.

## Why the code can't be kept

RESUBMIT-ATTRIB/attribution.json (updated by DEEP-ATTRIB) gives the patch to Gemini 4 Carbon: the original commit `6a364048b8` was written in the audit session "Carbon audit stubdom-legacy+wayland+gentoo+pkgs" (`ses_d9bc181d0ffegaqNAT100egSWs`, 35 of its 46 added lines). The current three commits (`3d77a01`, `e5176ef`, `e122cb9`, 12 Dec 15:57 UTC) came from lane L8-e2e-build-boot (its SUMMARY.md describes the force push `6a364048 -> e122cb9e`), whose messages on this item are 99.8% Gemini 4 Carbon (attribution.json, text step, 488 messages). No Claude transcript covers this code, so under the brief every changed line is written again in this lane.

## What the PR does now, and what it should do

The branch has three commits:

1. `eclass/qubes.eclass`: the security fix for QubesOS/qubes-issues#11387 (+64/-14).
2. `qubes-core-agent-linux` ebuild: make a `gentoo-minimal` template (`USE="networking -network-manager"`) work as a net qube (dependencies, `install-netvm`, services, `/sbin/nft`).
3. `qubes-core-agent-linux` ebuild: fix the `src_install` lines that never removed `/etc/yum*`, `/etc/dnf*` and `/etc/init.d`.

Decision: the revised PR holds one commit, a minimal rewrite of the eclass fix. Commits 2 and 3 leave this PR and go to a tracker note (`TRACKER-NOTE-gentoo-net-qube.md` in the lane dir, with their diff and the existing bare-metal proof).

Reasons:

- One problem per PR (`qubes-code-quality` C1.6, AGENTS.md rule 5: "Keep each PR strictly to one problem"). The body opens with "This fixes two problems", and the title needs "and".
- Commits 2 and 3 are not security fixes: the net qube failure fails closed (no client traffic at all, proof e2d9d55), and the cleanup bug leaves three unused directories. No report of either problem was found in the 2,000-issue qubes-issues dataset (STYLE-DATA-20261214) or this repository's 21 PRs, so as far as our records show they were found by code analysis. Non-security submissions are stopped (user, 14 Dec), and non-security bugs found only by code analysis stay in the tracker (C0.2, qubes-devel msg06016).
- Commit 2 adds 8 packages to `gentoo-minimal` builds (proof e2d9d55, `emerge --pretend`) and would need a Manifest regeneration and a revision bump by the maintainer (old body, "Merge note"). How much a minimal Gentoo template pulls in is the maintainer's call (build-ci family guide: "Minimal templates stay small"). It shouldn't ride along with a security fix.
- The repository's merged contributor PRs are single changes with 1-3 sentence bodies (guide §6: median 21 visible words; #28, #8, #5).

## The eclass rewrite

Owner note (C1.2):

1. Owner: `qubes_verify_sources_git()` in `eclass/qubes.eclass`. It is the only code that decides whether the checked-out sources are a signed Qubes release; all 14 ebuild templates call it from `src_prepare` with `"${EGIT_COMMIT}"`, which is `v${PV}`, or `HEAD` for live ebuilds.
2. Existing pieces to reuse: the function's own loop over candidate tags and its `git verify-tag --raw | grep TRUST_` test (kept unchanged); git's `for-each-ref --format='%(tag)'` reads the tag name stored inside the signed tag object (checked on real qubes-gui-common tags: `v4.2.5` for the genuine tag, empty for a lightweight or missing ref, `v4.2.4` for a ref moved onto the v4.2.4 tag object).
3. Siblings: no other code verifies sources. For a tag name, git-r3 (gentoo `eclass/git-r3.eclass`) fetches `+refs/tags/<tag>:refs/tags/<tag>` and checks out that ref. But when a user gives the commit as a hash or a date (`EGIT_OVERRIDE_COMMIT_*`, `EGIT_OVERRIDE_COMMIT_DATE_*`), it checks out a recorded object ID instead (round 1, point B2). So the check must look at the commit actually checked out: the candidates are the tags on `HEAD`, in both modes.
4. Places this patch will change: the candidate list and the condition inside `qubes_verify_sources_git()`, nothing else.

Duplication counts (C3.7):

| Expression | base `b166e17` | PR head `e122cb9` | new head |
|---|---|---|---|
| `git verify-tag --raw ... \| grep -q TRUST_` | 1 | 2 | 1 |
| GnuPG home cleanup (`_qubes_cleanup_gnupghome; unset -f ...`) | 0 | 5 | 0 |
| tag name read from the tag object | 0 | 2 | 1 |

Left out of the rewrite, with the reason:

- Temporary `GNUPGHOME` under `${T}` and `gpgconf --kill all`: Portage already runs every build with `HOME` in the build's own directory, so the keyring is per build. No problem was shown, so it is a hardening beyond the bug (C3.3).
- The separate `HEAD == refs/tags/<tag>^{commit}` comparison: taking the candidates from `git tag --points-at=HEAD` binds the tag to the checked-out commit in the same loop (round 1, point B2), so no second comparison is needed.
- `local` variables, `--batch --quiet`, an empty-argument `die`, new `die` messages: style changes beyond the bug. The file uses global variables and one `die` message today.

Size: e122cb9 changes 113 lines in 2 files (`git diff --shortstat b166e17 e122cb9`: 2 files changed, 81 insertions(+), 32 deletions(-)). The rewrite is expected at about 10 lines in 1 file; the exact numbers go in SUMMARY.md.

## Tests

The repository has no tests, fixtures or CI (guide §3), so there are no test commits to split. The proof is end to end through Portage (PLAN.md).

## Effect on other queued items

The queued issue edit `JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11387.json` says "This issue covers only the tag check. The PR also covers the `gentoo-minimal` net qube problem." and "At e122cb9, the check rejects the moved tag". If this revision is pushed, the first sentence pair is wrong and the commit name is stale. The queue item's notes ask the judge to drop that line and the commit name from the issue edit.
