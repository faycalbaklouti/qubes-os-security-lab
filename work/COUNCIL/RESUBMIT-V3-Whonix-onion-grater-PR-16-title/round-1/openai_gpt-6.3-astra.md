BLOCKING: none

NON-BLOCKING:
- T7: “A one-commit PR whose title equals its commit subject is what this repository's merged PRs do” goes beyond the supplied evidence. The examples establish imperative wording, but don't show the corresponding commit subjects. `PRS.md` §9 covers QubesOS repositories. | Cite `qubes-description-quality` D2.1 for the subject-plus-tag rule, or link a merged Whonix PR and its matching commit.

CHOICE: A. “Restrict HS_DESC events to the client's onions and lookups [sec:mid]” matches `commit-message.txt:1` plus the required suffix. It names the event being filtered (W1), uses the imperative (S5), and puts the change first (T1). B's “Stop workstations seeing each other's onion services” is easier for newcomers but overstates the isolation achieved (T7): clients can still see later lookups of addresses they already fetched. C's “Group regex anchors” and “fix merger” describe changes no longer present (T7). Use A in place of both. Keep `[sec:mid]`: the demonstrated disclosure across workstations remains, with the opt-in precondition explained in the body. Retain the title file, cut-only review and final `style-check --title` as planned (D6).

VERDICT: ready
