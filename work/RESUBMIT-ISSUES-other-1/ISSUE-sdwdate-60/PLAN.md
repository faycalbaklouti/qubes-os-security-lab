# Plan: body of Kicksecure/sdwdate#60

Problem. There is no PR and none will come, because non-security submissions are stopped. The body ends with an offer to send one, which the description skill rules out (T4) and which is no longer true. It also says the grace is "in 3:29.6-1 and later". But the 29.6-1 tag doesn't contain e9663cc, and the stable 3:29.6-1 package has no grace. The grace is first in 3:29.7-1, which is only in the trixie-developers repository. So stable users and the tested whonix-gateway-18 template (3:28.5-1) are bounded by valid-until, and the 10-hour case applies to 3:29.7-1 and later. There is no model line.

Facts: FACTS.md in this folder.

Options.
A. Edit in place. Keep the structure and the two excerpts (harness result, live read-only check). Correct the version facts: the grace is first in 3:29.7-1 (trixie-developers only), and stable 3:29.6-1 and the tested 3:28.5-1 template are bounded by valid-until. Split the two long sentences and the cleft (S6, S9), drop the offer, and add the model line with the patch step.
B. Shorten to what breaks plus a link to the proof README.
C. Only add the model line and drop the offer.

Trade-offs. B loses the excerpts that let a maintainer judge the report in one read, and no PR carries them. C keeps a wrong version claim: it says 3:29.6-1 has the grace.

Maintainers' preference. No maintainer has answered yet. Kicksecure developers check exact sentences (ArrayBolt3 on privleap#11), so the text should keep its checkable numbers and say plainly what wasn't tested. Choice: A.

Decision (to be confirmed by the council): A.
