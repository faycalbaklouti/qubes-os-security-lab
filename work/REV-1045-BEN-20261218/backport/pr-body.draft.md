On release4.3 (qubes-core-dom0 4.3.55), dropping the preload maximum while a preload is still starting leaves that qube behind. qubesd removes it from the preload list, but the start goes on. The qube then runs untracked, and its volumes stay. In openQA, `system_tests_dispvm` fails from `test_016_preload_race_less` on. #1005 brought this: it took "Skip cleanup of named disposables" from #867 without the commits that make `kill()` cancel a start in progress.

This replaces #1045. As ben [preferred](https://github.com/QubesOS/qubes-core-admin/pull/1045#issuecomment-7837680261), it backports those commits with `cherry-pick -x`. They are "Cancel startup on request for domain to stop", "Shield start cleanup from cancellation", "Add tests for async_shield" and "Skip halted exception on kill if cancelled start", all from #867. They also need "Clean return logic on transport success or failure" from #751. Without it, a cancelled `admin.vm.Start` call is never answered. I added two commits on top. One adds the two pylint lines that main has. The other tests that a cancelled call closes the connection. A dropped preload now goes away in under a second.

This also changes behaviour beyond the fix. A kill or shutdown during a start now cancels the start, and `qvm-start` fails at once with "Got empty response from qubesd". 4.3.55 let the start complete.

One case gets worse. Say a disposable's domain is destroyed from outside while it starts, for example with `xl destroy` during `qvm-run --dispvm`. `qvm-run` then gets no answer, and the disposable stays listed even after a qubesd restart. 4.3.55 fails at once and removes it. The domain-stopped handler waits for the cancelled start while it holds the lock that the start's cleanup needs. A test build without that handler's `cancel_start()` behaves like 4.3.55 here. main probably has the same hang, but I didn't run it.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2 (AMD CPU, Xen 4.19.6-9). I compared three packages built as shipped: signed 4.3.55 from current-testing, this branch, and #1045. I dropped a preload while it was listed, starting, activating, or waiting for its net qube. 4.3.55 left it running untracked in both net qube runs. This branch removed it in 0.2 to 0.7 s. #1045 removed it only after the start, in 5.6 to 17.7 s.

With this branch, an outside destroy hangs as described above. I also checked kill and shutdown during a start, a late start failure, and a net qube with two clients. A cancelled early start leaves the qube's snapshot volumes until its next start and shutdown, which work. Plain and named disposables and an app qube start and shut down normally, with nothing left behind.

In the container, the unit tests show the same 34 failures as release4.3 at every commit, and none are new. The new test fails without 0124bd1b and passes with it. I didn't run the integration tests in basic.py and dispvm.py, because they need qubesd stopped on a shared machine. I didn't test main either. Proof: PROOF_URL

</details>

<details><summary>Preload dropped while it waits for its net qube</summary>

Signed 4.3.55:

```text
S8.1 disp2292 gone from xl list and qvm-ls within 60 s: no
disp2292: xl=1 qvm-ls=0 lvs=3 state=
S8.1 volumes left: vm-disp2292-private-snap vm-disp2292-root-snap vm-disp2292-volatile
```

This branch:

```text
vm.disp9496: Cancelling domain startup
S8.1 disp9496 gone from xl list and qvm-ls within 60 s: yes
S8.1 volumes left:
```

</details>

<details><summary>Outside destroy during qvm-run --dispvm, this branch</summary>

`qvm-run` had a 150 s limit. The last line was taken after a qubesd restart.

```text
S2 new domain 'disp3556' activated, destroying it with xl
vm.disp3556: Cancelling domain startup
S2 qvm-run output: S2 qvm-run rc=124
disp3556: xl=0 qvm-ls=1 lvs=0 state=Halted
```

</details>

<details><summary>test_011_call_cancelled_closes_connection</summary>

```text
release4.3 + the test only:       FAIL (no EOF within 1 s)
this branch:                      ok
this branch, 0124bd1b reverted:   FAIL
```

</details>

Written with AI assistance: AI models backported the commits, ran the tests on a bare-metal Qubes OS 4.3.2 machine and wrote this text, with no check by hand (backport, tests and text by Claude Opus 5.5, reviewed by GPT 6.3 Astra).
