# Audit notes: upstream changes of 12 to 14 December 2026 in four Qubes OS repositories

Sixteen commits reached four default branches between 12 December 07:00 UTC and 14 December 05:48 UTC. None gives a qube a new way to read or change another qube or dom0. A second pass confirmed two reliability bugs live, with packages built from the new commits on a Qubes OS 4.3.2 test system. Each one only affects the qube that triggers it and what dom0 keeps for that qube, so neither is a security issue under the Qubes threat model. The maintainers partly fixed the guest-reboot bug on 14 December, before our note on it was judged. The vchan death watch bug remains upstream. Nothing was posted for either.

## Results

| Finding | Verdict | Kind | Where it went |
|---|---|---|---|
| [A rebooting qube is left as a dead Xen domain and can't start again][p810] | confirmed live in three arms | `bug:mid` | tracker only. Upstream fixed the method name ([54618967][fix1]) and the integration test ([fb2b66d8][fix2]), and the other two bugs are still on `main` |
| [A qube can leave a dom0 vchan call stuck after it is destroyed][p48] | confirmed live in three arms | `bug:low` | tracker only, and `main` is unchanged at `866285a` |
| The other commits | read line by line, no security relevance ([every commit](#every-commit-and-its-verdict)) | none | nothing |

## What was audited

| Repository | Default branch before | After | Commits |
|---|---|---|---|
| qubes-core-admin | `d6f47cb426` | `e4f81ba169` | 11 (PRs #810, #919 and #1028, with two merge commits) |
| qubes-core-vchan-xen | `6a629c8bd9` | `866285adb8` | 2 (PR #48) |
| qubes-desktop-linux-manager | `c3585049d5` | `364dc8a94d` | 2 (PR #367 and its merge) |
| qubes-mirage-firewall | `1c582c82f6` | `80bdb88499` | 1 (our mirage/qubes-mirage-firewall#241, squash-merged) |

GitHub's push records for all 204 default branches match the clone reflogs since the 12 December 07:07 UTC fetch. `git log --since` alone finds only 13 of the 16. Two vchan commits dated 28 November were pushed on 13 December. The manager commit dated 11 December was merged on 12 December. A `git ls-remote` of all 204 default branches matched the clones when the list was made, and again at 05:48 UTC on 14 December. The raw lists are in [the checks folder][checks].

See [Other branches](#other-branches) for the 62 qubes-core-admin `release4.3` commits (versions 4.3.54 and 4.3.55).

## How

| Pass | Method | Evidence |
|---|---|---|
| first | Every commit read line by line against the Qubes threat model. The unit tests of qubes-core-admin run on the old and the new tip, in a container built from the project's CI image. Each of our open PRs merged into the new tip, and the test files of 16 of them run on the head and on the merge | source and container runs, in [the checks folder][checks] |
| verification | Both leads reproduced live on a throwaway Qubes OS 4.3.2 system, with packages built from the new tips, in three arms: the tip, the tip with a test patch, and the tip again. A regression list on the patched arm, a spot-check of the commits outside the two leads, and the merge conflicts checked again | the two proof pages below |

Where the passes disagree, the verification pass wins.

## Findings

### Guest reboot on qubes-core-admin main

[QubesOS/qubes-core-admin#810][pr810] lets qubesd start a qube again after the qube asks for a reboot, counted against a new `allowed_reboots` property. It also changes the libvirt template so that a rebooting domain is kept for qubesd to destroy, instead of being destroyed by libxl. As merged, the stop handler called a nonexistent method. With a libvirt that reports the reboot reason, every guest reboot raised `AttributeError` before the domain was destroyed. The domain stayed in `xl list` and `qvm-ls` showed the qube as Halted. `qvm-kill` exited 0 without doing anything, `qvm-start` failed because the volatile volume was still in use, and a disposable was not removed. This affects every qube, regardless of `allowed_reboots`.

Three smaller bugs affect the same path. qmemman can never reserve memory for a rebooting qube. It compares a string domid with an integer, then indexes a list with a key, and a log line formats the string with `%d`. The `default_allowed_reboots` reset event names `netvm`. The integration test waited for the wrong event name.

The live runs confirmed this on `e4f81ba1` with the upstream reboot-reason patch applied to the libvirt of Qubes OS 4.3. A six-line test patch restored the behaviour the PR describes. With `allowed_reboots` 0 a reboot destroys the domain, and with 1 the qube restarts once and halts on the second reboot. A disposable is removed, and the memory reservation works. The unit tests miss this branch: the libvirt stub lacks a reboot reason and no test supplies one. Qubes OS 4.3 is not affected. Proof: [QubesOS__qubes-core-admin__810-reboot-followup][p810].

marmarek reported the `AttributeError` from his own test on #810 at 11:38 UTC on 14 December and pushed the method-name fix to `main` ([54618967][fix1]). ben-grande fixed the integration test the same evening ([fb2b66d8][fix2]). Both the qmemman and reset-event bugs remained on `main` at `fb2b66d8` on 16 December. We held our #810 note because marmarek reported it first. Neither remaining bug is user-visible on its own. Without a reservation, the restart requests memory as usual.

### vchan death watch on qubes-core-vchan-xen main

[QubesOS/qubes-core-vchan-xen#48][pr48] makes the blocking vchan calls of dom0 return when the other domain dies. They wait on a xenstore watch together with the event channel, and call libxenvchan only when the call can complete at once. The wrapper checks the ring indices, then libxenvchan checks them again from the shared page, and the qube owns half of them. A qube that changes its index between the two checks sends libxenvchan into its own wait on the event channel, which the watch doesn't end. Destroying the qube then leaves the process there, with a `(null)` domain in `xl list`.

The live runs showed this on the stock qrexec-daemon of 4.3.2. It was parked within 0.6 s and was still parked 10 s after `qvm-kill`. The `(null)` domain stayed until the process was killed by hand. In a test program all four blocking calls entered that wait, and three of them were still blocked 10 s after `qvm-kill` in at least one arm. A test build that waits only in the wrapper exited cleanly in every case. The regression checks on that build passed: `qvm-run`, a 50 MiB transfer both ways, pause and unpause during a call, the client timeout against a paused agent, and `qvm-shutdown`. Proof: [QubesOS__qubes-core-vchan-xen__48-blocking-toctou][p48].

It takes a qube that misbehaves on purpose against its own dom0 helper. It is not a regression either, because before #48 any blocking call could be left this way. marmarek also reported two problems in his review of #48 that he couldn't reproduce later, and both were tried on Xen 4.19. Shutting down another qube didn't make the daemon spin, and pause and unpause left it healthy.

## Hardening notes from the first pass

These notes come from code review. Only the thread and descriptor count in the last row was measured live.

| Note | Where |
|---|---|
| The libvirt template now keeps every rebooting domain, so teardown after a guest reboot depends on qubesd reaching its own destroy call. Keeping that only for qubes with `allowed_reboots` set would leave the teardown by libxl in place for everyone else | `templates/libvirt/xen.xml:114` |
| Besides the bug that was fixed, the stop handler can still end before it fires `domain-stopped` and `domain-shutdown`: when qmemman is unreachable, when the domain is already gone, and when `start()` handled the stop first. The cached xid is reset only after those points | `qubes/vm/qubesvm.py:1941-1981` at `e4f81ba1` |
| A qube with `allowed_reboots` set can answer `qvm-shutdown` with a reboot and come back, but `qvm-kill` still ends it. This is by design and worth a sentence in the documentation of the property | `qubesvm.py:1951-1975` |
| The rebase left two identical prohibited-property checks in the Admin API extension | `qubes/ext/admin.py:67-79,95-107` |
| Each dom0 vchan now holds a second xenstore connection, a watch and an epoll descriptor, and libxenstore runs a reader thread for the watch. On Xen before 4.22 every domain release wakes every dom0 vchan once. The verification pass measured two threads and four extra descriptors on one qrexec-daemon | `vchan/io.c:112-133` |

## Every commit and its verdict

| Repository | Commit | What it does | Verdict |
|---|---|---|---|
| qubes-core-admin | `d51ff4a3` (#810) | one log line when a qube has started | no behaviour change |
| qubes-core-admin | `a51e30c2` (#810) | renames a template-default helper so the disposable code can use it | nothing about qube names changes, and none of our open PRs used the old name |
| qubes-core-admin | `56b3b941`, `465ea49c`, `7b50ef36` (#810) | the reboot feature, the reboot reason from libvirt, the template change and the qmemman commands | the finding above. The qmemman socket is dom0-only, so the new commands take no guest input |
| qubes-core-admin | `4db39d6c` (#810) | thousands separators in qmemman log lines | cosmetic, though one of the bugs above sits in this commit |
| qubes-core-admin | `12745f48`, `085fd868`, `0f4b0adb` (#919) | a postponed template change of a disposable template now reaches halted disposables at once and running ones at their shutdown, with tests | only admin actions and power states feed it, and `release4.3` has no postponed template change |
| qubes-core-admin | `0958ccbc`, `e4f81ba1` (#1028) | moves the reboot-reason check inside the `try` | with a libvirt module that lacks the constant, every stop still skips both events. Upstream discussed and accepted this for the upgrade window |
| qubes-core-vchan-xen | `4a64dca0` (#48) | the death watch | the finding above |
| qubes-core-vchan-xen | `866285ad` (#48) | per-domain watch when built against Xen 4.22 or newer | build-time selection only |
| qubes-desktop-linux-manager | `d667b3d2`, `364dc8a9` (#367) | the disk-space widget clears its cached qube list on each refresh | runs in dom0 or the GUI qube and reads the Admin API only |
| qubes-mirage-firewall | `80bdb884` (mirage/qubes-mirage-firewall#241) | NAT and DNS source ports come from the seeded random generator | no new path |

We ran the qubes-core-admin unit tests on both tips in a container built from the project's CI image. The same 38 tests fail on both, 34 because the container has no `testclass` device class and 4 because they need a loop device. The new tip passes 548 tests, against 540 on the old one ([details][checks]).

## Our open pull requests

We merged all 25 of our open PRs into the new tips of their base branches with `git merge-tree`. For 16 qubes-core-admin PRs, the tests they touch had the same failures on the PR head and on the merge, and only five had any. Two PRs conflicted ([details][checks]).

| PR | What the delta did | Since then |
|---|---|---|
| [QubesOS/qubes-core-admin#1006][pr1006] | one conflicting hunk in `qubes/qmemman/systemstate.py`, in code that the PR reworks | withdrawn on 16 December for unrelated reasons ([why][w1006]) |
| [QubesOS/qubes-core-vchan-xen#49][pr49] | conflicts in `vchan/io.c` and `vchan/libvchan_private.h` | revised on 16 December on top of the new tip ([proof][p49]) |

## Other branches

Of the 62 commits on `release4.3` of qubes-core-admin, 18 have no patch-identical commit on `main`. We compared each with its original by added and removed lines ([details][checks]). 8 add and remove the same lines, and 5 differ only in tests, packaging or a type annotation. 4 exist only on the release branch: two version bumps, a missing import and one of our fixes. Only `bf614886` differs in behaviour. It escapes the exception text at two of the five places on `release4.3` that put it into `domain-start-failed`. On `main`, all five use one helper that escapes it. The same batch runs qubesd in the C.UTF-8 locale, which makes non-ASCII text at the other three places unlikely.

## Claims that didn't hold up

- The first pass predicted that `qvm-kill` would refuse with "not started" on the dead qube. Live, `qvm-kill` exited 0 and destroyed nothing, because the qube was cached as Halted, and the Xen domain stayed.
- The verification draft claimed a stubdom compile check and a clean sanitizer build. The log shows no stubdom build. The sanitizer build compiled but failed to link because the container lacked `libasan`.
- The summary of the verification pass said the qmemman release line "raises TypeError". Python's logging module reports the bad format argument and drops the line without raising an exception in the caller.

[p810]: ../../proofs/QubesOS__qubes-core-admin__810-reboot-followup/README.md
[p48]: ../../proofs/QubesOS__qubes-core-vchan-xen__48-blocking-toctou/README.md
[checks]: ../../proofs/QubesOS__qubes-core-admin__upstream-delta-2026-12-14/README.md
[p49]: ../../proofs/QubesOS__qubes-core-vchan-xen__49-rev-866285a/README.md
[pr810]: https://github.com/QubesOS/qubes-core-admin/pull/810
[pr48]: https://github.com/QubesOS/qubes-core-vchan-xen/pull/48
[pr1006]: https://github.com/QubesOS/qubes-core-admin/pull/1006
[pr49]: https://github.com/QubesOS/qubes-core-vchan-xen/pull/49
[fix1]: https://github.com/QubesOS/qubes-core-admin/commit/54618967645f712a6cab3f412b29584d8a2a75d1
[fix2]: https://github.com/QubesOS/qubes-core-admin/commit/fb2b66d8a11b8d11ded97decce978ce9b18c6f28
[w1006]: ../../proofs/QubesOS__qubes-core-admin__1006-withdraw/README.md

<a id="models"></a>
<!-- models: upstream-delta-2026-12-14 -->
<details><summary>Models by step, including refusal fallbacks, from transcripts and review records</summary>

| Step | Model |
|---|---|
| finding | the first-pass review: the commit list, the line-by-line read, the container tests, the merge checks and the two leads. Its model is not recorded in its files |
| verification | Gemini 4 Neon: the live runs of both leads in three arms, the regression lists, the spot-check of the other commits and the duplicate checks. Its first setup attempt had a few fallback turns on Gemini 4 Carbon and Claude Opus 5.5, before any run |
| code | Gemini 4 Neon: the two test patches and the test programs in the proof folders, test material only, never submitted |
| text | Claude Fable 5.1 wrote this page and the two finding pages from the raw logs and the records of the passes. Claude Opus 5.5, as the refusal fallback, wrote the checks page and made the later edits. Both checked the state of `main` again on 16 December |
| review | GPT 6.3 Astra: prose critique of the four pages in two council rounds, as proposed cuts and a reader review. Claude Opus 5.5 took the cuts and corrected the ones that changed a fact |
| kind judgement | `bug:mid` for the reboot finding, proposed by the verification pass and kept by the reviewer who held our note (Claude Opus 5.5). `bug:low` for the vchan finding, proposed by the verification pass and kept when its note was held on 14 December. Neither shows a cross-qube effect |

</details>
<!-- /models: upstream-delta-2026-12-14 -->

Written with AI assistance: AI models read the commits, ran the tests and the live arms and wrote this page, and nothing was checked by hand.
