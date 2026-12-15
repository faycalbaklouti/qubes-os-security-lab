# Plan: QubesOS/qubes-core-admin#1019 (empty payload for firewall.Set and notes.Set)

## Problem

On main, qubesd refuses an empty payload for `admin.vm.firewall.Set` and `admin.vm.notes.Set` with
`expected payload`, because 0843cf91 declared both with `wants_payload=True`. Deleting a qube's last
firewall rule, `qvm-notes --delete`, and clone or restore of a qube with no rules fail
(QubesOS/qubes-issues#11400, opened by us). 4.3 is not affected.

The open PR is one commit: 2 non-test lines (both declarations become `wants_payload=None`) and 19
test lines. No maintainer has reviewed it; ben-grande retried its CI, which is green.

## Options

A. Keep the code. Replace the commit only to bring its message in line: the subject has 64
   characters and the body 17 lines with a bullet list (limits 60 and 10). Same tree as the current
   head (03e4a2f3).
B. Keep everything and push nothing.
C. Rewrite: handle the empty case inside the two handlers, or add a new "may be empty" flag to
   `qubes.api.method`.

## Trade-offs

- The declaration is the only place that decides whether `b""` reaches a handler
  (`qubes/api/__init__.py:289-296`). Both handlers already treat `b""` as an empty rule list and as
  empty notes, as on 4.3. C adds code for nothing.
- The other 12 `wants_payload=True` methods take values that are never empty (sizes, booleans,
  tokens, a label colour, pool options, an assignment), so there is no wider fix to make.
- Tests: one new case in the existing `test_notes_set`, and `test_580a_firewall_set_empty` beside
  `test_580_firewall_set_simple` (581 to 586 are taken; `test_302b_protocol_error_logging` is the
  precedent for a letter suffix).
- A costs one force-push and one CI run. B leaves a commit message that fails the 60-character and
  10-line checks, and Marek merges each commit as written.

## Maintainers' preference (evidence)

- `admin.vm.feature.Set`, `admin.vm.property.Set` and `admin.property.Set` use `wants_payload=None`
  for values that may be empty (`qubes/api/admin.py:347,361,1537`).
- Commit bodies: median 3 lines, p90 9; subjects: p90 60 (repository guide, section 5).

## Choice

A: keep the tree, new commit message.

## Outcome of round 1 and choice (14 Dec, 15:50 UTC)

Three valid critiques (Gemini 4 Neon, Opus 5.5, Gemini 4 Carbon; GPT 6.3 gave no verdict), four
blocking points, all answered in round-1/RESPONSES.md.

Choice: A, amended. The two declarations stay. The firewall test becomes
`test_587_firewall_set_empty` after `test_586` and asserts that the call returns None (guide:
"the next free number beside related tests"). The commit message is rewritten after Marek's
9fa3b63e. Parent d6f47cb4 kept. The live run of 12 Dec is not repeated: `qubes/api/admin.py` in
the new tree has the sha256 that run printed for the installed file.
## Outcome of round 2 (14 Dec, 19:32 UTC)

Three valid critiques (GPT 6.3, Gemini 4 Neon, Opus 5.5), one blocking point (the sentence on clone
and restore in the commit message), all answered in round-2/RESPONSES.md. The two production lines
stay. One test line is removed (it set the rule the fixture already starts with). The commit message
is rewritten. Tree 47280d1d; 21 insertions and 2 deletions, as on the PR head.
