# A Debian build can run commands on the qubes-builderv2 signing machine

A compromised Debian build can run commands on the builder controller, because the signing stage passes the build's changes file to debsign unchecked. This page has the evidence for the issue QubesOS/qubes-issues#ISSUE_NUM and the fix QubesOS/qubes-builderv2#PR_NUM. The fix refuses the file before debsign starts. With it, no harness case runs a command or clearsigns a file outside the build directory, and valid builds still sign and verify.

## At a glance

| Item | Value |
|---|---|
| Repository | `QubesOS/qubes-builderv2`, `main` at `2dfa6e104f91eceb8e46bd37ed4d2a80be593f03` (still `main` on 2026-12-28) |
| Problem | `debsign` evaluates names from the changes file that the build wrote, in a shell |
| Shown | an injected command ran on the controller, and a file outside the build directory was clearsigned in place |
| Fix | 32 lines in `sign_deb` and 99 lines of tests, in two commits with tree `783fea539031021bb0afdf6fdcf325c13a13f9df` |
| Tested on | Linux with the podman executor, not a Qubes disposable VM |
| Tag | `[sec:mid]` |

## Why this is a security issue

The attacker is whatever runs inside the Debian build qube or container, for example a compromised build dependency or build script. It controls the changes file that the build writes. The builder copies that file out and hands it to `debsign` on the controller, and the [README](https://github.com/QubesOS/qubes-builderv2/blob/2dfa6e104f91eceb8e46bd37ed4d2a80be593f03/README.md#L3-L11) says that signing runs outside the cage. `debsign` evaluates the dsc and buildinfo names from the file in a shell, so the attacker can run commands as the user who runs the builder, and can have other files clearsigned.

Signing must be configured for a Debian distribution. The triage rated this `mid`, not `high`. It is build tooling, not code on users' Qubes OS machines. The builder verifies the signed tags of component sources by [default](https://github.com/QubesOS/qubes-builderv2/blob/2dfa6e104f91eceb8e46bd37ed4d2a80be593f03/README.md#L582), so the attacker needs a compromised build dependency or tool.

The runs below emulate the compromised build by editing the changes file after the build. They show what the controller does with such a file, not how a build gets compromised.

## Before and after with the real debsign

The harness, [poc_sign_deb.py](scripts/poc_sign_deb.py), calls `DEBSignPlugin.run()` on the local executor, with the real `debsign` and the repository's test key, in a throw-away directory per case. It used devscripts 2.23.7ubuntu0.2, GnuPG 2.4.4 and `LC_ALL=C.UTF-8`. Logs: [poc-before-base.jsonl](logs/poc-before-base.jsonl) and [poc-after-fix.jsonl](logs/poc-after-fix.jsonl). The harness keeps the first 200 characters of each outcome text, and the lab paths in the logs were replaced by `/work` afterwards, so the long lines in the logs end early.

| Case | `main` | With the fix |
|---|---|---|
| Valid build, signed twice | signed, the three files verify | same |
| Command substitution in the `.dsc` name | command ran | refused before `debsign` starts |
| Command substitution in the `.buildinfo` name | command ran | refused |
| Quote break in the name | command ran | refused |
| Injected name in a non-file line after `Files:` | command ran | refused |
| Invalid UTF-8 byte in front of the name | command ran | refused |
| `../../../../../../outside.dsc` | file outside the build directory clearsigned in place | refused, file untouched |
| Absolute path as the `.dsc` name | `debsign` failed, nothing signed | refused |
| `other_1.0.dsc`, not the recorded name | unrecorded file clearsigned | refused |
| `.buildinfo` is a symlink to a controller file | file content copied into the signed artifact | refused |
| Injected name only inside a `.dsc` or `.buildinfo` body | signed, not executed | same, not executed |

In the rows marked "command ran", `debsign` then stops because the file it evaluated does not exist, so nothing gets signed. The symlink row is defense in depth. The container executor rejects a symlink at copy-out, and the agent that wrote the fix found no path that leaves one there. The Qubes executor does not call that check in its `copy_out` and relies on `qfile-unpacker`, and no symlink test ran on it.

### Real pipeline run

[pipeline.sh](scripts/pipeline.sh) built example-advanced for bookworm with the podman executor and pbuilder ([build log](logs/pipeline-build.log)), then ran `qb package sign` on copies of the build output. It writes `builder-podman.yml` from `tests/builder-ci.yml` for the podman executor, with the root-user image that the Limits section describes. The summary lines are in [pipeline-sign.log](logs/pipeline-sign.log). `pipeline.sh` cuts each error line that it copies into that file at 260 characters, so those lines end early. The full lines are in the per-run logs in the table below.

| Build output | `main` | With the fix |
|---|---|---|
| untouched | signed, 3 of 3 signatures good, listed SHA-256 values match ([log](logs/pipeline-sign-legit-base.log)) | same ([log](logs/pipeline-sign-legit-branch.log)) |
| `.dsc` name replaced by a command | marker file created, nothing signed ([log](logs/pipeline-sign-attack-base.log)) | marker absent, `qb` stops with `Unexpected line` ([log](logs/pipeline-sign-attack-branch.log)) |
| invalid UTF-8 byte in front of the real `.dsc` name | marker file created ([log](logs/pipeline-sign-attack-utf8-base.log)) | marker absent, same error ([log](logs/pipeline-sign-attack-utf8-branch.log)) |

### The steps from the issue

| Step in the issue | What ran | Log |
|---|---|---|
| Configure signing, build | [pipeline.sh](scripts/pipeline.sh) ran `qb package fetch prep build` with the podman executor | [pipeline-build.log](logs/pipeline-build.log) |
| Change the `.dsc` name | [poc_issue_steps.py](scripts/poc_issue_steps.py) ran the `sed` line from the issue, then `DEBSignPlugin.run()`, which `qb package sign` calls | [issue-steps-base.jsonl](logs/issue-steps-base.jsonl), [issue-steps-fix.jsonl](logs/issue-steps-fix.jsonl) |
| Sign, look for the marker | [pipeline.sh](scripts/pipeline.sh) ran `qb package sign` on the build output, with the same change made in Python | [pipeline-sign.log](logs/pipeline-sign.log) |
| `debsign` alone | the three-line check from the issue, with the packaged `debsign` and with [`scripts/debsign.sh` from Debian/devscripts at `a743e0eafc5e47def3adc91d9f45f41267de41b0`][debsign-sh] | [debsign-only-check.log](logs/debsign-only-check.log) |

The `sed` line itself was not run through `qb`. Its change ran through the plugin, and the same change in Python ran through `qb`.

[debsign-sh]: https://github.com/Debian/devscripts/blob/a743e0eafc5e47def3adc91d9f45f41267de41b0/scripts/debsign.sh#L750-L754

## Tests

The 12 new tests are in `tests/test_plugins.py` and skip when `debsign` is missing. They cover one valid run with a non-ASCII `Changed-By`, eight refused names and three symlinked files. Each refusal test also checks that the marker file does not exist and that the changes file is unchanged.

| Run | Result | Log |
|---|---|---|
| New tests, code of `main` | 1 passed, 11 failed | [log](logs/tests-arm1-base-code.log) |
| New tests, with the fix | 12 passed | [log](logs/tests-arm2-fix.log) |
| With only `sign_deb` reverted | 1 passed, 11 failed | [log](logs/tests-arm3-fix-reverted.log) |
| New tests, first version of the check (no ASCII rule) | 8 failed, 4 passed: the invalid UTF-8 case ran the command | [log](logs/tests-vs-first-patch.log) |
| Patches applied to `main`, then the new tests | tree `783fea539031021bb0afdf6fdcf325c13a13f9df`, 12 passed | [log](logs/repeat-git-am-and-tests.log) |

| Tree | CI test modules | Log |
|---|---|---|
| `main` | 200 passed, 18 skipped, 3 failed | [log](logs/pytest-ci-modules-base.log) |
| With the fix | 212 passed, 18 skipped, 3 failed | [log](logs/pytest-ci-modules-fix.log) |

The same three executor tests fail on both trees. They need `/usr/lib/qubes/qrexec-client-vm`, which this host does not have.

| Check | Result |
|---|---|
| `black -l80 --check qubesbuilder` | clean with black 26.12.0 on the patched tree ([log](logs/black-check-fix.log)), as the [second review](logs/review-neon-second-pass.md) also reports |
| `mypy qubesbuilder` | the same single error in `component.py` on both trees, none in `sign_deb` ([main](logs/mypy-base.log), [fix](logs/mypy-fix.log)). mypy 2.5.0 ran with `--ignore-missing-imports` and without CI's `--install-types` option |
| `pylint` on `sign_deb` | two new size messages for `run()`, too-many-branches 14/12 and too-many-statements 57/50, and too-many-locals up from 16 to 25 against a limit of 15 ([before](logs/pylint-base.txt), [after](logs/pylint-fix.txt)). CI skips `pylint` here because there is no `.pylintrc` |
| Branch size check | 0 failures, 2 warnings: 32 non-test lines against a limit of 30, and 64 test lines for 16 non-test lines ([log](logs/style-check-shape.log)) |

## Comparing the check with the sed program in debsign

[fuzz_parser_equiv.py](scripts/fuzz_parser_equiv.py), started by [run_fuzz.sh](scripts/run_fuzz.sh), ran the real GNU sed program from `debsign` and the Python rule on the same random changes files in three locales. The table counts files that the rule accepts although sed extracts a name other than the two recorded ones.

| Rule | Files | `C` | `C.UTF-8` | `en_US.UTF-8` |
|---|---|---|---|---|
| Last-word rule without the ASCII check | 600,000 mixed-byte | 0 | 100 | 100 |
| Final rule | 600,000 mixed-byte | 0 | 0 | 0 |
| Final rule | 600,000 ASCII-only | 0 | 0 | 0 |

Logs: [summary](logs/fuzz-summary.log), [mixed-byte](logs/fuzz-mixed.log) and [ASCII-only](logs/fuzz-ascii.log). [decision_equiv.py](scripts/decision_equiv.py) compared the real plugin with the rule: they agree on 20,000 of 20,000 random files, with 18,436 accepted and 1,564 refused ([log](logs/decision-equiv.log)).

Next, [fuzz_real_debsign.py](scripts/fuzz_real_debsign.py) sent random changes files through the real plugin. Every file that passed the check went to the real `debsign`, with a small stand-in for `gpg`, and the locale rotated over the three. A marker file shows an injected command, and two decoy files outside the build directory show a clearsign outside it.

| Tree | Seeds | Cases | Reached the real `debsign` | Command ran | Decoy clearsigned |
|---|---|---|---|---|---|
| `main` (control, no check) | 1 | 900 | 900 | 55 | 3 |
| With the fix, same inputs | 1 | 900 | 587 (313 refused) | 0 | 0 |
| With the fix | 21, 22, 23 | 18,000 | 11,900 (6,100 refused) | 0 | 0 |

Logs: [control](logs/fuzz-real-debsign-base-seed1.log), [same inputs](logs/fuzz-real-debsign-fix-seed1.log) and [three seeds](logs/fuzz-real-debsign-fix-big.log), which [run_fuzz_real_debsign.sh](scripts/run_fuzz_real_debsign.sh) started with 6,000 cases each. The control row shows that the harness sees the bug when it is there. The `other_signed` field in each log line is a counter that `fuzz_real_debsign.py` never increments.

This is not an exhaustive proof. It covers three locales, GNU sed 4.9, one `debsign` version and random inputs.

## Reviews

The final tree was reviewed twice by a model from another family than the author, and both reviews say ship. A review of an earlier version asked for one change, which is made. A separate review read the first versions of the issue, the pull request text and this page. It asked for three changes, and they are made too. Reviews that were refused, cancelled or empty count as not done. The models below come from the session transcripts, not from memory.

<details><summary><strong>Reviews and the model for each step</strong></summary>

| Step | Model | What it did, and the result |
|---|---|---|
| Finding | GPT 6.3 Astra | declined: 4 turns, each flagged by the provider for cybersecurity risk, no content |
| Finding | Gemini 4 Neon (`xhigh`) | took over through the session's refusal fallback, audited the builder and kernel patches and wrote the report (47 turns) |
| Verification and priority | Gemini 4 Carbon | confirmed the finding and moved its tag from `sec:high` to `sec:mid` (20 turns) |
| Fix: code, tests, commit messages, harnesses | Claude Sonnet 5.5 | made every edit (217 of the 220 turns of that session) |
| Fix | Claude Sonnet 5.6 | one turn (it read the triage notes and the code-quality guides). Its two later turns ended in provider errors, and the session moved to Sonnet 5.5 |
| Review of an earlier version of the fix (tree `ed9d2f4bfcdadc72fb3f4bc90b4aa6f3d8233d98`) | GPT 6.3 Astra | `shrink`, only because the check was a method with one caller, so it was inlined. It found no blocker in what it covered, said it did not look for parser bypasses, and gave no security sign-off ([report](logs/review-astra-earlier-tree.md)) |
| Review of the final tree, attempt 1 | Claude Fable 5.2 | a review task was routed to it by the task host and cancelled before it produced anything, because it is the author's model family: not done |
| Review of the final tree, attempt 2 | GPT 6.3 Astra and GPT 6.2 Astra | both refused, flagged for cybersecurity risk: not done |
| Review of the final tree, attempt 3 | Gemini 4 Neon with restricted permissions | no review: its permission preset denied reads outside its scratch directory and code execution |
| Review of the final tree, attempt 4 | GPT 6.3 Astra | reworded request, flagged again after one tool call: not done |
| Review of the final tree `783fea539031021bb0afdf6fdcf325c13a13f9df`, attempt 5 | Gemini 4 Neon (`xhigh`, full access) | `ship`: no blocker, no should-fix, two nits ([report](logs/review-neon-first-pass.md)) |
| Review of the same tree, in a separate session | Gemini 4 Neon (`xhigh`) | `SHIP`: no blocker, three non-blocking observations ([report](logs/review-neon-second-pass.md)) |
| Texts, first version: issue, pull request and this page | Claude Sonnet 5.5 | drafted and revised all three. Claude Sonnet 5.6 ran the first turn of that session (it read the three writing guides and listed the evidence folder), then two provider errors (HTTP 503) moved the session to Sonnet 5.5 |
| Review of the first version of the texts | Gemini 4 Neon (`xhigh`) | `CHANGES_NEEDED` after 13 turns. It checked the hashes, quoted code, permalinks and numbers against the repository, the logs and the transcripts, and found them right. It asked for direct links to the helper scripts, a label on the `RESULT` line in the issue trace and the uncut error line in the pull request trace |
| Texts, second version | Claude Sonnet 5.5 | made every edit, answering all three requests of that review and its optional suggestions. Claude Sonnet 5.6 ran the first turn of that session (it read the review and listed the working folder), then two provider errors (HTTP 503) moved the session to Sonnet 5.5 |

What the first review of the final tree reported from its own runs, which nobody repeated: 0 disagreements between GNU sed 4.9 and the rule in 42,283 generated cases (253,698 batched sed checks over three locales and both name kinds, plus 14,052 direct checks), 2,289 two-byte control and UTF-8 pair cases, all 256 byte values at 20 positions, and 27,104 small-alphabet files. It found no false rejection of `dpkg-genchanges` output for source plus binary uploads, `3.0 (quilt)`, `-dbgsym` packages, or non-ASCII `Maintainer`, `Changed-By`, `Description` and `Changes` text. Its test script is [reviewer_diff_test.py](scripts/reviewer_diff_test.py).

</details>

The first review of the final tree made two nits:

1. A custom field with non-ASCII text, which `dpkg-genchanges` writes after `Files:`, is refused. The reviewer reproduced this with the real tool. The rule has to cover the range to the end of the file, because the `Files:` range of sed runs there, so the rule stays. All standard fields come before the checksum lists.
2. The `debsign --no-re-sign` behavior below is not part of this change.

## Not part of this change

`debsign --no-re-sign` treats a file whose first line is `-----BEGIN PGP SIGNED MESSAGE-----` as already signed, without checking a signature. A buildinfo file that starts with that line stays unsigned, and so does the dsc file, while `sign_deb` exits 0 ([log](logs/poc-nit2-pgp-header.jsonl)). The result is the same on `main` and with the fix, and no command runs. `publish_deb` verifies all three signatures before it includes the package ([lines 228-240](https://github.com/QubesOS/qubes-builderv2/blob/2dfa6e104f91eceb8e46bd37ed4d2a80be593f03/qubesbuilder/plugins/publish_deb/__init__.py#L228-L240), read in the code and not run). No security impact is claimed for it, and it needs its own tracker item if anyone wants one.

## Limits

- The builds ran on the podman executor, not on a Qubes disposable VM. The check runs on the controller after the copy-out, so the executor does not change it.
- The container image was a root-user variant of the `qubes-builder-fedora` image, because `sudo` in the stock image failed with a PAM error on this host.
- The controller tools were Ubuntu's `debsign` and GNU sed. A Fedora controller with `sequoia-chameleon-gnupg` as the `gpg` client was not tried.
- `publish_deb` and `reprepro` did not run again, and the change does not touch them.
- Each `sign_deb` test leaves a `gpg-agent` for its keyring running, as other tests of this repository do. The fix adds no teardown for it, and the agents stopped the leftover ones after their runs.

## Files

| Folder | What |
|---|---|
| [patches](patches) | the two commits as `git format-patch` output: `896be19280e95e483f76d2287fa9383bcfc23eef` for the check and `c3f96ef01a6ede5a9d72ba5ccfcd622e0e583a9c` for the tests |
| [logs](logs) | every raw result named on this page, and the review reports |
| [scripts](scripts) | the harnesses and fuzzers that produced the logs, with the lab paths replaced by `/work`. They need files from the original working directory, so read them as the record of what ran. [check_page_numbers.py](scripts/check_page_numbers.py) is the exception: it runs anywhere |
| [data](data) | a real changes file from the pipeline build |

## Repeat the checks

```text
git clone https://github.com/QubesOS/qubes-builderv2 && cd qubes-builderv2
git checkout 2dfa6e104f91eceb8e46bd37ed4d2a80be593f03
git am /path/to/patches/*.patch
QUBES_BUILDER_NO_UPDATE_CHECK=1 PYTHONPATH=. python3 -m pytest tests/test_plugins.py -k sign_deb -p no:cacheprovider -q
```

[check_page_numbers.py](scripts/check_page_numbers.py) checks the numbers on this page against the logs: run `python3 scripts/check_page_numbers.py` in this folder ([output](logs/check-page-numbers.log)). The `debsign` check needs only `devscripts` and takes three lines:

```text
cd "$(mktemp -d)"
printf 'Format: 1.8\nChecksums-Sha1:\n 0 0 $(touch${IFS}/tmp/debsign-pwned).dsc\n' > x_amd64.changes
debsign --no-re-sign x_amd64.changes
ls -l /tmp/debsign-pwned
```

Written with AI assistance: Claude Sonnet 5.5 wrote this page from the logs and review reports linked here, Gemini 4 Neon reviewed an earlier version, and a script checks its numbers against the logs.
