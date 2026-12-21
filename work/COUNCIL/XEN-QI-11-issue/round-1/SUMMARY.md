# Council XEN-QI-11-issue, round 1 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 32 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/XEN-QI-11-issue/round-1/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "R4.3, current `xen-hypervisor` 4.19.6-9.fc41. The tests ran on 4.19.6-7.fc41." WITH "R4.3, `xen-hypervisor` 4.19.6-9.fc41 (tested on 4.19.6-7.fc41)."
- REPLACE "A compromised net qube or USB qube can crash Xen, which stops the whole machine and every qube." WITH "A compromised net or USB qube can crash Xen, stopping the machine and all qubes."
- REPLACE "The shipped hypervisor (4.19.6-7.fc41) crashed in 3 of 3 runs," WITH "The shipped hypervisor crashed in all three runs,"
- REPLACE "The proof page has the setup, the runs and their logs:" WITH "Setup, runs and logs:"
- REPLACE "Xen crashes with a general protection fault, and the whole machine stops. The crash shows the list poison value in one register." WITH "Xen crashes with a general protection fault. One register holds the list poison value."
- REPLACE "There is no upstream fix and no XSA yet (the newest is XSA-552 of 15 Dec)." WITH "No upstream fix or XSA yet (latest: XSA-552, 15 Dec)."
- REPLACE "Xen's own rules count a host crash that an unprivileged guest can trigger as a security issue." WITH "Xen treats host crashes triggered by unprivileged guests as security issues."
- REPLACE "There is no acknowledgement on record as of 21 Dec." WITH "No acknowledgement on record as of 21 Dec."

### Reader

1. This reports a Xen race that lets a compromised network or USB qube crash the whole Qubes system. The report identifies a likely cause, describes a successful experimental fix and notes that Xen and Qubes classify denial of service differently.

2. Users running an HVM qube with two vCPUs and a passed-through MSI-X device, including typical `sys-net` and `sys-usb` configurations, can lose the entire running system if that qube is compromised. Only denial of service was demonstrated.

3. No change is proposed for merging here. An experimental Xen build uses RCU to protect the descriptor list during traversal and removal.

4. A reader can otherwise encounter a descriptor that another CPU has already freed. RCU addresses that lifetime problem.

5. Has Xen confirmed the diagnosis or proposed a fix? Does the crash reproduce on the currently shipped 4.19.6-9 package or physical hardware? Is reducing the affected qube to one vCPU a reliable workaround?

6. I would have skimmed these sentences:

   > Its run script is `scripts/run08.sh`, and the earlier runs are in `earlier-runs/scripts/`.

   > Both functions still work this way in xen.git staging at 4d908c5ec8 (18 Dec), and in stable-4.19 at f671f965a5, stable-4.20 at fd2ecf4e2b and stable-4.22 at 59e7e39179.

   > Written with AI assistance: AI did the test runs, the test builds and the source check, Claude Opus 5.5 wrote this text, and GPT 6.3 Astra reviewed it.

7. There is no “Testing and verification” section to open. I would follow the proof link to inspect the crash traces and compare the experimental build with the unmodified rebuild, particularly because the tests used emulated hardware.
