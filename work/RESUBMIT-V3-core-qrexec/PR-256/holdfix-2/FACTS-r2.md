# QubesOS/qubes-core-qrexec#256: facts for the PR body

Written by the lane RESUBMIT-V3-core-qrexec (Claude Opus 5.5) from the final diff (tree 561e65a3, four commits on main af105736) and this lane's runs. The body on GitHub still describes the old head; the revised body below replaces it.

Title: new. The old title names the array `policy_pending` and the old head's bounds change, which this branch no longer has. Candidate: `daemon: free slots for killed policy handlers and log unmatched idents [bug:low]`. Another wording is fine if it names both behaviours, no identifier, doesn't claim a refusal for a call that was already answered, and keeps `[bug:low]` last.

Tag: `[bug:low]`, no security claim. Both need something in dom0: a dom0 process killing the handler, or a client on the daemon's socket, which only dom0 processes can open.

## Bug 1 (QubesOS/qubes-issues#11399)

- Symptom: if the process qrexec-daemon forks to get the policy decision for a call is killed by a signal (SIGKILL, the OOM killer) before it answers, the calling qube gets no answer and waits until it gives up; its policy_pending slot stays in use.
- Cause: reap_children() skips a child that didn't exit normally (`if (!WIFEXITED(status)) continue;`).
- Change: count a killed child as exit status 128 + signal, as libqrexec/process_io.c does, so the existing branch refuses the call (or, if an answer was already sent, logs the existing "exited with code N, but the response (...) was already sent" line) and frees the slot.

## Bug 2 (QubesOS/qubes-issues#11331)

- Symptom: for a MSG_SERVICE_CONNECT whose ident matches no pending call, the error line logs the ident of the slot after the last one in use (usually empty) instead of the ident received. With all 256 (MAX_CLIENTS) slots in use, that slot is one past the end of policy_pending.
- Change: log `buf`, the ident the client sent, which the function already checked ends with a NUL byte.
- The read past the array: removed by the same line, since the index is no longer used there. Not reproduced in this run (it needs 256 pending calls; dom0's grant limit stops pending `ask` calls at about 30). Source-level conclusion only.

## Commits

1. daemon: refuse a call whose policy handler was killed (Fixes QubesOS/qubes-issues#11399)
2. tests: check refusal after the policy handler is killed
3. daemon: log the ident of an unexpected service connection (Fixes QubesOS/qubes-issues#11331)
4. tests: check the ident logged for an unexpected connection
Diff against main: 2 files changed, 42 insertions(+), 8 deletions(-); 5 changed lines in daemon/qrexec-daemon.c.

## Verification (for the bold Testing and verification fold: 3 to 5 sentences, decisive lines only)

- Unit tests (CI image, Fedora 41, as .gitlab-ci.yml runs them): each commit passes the suite on its own (404 passed after commit 1, 405 after the others), plus the ASan/UBSan run, vim tests, fuzz tests, black and pylint. Each new test fails on main, passes with its fix, and fails again with the fix reverted.
- End to end on bare-metal Qubes OS 4.3.2 (Xen 4.19.6, dom0 kernel 6.18.64, KSM off): the two fixes on v4.3.15, built as the dom0 RPM, next to the official 4.3.15 daemon and a build with both fixes reverted; three throwaway qubes, each started under one of the three daemons (verified by the sha256 of /proc/<pid>/exe). The GuiVM's policy.Ask service only sleeps, so an `ask` call stays pending without a real dialog.
- Decisive lines (call waiting at `ask`, its handler killed with SIGKILL):
  - stock: `caller exit=124 after 60 s` (124 = still waiting when `timeout 60` ended it)
  - PR: `caller exit=126 after 2 s` and `out: Request refused`
  - fixes reverted: `caller exit=124 after 60 s`
- Decisive lines (MSG_SERVICE_CONNECT with ident RV3UNMATCHED):
  - stock: `Connection with ident  not requested or already handled` (empty ident)
  - PR: `Connection with ident RV3UNMATCHED not requested or already handled`
  - fixes reverted: empty ident, as stock
- A handler killed after its call was already allowed: the PR logs `qrexec-policy-exec for connection SOCKET13 exited with code 137, but the response (allow) was already sent` and sends nothing more; stock logs nothing.
- Normal-use check, all three daemons: an allowed call before and after (`ok exit=0`), a call with no policy refused (`Request refused exit=126`), daemon alive at the end.
- Untested: a real `ask` dialog left open (simulated by a policy.Ask that only sleeps); the read past the array (256 pending calls).
- Proof page: PROOF_URL (scripts, full run log, swap log, RPM hashes, unit-test logs of all arms).

## References

- Fixes QubesOS/qubes-issues#11399
- Fixes QubesOS/qubes-issues#11331

## Disclosure sentence (added by the lane, not the writer)

Written with AI assistance: AI models found both bugs, Claude Opus 5.5 wrote the patch, the tests and this text and ran the unit tests and the dom0 test on a Qubes OS 4.3.2 machine; nothing was checked by hand.

## Revision asked for

The body below passed a cut round and a reviewer check except for these points. Change only these; keep every other sentence, both folds and the proof link byte for byte:

1. Paragraph 1 (bug 1): sentence 1 names the array `policy_pending`, but sentence 1 must state the user-visible problem with no file, function or variable name. Rewrite the paragraph: sentence 1 says the calling qube gets no reply (it waits until it gives up) if a signal kills the policy handler before it answers. The next sentence gives the cause and the slot: `reap_children()` skips the killed child, so its slot stays in use. Then the change, in plain outcome sentences: the daemon now counts the signal as exit status 128 + signal, as libqrexec/process_io.c does, and frees the slot; it refuses a call that wasn't answered, and if the handler had already answered it logs the exit status instead.
2. Paragraph 2 (bug 2): put `MSG_SERVICE_CONNECT` and `policy_pending` in backticks; no other change.
3. The two `Fixes` lines sit above the folds. Move them below the last fold, just before the disclosure sentence, which stays the last line unchanged.

Output: first line `Title: <title>`, one blank line, then the body.

### Current body

If a signal kills the policy handler before it answers, the calling qube waits until it gives up and its policy_pending slot stays in use. reap_children() skips a child that didn't exit normally. Treating a killed child as exit status 128 + signal, as libqrexec/process_io.c does, frees the slot and either refuses the call or logs the "exited with code N, but the response (...) was already sent" line if the answer went out already.

For an unmatched MSG_SERVICE_CONNECT, the daemon logs the usually empty ident from the slot after the last one in use. With all 256 slots in use that slot is one past the end of policy_pending. The daemon now logs the client's ident, already checked for a trailing NUL.

Both bugs require a dom0 process to kill the handler or connect to the daemon's socket.

Fixes QubesOS/qubes-issues#11399
Fixes QubesOS/qubes-issues#11331

<details><summary><strong>Testing and verification</strong></summary>

Each commit passes the unit tests in the Fedora 41 CI image, including ASan/UBSan. Both new tests fail on main and pass with their fixes. I ran both fixes end to end on Qubes OS 4.3.2, built on v4.3.15 as the dom0 RPM, next to the official 4.3.15 daemon and a build with both fixes reverted, with one throwaway qube under each daemon. After the pending `ask` handler was killed, the stock caller hit `timeout 60`; the patched daemon refused the call after 2 s. For an unmatched MSG_SERVICE_CONNECT, stock logged an empty ident and the patched daemon logged the ident sent. All three allowed the permitted call, refused the call with no policy and stayed up. The GuiVM's policy.Ask only slept, so no real dialog was tested. Dom0's grant limit stopped pending `ask` calls at about 30, short of the 256 needed to reproduce the read past the array. Full logs, scripts and RPM hashes: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0f1c6ba98cb2134f443c0f08a667a29e8a5e482c/proofs/QubesOS__qubes-core-qrexec__256/README.md

</details>

<details><summary>Decisive lines</summary>

```
handler killed at ask
  stock:    caller exit=124 after 60 s
  PR:       caller exit=126 after 2 s    out: Request refused
  reverted: caller exit=124 after 60 s

unmatched MSG_SERVICE_CONNECT, ident RV3UNMATCHED
  stock:    Connection with ident  not requested or already handled
  PR:       Connection with ident RV3UNMATCHED not requested or already handled
```

</details>

Written with AI assistance: AI models found both bugs, wrote the patch, the tests and this text, and ran the tests in a container and on a Qubes OS 4.3.2 machine, with nothing checked by hand.
