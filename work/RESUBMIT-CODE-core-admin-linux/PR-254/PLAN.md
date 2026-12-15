# PLAN: QubesOS/qubes-core-admin-linux#254 under the 14 Dec rules

Author of this plan and of any commit change: Claude Opus 5.5 (writer gate fell back from Fable 5.2 and 5.1 on
provider errors; allowed by the 15 Dec amendment). The code on the PR was written by Claude Opus 5.5 (lane
R1-254-REWORK, 14 Dec) and pushed signed as 07d3c73 (tree 50ac86da) on base f2120f6.

## Problem

#254 implements the design marmarek asked for in
https://github.com/QubesOS/qubes-core-admin-linux/pull/254#issuecomment-7656897383 (export the enabled repos' keys,
verify with them only, refuse without the file, lock it, remove it after receiving). Under the 14 Dec rules its
commit fails two mechanical checks: a `Co-authored-by: sisyphus-dev-ai` trailer (C5.3; the user: "its useless") and
a 62-character subject (`style-check --kind commit-msg`: limit 60 for this repository, p90 60).

## Owner note (C1.2)

1. Owner: qubes-dom0-update holds the run's state (which repositories, when packages are expected);
   qubes-receive-updates is where untrusted packages enter dom0, so it enforces.
2. Existing parts reused: `rpmkeys -K` with `_pkgverify_*` (receive-updates), `flock` as qubes-dom0-update's
   LOCKFILE already uses it, dnf's own repo parsing (`--dump-repo-config`), the qubes-check-reboot-required pattern
   (dom0-updates helper tested from vmupdate/tests, merged in 0995525).
3. Siblings: qubes.ReceiveUpdates is the only way packages enter; qvm-template uses its own services (openQA
   TC_10/TC_11 passed).
4. Places this patch changes: qubes-dom0-update (export before download, remove under the lock after receiving,
   EXIT trap), qubes-receive-updates (open+lock+nlink check, temporary rpmdb), the helper, the spec, one test file.
   No two of them compute the same thing: the helper alone picks keys, receive-updates alone checks.

## Options

A. Keep code, tree and parent; rewrite only the commit message: drop the trailer, drop "the" from the subject
   (`dom0-update: verify packages with enabled repos' keys only`, 58 chars). Tree stays 50ac86da, which CI, the
   published proof (built from cda98ad, same tree) and openQA build 202612141655 tested (all 9 TC_00_Dom0Upgrade
   tests passed on fedora-44 and debian-13 UpdateVMs; the whonix-gateway-18 failures are Tor onion timeouts in
   `start_repo`). The PR title follows the subject. One force-push, no reply (nobody asked).
B. A plus a rebase onto current main 2532b67. No conflict (ben's commit only touches vmupdate/*.py files that #254
   doesn't change); a rebase changes the tree, so the openQA, CI and proof link to the exact tree is lost for no
   gain. marmarek merges PR branches with a merge commit (guide section 5: 28 of 30 merges).
C. Rewrite the code (inline the helper into qubes-dom0-update, or cut test cases). No maintainer asked; inlining
   drops the only unit test of the option selection (qubes-dom0-update has no test harness) for a 3-line spec
   hunk. The helper and its test follow a pattern marmarek merged (0995525).
D. No push: avoids a force-push and an openQA re-run, but leaves a tool co-author line that would land in signed
   history (merges keep commits as written) and a FAIL; the user asked to apply the rules to existing submissions.

## Maintainers' preference (evidence)

A. Commits land as written and review fixes are amended and force-pushed ("BTW, I prefer amending commit with such
fix + force-push", gui-agent-linux #259; squashed fixups asked on #237 and #85). No maintainer or regular
contributor commit in this family has a tool trailer (family guide section 3). C6.3: do what was asked and only
that; marmarek has not asked for anything since the revision.

## Checks before queueing

`style-check --kind commit-msg` clean (S11 "--" warnings are dnf option names), `git rev-parse HEAD^{tree}` ==
50ac86da, author and committer the noreply identity, CI lint and tests on the tree and on its merge with 2532b67,
shape round on the final tree by another model family. Shortstat stays 267+/2- (5 files).

## Decision after the stopped round 1 (round-1-stopped/RESPONSES.md)

A. Tree 50ac86da and parent f2120f6 stay; new commit 4400a1d carries a rewritten message: subject
`dom0-update: verify packages only with enabled repos' keys` (57 chars), body in present tense with at most two
identifiers per sentence, bare `QubesOS/qubes-issues#11404`, no trailer. The title keeps `[sec:mid]`. The helper
stays: it is the only place that picks the keys and the only part CI can test (14 cases, dnf5 in the CI image);
marmarek merged the same helper-plus-test pattern in https://github.com/QubesOS/qubes-core-admin-linux/pull/235.
The openQA Whonix-gateway failures also happen without this PR (baseline job 208734, same Curl timeout to the
test repository's onion address; `work/openqa-whonix-baseline.txt`). FACTS.md follows the shape round; the push is
a force-push with lease against 07d3c73.

## Decision after round 2 (round-2/RESPONSES.md)

Not option A any more: round 2 found a real defect in the code (rpmcanon checked against dom0's full RPM database).
Rewrite in the owner, same parent f2120f6, one commit c902ed3 (tree fe2f62f3): rpmcanon gets `--dbpath=` with the
run's temporary database; the keys are imported from the locked descriptor; test_dnf_error checks dnf's own error;
three comments and the commit message written again. Shortstat 267+/2- to 272+/4-. Re-proof: the five-arm lab run
(stock, main, PR head, revision, main again) with the published harness plus case J5. Then round 3 (patch) and the
shape round on the final tree.
