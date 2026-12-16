BLOCKING: none

NON-BLOCKING:
- Rule citation | Replace “matches D2.1/check 11” with “matches D6 check 11 and the fix commit’s subject.” D2.1 specifically describes a one-commit PR. This PR has separate fix and test commits. The reviewed patch `bb59f34b` confirms the proposed wording.
- Tree record | Write the full reviewed tree ID `cf56cba5ea1b05585bf85f11b8e9682cb06c2303` from the shape round’s `RESPONSES.md` into `TREE`. C5.4 requires an exact match, rather than an abbreviated identifier.
- Title and scope | Keep the imperative “Copy only” and the project term “qube” (W1, W9, S5, T1). The title states the restriction without promising more than the reviewed change delivers (T7). Keep the existing security tag, grounds, verification folds and proof separate from the title. No D0 wording change is needed.
- Submission checks | Keep the one-line title file, `title_file` and `planned` entries, independent prose review and final D6 check with `--repo Gizooyx/qubes-os-helper`. These are internal submission requirements. The supplied norms establish no separate Gizooyx preference for them.

CHOICE: Option 3. It describes the behavior the fix enforces, rather than naming two implementation mechanisms or reporting the symptom. Option 1 also violates the writer rule. Option 2 fits an issue title under D3.3. The closest documented precedent is [Marek’s request that a title describe what the change does](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/205), cited in PRS.md §4. That is QubesOS precedent, not a documented preference of Gizooyx.

VERDICT: ready after the non-blocking changes
