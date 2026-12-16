# PLAN: rework of QubesOS/qubes-gentoo#41 (code and text)

Author: Claude Opus 5.5 (lane RESUBMIT-V3-gentoo). Details and evidence: DECISION.md.

## Problem

`qubes_verify_sources_git()` in `eclass/qubes.eclass` accepts a trusted signature on any tag that points at the requested object. So a Git server that serves an older signed release under the requested tag name (a lightweight tag on the old commit, or the ref pointed at the old signed tag object) gets the older code built and installed as the newer version. PR #41 fixes this, but its code was written by Gemini 4 Carbon, and it also carries two non-security ebuild changes. Its eclass hunk adds 64 lines and releases its temporary GnuPG home in five places.

## Code options

A. Keep all three commits and rewrite their lines as they are. No scope change, but the PR stays two problems (C1.6). The eclass hunk keeps unrelated hardening (temporary GNUPGHOME, gpgconf) and the five-fold cleanup (C3.7), and the body has to explain both problems.

B. Rewrite the eclass hunk minimally and keep the two ebuild commits. The eclass part gets fixed, but the PR still holds two problems, and the net qube commit needs a Manifest regeneration and a revision bump.

C. (chosen) One commit with the minimal eclass fix. The net qube and `/etc` cleanup commits go to a tracker note with their diff and the existing bare-metal proof. They are non-security (the net qube fails closed) and were found by code analysis, and non-security submissions are stopped. Trade-off: a tested functional fix leaves the upstream PR, and the queued issue edit for qubes-issues#11387 must drop its sentence "The PR also covers the gentoo-minimal net qube problem".

The change for C, in the owner `qubes_verify_sources_git()` (the only source check, called from `src_prepare` of all 14 ebuild templates):
- Candidates: the requested tag alone. For live ebuilds (`EGIT_COMMIT=HEAD`), any tag on HEAD, as today.
- A candidate counts only if the name stored in its signed tag object equals its ref name (`git for-each-ref --format='%(tag)'`) and the existing `git verify-tag --raw | grep TRUST_` line accepts it.
- Left out from e122cb9: the temporary GNUPGHOME and gpgconf kill (Portage already gives each build its own HOME, and no problem was shown) and the HEAD == tag^{commit} check (git-r3 checks out the fetched tag ref itself; the check would only change behaviour for `EGIT_OVERRIDE_COMMIT_*` users). Also left out: `local`, `--batch`, new die messages.
- Expected size: about +9/-2 in one file (e122cb9: 2 files, +81/-32).

Evidence for what the maintainer prefers: the repository guide (`qubes-gentoo.md` §5-6). 95% of commit subjects use a `category/package:` prefix, the median commit touches 2 files and 28 lines, merged PR bodies have a median of 21 words, and "two or three sentences on the Gentoo-side cause and the visible effect are the norm". fepitre tests contributions himself before merging (#15, #17), and a one-file eclass change needs no Manifest refresh. Build-ci family guide: "Minimal templates stay small" (the net qube commit adds 8 packages to gentoo-minimal).

Commit: `qubes.eclass: verify the signature of the requested tag`. That is the Gentoo `<name>.eclass:` subject form (git-r3.eclass and others in ::gentoo), 55 characters, lowercase, imperative. The body runs 3-5 lines on what was wrong and why, then `Fixes QubesOS/qubes-issues#11387`. Author faycalbaklouti, no trailers.

## Tests and proof

The repository has no tests or CI, so there are no test commits. The proof runs end to end through Portage in a current Gentoo stage3 container (the base qubes-builder-gentoo builds templates from), with the overlay at `/var/db/repos/qubes`:
- Target: `app-emulation/qubes-gui-common-4.2.5` (no dependencies, same eclass call as the other 13 packages).
- Bad source: a local mirror set with `EGIT_MIRROR_URI`, the git-r3 mechanism for mirrors. In it, `v4.2.5` is (1) a lightweight tag on the older signed `v4.2.4` commit and (2) a ref pointed at the `v4.2.4` tag object.
- Arms: stock `b166e17` accepts both; this branch dies in `src_prepare`; the branch with the fix reverted accepts again.
- Regression: genuine github.com `v4.2.5` passes and a full `emerge --oneshot` installs. Live mode (a local `-9999` copy) passes with HEAD on a signed tag and dies on an unsigned HEAD, the same as stock. The issue's own reproducer is re-run on the new head.

## Text

Title: commit subject plus `[sec:low]`. The kind is unchanged: SEC-KIND-XFAM confirmed `sec:low`, and the narrowed PR is only the security part. prose_writer writes the body from FACTS.md, using merged PRs #28, #8 and #17 as examples (merged by the maintainer; its own commits never go through PRs).
- Visible: the security grounds first (who controls the Git server or mirror, that it can get an older Qubes-signed release built under the requested version, opt-in Gentoo builds only, no Gentoo template in the R4.3 repositories, shown in Portage), then the cause and the change in one sentence each. A clause that no Manifest changes.
- Folded: the bold Testing and verification spoiler (3-5 sentences) and one fold with the decisive lines.
- Linked: the proof page.
- Last: `Fixes QubesOS/qubes-issues#11387`, then the disclosure sentence.

No reply file: nobody asked for this change.

## Decision after round 1 (GPT 6.3 Astra; answers in COUNCIL round-1/RESPONSES.md)

Option C, with these changes:
- Candidates are the tags on the checked-out commit in both modes (`git tag --points-at=HEAD`). For a release ebuild, a candidate counts only if the name signed inside its tag object equals the requested tag. The existing trust line verifies `refs/tags/$tag`. Live ebuilds keep the stock policy. This binds the signature to the commit being built, with one verification path and no new variable.
- Commit subject: `qubes.eclass: verify the requested tag and its signed name`.
- Proof:
  - the stage3 container (github.com genuine) and a throwaway qube from the official gentoo-minimal template on perf3bm (file:// mirrors);
  - arms: stock, fix and reverted;
  - controls: an unsigned annotated `v4.2.5`, a commit override, and live mode on stock and revised;
  - consumer check: a program compiled against the installed header prints its protocol minor version.
- Text: one plain fold per run under the bold spoiler, the attacker sentence first, no Manifest clause, the R4.3 availability fact backed by `template-repos-r4.3.log`.
- Not folded in: requiring `git verify-tag`'s exit status. It is pre-existing and untested, so it goes to the tracker note TRACKER-NOTE-gentoo-eclass-exit-status.md.
