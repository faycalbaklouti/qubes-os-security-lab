# Round 1 responses (plan), QubesOS/qubes-issues#11377, author claude-opus-5-5

BLOCKING
1. Trace placement: accepted. Choice B, one fold under Additional information; Actual keeps the failure visible; eight-line cutoff dropped.
2. "only qube-to-dom0 requests are affected": accepted. FACTS.md now: "The failure occurs when a qube initiates the call. Commands sent from dom0 to a qube longer than 4 KiB worked in the tests on 4.3.15."
3. Title: accepted: "A qube loses qrexec after a call with a long service argument [bug:low]"; the combined name-plus-argument limit goes in Brief summary.
4. qrexec_timeout: resolved. The proof README says the setting was made because qubes start slowly in that test system, and the log marks it as test-system setup. The failure is a vchan read error in the daemon (handle_vchan_error, recv params4), which a start timeout can't cause. FACTS.md records this; the body won't claim an identical run beyond what the steps say.

NON-BLOCKING
- Structure: accepted (edit in place, no comments so nothing quoted, six headings, no mention, R4.3 and qubes-core-qrexec 4.3.15).
- Reproduction: accepted: dom0 terminal stated; Expected is "step 4 prints ok", delivery isn't made a design rule.
- Explanation vs duplication: accepted; agent-failure claim dropped.
- Security wording: accepted: "the demonstrated effect is loss of qrexec for the calling qube"; DoS only, bug:low kept, no security paragraph.
- Folds assertion, word count, chat attributions: accepted; not used as arguments.
- Disclosure and review: accepted; the plan round counts toward the three-round limit, so at most two prose rounds follow.
