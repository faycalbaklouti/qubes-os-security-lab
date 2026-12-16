# Council RESUBMIT-V3-core-admin-PR-1036-prose, round 1 (prose, QubesOS/qubes-core-admin), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-round1.md: openai/gpt-6.3-astra | 15 cuts applied, 0 not found | - | - | 38 s |
| reader body-round1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 39 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-round1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-PR-1036-prose/round-1/cut-body-round1.md` (15 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Untrusted software in a qube that the user restricts with firewall rules controls only that qube's own traffic, but after a suspend it gets past the firewall qube's enforcement of those rules." WITH "Untrusted software controlling only its qube's traffic can bypass the firewall qube's enforcement of the user's rules after suspend."
- REPLACE "The firewall qube keeps forwarding traffic that only an ended temporary rule allows, while `qvm-firewall list` in dom0 already shows that rule as ended." WITH "The firewall qube still forwards traffic allowed only by a temporary rule that `qvm-firewall list` in dom0 already shows as expired."
- REPLACE "A temporary rule is one with an end time (`expire=`), which is what Qube Settings writes for" WITH "A temporary rule has an end time (`expire=`), as Qube Settings sets for"
- REPLACE "it has to be active when the system suspends, with default settings otherwise." WITH "it must be active at suspend, with default settings otherwise."
- REPLACE "The priority is low because the qube gets no more network time than the user granted; it gets the rest of it after the wake-up." WITH "Priority is low because the qube gets only the remaining network time the user granted, but after resume."
- REPLACE "`Firewall.save()` schedules the end of a temporary rule with `loop.call_later()`, and that clock doesn't advance while the system is suspended." WITH "`Firewall.save()` schedules expiry with `loop.call_later()`, whose clock stops during suspend."
- REPLACE "So after a resume the rule stays for as long as the system slept, at most the time the rule had left." WITH "After resume the rule lasts for the sleep duration or its remaining lifetime, whichever is shorter."
- REPLACE "Before `internal.SuspendPost` resumes the qubes, it now saves the firewall of every qube that has a rule with an end time, in the loop that already walks the qubes for the resume." WITH "In its existing resume loop, `internal.SuspendPost` now saves the firewall of every qube with a temporary rule."
- REPLACE "Saving drops the expired rules, updates the net qube's QubesDB for a running qube and schedules the timer for the rules still valid." WITH "Saving drops expired rules, updates the net qube's QubesDB for running qubes and reschedules expiry for valid rules."
- REPLACE "The resume tasks only start after that loop, so every save comes before the first qube runs again." WITH "All saves finish before any resume task starts."
- REPLACE "This reuses `Firewall.save()` and adds no expiry logic, and it is independent of QubesOS/qubes-core-admin#999; either can merge first." WITH "Reusing `Firewall.save()` adds no expiry logic. This change and QubesOS/qubes-core-admin#999 can merge in either order."
- REPLACE "One limit stays: packets that only the ended rule allowed still passed until the resumed firewall qube applied the update, 29.1 s after the wake-up in this test." WITH "Packets allowed only by the expired rule still passed until the firewall qube applied the update, 29.1 s after resume in this test."
- REPLACE "dom0 can't shorten that part, because the firewall qube applies the change only once it runs again." WITH "dom0 can't shorten this delay because the firewall qube must run to apply the update."
- DELETE ", not real hardware"
- REPLACE "The new unit test fails without the fix and passes with it, and CI's commands give each commit the same results as `main`." WITH "The new unit test fails before the fix and passes after it; CI commands match `main`'s results on every commit."

### Reader

1. Temporary firewall rules can keep allowing traffic after their expiry time if the system suspends while they're active. The change makes dom0 refresh those rules on resume, though traffic can still pass until the firewall qube applies the update.

2. A user who grants a qube temporary network access and suspends before the grant expires can find that the qube still has access after the deadline. Software in that qube can use it even though `qvm-firewall list` shows the rule as expired.

3. `internal.SuspendPost` saves the firewall configuration of every qube with a temporary rule before starting any resume tasks. This removes expired rules, updates QubesDB for running qubes and reschedules expiry for rules that are still valid.

4. The existing timer stops during suspend. Calling `Firewall.save()` on resume reuses the code that already handles expiry and publishes the updated rules.

5. I'd check whether a rule that expires *after* resume still expires at its original deadline, whether a failed save can prevent other qubes from resuming, and what accounts for the 29.1 seconds of continued access. I'd also clarify whether “whichever is shorter” describes the excess access beyond the deadline or the rule's total lifetime after resume.

6. I skimmed these sentences:

   > On Qubes OS 4.3.2 with the signed `qubes-core-dom0` 4.3.53-1 I showed that the rule stayed in the firewall qube's QubesDB 157.8 s after the wake-up, and that 655 UDP packets and 132 TCP SYNs that only this rule allowed reached the qube upstream of the firewall qube after the rule's end.

   > With this change the rule left QubesDB 1.1 s after the wake-up.

   > Reusing `Firewall.save()` adds no expiry logic.

7. Yes. I'd want to see how the test distinguished removal from QubesDB at 1.1 seconds from actual enforcement at 29.1 seconds, and whether it covered rules that should remain valid after resume.
