qrexec-agent wakes up every second in every running qube, even when idle. The main loop passes a fixed 1 s timeout to ppoll(). Only trigger requests that remain incomplete for 5 s need a timer.

The 1 s timeout now applies only while a trigger request is incomplete. Otherwise, ppoll() waits for an event. An incomplete request is still dropped within a second of the 5 s deadline.

Without a timeout, a SIGTERM that arrives just before ppoll() would wait for the next event. The loop now blocks SIGTERM outside ppoll(), as it already does for SIGCHLD, and exits on a pending SIGTERM. The check is needed because ppoll() leaves SIGTERM pending when a descriptor is ready. The data handling process unblocks SIGTERM for programs it starts, including the logger for a service's stderr. Services were unaffected: they clear their mask before running.

<details><summary><strong>Testing and verification</strong></summary>

On bare-metal Qubes OS 4.3.2, I compared a patched 4.3.15 build in a fedora-44-xfce clone with the official 4.3.15 agent in another qube. The idle main thread had 59 to 60 context switches per minute with the official agent, 0 with the patch and 60 after I restored the official packages. Both agents dropped an incomplete trigger request after 5 s; only the patched agent stopped waking up afterward. Allowed and denied calls, qvm-run, agent restarts and shutdown behaved alike with both agents; unit tests pass on each commit and under ASan and UBSan. I didn't test Debian or Arch templates, 4.4, or power draw; full results are at PROOF_URL.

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
