# Council RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11395, round 2 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 34 s |
| reader body.md: openai/gpt-6.3-astra | ok | 1 | not stated: 3 | 35 s |
| cut title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 19 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 1 | not stated: 3 | 23 s |

RESULT: blocking (2 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11395/round-2/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Clicking OK later in the same window saves the firewall again and starts a new N-minute period from that click. This happens even when the first period has already ended. So full access comes back after the time you set." WITH "Clicking OK in the same window saves the firewall again and grants another N minutes of full access from that click, even if the first period has expired."
- REPLACE "It shows an `accept` row with `+55s` in the EXPIRE column." WITH "An `accept` row shows `+55s` in EXPIRE."
- REPLACE "No new rule appears after OK, because nothing changed since Apply." WITH "OK adds no rule because nothing changed since Apply."
- REPLACE "The net qube applied the new rule. The qube's chain in `nft list table ip qubes-firewall` had a plain `accept` again." WITH "The net qube applied the new rule: `nft list table ip qubes-firewall` showed a plain `accept` again in the qube's chain."
- REPLACE "I think the cause is that the firewall model keeps its changed flag after the first save, and Apply doesn't reload the Firewall rules tab." WITH "The likely cause is that the firewall model keeps its changed flag after the first save and Apply doesn't reload the Firewall rules tab."
- REPLACE "So OK writes all rules again, with a new expiry counted from now:" WITH "So OK rewrites all rules with a new expiry measured from the click:"
- REPLACE "This is different from #11319, where expire rules stay active in the net qube after a qubesd restart." WITH "In #11319, expiring rules stay active in the net qube after a qubesd restart."
- REPLACE "This video shows the whole screen: Apply, then the wait at 10x speed, then OK." WITH "Full-screen video: Apply, the wait at 10x speed, then OK."
- REPLACE "Logs, screenshots and the video are on the proof page:" WITH "Proof page with logs, screenshots and video:"

### Reader

1. Qube Settings renews a temporary firewall exception when the user clicks OK after Apply. The original rule expires normally, but OK creates a new one even though the user made no further changes.

2. Users who temporarily allow unrestricted outgoing connections for a restricted qube can unintentionally grant another full period of access. The report confirms that the net qube applied the new rule, but doesn't establish whether traffic passed.

3. Not stated. This is a bug report, with no proposed patch.

4. Not stated. The suspected cause is that the firewall model still considers the rules changed after Apply.

5. I'd check that clicking OK without further edits leaves the original expiry untouched, both before and after it expires. I'd also check that deliberate edits after Apply still take effect and that a failed save can be retried.

6. I would have skimmed these sentences:

   - “This code is the same on main.”
   - “In #11319, expiring rules stay active in the net qube after a qubesd restart.”
   - “Written with AI assistance: AI models found the bug, ran the test in dom0 on bare-metal Qubes OS 4.3.2 and wrote this report, with nothing checked by hand.”

7. There's no “Testing and verification” section. I'd open “qvm-firewall output before and after OK” to confirm that the original rule disappeared before the new one appeared.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11395/round-2/cut-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "grants a new" WITH "renews the"

### Reader

1. Qube Settings restarts the temporary “Allow full access” period when someone clicks OK after Apply. Closing the dialog can therefore extend access beyond the period they originally chose.

2. Users who click Apply and then OK get a longer period of full access than they intended.

3. Not stated.

4. Not stated.

5. Does OK preserve the original expiration time when nothing has changed? Does it still apply a new period if the user deliberately changes it after clicking Apply?

6. None.

7. Yes, if available. I'd want to see the expiration time after Apply and again after OK. The title alone shows no testing section.
