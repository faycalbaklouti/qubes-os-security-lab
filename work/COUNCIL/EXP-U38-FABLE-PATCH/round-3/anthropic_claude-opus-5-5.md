BLOCKING: none

NON-BLOCKING:
- The attacker in the commit body's first sentence reads as normal behaviour (D4.1 says to name the attacker by role; this is also W4). "The UpdateVM can make dom0 decode an image of its choice" makes the decoding sound like something the UpdateVM always does. The sentence also never says why decoding matters. Round-1 response 3 says it would use "the compromised qube as the subject", but the text doesn't. | Replace it with: "A compromised UpdateVM can make dom0 decode an image of its choice with Qt's image plugins, SVG and PDF included, and so can a compromised qube that holds a backup."
- "Its span makes Qt read the result as rich text…" (W7/T2): the possessive brings in a span the reader hasn't been told about, and "where it guesses" can mean Qt or the result. | Use: "It wraps the escaped text in a pre-wrap span, so Qt treats the result as rich text when it guesses the format, and the line breaks and spaces that descriptions and restore errors used to lose are kept."
- "A failed template operation appends its error line to the plain text already shown instead." (S3 agency, T3 dangling "instead"): the operation doesn't append anything, the dialog does, and "instead" has no object. | Use: "When a template operation fails, the dialog appends its red error line to the plain-text output instead of converting that output to HTML."
- "…from its first line, which is fixed." (a word-level ambiguity, nearest to W1): in a commit that fixes things, "fixed" can be read as "repaired". | Use: "…from its first line, which is a constant string."
- Option B makes multi-line template descriptions show their own line breaks. That is a visible look change in a dialog that openQA's `simple_gui_apps` screenshots, and look changes need maintainer-made reference screenshots (#412, https://github.com/QubesOS/qubes-manager/pull/412). The live run checked only installed templates (dom0's rpm data) and stand-in UpdateVM text. | In the PR text, add one sentence saying whether a real repository template's description renders unchanged. If it doesn't, say it will need new openQA reference screenshots.
- The helper's parameter is named `untrusted_text`, but every call site except places 1 and 5 passes dom0's own translated prefix together with the qube's text. In this repository the `untrusted_` prefix marks an unvalidated value from a qube (`get_path_from_vm`, guide §2; C2.3), not a mixed string. | Rename it to `text` and keep "untrusted" in the docstring.
- `test_01` uses `.startswith(expected)`, so it never checks that the dom0 "Partially restored files…" line still comes after the escaped error. | Assert the full text: `expected + 'Partially restored files left in ~/QubesIncoming/backup#restore-*, investigate them and/or clean them up'` (the box text may need a trailing-newline check).
- `test_restore.py` has no copyright line. The guide says "GPL-2.0-or-later header with one copyright line per author" (qubes-manager.md §2). The author's reason (it matches `test_firewall.py`, and no copyright claim for machine-written code) is defensible. | Keep it as is, but say so in one line of the PR text so a maintainer doesn't ask.
- CONTEXT.md (from the lane's `style_check.py --kind shape` run) reports the size as 39 changed non-test lines; my run of the same check on tree `9a348e75` reports 38. | Put the size the checker gives on the shipped tree, with its reason (seven places, a 12-line helper), in the lane note and the shape-review record.

Decisions I checked and would keep without change:
- **Escaping in the GUI rather than in core-admin-client (option D).** I confirmed in `qrexec_repoquery()` that name, EVR, repository, date and licence go through regexes and the description doesn't. So `self.license` and `item.name` in rich text are safe, and the description is the only field left.
- **One shared helper with six callers.** This matches "one place per idea" (C3.7) and doesn't trip "helper functions with one caller" (guide §8). `html.escape` next to markup has a merged sibling precedent in policy_editor.py#L576.
- **Place 2 uses `append()` instead of a conversion.** No HTML conversion is left at that place.
- **Place 7 is included.** Siblings are fixed together (core-admin-linux#254).
- **Tests.** One test for each place CI can import, with shared fixtures in `conftest.py` and the new test file listed in `debian/install` and the spec (#400). The `queue.Queue` replacement has a correct reason against timing-dependent tests. No test pins an attack string (C3.6). With 59 test lines to 19 non-test lines, the ratio is within C4.3.
- **Commit subject.** It is 40 characters in plain imperative form, which is the 84% style here. The checker reports 0 failures and 0 warnings. The spaCy-based D0 detectors were skipped, so I judged D0 by hand.

Trade-offs:
- B (span helper) against E (`Qt.convertFromPlainText`): maintainers would pick B. E moves the `ERROR: ` prefix onto a line of its own and adds paragraph gaps (qt-layout.log), and look changes need new openQA references (#412).
- B against A (plain-text message-box instances): maintainers would pick B. A needs a second helper and new test mocks for three places (#467, "complexity opens space for bugs and edge cases").
- Line breaks now kept against the old joined paragraphs: maintainers would accept the change if the PR states it (marmarta owns the look). It is inherent to showing the qube's text as it is.
- New `test_restore.py` against the open #451: whoever lands second rebases. Maintainers accept that, since no restore tests exist yet to put the new ones next to (#469).

CHOICE: B. One `html.escape` helper keeps today's layout for ordinary errors and fixes every place at its owner. It also follows the repository's preference for the smaller design (#467, #443) and the merged `html.escape()` precedent in qubes-desktop-linux-manager.

VERDICT: ready after the non-blocking changes
