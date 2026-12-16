If the process qrexec-daemon forks to get the policy decision for a call is killed by a signal, say by the OOM killer, before it answers, the calling qube gets no answer and waits until it gives up, and its policy_pending slot stays in use. reap_children() skips a child that didn't exit normally. The first commit counts a killed child as exit status 128 + signal, as libqrexec/process_io.c does, so the existing branch refuses the call and frees the slot, or logs the existing "exited with code N, but the response (...) was already sent" line if the answer went out already.

For a MSG_SERVICE_CONNECT whose ident matches no pending call, the error line logs the ident of the slot after the last one in use, usually empty, instead of the ident received. With all 256 slots in use that slot is one past the end of policy_pending. The second commit logs the ident the client sent, which the function already checked ends with a NUL byte. I didn't reproduce the read past the array: dom0's grant limit stops pending `ask` calls at about 30.

Each fix has its own test commit. Both bugs need something in dom0, a process killing the handler or a client on the daemon's socket, so I think [bug:low] is right.

Fixes QubesOS/qubes-issues#11399
Fixes QubesOS/qubes-issues#11331

<details><summary><strong>Testing and verification</strong></summary>

The unit tests pass on each commit in the CI image (Fedora 41), including the ASan/UBSan run; each new test fails on main and passes with its fix. I ran both fixes end to end on Qubes OS 4.3.2, built on v4.3.15 as the dom0 RPM, next to the official 4.3.15 daemon and a build with both fixes reverted, with one throwaway qube under each daemon. With the handler of a pending `ask` call killed, the stock daemon left the caller waiting until `timeout 60` ended it, and the PR daemon refused the call after 2 s; an unmatched MSG_SERVICE_CONNECT logged an empty ident on stock and the ident sent on the PR daemon. An allowed call, a call with no policy and the daemon staying up behaved the same on all three. I didn't test a real `ask` dialog (the GuiVM's policy.Ask only slept) or 256 pending calls. Full logs, scripts and RPM hashes: PROOF_URL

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
