# Council RESUBMIT-V3-core-qrexec-2-PR-261-close, round 1 (reply, QubesOS/qubes-core-qrexec), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut comment-r1.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 42 s |
| reader comment-r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## comment-r1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-qrexec-2-PR-261-close/round-1/cut-comment-r1.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "I'm closing this pull request without merging it, because it breaks qrexec for a qube that still runs an older agent." WITH "I'm closing this PR without merging it because it breaks qrexec for qubes running older agents."
- REPLACE "On 16 December I put a reworked version of this change in dom0 on a bare-metal Qubes OS 4.3.2 machine, with the official 4.3.15 agent in the target qube, and a call with a 4,500-byte argument from another qube made the target's qrexec-daemon exit, so the target had no qrexec until it was restarted." WITH "On 16 December I tested a reworked version in dom0 with the official 4.3.15 agent in the target qube: a call from another qube with a 4,500-byte argument made the target's qrexec-daemon exit, leaving the target without qrexec until restart."
- REPLACE "I didn't run this branch (head 2e2737bf) in that test, but it probably behaves the same, because it also sends the command line to the agent in parts." WITH "I didn't test this branch (2e2737bf) in that run, but it probably behaves the same because it too sends the command line to the agent in parts."
- REPLACE "With the official dom0 packages such a call makes only the calling qube lose qrexec, while with the change one qube can make another lose it, and a dom0 and templates with different versions are normal during an update and for qubes whose templates update later." WITH "With the official dom0 packages only the caller loses qrexec; with this change the caller can disable qrexec in another qube. Different versions in dom0 and templates are normal during updates and when templates update later."
- REPLACE "The description is also wrong that long dom0 command lines already worked with the official packages: the earlier run used `qvm-run`, which passes the command to `qubes.VMShell` on standard input, and on 16 December `qrexec-client -d` with a 5013-byte command line made the official 4.3.15 daemon exit." WITH "I was wrong to say the official packages handled long dom0 command lines: the earlier `qvm-run` test sent the command to `qubes.VMShell` on standard input. On 16 December `qrexec-client -d` with a 5013-byte command line made the official 4.3.15 daemon exit."

### Reader

1. The author is closing the PR because the proposed fix can let one qube knock out qrexec in another qube running an older agent. They also correct an earlier claim that the official packages handle long command lines from dom0. The underlying issue stays open.

2. With official packages, a long argument can disable qrexec for the calling qube. A long command line from dom0 can also make the daemon exit. With the reworked fix and an older target agent, the target loses qrexec until restart.

3. The change sends the command line to the agent in parts. The author is withdrawing it because the reworked version broke compatibility with older agents. The exact PR branch wasn't tested in that run.

4. Closing the PR avoids introducing a failure across qubes during normal updates, when dom0 and template versions can differ. Why the author originally chose to split the command line is not stated.

5. I'd check whether the exact PR branch reproduces the target failure and whether the proposed fix can support older agents. The opening sentence sounds more certain about the PR branch than the evidence warrants.

6. “Different versions in dom0 and templates are normal during updates and when templates update later.”

   “Written with AI assistance: Claude Opus 5.5 ran the 16 December tests on a bare-metal Qubes OS 4.3.2 machine and wrote this comment, a second model cut it, and nothing was checked by hand.”

7. No. There's no “Testing and verification” section to open. The visible traces explain the decision to close. I'd want the full log if I were investigating a replacement fix, but `PROOF_URL` isn't a usable link.
