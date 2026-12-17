# Decision: QubesOS/qubes-core-admin-linux#253, withdraw (`pr-withdraw`)

Decided on 16 Dec 2026 by Claude Opus 5.5 (the writer gate's model at the lane's start), under the standards of 15 Dec. This confirms the decision of lane RESUBMIT-CODE-core-admin-linux-w2 (15 Dec), checked again with today's facts.

## The PR as read
`dom0: raise default xen_gntalloc limit to 65536 pages [bug:mid]`, head `6b501059a2687d66108091469b658ff1cdeec568`, one commit on `f2120f69f8fa`, tree `8110d417`, 4 files, 150 insertions: a modprobe.d file, a udev rule, a `%post` write to sysfs, spec lines, and a 130-line test file in `vmupdate/tests`. Only the Codecov comment; no review (GITHUB-SNAPSHOT of 16 Dec 03:03 UTC). Related to our QubesOS/qubes-issues#11373.

## Decision
Close the PR with one short comment and push nothing. The branch, the patch and the 12 Dec proof stay; the finding stays in the tracker note of lane RESUBMIT-CODE-core-admin-linux-w2 (`PR-253/TRACKER-NOTE.md`).

## Reasons
1. It treats a symptom. In #11373 dom0 runs out of grant pages because unanswered clock requests pile up. A lock and timeout for those requests is proposed in our QubesOS/qubes-core-admin#1016 (open). Raising the limit won't stop the requests from piling up; marmarek turns down changes that "only hide the symptom, but not solve the actual issue" ([#201](https://github.com/QubesOS/qubes-core-admin-linux/pull/201)).
2. No user report. A GitHub search for "gntalloc" in qubes-issues (16 Dec, 94 hits, the first 30 read by title) found only our #11373 about dom0's limit. The one user report about concurrent qrexec calls, QubesOS/qubes-issues#11059, rules out grant exhaustion for its case, and 38 of its 40 concurrent dom0-to-qube calls succeeded. marmarek asked to put user-reported problems first ([qubes-devel](http://www.mail-archive.com/qubes-devel@googlegroups.com/msg06016.html)), and the effect is availability only, so the security exception doesn't apply.
3. Most of the code (66 of 103 distinct added lines) was written by Gemini 4 Carbon (attribution record), so keeping it would mean writing it again.
4. Defects a maintainer would have to carry (council of 15 Dec): an administrator's explicit `limit=1024` is treated as unset by the udev rule and `%post`; the `00-` file overrides an administrator file whose name sorts before it; one value is set in three places (C3.7); the tests check the configuration files and simulate `%post`, but never check the limit dom0 uses after a boot; no reboot was tested.

## What a later proposal would need
A workload that reaches the limit without a stalled clock qube, one packaged file under `/usr` ([#140](https://github.com/QubesOS/qubes-core-admin-linux/pull/140)), checks that an administrator's setting wins, a reboot test, a ceiling the maintainers agree with, and tests in their own commit.

## Council
`RESUBMIT-V3-core-admin-linux-2-PR-253` round 1 (plan): critic GPT 6.3 Astra, clean, chose withdrawal; every point answered in round-1/RESPONSES.md. Earlier: `RCALW2-253` round 1 (15 Dec), GPT 6.3 Astra and Gemini 4 Neon both chose withdrawal. The closing comment goes through a `--kind reply` round of its own.

## Shape round
None: no tree ships. `git diff --shortstat` against the base before: 4 files changed, 150 insertions(+); after: no diff (nothing is pushed).

## Kind
`[bug:mid]` stays on the title; the comment makes no security claim (availability only).
