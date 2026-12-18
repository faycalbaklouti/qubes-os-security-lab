# qubes-issues#11380 and #11381: Qubes Video Companion unit tests

The webcam sender streams video for an unsupported port ([QubesOS/qubes-issues#11380](https://github.com/QubesOS/qubes-issues/issues/11380)). A malformed webcam entry in a qube's QubesDB makes dom0 fail to list webcams ([QubesOS/qubes-issues#11381](https://github.com/QubesOS/qubes-issues/issues/11381)). The tests ran in a container, not on Qubes OS, on `main` at b9a06e94 and with both fixes available then.

As of 18 December 2026 both issues are open. Their fixes are open as [QubesOS/qubes-video-companion#48](https://github.com/QubesOS/qubes-video-companion/pull/48) and [#49](https://github.com/QubesOS/qubes-video-companion/pull/49). Each has its own live record on Qubes OS 4.3.2: [#48](../QubesOS__qubes-video-companion__48/README.md) and [#49](../QubesOS__qubes-video-companion__49/README.md).

## Result

| Run | Result |
|---|---|
| `main` b9a06e94 | 11 failed, 3 passed |
| with both fixes (patches 03 and 04-v2 in the log) | 13 passed, 1 failed |

On `main` the failures are four port tests, for #11380, and seven QubesDB tests. One QubesDB test fails with both fixes too:

```text
## post (03 + 04-v2 applied)
FAILED ../../tests/test_04_qvc_core3ext_qdb_hardening.py::test_frontend_shutdown_clears_attached_webcam_cache
1 failed, 13 passed in 0.11s
```

The source of the tests is not published. By its name, that test checks that a frontend shutdown clears the attached-webcam cache, which neither issue describes.

## Files

The file retains the test run's original contents and scratch paths. Only lab host names, addresses and instance IDs would have been replaced.

- [`f3-f4-tests.txt`](f3-f4-tests.txt), 1659 bytes: the failing tests and the pytest summary of both runs

Written with AI assistance: AI agents ran these tests, Claude Opus 5.5 rewrote this page on 18 December 2026 and GPT 6.3 Astra reviewed the rewrite, with nothing checked by hand.
