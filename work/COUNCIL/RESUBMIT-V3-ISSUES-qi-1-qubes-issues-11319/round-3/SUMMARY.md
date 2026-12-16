# Council RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11319, round 3 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 30 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |
| cut title.txt: openai/gpt-6.3-astra | 2 cuts applied, 0 not found | - | - | 22 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 24 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11319/round-3/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This happens when qubesd restarts before the rule expires. Updating qubes-core-dom0 restarts qubesd." WITH "This happens if qubesd restarts before expiry, as it does on a qubes-core-dom0 update."
- REPLACE "A disposable is also affected if it inherits a temporary rule from its disposable template." WITH "Disposables are also affected if they inherit a temporary rule from their template."
- REPLACE "I tested this on Qubes OS 4.3.2: all 3 pings got through 8 s after expiry even though `qvm-firewall` in dom0 listed only the drop rule." WITH "On Qubes OS 4.3.2, all 3 pings got through 8 s after expiry despite dom0 listing only the drop rule."
- REPLACE "After the expiry time, compare the dom0 listing with the rules in `test-fw`, and ping the net qube of `test-fw`." WITH "After expiry, compare the dom0 listing with the rules in `test-fw` and ping its net qube."
- REPLACE "Only saving the rules starts the expiry timer. Loading them after a restart or copying them into a disposable doesn't start it:" WITH "Only saving the rules starts the expiry timer. Loading them after a restart or copying them into a disposable doesn't:"
- REPLACE "Proof page with the log lines for each claim and links to the full logs: PROOF_URL" WITH "Proof and links to full logs: PROOF_URL"

### Reader

1. A temporary firewall rule can stay in effect after it expires if qubesd restarts or a disposable inherits the rule. Dom0 shows that access has been revoked, but the firewall qube still allows the traffic.

2. Users who grant temporary network access can inadvertently leave it open after a qubes-core-dom0 update. A compromised qube can continue using that access. The report demonstrates this with ICMP echo on R4.3.

3. QubesOS/qubes-core-admin#999 starts the expiry timer when loading rules after a restart and when copying rules into a disposable.

4. Saving rules already starts the timer. The other two paths omit that step, so the firewall qube never receives the update at expiry.

5. I'd check that both paths enforce the original expiry time, that multiple temporary rules expire independently, and that saving rules again doesn't leave duplicate timers. I'd also ask whether the workaround assumes the temporary rule has already expired, since deleting rule 0 before expiry could remove a valid rule.

6. I would have skimmed these sentences:
   - “It controls only its own traffic and needs no exploit.”
   - “On Qubes OS 4.3.2, all 3 pings got through 8 s after expiry despite dom0 listing only the drop rule.”
   - “Written with AI assistance: the AI found the bug, ran the live tests and wrote this text, and no person re-ran the steps by hand.”

7. There is no “Testing and verification” section in the rendered issue. I'd open “Output 8 s after expiry” to compare the two rule listings with the ping results. I'd look in the linked PR for evidence that the fix works in both cases.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11319/round-3/cut-title.txt` (2 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Temporary firewall rules" WITH "Firewall rules"
- REPLACE "stay enforced" WITH "still apply"

### Reader

1. Firewall rules can remain in effect past their expiry time. This happens if qubesd restarts before the rules expire.

2. Users who rely on temporary firewall rules may find that those rules remain active longer than intended.

3. Not stated.

4. Not stated.

5. Does this affect both allow and deny rules? Does the fix preserve the original expiry time across restarts and leave permanent rules alone?

6. None.

7. Yes, if available. I'd want to see that a temporary rule stops applying at its original expiry time after qubesd restarts.
