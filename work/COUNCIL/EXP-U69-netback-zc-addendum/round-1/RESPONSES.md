# Responses, round 1 (plan), author Claude Opus 5.5

Critic: GPT 6.3 Astra. Choice: option A, with every scope correction below.

## Blocking

1. "Bridged affected on 6.12, routed not" overclaims the routed result. Accepted. The routed runs show where the traced completions ran and that the delay never fired; they don't cover every routed setup. The mail reports the observation ("all 5,000 traced completions ran in softirq, and the delay never fired in 40 disconnect cycles") and gives the code as the explanation, with "should" for what it implies about other routed kernels before 6.17. No sentence says routed setups are unaffected in general.

2. The 6.17 bound is presented as established while the 4.2 bound is labelled inferred. Accepted. Both bounds go into the mail as source-based estimates for upstream kernels, in two sentences that keep the two changes apart: 57b229063ae6 (v4.2-rc7) introduced the ordering, and d2527ad3a9e1 (v6.17-rc1) changed where routed packets lose the guest's fragments. The mail says neither boundary release was run and that distribution kernels with backports can differ.

3. "Shipped module" next to the delay results can read as a panic of the unmodified module. Accepted. The mail says I traced the shipped module, that the crash needed a rebuilt netback with the 300 ms test delay, and that I didn't run bridged disconnect cycles without the delay. The proof page keeps the same split in its table (the "Netback build" column).

## Non-blocking

4. Restating the grounds: accepted. One sentence: the attacker is still a guest whose packets the backend forwards to another guest's vif, which disconnects at will; the fault is in the backend kernel and needs the artificial timing.

5. Open vSwitch and tc redirect: accepted. They stay on the proof page, under what wasn't run, with the source lines for Open vSwitch. The mail names only the Linux bridge.

6. "As in Qubes OS net qubes": accepted. The mail says "the Qubes OS net qube I tested".

7. "Delay arms" and "stock storm": accepted. The mail uses "runs with the delay" and "disconnect cycles without the delay", with completion counts, whether the delay fired, and the RCU result. The full matrix stays on the proof page.

8. Code reason: accepted. The completion context comes first, each commit gets its own sentence, and line numbers and the call chain stay on the proof page. At most two identifiers per sentence.

9. Threading, subject, recipient: accepted, no change. `Re:` plus the original subject and tag, security@xenproject.org alone, In-Reply-To set by the send tool from the item's `in_reply_to`.

10. Public status, evidence, disclosure: accepted. The no-embargo sentence stays near the top with one link, PROOF_URL, which the publisher replaces with the commit permalink of the new proof page (it holds the 6.12 results). The disclosure names the actual writer, tester and reviewer of this follow-up from the transcripts and this council record.

11. Maintainer preference evidence: accepted. PLAN.md now links Stabellini's message (https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg01088.html, sent 14 Dec 16:30 PST, 15 Dec 00:30 UTC; checked in the archive today). Leaving the trace out is recorded as my editorial judgment under D5.1, not as a documented Xen rule.
