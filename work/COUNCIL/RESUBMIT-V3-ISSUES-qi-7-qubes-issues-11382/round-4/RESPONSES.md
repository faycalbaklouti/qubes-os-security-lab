# Responses to round 4 (issue), RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11382 (claude-opus-5-5, 16 Dec 2026)

Result: clean (0 open reader points). Critic: GPT 6.3 Astra (cut and reader, body and title). Input: body.round3-cut.md byte for byte (sha256 81a442bf...); round 3 recorded no restorations. Title unchanged by the cut.

Body = round-4 cut-body.md byte for byte. No restorations and no changed words.

Cuts (5, all accepted):
- Summary sentence 1 drops "accepts the USB stick but": the fact stays in Actual behavior ("accepts the label").
- "After the disk is unlocked" -> "After disk unlock": same fact.
- "I reproduced this" -> "Reproduced": same fact (where and how it ran).
- "only checks that the label starts with aem" -> "checks only for the aem prefix": same fact.
- "saves the rest of the label" -> "saves the label suffix": same fact.

Reader notes:
- Answer 4 (why three checks, which labels stay valid): left. Those are questions about the fix, and QubesOS/qubes-antievilmaid#49 answers them; the issue points to it (maintainers' steer, the PR carries the explanation).
- Answer 5 (does it happen on a real Qubes boot): left. The body already says Xen, DRTM and a hardware TPM were not tested.
- Answer 6, skimmed sentences: kept. "Upstream main has the same code" is the affected-release fact, the proof-page sentence is the required reference, and the disclosure always stays.
- Answer 7 (no Testing and verification section): left. That spoiler is the PR form (D2.6). An issue carries the one fold of decisive lines, and that fold is present.
- Title reader answers 3 and 4 "not stated": not a gap under the 04:19Z rule, because a title is gated on question 1 only (D3.3).

Claims checked against the linked proof commit 18892213 (proofs/QubesOS__qubes-antievilmaid__49/): each quoted trace line, Fedora 41, TPM 2.0, 4.2.1-1, "wrong label", and the untested Xen/DRTM scope are present there.
