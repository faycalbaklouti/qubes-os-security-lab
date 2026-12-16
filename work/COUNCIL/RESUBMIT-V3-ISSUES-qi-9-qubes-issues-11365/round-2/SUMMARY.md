# Council RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11365, round 2 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 29 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 40 s |
| cut title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 32 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 1 | not stated: 3 | 32 s |

RESULT: blocking (1 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11365/round-2/cut-body.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Sometimes a qube starts with the manually set IP of another qube that is already running on the same net qube. The net qube then applies the new qube's firewall rules to that address, and the running qube loses its own rules." WITH "A qube can start with the manually set IP of a qube already running on the same net qube. Its firewall rules then replace the running qube's rules for that IP."
- REPLACE "Users usually get here by cloning a running qube that has a manually set IP and starting the clone while the original still runs." WITH "This usually happens when users clone a running qube with a manually set IP and start the clone before the original stops."
- DELETE "The lines are in the fold below."
- REPLACE "Cause: the net qube stores firewall rules in QubesDB per IP address (`/qubes-firewall/<ip>/`), so the second qube's rules replace the first qube's rules:" WITH "Cause: the net qube stores firewall rules by IP address in QubesDB (`/qubes-firewall/<ip>/`):"
- DELETE "The bug is that both qubes can run at the same time."
- REPLACE "Workaround: don't run both qubes at the same time, or give the clone a different IP before you start it. I haven't tested the second option." WITH "Workaround: run the qubes one at a time, or give the clone a different IP before starting it (untested)."
- DELETE "`qvm-clone` keeps working."

### Reader

1. Two qubes running on the same net qube can share a manually set IP address. Starting the second qube replaces the first qube's firewall rules, allowing traffic the first qube was configured to block.

2. Users who clone a qube with a manually set IP and run both copies at once can lose firewall protection on the original. In the reported test, three pings left the net qube despite the original's drop rule.

3. The linked PR prevents a qube from starting or connecting if another running qube already uses the same IP on that net qube. Halted qubes can still share an address.

4. The net qube stores firewall rules by IP address, so it cannot distinguish the two qubes' rules. Checking for conflicts when a qube starts or connects preserves the intended behavior of `qvm-clone`.

5. I'd check whether simultaneous starts can both pass the conflict check, whether reconnecting a running qube triggers the same check, and whether the original's firewall rules remain effective after a rejected start. I'd also verify that the clone can start once the original stops.

6. I would have skimmed these sentences:
   - “`qvm-clone` copying the IP is expected.”
   - “Workaround: run the qubes one at a time, or give the clone a different IP before starting it (untested).”
   - “Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text; no person re-ran the steps by hand.”

7. There is no “Testing and verification” section here. I'd open the linked proof to check that the fix preserves the original's firewall rules and still permits sequential use of the same address.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11365/round-2/cut-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "the IP of a running qube" WITH "a running qube's IP"

### Reader

1. Starting a second qube with the same IP address as a running qube appears to overwrite the first qube's firewall rules. The title describes a low-priority bug.

2. Users running two qubes with the same IP address can lose the firewall rules that applied to the first qube.

3. Not stated.

4. Not stated.

5. Can both qubes use the same NetVM? Which rules take effect for each qube, and what happens when the second qube shuts down? Is sharing the IP address supported?

6. None.

7. No. The supplied text has no “Testing and verification” section to open.
