# Plan: body of Kicksecure/sdwdate#60

Problem. There is no PR and none will come, because non-security submissions are stopped. The body ends with an offer to send one, which the description skill rules out (T4) and which is no longer true. It also says the shipped whonix-gateway-18 template "still has" sdwdate 3:28.5-1, without the grace. But the stable Kicksecure repository, which Whonix 18 uses, carries 3:29.6-1, so an updated sys-whonix has the grace and the 10-hour case applies to it. There is no model line.

Facts: FACTS.md in this folder.

Options.
A. Edit in place. Keep the structure and the two excerpts (harness result, live read-only check). Correct the version paragraph: updated qubes have 3:29.6-1, the template in the test had 3:28.5-1. Split the two long sentences and the cleft (S6, S9), drop the offer, and add the model line with the patch step.
B. Shorten to what breaks plus a link to the proof README.
C. Only add the model line and drop the offer.

Trade-offs. B loses the excerpts that let a maintainer judge the report in one read, and no PR carries them. C keeps a version claim that understates who is affected.

Maintainers' preference. No maintainer has answered yet. Kicksecure developers check exact sentences (ArrayBolt3 on privleap#11), so the text should keep its checkable numbers and say plainly what wasn't tested. Choice: A.

Decision (to be confirmed by the council): A.
