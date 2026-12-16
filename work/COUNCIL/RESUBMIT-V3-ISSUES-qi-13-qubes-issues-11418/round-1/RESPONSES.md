# Responses to round 1 (plan), RESUBMIT-V3-ISSUES-qi-13-qubes-issues-11418 (claude-opus-5-5, 16 Dec 2026)

Critic: GPT 6.3 Astra (2 blocking, 8 non-blocking). Choice B, as the critic chose.

## BLOCKING
1. Release heading: accepted. The plan's outline left it out by omission; FACTS.md has it first (`### Qubes OS release`: R4.4 development, qubes-core-dom0 4.4.1-1.96 and the two extension versions), and the writer gets the six headings.
2. Security classification sentence: accepted. The paragraph stays out, but one plain sentence stays (D4.2): "This isn't a security issue: only dom0 can change the template, and the qube gets the same policy decisions when it next starts with that template." This is the reason ben-grande gave in his #1041 review ("it can call, and it would be able to call on the next boot also"), and it is the sentence the issue carried before. The issue links #1041, where that review is.

## NON-BLOCKING
1. Opening sentence: accepted. FACTS opens with the mismatch: changing a running qube's template changes its Whonix or Kicksecure tags at once, while the qube keeps its old template until the next boot.
2. Policy effect: accepted. "Policy rules that match those tags apply at once", followed by the observed `qubes.GetDate` result in both directions only.
3. Reproduction and references: accepted for the qualified names (`QubesOS/qubes-core-admin#870`, `QubesOS/qubes-core-admin-addon-whonix#31`) and the six tested steps. Rejected for adding `QubesOS/qubes-core-admin-addon-kicksecure#3`: I couldn't check that reference in this lane (the API quota is shared and the clone's history has no PR numbers), and every reference in the body must be one we checked. The Whonix reference is enough to source Expected.
4. Repeated evidence: accepted. Actual keeps the primary result (tags and the `GetDate` answer); the fold holds the reverse case (B2) and the A2 lines that Actual doesn't show, without repeating them; the full log is linked.
5. Release scope: accepted. The 4.3 sentence is now backed by its code, not a test: on `release4.3` (d092db8b) the AppVM refuses a template change while the qube runs ("Cannot change template while qube is running", qubes/vm/appvm.py L131-L139). The sentence says 4.3 refuses the change, which is what the code shows; no 4.3 run is claimed.
6. Fix status: accepted. "Fix discussion: QubesOS/qubes-core-admin#1041", nothing about competing approaches.
7. Existing issue, title, disclosure: accepted. Title and cc kept; no comments and no quotes on the issue (snapshot 2026-12-16T04:07Z, last edit our retag at 2026-12-15T23:19Z); `Models used:` replaced by the one-sentence disclosure.
8. Option C rationale: accepted; C is rejected because it keeps the old framing and doesn't point to the fix discussion. PLAN.md updated.
