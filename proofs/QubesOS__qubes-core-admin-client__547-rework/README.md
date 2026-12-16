# qubes-core-admin-client#547: dom0 klass without a cached class

PR: https://github.com/QubesOS/qubes-core-admin-client/pull/547, branch `vm-klass-dom0`, rebased on `main` e0746d6 and split into a fix commit and a test commit:

-  vm: fix klass of dom0 without a cached class
-  tests: read klass of dom0 from a full qube list
/bin/sh: 1: %h: not found

Tree of the final branch: `3df6793cc90d36c313ef67f2d8a07b9a035f53af`. The fix (`qubesadmin/vm/__init__.py`) is byte-identical to the commit tested live on 12-13 Dec.

## What breaks

`qvm-remove A B` crashes with an `AssertionError` traceback when removing A works and B is still in use, instead of printing where B is used (QubesOS/qubes-issues#10926). `admin.vm.List` called on dom0 lists all the qubes, and `QubesVM.klass` asserted that the reply has one line.

## Live test (12-13 Dec, same code)

The earlier record has the full run: Qubes OS 4.3.2 running as a KVM guest (`logs/environment.txt`), stock `qubes-core-admin-client` 4.3.36 against 4.3.36 plus this fix built and installed as RPMs (the `main` packages do not install on R4.3, so the fix was backported to v4.3.36, where it applies unchanged).

| | 4.3.36 | 4.3.36 + fix |
|---|---|---|
| `qvm-remove t1 t2`, t2 is `default_template` | t1 removed, then `AssertionError` | t1 removed, then `VM t2 cannot be removed. It is in use as: - global property default_template` |
| `get_blind("dom0").klass` | `AssertionError` | `AdminVM` |
| normal-use set (create and remove a qube, remove one in-use qube, klass of other qubes, `qvm-ls`, `qvm-prefs dom0 klass`) | | same output |

Record and logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/651eb7a3ddb5017d79cc7f3ef41bd8c13a8d73d6/proofs/QubesOS__qubes-core-admin-client__vm-klass-dom0/README.md (the PR body names the test qubes t1 and t2. The raw logs use throwaway qube names with a lane prefix; this page uses role names.).

## Unit tests and CI on this branch (16 Dec)

Container: GitLab's `registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest` plus the CI jobs' own packages (`logs/Containerfile.ci`), run as `gitlab-runner` with `ENABLE_SLOW_TESTS=1`, the commands of `.gitlab-ci.yml` (`logs/ci_job.sh`).

Three arms for `test_021_klass_dom0` (`logs/unit-arms-547.log`): it fails on main e0746d6, passes on the branch, and fails with the fix commit reverted. The fixture lists test-vm before dom0, so taking the first line also fails.

| run | commit | pylint exit | tests run | errors (same on main) |
|---|---|---|---|---|
| base-e0746d6 | `e0746d6fe3` Merge remote-tracking branch 'origin/pr/549' | 0 (10.00/10) | 893 | test_071_validators, test_300_r4_no_space |
| 547-c1 | `8aabb40f65` vm: fix klass of dom0 without a cached class | 0 (10.00/10) | 893 | test_071_validators, test_300_r4_no_space |
| 547-c2 | `106ffb6ae5` tests: read klass of dom0 from a full qube list | 0 (10.00/10) | 894 | test_071_validators, test_300_r4_no_space |

The CI runs used commits `8aabb40` and `106ffb6`, which have the same trees as the final commits (`56761aad`, `3df6793c`); only the commit messages changed afterwards.

`test_300_r4_no_space` needs a tmpfs mount that the container does not allow, and `test_071_validators` fails intermittently on an Xlib connection reset under xvfb; both fail on main too.

## Not covered

- A management or GUI qube whose policy hides dom0 from `admin.vm.List`: there `klass` on dom0 now raises `KeyError` where it raised `AssertionError`.
- Bare metal; `main` (4.4) only through the unit tests.

Written with AI assistance: AI models ran these tests and wrote this page, and nothing on it was checked by hand.

<!-- models: QubesOS/qubes-core-admin-client#547 -->
## Models used for each step of QubesOS/qubes-core-admin-client#547

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | none (problem reported by a person, QubesOS/qubes-issues#10926) |
| verification | Claude Opus 5.5 (IF1, 12-13 Dec live run of the 4.3.36 backport); Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-client-2, 16 Dec; transcript /srv/lanes/RESUBMIT-V3-core-admin-client-2/out.jsonl on aws2): unit test arms and CI jobs |
| code | Claude Opus 5.5 (IF1, posted commit c12b4e7f; the fix is kept byte-identical); Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-client-2, 16 Dec; transcript /srv/lanes/RESUBMIT-V3-core-admin-client-2/out.jsonl on aws2): test fixture order, commit split and messages |
| review | Claude Opus 5.5 (judge JQ-IF1, 13 Dec, self-report), GPT 6.3 Astra (this lane: plan round 1, patch round 2, shape round 1, prose cut and reader round 1) |
| text | Claude Fable 5.1 (prose_writer.py), cut by GPT 6.3 Astra in the prose round; lead rewrite, trace fold and disclosure sentence by Claude Opus 5.5 (this lane). Earlier body: Claude Opus 5.5 (IF1), replaced |
| kind judgement | [bug:low] kept from the posted title by Claude Opus 5.5 (this lane) |
<!-- /models: QubesOS/qubes-core-admin-client#547 -->
