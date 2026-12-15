BLOCKING: none

NON-BLOCKING:
- Paragraph 1 (`"when it starts or comes back to a net qube"`, T7) under-describes table row 2 (F2-5), where a newly created qube that never used that net qube gets the deleted address and connects to it while running (`events.log` F2-5). | Broaden that verb phrase in plain words so it covers a qube connecting to the net qube for the first time as well as starting on or returning to it, matching the commit message in `fix.patch`.
- Paragraph 2 sentence 1 (`"to send them"`, W7) uses a pronoun whose antecedent is `"packets"` in paragraph 1, crossing a paragraph break past the closer plural noun `"rules"`. | Name the blocked packets explicitly instead of using a bare pronoun.
- Paragraph 4 sentence 1 (`"on that system"`, W7/T2) refers across the entire 127-word cause-and-fix paragraph back to `"bare-metal Qubes OS 4.3.2"` at the end of paragraph 2, and the two sentences partially duplicate the test-environment framing. | Name bare-metal Qubes OS 4.3.2 directly where the test arms are introduced in paragraph 4, and optionally tighten the repeated setup detail at the end of paragraph 2 toward the `qubes-core-admin.md` contributor norm.
- Paragraph 6 ends inline with `"Logs and scripts: [proof](...)"` without a closing period after complete sentences. | Add a closing period or separate the link onto its own line.
- Fold 5 says `"the last two on the first two packages only"` when the script ran three arms over two packages, unlike Fold 4's accurate wording about the reinstall repeat; its next sentence also spans 42 words with three parentheticals (S6, S11). | State in words that IPv6 and Debian ran on the first two arms rather than the repeat after reinstalling the stock package, and split the three parenthetical descriptions into separate short sentences.
- Fold 1 paragraph 2 (`"In L1 the client has no rules left, so they block \`ok\` too"`, W7) uses a plural pronoun that reads as pointing to nonexistent rules rather than the default drop policy; paragraph 1 sentence 2 says `"For each package"` where the script loops over the three arms and packs six code spans into 37 words (W11, S6). | Attribute the blocking of `ok` in L1 to the default drop policy, refer to the three arms instead of packages, and break up the command-heavy sentence.
- Paragraph 7 notes the conflict with `#1011` in `qubes/vm/mix/net.py` and links `merge-check.txt`, while `qubes-maintainer-review` 0b.3 also notes offering to rebase when naming an overlap with an open PR. | Optionally add a short, plain-register clause stating willingness to rebase if `#1011` lands first, without helpdesk phrasing (T5).

CHOICE: n/a

VERDICT: ready
