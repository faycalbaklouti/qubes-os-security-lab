BLOCKING: none

NON-BLOCKING:
- W1/T7: “the qube gets the new template's policy” suggests that the template owns the qrexec policy. The extensions set tags, which policy rules match. [Ben’s review](https://github.com/QubesOS/qubes-core-admin/pull/1041#pullrequestreview-6355605085) distinguishes those mechanisms. | “Agreed. The new tags would affect qrexec policy at the next start anyway, so this is mostly a usability issue.”
- The inline reply identifies the consequence of writing before validation finishes. The top-level comment asks about closing the PR. The second inline comment only links to the first. | Keep that division and both disclosures. It follows [Ben’s threading preference and Marek’s disclosure guidance](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/338).
- The proposed extension changes reuse the existing reset handlers and cover the Kicksecure case Ben identified. The conditional Whonix refusal leaves the support decision to the developers [he asked](https://github.com/QubesOS/qubes-core-admin/pull/1041#pullrequestreview-6355605085). | Keep both points. Leave out the policy redesign, unrelated tag cases, prototype results and proof links. Neither reply claims a tested revision, so verification folds are unnecessary.

CHOICE: A. Two extension checks repeat the halted-state condition, but they keep tag updates with their owners and avoid changing core-admin’s event handling. B lacks a mechanism that runs early enough without writing before validation finishes. C conflicts with [Ben’s explicit objection](https://github.com/QubesOS/qubes-core-admin/pull/1041#discussion_r4933002020) and overlooks [Marek’s acceptance of the existing ordering](https://github.com/QubesOS/qubes-core-admin/pull/870#discussion_r4247854531). Ask before closing because Ben endorsed deferral without choosing where to implement it.

VERDICT: ready after the non-blocking changes
