# Council RESUBMIT-V3-core-qrexec-PR-256-body, round 1 (prose, QubesOS/qubes-core-qrexec), author Claude Fable 5.1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 34 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-qrexec-PR-256-body/round-1/cut-body.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "If the process qrexec-daemon forks to get the policy decision for a call is killed by a signal, say by the OOM killer, before it answers, the calling qube gets no answer and waits until it gives up, and its policy_pending slot stays in use." WITH "If a signal kills the policy handler before it answers, the calling qube waits until it gives up and its policy_pending slot stays in use."
- REPLACE "The first commit counts a killed child as exit status 128 + signal, as libqrexec/process_io.c does, so the existing branch refuses the call and frees the slot, or logs the existing" WITH "Treating a killed child as exit status 128 + signal, as libqrexec/process_io.c does, frees the slot and either refuses the call or logs the"
- REPLACE "For a MSG_SERVICE_CONNECT whose ident matches no pending call, the error line logs the ident of the slot after the last one in use, usually empty, instead of the ident received." WITH "For an unmatched MSG_SERVICE_CONNECT, the daemon logs the usually empty ident from the slot after the last one in use."
- REPLACE "The second commit logs the ident the client sent, which the function already checked ends with a NUL byte." WITH "The daemon now logs the client's ident, already checked for a trailing NUL."
- DELETE "I didn't reproduce the read past the array: dom0's grant limit stops pending `ask` calls at about 30."
- DELETE "Each fix has its own test commit."
- REPLACE "Both bugs need something in dom0, a process killing the handler or a client on the daemon's socket, so I think [bug:low] is right." WITH "Both bugs require a dom0 process to kill the handler or connect to the daemon's socket."
- REPLACE "The unit tests pass on each commit in the CI image (Fedora 41), including the ASan/UBSan run; each new test fails on main and passes with its fix." WITH "Each commit passes the unit tests in the Fedora 41 CI image, including ASan/UBSan. Both new tests fail on main and pass with their fixes."
- REPLACE "With the handler of a pending `ask` call killed, the stock daemon left the caller waiting until `timeout 60` ended it, and the PR daemon refused the call after 2 s; an unmatched MSG_SERVICE_CONNECT logged an empty ident on stock and the ident sent on the PR daemon." WITH "After the pending `ask` handler was killed, the stock caller hit `timeout 60`; the patched daemon refused the call after 2 s. For an unmatched MSG_SERVICE_CONNECT, stock logged an empty ident and the patched daemon logged the ident sent."
- REPLACE "An allowed call, a call with no policy and the daemon staying up behaved the same on all three." WITH "All three allowed the permitted call, refused the call with no policy and stayed up."
- REPLACE "I didn't test a real `ask` dialog (the GuiVM's policy.Ask only slept) or 256 pending calls." WITH "The GuiVM's policy.Ask only slept, so no real dialog was tested. Dom0's grant limit stopped pending `ask` calls at about 30, short of the 256 needed to reproduce the read past the array."

### Reader

1. This fixes two bugs in how qrexec-daemon handles pending policy requests. A killed policy handler leaves a slot occupied, and an unmatched service connection makes the daemon log the wrong identifier, potentially reading past the array.

2. The calling qube waits for a response until it gives up, and the daemon loses a pending slot. For an unmatched connection, the daemon logs a usually empty identifier and reads past the array if all 256 slots are occupied. Both cases require action by a dom0 process.

3. The daemon handles a killed child as if it exited with status `128 + signal`, frees the slot and refuses the call unless a response already went out. It also logs the identifier supplied by the connecting client.

4. The signal handling follows the existing convention in `libqrexec/process_io.c`. The client's identifier is already checked for a terminating NUL and identifies the unmatched request.

5. I'd check that killing the handler after it answers never sends a second response, that the freed slot can be reused, and that the unmatched connection test covers all 256 slots occupied. I'd also ask whether the two fixes should be separate PRs.

6. I skimmed: “Written with AI assistance: AI models found both bugs, wrote the patch, the tests and this text, and ran the tests in a container and on a Qubes OS 4.3.2 machine, with nothing checked by hand.”

7. Yes. I'd want to see which cases ran on live Qubes, particularly whether the tests covered a handler killed after answering and an unmatched connection with a full array.
