# Round 2 (patch): responses by Claude Opus 5.5

Critic: GPT 6.3 Astra (1 blocking, 11 non-blocking). `git diff --shortstat main`: before `3 files changed, 80 insertions(+), 6 deletions(-)`, after `3 files changed, 82 insertions(+), 6 deletions(-)`. The growth is the blocking point below, an assertion in the existing test that was too weak (outcome a: fixed in the owner, the test itself, no new branch in the code); test code lines went from 58 to 57 by style-check because the weak `ssh-add -l` check was dropped.

## BLOCKING

1. test_100 doesn't show that the service failed. Accepted, fixed. The wait now needs both the option file's name in the unit's journal and `NRestarts` above 0, which systemd sets only after the unit failed and its `Restart=on-failure` fired. A loader that logs the error and goes on, or `main` (which loads the key and logs nothing), never meets it. The weak `ssh-add -l` check without the exit status is removed. The key wait after the link is removed stays. The three arms (shipped 1.1.0, this build, 1.1.0 again) are part of the lab run.

## NON-BLOCKING

1. Both guards, no shared library. Kept.
2. `-L` before `-e`, unguarded `cat`. Kept.
3. Error over skip. Kept, restart policy unchanged.
4. The `wait_for()` extraction. Kept. The shape check's `old-tests` warning is answered by it in SUMMARY.md.
5. test_080 and test_090 cases. Kept.
6. Commit 1 opening (W12, S3, T1). Accepted: it now opens with the consequence ("The agent service and split-ssh load a key without its options, and say nothing, when ...").
7. Commit 1 scope (T7). Accepted: "On Fedora with SELinux enforcing, the service does this for every key that has an option file."
8. Commit 1 mechanism sentence (W11, S6). Accepted: split into "has the lib_t label, so systemd runs it as init_t", then "That domain can stat the option files but can't read them", then the `cat` sentence.
9. "offers no keys" too strong (T7). Accepted: "The service then exits, and its unit restarts it after 5 seconds."
10. Commit 2 wording (T2, T3). Accepted in substance: the body now says what the tests check in two sentences and gives the helper only its reason ("so all the waits share it").
11. Commit organisation, bare issue reference. Kept: the issue stays open for the labelling, so the commits end with the bare `QubesOS/qubes-issues#11396`.
12. Verification scope. Agreed; the live suite with three arms is pending on a lab and is recorded in SUMMARY.md when it runs.
