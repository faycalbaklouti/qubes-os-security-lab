# A qube can keep a dom0 vchan server blocked: proof

A malicious qube that controls its own event channel and one byte of a shared vchan ring can keep a vchan server in dom0, or in a calling qube, blocked after the qube is killed. The live runs below reproduced this on Qubes OS 4.3.2 with Xen 4.19.5 and showed that two small changes end it. The runs show a hang only, so the impact is availability.

The fix is one commit in qubes-core-qrexec and one in qubes-core-vchan-xen, each with a test commit. The vchan-xen test commit is proof only. It adds 818 lines, most of them a mock of the Xen libraries, so it is not part of the pull request.

Issue: QubesOS/qubes-issues#QUBES_ISSUE_NUM. Pull requests: QubesOS/qubes-core-qrexec#QREXEC_PR_NUM and QubesOS/qubes-core-vchan-xen#VCHAN_PR_NUM.

## Files

| File | What it is |
|---|---|
| [patches/qubes-core-qrexec/0001-Keep-waiting-while-the-vchan-client-has-not-connecte.patch](patches/qubes-core-qrexec/0001-Keep-waiting-while-the-vchan-client-has-not-connecte.patch) | qrexec fix, in the pull request |
| [patches/qubes-core-qrexec/0002-tests-check-that-a-vchan-server-waits-for-its-client.patch](patches/qubes-core-qrexec/0002-tests-check-that-a-vchan-server-waits-for-its-client.patch) | qrexec test, in the pull request |
| [patches/qubes-core-vchan-xen/0001-Poll-the-death-watch-even-when-it-is-unarmed.patch](patches/qubes-core-vchan-xen/0001-Poll-the-death-watch-even-when-it-is-unarmed.patch) | vchan-xen fix, in the pull request |
| [patches/qubes-core-vchan-xen/0002-Test-that-waits-end-when-the-peer-domain-dies.patch](patches/qubes-core-vchan-xen/0002-Test-that-waits-end-when-the-peer-domain-dies.patch) | vchan-xen mock test, proof only |
| [live-qubes-4.3.2-full.log](live-qubes-4.3.2-full.log) | Raw output of the live run, colour codes included. SHA-256 `c8698ec601f34cdc0cdbbd9bcae33097bda2902c8490d92463b695d178d697b4` |
| [code-review.md](code-review.md) | Independent review of the four commits: what was checked, what was not, and why the vchan-xen mock test stays out of the pull request |
| [logs/evidence-final.log](logs/evidence-final.log) | Sanitizer runs, base and revert runs, and the broken variants that the tests must catch |
| [logs/socket-tests-base.log](logs/socket-tests-base.log), [logs/socket-tests-fix.log](logs/socket-tests-fix.log) | Existing qrexec socket tests on `main` and with the fix |

The header of the live log lists the SHA-256 of the test programs, the script that ran them and the three library builds.

## Commits

Base commits: qubes-core-qrexec `e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770` and qubes-core-vchan-xen `866285adb87896e3e25d97c5865e3fef1ec73689`.

| Repository | Role | Commit | Tree |
|---|---|---|---|
| qubes-core-qrexec | Fix: keep waiting while the vchan client has not connected | `eacd0b8d653c9b45306b4ce7461dfc054ae44132` | `b9776f5bc70015b27865fa4eb8335034cbda4c2f` |
| qubes-core-qrexec | Test: check that a vchan server waits for its client | `56539f8569a4929f3b858a659342464fd85f9396` | `7c07f8ce881f6ef5a1cd7c44043e22cadb496148` |
| qubes-core-vchan-xen | Fix: poll the death watch even when it is unarmed | `d81a52575cffd638749e48b297ae8e105ad61986` | `48e7be1bbb6396ed57aea03db38b27e0eaa95fc2` |
| qubes-core-vchan-xen | Test (proof only): test that waits end when the peer domain dies | `47bca114dfe8ac7c18a537ace360909b4b60c549` | `c570cacde122ae8eea691eed8d34cc70568c1025` |

The qrexec pull request carries the two qrexec commits. The vchan-xen pull request carries only the vchan-xen fix.

## Live run on Qubes OS 4.3.2

The run was on 2 January 2027. The log header names the release and the packages:

```
Qubes release 4.3.2 (R4.3)
xen-hypervisor-4.19.5-2.fc41.x86_64
qubes-libvchan-xen-4.2.8-1.fc41.x86_64
qubes-core-qrexec-libs-4.3.15-1.fc41.x86_64
```

In each case a test program in dom0 opened a vchan server for a scratch peer qube. In cases 1 and 2 a program in the qube notified the event channel and left the ring state at 2. In cases 3 and 5 dom0 called the receive directly while the state was 2, and the qube was then killed. Case 4 used a normal client.

| Case | Libraries | Decisive lines |
|---|---|---|
| 1 | Unpatched qrexec wait, unpatched `main` vchan-xen | `WAIT_RC=0 IS_OPEN=2`, then `RECV_HUNG_TIMEOUT` after the qube was killed |
| 2 | qrexec fix and vchan-xen fix | `WAIT_RC=-1 IS_OPEN=2` after 3001 ms, with "vchan connection timeout" |
| 3 | vchan-xen fix, direct `libvchan_recv()` | `RECV_RETURNED=-1 IS_OPEN=0` after the qube was killed |
| 4 | Both fixes, normal client | `WAIT_RC=0 IS_OPEN=1` and `NORMAL_RECV=4 PAYLOAD=HELO` |
| 5 | Unpatched `main` vchan-xen, direct `libvchan_recv()` | `RECV_HUNG_TIMEOUT` after the qube was killed |

Case 1 is the bug. The helper reports success while the vchan still reports that it is waiting, and the receive that follows hangs after the kill. Case 2 shows the qrexec fix: the wait ends at its deadline. Case 3 shows the vchan-xen fix alone: the receive returns -1 after the kill. Case 4 is the regression check. Case 5 repeats case 3 on unpatched libvchan.

## Other checks

The fixes were also checked on a build host without a running Xen, with a stand-in vchan for qrexec and a mock of the Xen libraries for vchan-xen. The four qrexec test cases pass with gcc and with clang under ASan and UBSan, and three of them fail on `main` and with the fix reverted. The three vchan-xen mock tests pass under gcc with ASan and UBSan, clang with ASan and UBSan, and clang with ThreadSanitizer. Two of them fail on `main` by hanging. Each fix commit builds on its own with `-Wall -Wextra -Werror`.

A mock matrix links the real connection setup, I/O and wait helper code and shows why both changes are needed. With only the qrexec change, a client that changes `cli_live` between two reads still hangs the blocking read. With only the vchan-xen change, the read ends when the client domain dies.

The existing qrexec socket tests give the same result on both trees. 123 of 128 pass, and the same five do not. Four of those fail on both trees, and `test_exit_before_closing_streams` times out on `main` and fails with the fix.

The independent code review found both production changes sound and approved the qrexec commits and the vchan-xen fix. It asked that the vchan-xen mock test stay out of the upstream series, so that test is kept here as proof only.

## Not tested

- The released `qubes-libvchan-xen` package without the patches. The live runs used libvchan built from `main`.
- The `release4.3` branches, Windows vchan and the Windows qrexec wrapper.
- Live Xen 4.22 with the per-domain watch. The mock test was built with the 4.22 defines, and the independent reviewer built it with the real 4.19.6 and 4.22.1 headers.
- CPU use in dom0 while other domains die.
- The real `qrexec-client` and `qrexec-agent` binaries on live Xen. The live run calls the libraries from test programs, and the binaries ran only over vchan-socket.

## Run the tests

Apply each series with `git am` on its base commit. The vchan-xen test needs the Xen development headers. The qrexec test needs the libvchan headers, as `./run-tests` does.

```
cd qubes-core-vchan-xen && make clean && make -C test check CC='gcc -fsanitize=address,undefined -fno-sanitize-recover=undefined'
cd qubes-core-qrexec && make -C libqrexec BACKEND_VMM=socket clean all check
```

<details><summary>Models used</summary>

| Step | Model | Notes |
|---|---|---|
| Finding | Gemini 4 Carbon (`ai-gateway/gemini/gemini-4-carbon`) | Read-only audit of the qrexec area |
| Verification | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`) | Adversarial check of the finding |
| Patches and tests | Claude Sonnet 5.5 (`ai-gateway-anthropic/claude-sonnet-5-5`) | Two earlier attempts on Claude Sonnet 5.6 ended in errors with no output |
| Review while writing | GPT-6.3 Astra (`openai/gpt-6.3-astra`) | Four rounds on the commits |
| Final code review | GPT-6.3 Astra (`openai/gpt-6.3-astra`) | Separate session, result in `code-review.md` |
| Live run | Not recorded | Scripted run on Qubes OS 4.3.2. The log is raw tool output |
| Text | Claude Sonnet 5.5 (`ai-gateway-anthropic/claude-sonnet-5-5`) | Issue, both pull request bodies and this page. A first reading step ran on Claude Sonnet 5.6 (`ai-gateway-anthropic/claude-sonnet-5-6`) before the session fell back |
| Prose review | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`) | Separate session. It checked the issue, both pull request bodies and this page against the code and the live log |

</details>

Written with AI assistance: AI models found the bug, wrote and reviewed both fixes and this page, and the log of the live run is raw tool output.
