# Responses to council round 2 (plan), EXP-U41-02-FABLE

Written by Claude Fable 5.2, the author of the plan. Valid critiques: GPT 6.3 Astra (3 blocking), Gemini 4 Neon (6 blocking), Claude Opus 5.5 (2 blocking). Every point is answered. The decisions are recorded at the end of PLAN.md.

## Where the critics disagree: which side carries the steering flag (B2)

Opus and GPT ask that the queue is compared only when neither the existing entry nor the new filter is a steering filter. Gemini asks that only the new filter's flag counts, so that a plain unicast add no longer overwrites a steering entry on i210.

Decision: both sides, as Opus and GPT ask. The code is
`if (entry->queue != queue && !((entry->state | flags) & IGB_MAC_STATE_QUEUE_STEERING)) return false;`
Reason: steering filters exist only on i210 (`igb_add_mac_steering_filter()` returns -EOPNOTSUPP elsewhere), i210 has no VFs, and QEMU has no i210 model. With the both-sides rule no i210 path changes, by construction. Gemini's rule changes what an i210 does when a unicast address meets a steering entry, and nobody here can test that. The kernel's own rule decides this: coding-assistants.rst step 5 and step 8, and maintainer-netdev.rst ("the testing statement must include information about the HW on which the fix was tested"). The case Gemini describes is real by code reading, so patch 3 names it below `---` as not touched and not tested.

## GPT 6.3 Astra

Blocking

1. A refused add keeps its list slot, and B2 makes adds fail in one more case. Rejected as a prerequisite fix, accepted as a test. Outcome (c) of C3.8: it is on main since 4827cc37796a for every new address when the table is full, so it is its own item and is not folded in. Evidence: the slot is released by the VF's next clear request or reset, and igbvf sends a clear request before every list update, so with patches 1 and 2 no failure can be shown with an unmodified kernel. A fix without a reproducer is what coding-assistants.rst step 3 and security-bugs.rst ("If the fix cannot be tested ...") tell us not to send. Accepted part: the test now fills all receive address registers with PF addresses, lets the VF ask for one of them, and checks that the PF keeps it, that the PF answers "no space", and that a VF filter works again once registers are free. Patch 3 says in one sentence what happens when no entry is free.
2. Security team on the private report. Accepted. The temporary section of REPORT.txt lists: the public series to the maintainers and lists from get_maintainer.pl; the private report to the two igb maintainers with security@kernel.org in Cc ("two or fewer maintainers among the recipients"), never on a mail that goes to a list. It carries the email-clients.rst reminder and a line for the Message-ID or lore link of the cover letter.
3. Acceptance criteria for B2. Accepted. New checks: the owner's entry and its frames survive the second entry, its removal and a reset of the requesting VF; both receivers are counted in each probe; the reverse order (the PF adds an address a VF holds, then removes it) is checked; the register dump is checked for the owner in each case. Delivery to both pools is now measured, not assumed: in the patched arm the PF and VF0 both got 3 of 3.

Non-blocking

- Fixes tags one per patch (4827cc37796a, 584af82154f5, 872f923c5b38): accepted.
- Keep the address and type comparisons, say which side carries the flag, update the comment: accepted (see above).
- One helper, existing declaration block, called before the receive-mode sync, only the address check moves: accepted, and in the code.
- Intel tree, base recorded, apply check on net and mainline, both full W=1 builds, the build without PCI_IOV, strict checkpatch with the Signed-off-by diagnostic named: accepted. The series applies with git am to net main 548a0565220f and to mainline 741be8d29b7e.
- Public fix and private test script apart, plain-text table, disclosure, takeover request, sending left to the reporter, stable as candidates: accepted.
- Wording (PF-wide reset flushes the table; "VF0 couldn't add another filter"; "rejects new filter requests"; duplicate delivery on QEMU through the own-MAC path; the question as a direct question): accepted, used in the texts.

## Gemini 4 Neon

Blocking

1. Steering flag only on the incoming filter. Rejected, see the first section. The wording "when steering is involved" is replaced by the explicit rule, and the i210 sentence now says that no i210 path changes.
2. Patch 2 had no design item. Accepted. PLAN.md now says: only `is_valid_ether_addr()` and its warning move into the ADD case; the check for a host-set MAC on an untrusted VF stays before the switch, as 584af82154f5 put it.
3. Mitigation claims against the trust-off result. Accepted. The texts say that a host-set MAC on an untrusted VF refuses new filter requests. Filters added earlier, while the VF was trusted or before the MAC was set, stay until patch 1.
4. Tests not updated for B2 and for the new base. Accepted. All arms run on 41ffdc2844dc. The expected result under B2 is stated (the owner 3 of 3, the requesting VF also 3 of 3 on QEMU). Added: the owner survives the requester's clear and reset (PF macvlan and VF1 filter); the PF adds and removes an address VF0 holds; register owners are checked, not only frame counts; VF down and up, and PF down and up, give the VF its filter back. The sentence about cumulative flips is corrected: each check is filed under the patch at which it turns in the cumulative arms, and the check "VF0's entry for the PF address is gone after removal" turns at patch 2.
5. Private-report rules and command lines in public logs. Accepted. REPORT.txt is plain text with the four required items, the reminder and the link line, and security@kernel.org in Cc. The public proof folder holds patches, build and checkpatch results, and result lines (checks, register dumps, kernel messages). The script and the raw logs with command lines go into a second folder that is not published; the queue item puts the conflict with our publish-everything rule to the user.
6. Disclosures in the cover letter and commit messages. Accepted. Cover letter: why there is no Signed-off-by, the takeover request, that the test script goes to the maintainers privately, what the tools did, the models. Each commit message: found by an AI code review agent, written with an AI coding assistant, how it was confirmed and tested (the same script, no kernel changes, no error injection), the hardware, and that no kernel selftest covers igb SR-IOV.

Non-blocking

- Fixes mapping, --base, get_maintainer.pl on the finished patches: accepted (To: Tony Nguyen, Przemek Kitszel; Cc: Andrew Lunn, David S. Miller, Eric Dumazet, Jakub Kicinski, Paolo Abeni, intel-wired-lan, netdev).
- Helper takes `int vf`, declaration in the unconditional block: accepted, and in the code. A W=1 build with CONFIG_PCI_IOV off is clean.
- Reverse Christmas tree, checkpatch --strict on the formatted files, Sashiko review watched after posting: accepted; the queue item names the follow-up.
- The "administratively denied" messages on each down and up of an untrusted VF with a host-set MAC: noted under Left out as existing behaviour that patch 2 keeps.
- D0 points on PLAN.md: the texts are written fresh under D0; the decision section of PLAN.md uses short sentences.

## Claude Opus 5.5

Blocking

1. B2 and i210. Accepted; this is the rule in the code (first section). The commit message says that no i210 path changes and that i210 was not tested.
2. Each patch under "Linux: security fixes only". Accepted. The queue item gives the grounds per patch. Patch 3: a guest with a VF and no host-set MAC makes the host PF or another VF stop receiving frames for its own address (PF 0 of 3). Patch 1: what a VF's user set up stays after VF reset, FLR and rebind, and after the host revoked trust (filter still delivered after trust off and reset). Patch 2 on its own is a functional regression fix (a refused clear request, and "no space" after 20 cycles); it is in the series because the reviewed finding includes "filters survive the VF's clear request" and because it shares the helper of patch 1. The queue item says so and leaves the decision to the judge. A new arm with patches 1 and 3 only shows that they stand without patch 2. The texts do not say that the series stops a VF from receiving the PF's frames.

Non-blocking

- Patch 1 and the intent of 584af82154f5 (a VF whose trust was revoked loses its filters at the next reset): accepted. Patch 1 says it, with ixgbe as precedent, and the cover letter asks Intel whether that is what they want.
- Patch 2 keeps the host-set-MAC check before the switch: accepted (Gemini 2).
- Patch 3 wording, no "takeover" or lab words in commit messages: accepted.
- Table: add the own-MAC row and one sentence on delivery to both pools on QEMU: accepted.
- Reproducer availability in the public texts: accepted for the cover letter and below `---` in each patch. Not in the commit messages: they stay in git history, and security-bugs.rst asks only to "mention that one is available".
- Sashiko: we can't run it on an unposted patch; three other models reviewed the series before posting, and the queue item names who watches and answers the bot.
- generated-content.rst details below `---` (which parts, prompt summary): accepted.
- allmodconfig and allyesconfig W=1 for every patch in order, --base: accepted.
- No kind tag in mail subjects: accepted; it is recorded in the queue item only.
- The list slot that stays taken: answered under GPT 1; one sentence in patch 3. It is not limited to the VF that asked, because the list is shared; it lasts until that VF's next clear request or reset.
- Cover letter opening and the RFC sentence: accepted. The letter opens with what a VF can do and under which condition; the second paragraph says that a maintainer has to take the series over.

CHOICE of all three (A three patches in the order reset, clear, entry reuse; B2; C; D): adopted, with the both-sides steering rule.
