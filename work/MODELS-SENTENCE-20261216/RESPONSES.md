# Responses to council round 1 (GPT 6.3 Astra, 19 blocking points)

Critique: /srv/lanes/council/MODELS-SENTENCE-20261216/round-1/openai_gpt-6.3-astra.md

## Fixed (6 blocking points and 1 non-blocking point)

- **QubesOS/qubes-core-admin-linux#251:** accepted. The code row says the live change is "byte-identical to the PR head tree 5ba87bf2", so the 10 Dec and 15 Dec reviews saw the live code. Added Gemini 4 Carbon and Gemini 4 Neon to review (first-appearance order: GPT 6.3 Astra before Gemini 4 Neon).
- **QubesOS/qubes-windows-utils#11:** accepted. Gemini 4 Carbon's 4 Dec review covered the S7 code that is live ("30 of 31 added lines"), so it is added to review. Its code credit stays, as the critic also says.
- **Whonix/whonix-firewall#23:** accepted. Gemini 4 Neon appears only in the finding cell, and the bug was user-reported first, so it is out of the list.
- **QubesOS/qubes-gui-daemon#191:** accepted. Gemini 4 Neon's run was "for the old head"; it stays as finder only.
- **QubesOS/qubes-doc#1787 and #1788:** accepted. The PR text is the description (by Claude Opus 5.5); Claude Fable 5.2 wrote only the rest of the proof README. Fable 5.2 stays under code and review. A scan of all lists with two text writers found no other text credit that rests on the proof page only (in each of the others the second writer also wrote body sentences such as the disclosure sentence or restorations).
- **QubesOS/qubes-desktop-linux-manager#368 (non-blocking point):** accepted and applied to both models. Gemini 4 Carbon's live run tested the retyped head. Claude Fable 5.2's credit comes from "EXP-U15-ver", which Whonix/whonix-firewall#23's table names as that PR's verifier lane, and the table does not establish that Fable 5.2 verified the current revision. Both are left out; noted in NOTES.md.

## Rejected (13 blocking points), with reasons

- **Commit messages count as code (11 points: QubesOS/qubes-app-linux-usb-proxy#66, QubesOS/qubes-core-admin#1000, #1015, #1017, #1022, #1023, #1041, QubesOS/qubes-core-qrexec#263, QubesOS/qubes-dist-upgrade#26, QubesOS/qubes-mgmt-salt#50, QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102):** each point is the same objection: a model that wrote or edited a live commit message, or split the commits, is listed under code. A patch is the diff and its commit messages (council.py's own definition of a patch); the commit messages ship in the PR and in the repository's history, and maintainers read them. Every one of these cells records that the model's words are in the live commits (for example "split and tests message: Claude Opus 5.5 (this lane, 16 Dec)", "Claude Fable 5.2 (the fix commit's message ...)" on #1022, "the commit message was revised by Claude Opus 5.5 on the same tree; kept unchanged" on #1041). Dropping them would make the disclosure say less than happened, which the brief forbids ("the disclosure must be true"). The rule is applied the same way on every PR, so #1022 keeps Fable 5.2 under code for its live fix-commit message. NOTES.md flags this as a policy choice the orchestrator can reverse in one place if it wants code to mean diff lines only.
- **QubesOS/qubes-core-agent-windows#20:** rejected. The title cell says "Gemini 4 Carbon (posted 10 Dec, unchanged ...)": the live PR title is text Gemini 4 Carbon wrote, so Gemini 4 Carbon stays under text with Claude Opus 5.5 (body). Listed in NOTES.md for the orchestrator.
- **QubesOS/qubes-gui-daemon#201:** rejected. The verification row proves ".text identity of the final tree with the tested head", which is identical machine code, not identical source; the review row does not say that lane w2b's councils of 15 Dec reviewed the tree that is live (the code row says every changed line was written again in this lane). So Gemini 4 Neon stays out. If the orchestrator confirms w2b's source equals the live tree, add Gemini 4 Neon to review.

## Non-blocking points

- **gui-agent-windows#15, #16 and core-agent-linux#703:** the critic agrees they stay out of phrases.json.
- **core-admin#1024 and #1025:** Claude Opus 5.5 stays under code because it wrote live commit messages (the five-commit layout, the first fix message and three tests commit messages on #1024; the split and the tests commit's message on #1025), by the commit-message rule above. On #1025 the code row also credits Opus with the PR's first commit ("25 of its 41 added lines"), and the revision's code is Fable 5.2's.

# Responses to council round 2 (GPT 6.3 Astra, 1 blocking point)

Critique: /srv/lanes/council/MODELS-SENTENCE-20261216/round-2/openai_gpt-6.3-astra.md. The critic accepted all seven fixes and withdrew the commit-message objections and the gui-daemon#201 point.

- **QubesOS/qubes-core-agent-windows#20 (blocking):** rejected again. The brief that defines these lists says: "If the table shows that a Gemini or GPT model wrote part of the code or text that is on the PR now, keep it: the disclosure must be true ... don't drop or soften them." The title is text on the PR now, and its cell says "Gemini 4 Carbon (posted 10 Dec, unchanged ...)". Dropping Gemini 4 Carbon from text would understate who wrote the visible text. The target is in NOTES.md for the orchestrator, who can decide otherwise. No third round: this is the only open point, and it is a disagreement about the rule, not about what the table says.
- **desktop-linux-manager#368 wording:** fixed in RESPONSES.md and NOTES.md ("the table does not establish that Fable 5.2 verified the current revision"; the shared lane name is given as a reason to check, not as proof of a mix-up).
- **Counts in RESPONSES.md:** fixed (6 blocking + 1 non-blocking fixed, 13 rejected).
- **doc#1787 and #1788 reviewer order:** kept as is. Each list follows its own table's first-appearance order (the rule every list uses); the two tables order their verification rows differently.
- **"patch by" instead of "code by":** not taken. The brief fixes the role names (finding, code, text, review); the commit-message convention is stated in NOTES.md.
- **Three NONE decisions and core-admin#1024/#1025:** the critic agrees; unchanged.
