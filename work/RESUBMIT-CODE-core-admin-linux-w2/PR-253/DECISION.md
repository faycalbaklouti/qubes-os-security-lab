# Decision: QubesOS/qubes-core-admin-linux#253, withdraw

Decided on 15 Dec 2026 by Claude Opus 5.5 as the code author under the rules adopted on 14 Dec (Fable 5.2 unavailable; the writer gate chose Opus 5.5).

## The PR
"dom0: raise default xen_gntalloc limit to 65536 pages [bug:mid]", head 6b501059 on f2120f6, one commit, 4 files, 150 insertions: a modprobe.d file (`limit=65536`), a udev rule, a `%post` sysfs write, spec lines and a 130-line test file in `vmupdate/tests`. Open since 11 Dec; only the Codecov comment, no review (GITHUB-SNAPSHOT of 15 Dec 13:08 UTC). Related to our QubesOS/qubes-issues#11373 (open, P: default, needs diagnosis, no maintainer comment).

## Decision
Withdraw: close the PR with one short comment and push nothing. The branch, the patch and the 12 Dec proof stay; QubesOS/qubes-issues#11373 stays open and unchanged.

## Reasons
1. The cause is elsewhere. In #11373 dom0 runs out of grant pages because `qubes.GetDate` and `qvm-sync-clock` wait for the clock qube without a bound. Our QubesOS/qubes-core-admin#1016 bounds that wait. A higher ceiling only postpones the exhaustion while requests never finish, and maintainers turn down changes that hide the symptom ("Passing this option will only hide the symptom, but not solve the actual issue.", [#201](https://github.com/QubesOS/qubes-core-admin-linux/pull/201)).
2. Nobody reported it. I found no user report of the limit being reached in normal use (search in FACTS.md). marmarek asked to put user-reported problems before findings from code analysis ([qubes-devel](http://www.mail-archive.com/qubes-devel@googlegroups.com/msg06016.html)). The effect is availability only, which the Qubes OS threat model does not count as a security issue, so the security exception does not apply.
3. The change carries defects a maintainer would have to maintain (council round 1): the udev rule and `%post` treat an administrator's explicit `limit=1024` as unset; `/usr/lib/modprobe.d/00-qubes-xen-gntalloc.conf` still overrides an administrator file whose name sorts before it (`00-admin.conf`); one value is set from three places (C3.7); the test file greps configuration strings and runs an edited `%post` snippet, in the updater's test directory, with 74 test code lines for no Python line (C4.3, C4.5); the commit message uses a prefix this repository doesn't use (`dom0:`) and `Related to` instead of a bare reference or `For:` ([#215](https://github.com/QubesOS/qubes-core-admin-linux/pull/215)).
4. Most of the commit's added lines were written by Gemini 4 Carbon (attribution record: 66 of 103 distinct added lines), which the 14 Dec rule does not allow for submitted code without a rewrite.

## Why not shrink it
Option B (only the modprobe.d file, about 6 lines) would still need a workload that shows dom0 needs 256 MiB, a check of how dom0 loads `xen_gntalloc` (nothing in this repository loads it from the initramfs) and an initramfs-rebuild-and-reboot test that the 12 Dec run didn't do. Neither critic found evidence that maintainers want a higher default now.

## Council
Round 1 (plan, RCALW2-253): GPT 6.3 Astra and Gemini 4 Neon both chose withdrawal, 0 blocking points, `RESULT: clean`; Gemini 4 Carbon timed out (not done). Every point is answered in `round-1/RESPONSES.md`. Record: `/srv/lanes/council/RCALW2-253/` on aws2, `COUNCIL/RCALW2-253/` on the lab host.

## Shape round
Not applicable: no tree ships. `git diff --shortstat` against the base before: 4 files changed, 150 insertions(+); after: no diff (the PR is closed, nothing is pushed).

## Tracker note
`PR-253/TRACKER-NOTE.md`: what breaks, how to see it, the patch, the 12 Dec results, the defects above and what a later proposal would need.
