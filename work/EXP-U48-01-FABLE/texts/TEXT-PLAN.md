# Text plan: PR body for fwupd/fwupd, EXP-U48-01-FABLE-PR

Writer: Claude Opus 5.5 (writer gate). Written after the shape round said ship for tree 86a283b0 (council EXP-U48-01-FABLE round 3).

Reader: hughsie, who merges, and the Qubes people who know contrib/qubes (marmarek). hughsie objected to the wrapper doing its own crypto "instead" of JCat (fwupd#8821), so the text says up front that the jcat-tool check stays and links the downstream patch the Qubes maintainer chose.

Shape (D2.1): fwupd's PR template block with "Code fix" ticked, as in our merged fwupd#11575; three short visible paragraphs (what breaks and who is affected; security grounds, since this is [sec:low]; cause and change); the bold Testing and verification fold (where it ran, how, a 4-row table, regression, limits, proof link); then plain folds with decisive lines only (before, after, regression, harness, unit tests); the disclosure sentence last. No issue line: fwupd's issue form needs a human checkbox, so there is no issue.

Options considered: (a) a one-paragraph body that leaves the security grounds to the proof page: rejected, a sec item must carry its grounds in the first lines; (b) the full matrix of 12 installed runs visible: rejected, the table with 4 rows and the folds carry the decision, the full logs stay on the proof page; (c) chosen: grounds and the "adds, doesn't replace" point visible, testing and limits in the bold fold.

Leaves out: the jcat-tool item-ID design check (it explains why output parsing can't work, it isn't needed to merge this), the separate EXP-U48-02/03 bugs beyond the one clause each that the testing fold needs, host and qube names, KSM.
