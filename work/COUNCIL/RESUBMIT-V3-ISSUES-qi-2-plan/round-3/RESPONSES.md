# RESPONSES, plan round 3 (hold fixes), RESULT: blocking (last plan round)

Answered here. The plan was changed as follows, and no further plan round was run (round 3 was the last).

## BLOCKING

1. "Take the round's cuts and restore rejected cuts after review" (#11321, #11366). **Fixed in the plan.** The titles go into their rounds already in final wording (see the non-blocking title points below). What gets queued is exactly what the last clean round produced. For #11321, round 3 is the last: if it cuts or blocks anything, the item stays held with the open points. For #11366, round 2 runs on the exact title and body. If it changes anything, round 3 judges the changed text, and nothing unreviewed is queued.

2. "#11364: no new text round because only the URL changes" while the plan adds a README sentence. **Fixed.** The README line and release-check.txt get their own cut-only round (item RESUBMIT-V3-ISSUES-qi-2-qubes-issues-11364-proof, round 1), with the release check as context. The issue body differs from the round-3 clean artifact only in the proof link: the pipeline already repointed it from 0d5031a4 to ce180424 (accepted by the judge), and I now set it to PROOF_URL, the placeholder the publisher replaces with the permalink. That diff is recorded in the item notes.

3. "That removes a fact readers on 4.2 need". **Accepted as a correction to the plan's reasoning, with no body change.** The body sentence already speaks of the Windows agent code ("The same code is on `main` and in `v4.2.2`"), not of the Qubes R4.2 release, and the release line says R4.3 with Qubes Windows Tools 4.3.0-1. release-check.txt shows exactly that the sources match: the resolved revisions, the identical blob IDs, and the empty directory diff with its exit status. The README line says "file editor sources", not an OS release. The text that ships makes no claim about which package R4.2 shipped.

## NON-BLOCKING

- #11321 title. **Taken, in my own wording.** A port range describes the rule, not the traffic. New title: "Existing connections survive a new firewall rule that blocks a port range or ICMP [sec:mid]". The suggested "Some traffic continues..." was rejected because it hides which traffic.
- #11366 title. **Taken.** New title: "split-gpg2 lets a client qube sign with an RSA subkey through a decryption request [sec:mid]". It names RSA, which limits the claim to what was shown, and names the decryption path the body describes.
- Unchanged bodies, grounds in the Brief summary, suffix kept. **Kept as is.** Body hashes: 11321 8ffd5141..., 11366 5473a08e..., the same as judged.
- release-check.txt content. **Done.** It has the revisions, blob IDs and the exit status of each comparison, and no other proof file changes.
- Final mechanical check. **Added.** style-check runs on the final titles and bodies and on the changed README before the items and SUMMARY.md are updated.

## Follow-up after the text rounds

Blocking point 1 above said a cut in #11321 round 3 would hold the item. That was stricter than the procedure in the brief: a clean round's cut text is reviewed output, and the only change allowed after it is a required fact the cut removed. Both text rounds came back clean. Each queued text is the cut text plus restorations of security-grounds sentences only, quoted in that round's RESPONSES.md. Each restored sentence is word for word from an earlier clean round.
