# RESPONSES to plan round 1 (critic GPT 6.3 Astra), EXP-U71-ver-fred-pv-ibpb-entry

Written by Claude Opus 5.5 in the writer lane EXP-U71-F02-MAIL-REV, 17 Dec 2026. Evidence files: EVIDENCE-code.md
(xen.git staging 5ff7769) and EVIDENCE-route.md, next to the revised PLAN.md. The revised mail is the next round's
artifact.

## BLOCKING

1. "The plan presents an AMD security consequence as demonstrated." ACCEPTED, fixed in the text. The first paragraph
   now says the result was shown only in an emulator with an Intel CPU model. A new sentence gives the AMD case as an
   inference and its reason: the FRED entry and exit code is the same for every vendor, the plain option sets
   IBPB-on-entry for PV, HVM and dom0 (spec_ctrl.c:247), and ibpb_calculations() then turns IBPB on context switch
   off on any CPU that has IBPB (spec_ctrl.c:1138-1139). It ends with "but I haven't tested AMD", the wording of the
   ERETU report the same team got on 17 Dec. The plan's problem statement no longer says "we can show" for AMD.

2. "The default configuration claim exceeds the evidence." ACCEPTED, fixed in the text, and the code shows the old
   sentence was not only unproven but too broad. Without BTC_NO, ibpb_calculations() selects IBPB-on-entry for PV and
   HVM guests by default (spec_ctrl.c:1079-1080), and the same rule then turns IBPB on context switch off. Xen fills
   BTC_NO in itself only for family 19h (amd.c:1098 and 1126-1134, the only place in xen/ that forces it). The
   sentence "With the default options I don't think AMD hosts lose anything" is gone. The text now says the default
   case depends on CPUID bits that I couldn't check on real Zen 6 parts, and gives both outcomes: with BTC_NO and
   SRSO_US_NO, Xen doesn't select IBPB on entry for PV guests and keeps IBPB on context switch; without BTC_NO, PV
   guests get no IBPB under FRED with the default options too. That is the form Xen's AGENTS.md 5.3 asks for ("If
   the conclusion depends on what a CPU or device does in a corner case, say that it does and that you did not
   confirm it"). The critic's replacement ("I found no effect with the AMD features assumed in this analysis") would
   hide the case without BTC_NO, so I used the two-way statement instead.

3. "The proposed public proof conflicts with the cited reporting procedure." PARTLY ACCEPTED. Accepted: the mail now
   tells the security team exactly what is public and since when, as the critic suggested for that case. The proof
   page has been public since 17 Dec 03:40 UTC (tracker commit 676ae588e037), and the only other public mention is
   its line in the tracker's proof index. Rejected: removing the no-embargo sentence. Reasons, with evidence in
   EVIDENCE-route.md: (i) the material is already public and can't be withdrawn, so the condition the critic gives
   for removing the sentence ("Otherwise remove") doesn't hold; (ii) the owner of this audit decided the route on
   17 Dec: "you can send to security but remind that there is no embargo and repo is public", under the owner's
   standing rule that all research is public with zero embargo; (iii) Xen's own security policy covers this case:
   "If the vulnerability is not already public, security@xenproject will negotiate with discoverer regarding embargo
   date and disclosure schedule", pre-release "occurs only if the advisory is embargoed (ie, the problem is not
   already public)", and it "will honour the date specified by the discoverer". Xen's AGENTS.md section 1 asks that
   a possible security issue go to security@xenproject.org first and nowhere else; the report does go there, and to
   no list. The text keeps "There is no embargo." and argues nothing about it.

## NON-BLOCKING

4. Lead with the observed discrepancy ("Xen advertises speculation controls that the emulated PV guest did not
   receive"). REJECTED, with reason. The first sentence states the defect and its effect, as Xen's AGENTS.md 5.4 asks
   ("a one-line summary of the defect and its effect"), and the first paragraph carries the security grounds our
   rules put first. The advertised-but-skipped actions stay in the cause paragraph. The measured and inferred parts
   are separated (point 5).

5. "PV guests get no IBPB at all" conflates measured entry behaviour with inferred context-switch behaviour.
   ACCEPTED. The table counts only entry IBPBs. The text says IBPB on context switch is off by the boot log and the
   code, not by a count, and the first paragraph says what was shown and where.

6. The security classification treats possible cross-domain impact as established. ACCEPTED in part. The text keeps
   "So I think this is a security issue under the Xen security policy" (an opinion with its reason, and Xen's AGENTS.md
   5.1 says to treat it as one when a step can't be ruled out), keeps "can attempt" for the attack, and says no leak
   was shown. The internal tag stays out of the subject, as before.

7. Keep only the decisive comparison and boot-log lines; move the rest into private supporting material. PARTLY
   ACCEPTED. The table stays, with the IBPB rows first, and so do the two boot-log lines; scripts, disassembly and
   full logs were never in the mail and stay on the proof page, which is public (point 3), not private.

8. Release and downstream scope: Xen releases and introducing commits first, the older opt-in code apart from the
   later default change, Qubes OS context shorter. ACCEPTED. The Affected paragraph now comes before the Qubes OS one,
   it keeps the 4.21 opt-in case apart from the 4.22 default, the two introducing commits share one sentence, and the
   Qubes OS part is two sentences (the R4.3 sentence, which the round-1 reader skimmed, is cut).

9. Workarounds need explicit limits. ACCEPTED. fred=0 is backed by the IDT counts. For spec-ctrl=ibpb-entry,ibpb the
   text says that only the boot log shows IBPB on context switch back on, and that entries from PV guests still get
   no IBPB under FRED. Neither is claimed against a cross-domain effect.

10. The plan attributes too much to the maintainer's reply. ACCEPTED. The revised plan cites Stefano Stabellini's
    reply only for the patchless form; the public status rests on the owner's decision and on Xen's policy (point 3).

11. Remaining editorial choices fine; record the actual reviewer, rerun D6. ACCEPTED. The disclosure now names GPT 6.3
    Astra as reviewer; style-check runs on the final bytes.

12. The Xen security-policy pages returned HTTP 404; cite the repository's instructions. ACCEPTED in part: the plan
    cites Xen's AGENTS.md (staging 5ff7769). The policy page itself loads at
    https://xenproject.org/developers/security-policy/ (v3.30, fetched 17 Dec), and EVIDENCE-route.md quotes it.

## CHOICE

ACCEPTED: B, revised, as the critic chose. It keeps B's content and order (consequence and grounds, cause, defaults,
versions, workarounds, counts, fix in words), which follows the list in Xen's AGENTS.md 5.4, and meets the critic's
conditions: demonstrated and inferred behaviour kept apart, and the report sent to security@xenproject.org only.
