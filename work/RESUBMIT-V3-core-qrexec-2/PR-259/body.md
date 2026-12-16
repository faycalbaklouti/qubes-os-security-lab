qrexec-agent wakes up every second in every running qube, even when idle. The main loop gives ppoll() a fixed 1 s timeout, but only incomplete trigger requests need a timer.

The 1 s timeout now applies only while a trigger request is incomplete. Otherwise, ppoll() waits for an event. The agent drops incomplete requests within 1 s after the 5 s deadline.

Without a timeout, a SIGTERM that arrives just before ppoll() would wait for the next event. The loop now blocks SIGTERM outside ppoll(), as it already does for SIGCHLD, and exits on a pending SIGTERM. A ready descriptor leaves the signal pending. The data handling process unblocks SIGTERM for programs it starts, including the logger for a service's stderr. Services clear their own mask before running.

<details><summary><strong>Testing and verification</strong></summary>

On bare-metal Qubes OS 4.3.2, I compared patched and official 4.3.15 agents in a fedora-44-xfce clone and another qube, respectively. The idle main thread had 59 to 60 context switches per minute with the official agent, 0 with the patch and 60 after I restored the official packages. Both agents dropped an incomplete trigger request after 5 s; only the patched agent stopped waking up afterward. Allowed and denied calls, qvm-run, agent restarts and shutdown behaved alike with both agents; unit tests pass on each commit and under ASan and UBSan. I didn't test Debian or Arch templates, 4.4, or power draw; see https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-core-qrexec__259-v3/README.md for details.

</details>

<details><summary>Decisive lines</summary>

```
== 2026-12-16T05:08:47Z idle and expiry measurement in qube-stock and qube-change at the same time, no qrexec calls to them while it runs
-- qube-stock
  agent pid 602, qubes-core-qrexec-vm-4.3.15-1.fc44.x86_64, trigger socket socket
  idle window 1: 60 switches in 60 s
  idle window 2: 59 switches in 60 s
  idle window 3: 60 switches in 60 s
  incomplete trigger request, first 4 s: 4 switches
  60 s after the agent dropped it: 60 switches
-- qube-change
  agent pid 662, qubes-core-qrexec-vm-4.3.15-1.fc44.pr259.x86_64, trigger socket socket
  idle window 1: 0 switches in 60 s
  idle window 2: 0 switches in 60 s
  idle window 3: 0 switches in 60 s
  incomplete trigger request, first 4 s: 4 switches
  60 s after the agent dropped it: 0 switches
```

</details>

Written with AI assistance: AI models found the problem, wrote the patch, the tests and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and in a container, with nothing checked by hand.
