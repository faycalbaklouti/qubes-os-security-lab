# qrexec: a remote exit code of 256 is reported as success

A compromised qube that dom0 or another qube calls through qrexec can make the qrexec client exit 0 after its local program failed. The qube replies with exit code 256, and `qvm-move` would then delete source files that `qfile-agent` did not copy. Shown on Qubes OS 4.3.2: a modified target qube made dom0's `qvm-run` exit 0 with code 256, and made `qrexec-client-vm` exit 0 after its local program exited 1. With the fix, both clients exit 255.

## Live result on Qubes OS 4.3.2

The target qube (`target-vm`) ran a modified `libqrexec-utils.so.4` that sends a chosen exit-code message over the real Xen vchan, standing in for a compromised qube. dom0 and the calling qube (`source-vm`) ran the stock packages, then a patched v4.3.15 `libqrexec-utils.so.4`, then the stock libraries again. The stock versions were 4.3.15 in dom0 and 4.3.14 in `source-vm`. The table shows the exit status of the client.

| Case | Stock | With the fix |
|---|---|---|
| Code 256 to dom0 `qvm-run` | 0 | 255 |
| 8-byte message to dom0 `qvm-run` | 0 | 255 |
| Code 256 to `qrexec-client-vm`, local program exits 1 | 0 | 255 |
| 8-byte message to `qrexec-client-vm`, local program exits 0 | 0 | 255 |
| Normal exit codes (0, 1, 42 and 137 from dom0, 0, 1 and 7 between qubes) | unchanged | unchanged |

After the reversal, the stock library gave the same results as in the first stock run.

The packages were `qubes-core-qrexec-4.3.15-1.fc41` in dom0 and `qubes-core-qrexec-libs-4.3.14-1.fc44` in a Fedora 44 qube. The library in dom0 had these SHA-256 hashes, from the log:

```text
5e36dd46fa1faad1b3570567e1b2e5dcdcee4880a4584b8fb19b1f22bebb2291  stock, and stock again
f963924afe8440df4e05b46a26968e396bc598bf864610422cc49fba456bf768  with the fix
```

## Files

- [`0001-Reject-malformed-MSG_DATA_EXIT_CODE-messages.patch`](0001-Reject-malformed-MSG_DATA_EXIT_CODE-messages.patch): the fix, 12 lines added and 4 removed in two files.
- [`0002-tests-check-malformed-MSG_DATA_EXIT_CODE-messages.patch`](0002-tests-check-malformed-MSG_DATA_EXIT_CODE-messages.patch): six new socket tests, 46 lines added in two files.
- [`live-qubes-4.3.2-full.log`](live-qubes-4.3.2-full.log): the full log of the live run, unedited, with the color codes that `qvm-run` adds to stderr. The excerpts in the issue and the pull request are copied from it with the color codes and the CRLF line endings removed.
- [`code-review.md`](code-review.md): the independent code review of both commits, verdict PASS.

## Commits

- `e0e9458a9e3a`: the base, `main`.
- `4159d7e626f7`: Reject malformed MSG_DATA_EXIT_CODE messages.
- `3cf320455ded`: tests: check malformed MSG_DATA_EXIT_CODE messages.

The tree to ship is `62fb30c381bf`, the tree of the second commit. Both patches, applied with `git am` to a fresh checkout of the base, give these trees. The full object IDs:

```text
e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770  base, tree 91aeb9e1215c33073f19b513241135b1c946d93f
4159d7e626f7637957628e967c957db4e3335acc  fix, tree 9e71f499fe0c1a07a3a5d969b525833e4163ac01
3cf320455ded131ac458a0c9323ace9833c59770  tests, tree 62fb30c381bf182c1f454267530535906379c900
```

## Tests

| Run | Result |
|---|---|
| Live Qubes OS 4.3.2: stock, fixed, stock again | 0, then 255, then 0 for every malformed message |
| Six new socket tests on `main` plus the test commit | 5 failed, 1 passed |
| The same six tests with the fix | 6 passed |
| Full suite: `main`, fix commit alone, both commits | 412, 412 and 418 passed |
| Full suite with clang ASan and UBSan: `main`, both commits | 412 and 418 passed, no sanitizer reports |
| Three fuzz targets | 100000 runs each, exit 0 |
| Six new tests, 8 parallel workers, 40 rounds | 320 of 320 passed (80 of 80 with ASan and UBSan, 10 rounds) |
| `qvm-move`-style script, real `qrexec-client-vm`, simulated peer | source directory deleted on `main`, kept with the fix |
| `black -l80` and `pylint` | nothing new |
| Both patches on the v4.3.15 source, `git apply --check` | apply, the tests with line offsets |

An independent reviewer from another model family read the final commits and passed them (`code-review.md`). The reviewer found nothing to remove. It checked that the client reads the whole message before it acts on it, so an 8-byte message leaves no stray bytes on the stream.

## Not tested

- The live run did not use `qvm-move` or `qfile-agent`. The move script above is an emulation.
- The live run shows that a reply of 256 hides a local failure. It does not show how a compromised qube would make the local program fail.
- The Windows and Mirage agents were read, not run. A Windows code above 255 now reaches the caller as 255 instead of its low eight bits.
- GitLab CI and openQA were not run. The suites were built with gcc 13 and clang 18 on Ubuntu 24.04, not on the Fedora image of CI. They ran with bash as `/bin/sh`, because five unrelated tests fail under Ubuntu's dash on `main` too.
- The reviewer read the saved test results and did not run the suite again. It could not tie the tested binaries to the commit IDs, because the run directories were gone and the logs carry no Git IDs.

## Reproduce the socket tests

Run these as a normal user, because the test agent takes a different path as root. The tests need the build dependencies of the repository and `qubes-core-vchan-socket`, as in its CI.

```sh
git clone https://github.com/QubesOS/qubes-core-qrexec
cd qubes-core-qrexec
git checkout e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770
git apply 0002-tests-check-malformed-MSG_DATA_EXIT_CODE-messages.patch
xvfb-run -a ./run-tests -v qrexec/tests/socket/agent.py qrexec/tests/socket/daemon.py -k "exit_code_out_of_range or exit_code_negative or exit_code_too_short or exit_code_too_long or bad_exit_code"
# expected: 5 failed, 1 passed
git apply 0001-Reject-malformed-MSG_DATA_EXIT_CODE-messages.patch
xvfb-run -a ./run-tests -v qrexec/tests/socket/agent.py qrexec/tests/socket/daemon.py -k "exit_code_out_of_range or exit_code_negative or exit_code_too_short or exit_code_too_long or bad_exit_code"
# expected: 6 passed
```

An earlier note on the same source lines, based on a C model only, is [here](../QubesOS__qubes-core-qrexec__exit-code-truncation/README.md). This page adds the live run and the fix.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Finding | Gemini 4 Carbon |
| Verification and the live run on Qubes OS 4.3.2 | Gemini 4 Neon |
| Fix, tests, commit messages and fix report | Claude Sonnet 5.5 (the session fell back from Sonnet 5.6 before its first reply) |
| Code and final-tree review | GPT 6.3 Astra |
| Issue, pull request and this page | Claude Sonnet 5.5 (the session fell back from Sonnet 5.6 before its first reply) |
| Review of the issue, pull request and this page | Gemini 4 Neon |

</details>

Written with AI assistance: the AI found the bug, wrote the fix, ran the live test and wrote this page, with no manual check.
