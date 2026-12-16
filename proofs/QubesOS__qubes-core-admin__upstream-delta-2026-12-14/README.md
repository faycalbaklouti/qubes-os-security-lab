# Upstream changes of 12 to 14 December 2026: commit list, unit tests and merge checks

The qubes-core-admin unit tests fail the same way before and after the new commits, and two of our 25 open pull requests conflicted with them. The [audit notes](../../docs/audits/upstream-delta-2026-12-14.md) cite these files for those checks and for the commit list.

These checks used git clones and a container built from the project's CI image, not Qubes OS, and they make no timing or memory claim. The logs were edited only to rename the build host to `build-host` and the container image to `core-admin-ci`. The live tests of the two findings are in [QubesOS__qubes-core-admin__810-reboot-followup](../QubesOS__qubes-core-admin__810-reboot-followup/README.md) and [QubesOS__qubes-core-vchan-xen__48-blocking-toctou](../QubesOS__qubes-core-vchan-xen__48-blocking-toctou/README.md).

## Which branches moved

[`delta.txt`](delta.txt) lists every branch of the 204 audited repositories that moved after the fetch of 12 December 07:07 UTC. The clone reflogs show sixteen commits across four default branches.

[`activity.json`](activity.json) is GitHub's record of pushes to the same 204 default branches since 07:00 UTC. It names the same four repositories and final commits. A `git ls-remote` of all 204 default branches matched the clones when the list was made, and again at 05:48 UTC on 14 December ([`freshness-recheck.txt`](freshness-recheck.txt)).

## Unit tests of qubes-core-admin

The container was built from the Qubes CI image `sha256:01037ac4` and the test requirements of the repository. It reports Fedora 45, Python 3.15.2 and pytest 9.1.1 ([`build-img.log`](build-img.log)). It ran the tests under `qubes/tests/vm` and four more test modules on the old and the new tip of `main`.

| Tree | Passed | Failed | Log |
|---|---|---|---|
| old tip `d6f47cb4` | 540 | 38 | [`base.log`](base.log) |
| new tip `e4f81ba1` | 548 | 38 | [`tip.log`](tip.log) |

The same 38 tests fail on both trees. 34 device tests find no `testclass` device class in the container, and 4 storage-pool tests can't set up a loop device.

## Our open pull requests

[`mergecheck.txt`](mergecheck.txt) has one line for each of our 25 open pull requests in these repositories on 14 December. Each one was merged with `git merge-tree` into the new tip of its base branch, and two conflicted:

| Pull request | Conflicting files |
|---|---|
| QubesOS/qubes-core-admin#1006 | `qubes/qmemman/systemstate.py` ([`pr1006-merge-conflict.diff`](pr1006-merge-conflict.diff)) |
| QubesOS/qubes-core-vchan-xen#49 | `vchan/io.c`, `vchan/libvchan_private.h` |

For 16 qubes-core-admin PRs, we ran the affected test files on each PR head and its merge into the new tip. See [`runtests.out`](runtests.out) for results and [`tests.json`](tests.json) for failed tests. Each PR had the same failures before and after the merge. Only #1014, #1017, #1019, #1022 and #1029 had failures, all from the container limits above.

## release4.3 against main

The `release4.3` branch of qubes-core-admin advanced 62 commits, to version 4.3.55. Of these, 18 have no patch-identical commit on `main`. [`release43-backport-compare.txt`](release43-backport-compare.txt) compares each of the 18 with its original by the lines it adds and removes.

| Result | Commits |
|---|---|
| same added and removed lines | 8 |
| differ only in tests, packaging or a type annotation | 5 |
| only on the release branch: two version bumps, a missing import, one of our fixes | 4 |
| differ in behaviour | 1 (`bf614886`) |

On `release4.3`, five places report an exception text in the `domain-start-failed` event. `bf614886` escapes the text at two of them. On `main` all five go through one helper, which escapes it.

## How to repeat it

The [`scripts/`](scripts/) files were changed only to shorten lab paths to `/work` and `/repos` and remove the build host's name from three comments. `delta.py` reads the reflogs and `build-img.sh` builds the container. `runtests.py` runs the tests and `mergecheck.py` does the merges. `backport-compare.py` compares the release branch. They expect repository clones with the PR heads fetched.

## What was not checked

- The integration tests of qubes-core-admin, which need a Qubes OS system.
- Test runs for 4 of the qubes-core-admin pull requests. #1006 conflicted, #1018 targets `release4.3`, and #997 and #1026 got the merge check only.
- Tests beyond merge checks for PRs in the other three repositories.

<a id="models"></a>
<!-- models: QubesOS/qubes-core-admin-upstream-delta-2026-12-14 -->
<details><summary>Models by step, including refusal fallbacks, from transcripts and review records</summary>

| Step | Model |
|---|---|
| checks | the first-pass review of the upstream changes of 12 to 14 December ran them; its model is not recorded in its files |
| text | Claude Opus 5.5, from the files above |
| review | prose critique: see the [audit notes](../../docs/audits/upstream-delta-2026-12-14.md) |

</details>
<!-- /models: QubesOS/qubes-core-admin-upstream-delta-2026-12-14 -->

Written with AI assistance: AI models ran the checks and wrote this page from their output, and nothing was checked by hand.
