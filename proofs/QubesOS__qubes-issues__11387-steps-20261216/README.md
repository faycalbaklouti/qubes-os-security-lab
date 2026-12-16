# Steps of qubes-issues#11387, run on 16 Dec 2026

The Gentoo overlay accepts a version tag that points at the commit of an older signed release ([QubesOS/qubes-issues#11387](https://github.com/QubesOS/qubes-issues/issues/11387)). So an attacker who controls the Git server for Qubes sources can serve an older signed release under the tag an ebuild asks for. Only Gentoo template builds are affected, and the older commit must carry a signed tag. I reproduced it with the overlay's check alone: it accepted a moved, unsigned tag.

I ran the issue's steps as written on Ubuntu 24.04 with Git 2.43 and GnuPG 2.4.4, then the same check with the head of the fix PR [QubesOS/qubes-gentoo#41](https://github.com/QubesOS/qubes-gentoo/pull/41).

| Tag `v4.2.38` in the agent clone | Stock check, `release4.2` at `b166e17` | Check of PR #41 at `e122cb9` |
|---|---|---|
| moved to the commit of `v4.2.26`, no signature | `rc=0` | `die: Tag header mismatch for v4.2.38 (got '')!` |
| the genuine signed release tag | `rc=0` | `rc=0` |

The PR #41 check also compares the checked-out commit with the tag, so its control run checks out `v4.2.38` first, as Portage does ([fix-control.log](fix-control.log)). Without that checkout it stops with `die: Checked-out HEAD does not match refs/tags/v4.2.38!` ([fix-check.log](fix-check.log)).

Files: [steps.sh](steps.sh) and [run-stock.log](run-stock.log) for the stock check, [fix-check.sh](fix-check.sh), [fix-control.sh](fix-control.sh) and their logs for PR #41. The logs show the working directory as `~/repro`. KSM was on in the host, and the results don't depend on timing or memory.

Models used: verification run and this page by Claude Opus 5.5.

Written with AI assistance: an AI agent ran the steps and wrote this page, and no step was checked by hand.
