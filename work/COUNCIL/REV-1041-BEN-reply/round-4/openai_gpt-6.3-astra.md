BLOCKING: none

NON-BLOCKING:
- Opening with the usability assessment and explaining when the tags affect qrexec policy answers [Ben's review](https://github.com/QubesOS/qubes-core-admin/pull/1041#pullrequestreview-6355605085) without overstating the impact. | Keep the revised opening.
- Deferring updates in both extensions repeats a small condition but reuses their existing reset handlers and avoids changing core-admin's event ordering. The [inline objection](https://github.com/QubesOS/qubes-core-admin/pull/1041#discussion_r4933002020) and [Marek's earlier acceptance of the post-set ordering](https://github.com/QubesOS/qubes-core-admin/pull/870#discussion_r4247854531) favor that trade-off. | Keep the extension proposal.
- Including the Kicksecure transition and making the Whonix refusal conditional addresses [both points Ben raised](https://github.com/QubesOS/qubes-core-admin/pull/1041#pullrequestreview-6355605085) without deciding what Whonix supports. | Keep both. Leave out the policy redesign, unrelated tag cases and unpublished prototype results.
- Asking whether to close the PR leaves the design decision with the maintainer. Answering the write objection in its own thread follows [Ben's guidance on reply placement](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/338). The second inline comment only links back to the first. | Keep the closing question and one inline reply. Retain both disclosures.
- Neither reply has an outstanding D0 word, sentence or text objection. Neither claims a completed revision or live verification. The PR-body testing spoiler rule does not apply. | No wording changes, proof links or folds needed.

CHOICE: A. Reply only. The extensions own the tags and already receive the event they need. B adds machinery to core-admin without resolving the ordering problem demonstrated here. C leaves a write behind when a later handler refuses the change.

VERDICT: ready
