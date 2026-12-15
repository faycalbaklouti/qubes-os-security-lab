BLOCKING: none

NON-BLOCKING:
- Round 9 link correction | All five Markdown line links in the issue and all 13 on the proof page now use `?plain=1#L…` at the supplied commit. No further change.
- Title, opening and priority (W1, W4, S1, T1, T7) | Keep the compromised hub as the subject and the distinction between the lead and its clone. The [README](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/README.md?plain=1#L28-L31) supports the operator boundary. The configuration caveat and absence of a traffic test justify retaining the narrow claim and `[sec:low]`.
- Terminology and scope (W9, T7) | Keep “The rulebook refused”, the explicit identification of the lead badge with its tag, and “the clone adds no network reach in that setup.” The last correction avoids implying that the documented setup prevents cloning.
- Evidence and placement (S7, T2, T7) | Keep the ordered input table, decisive output, separate release and prototype folds, and linked reinstall record. The combined-build caveat prevents attribution to an isolated fix. Keep the anonymous case subordinate. `ISSUES.md` sections 4 and 7 and `SECURITY-WRITING.md` sections 3 and 4 support these choices as general Qubes guidance.
- Cause, alternatives and closing question (W4, S5, T4) | Keep the distinction between documented individual behaviours and the inferred design expectation. The [changelog](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/CHANGELOG.md?plain=1#L47-L50) establishes the proxy precedent, not an explicit prohibition on this clone. Asking whether the behaviour is intended is appropriate.
- Disclosure and publication | Retain the required model line despite the sole S6 warning. `TRACKER_SHA` is the documented publication substitution in `POSTING.md`, not an unresolved drafting error. The final permalink still requires the prescribed logged-out check.
- Maintainer preference | The supplied prose studies cover QubesOS repositories, not alex-schose/qubes-mcp. Treat their recommendations as guidance rather than evidence of this maintainer's preferences.

CHOICE: Option two, creating the clone without a network, is the closest fit to the existing [keep-old precedent](https://github.com/alex-schose/qubes-mcp/blob/9bf3b7df5118df678fe6c02333120580f17542f5/dom0/qmcp/fleet.py#L5368-L5386). It preserves cloning without introducing another role or firewall exception. Refusal covers the additional anonymous-project case but removes functionality. A separate firewall lock preserves connectivity at the cost of another policy distinction. The maintainer's preference remains unconfirmed.

VERDICT: ready
