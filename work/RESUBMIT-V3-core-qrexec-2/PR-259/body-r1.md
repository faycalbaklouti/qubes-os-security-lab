qrexec-agent wakes up once a second in every running qube, even when nothing happens. The cause is the main loop, which passes a fixed 1 s timeout to ppoll(). The only timed work in that loop is dropping trigger requests that stay incomplete for 5 s.

With this change, the 1 s timeout applies only while a trigger request is incomplete. The rest of the time, ppoll() waits for an event. An incomplete request is still dropped within a second after its 5 s, as before.

Without a timeout, a SIGTERM that arrives just before ppoll() would wait for the next event. To prevent that, SIGTERM is now blocked outside ppoll(), as SIGCHLD already is, and a pending SIGTERM ends the loop. The check is needed because ppoll() leaves SIGTERM pending when a descriptor is ready. The data handling process unblocks SIGTERM again, so the programs it starts, such as the logger for a service's stderr, don't inherit it blocked. Services were never affected, because they clear their mask before they run.

Please check the SIGTERM handling around ppoll() in the main loop.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2. The change was built on 4.3.15 and installed in a clone of fedora-44-xfce, next to a qube with the official 4.3.15 agent. While idle, the agent's main thread had 59 to 60 context switches per minute with the official agent and 0 with the change, and the count went back to 60 after I put the official packages back. An incomplete trigger request is still dropped after 5 s with both agents, and with the change the wakeups stop after that. Calls, denied calls, qvm-run, agent restarts and shutdown behaved the same with both agents, and the unit tests pass on each commit and under ASan and UBSan. I didn't test Debian or Arch templates, 4.4, or power draw; full results are at PROOF_URL.

</details>

<details><summary>Decisive lines</summary>

```
idle main-thread context switches per 60 s, no qrexec calls to the qubes
official 4.3.15 agent:   idle window 1: 60   window 2: 59   window 3: 60
with this change:        idle window 1: 0    window 2: 0    window 3: 0
incomplete trigger request, first 4 s: 4 switches (both); 60 s after the agent dropped it: 60 (official), 0 (change)
```

</details>

Written with AI assistance: AI models found the problem, wrote the patch, the tests and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and in a container, with nothing checked by hand.
