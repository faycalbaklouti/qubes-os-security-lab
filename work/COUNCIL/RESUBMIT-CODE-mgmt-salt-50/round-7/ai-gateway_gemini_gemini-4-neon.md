BLOCKING: none

NON-BLOCKING:
- Paragraph 3, sentence 2 (`"The user removes a running one with qvm-kill and a halted one with qvm-remove."`) states a manual recovery step in bare present indicative instead of marking ability or necessity (`W4`, modality) | Mark the recovery action with a modal verb expressing what the user needs to or can do, keeping the two command names unchanged.
- Paragraph 3 shifts directly from `"The user"` in sentence 2 to `"auto_cleanup"` in sentence 3 with no subject link (`T2`, thematic progression) | Either bridge sentence 3 back to avoiding halted leftovers on failed setup or start, or split the automatic-cleanup explanation into its own paragraph ahead of Paragraph 4.
- Paragraph 4, sentence 2 (`"early in the DispVM's start, kill() reports the DispVM as not started."`) attaches a possessive `'s` to the class term `DispVM` (`W12`) and repeats `"the DispVM"` twice in the same sentence (`T3`) | Express the start window with a verbal clause rather than a possessive noun phrase so the class term is not possessive and not repeated verbatim within the same sentence.
- Paragraph 1, sentences 1 and 2 both end with `"for that target."` (`T3`, phrase repetition introduced by the round-7 edit replacing `"<target>"`) | Remove or vary the duplicated three-word closing phrase at the end of sentence 2 if the message is touched again, while keeping the target referent unambiguous.

CHOICE: n/a (the patch presents a single implementation on tree `2875bb75`; among the options documented in `LIVE-FINDING.md`, keeping G1 matches `qubes-mgmt-salt.md` norms for narrow `try`/`except` handling, `qubes-mgmt-salt#39`, avoiding G0's 4.3 hang, G2's second `kill()` error path, and G3's low-memory leftover)

VERDICT: ready
