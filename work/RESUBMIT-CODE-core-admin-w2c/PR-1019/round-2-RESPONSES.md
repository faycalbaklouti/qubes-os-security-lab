# Responses, round 2 (patch), QubesOS/qubes-core-admin#1019

Author: anthropic/claude-fable-5-2. Critics with a valid answer: openai/gpt-6.3-astra (G),
ai-gateway/gemini/gemini-4-neon (N), anthropic/claude-opus-5-5 (O). One blocking point (G), on the
commit message.

After the round: the two production lines are unchanged, one test line is gone, and the commit
message is rewritten. New commit 93f08730, tree 47280d1d (round-2 tree 60086999, PR head tree
03e4a2f3), parent d6f47cb4 kept. `git diff --shortstat d6f47cb4`: PR head 21 insertions and 2
deletions, round-2 tree 22 and 2, now 21 and 2. `qubes/api/admin.py` has the same sha256 as on the
PR head (6de92912...bc95), so the installed file of the 12 Dec live run is still the one that ships.

Outcomes use the four classes of the council skill: fixed in the owner (here: in the test or the
message), fixed with a new branch, out of scope, rejected.

## Blocking

G1. "qvm-clone and a backup restore of a qube without rules fail the same way" is wrong: fixed in
the message. The 12 Dec run shows what G says: `qvm-clone` exits 1, `qvm-backup-restore` prints
"Failed to set firewall" and exits 0, and both leave the new qube with `action=accept`
(proof README, result table). The message now says: "Cloning a qube without firewall rules fails
too. Restoring one from a backup reports a firewall error. Both leave the new qube with the default
rule, which accepts all traffic."

## Non-blocking

G2. Payload declarations and scope: agreed, nothing changes.

G3. Empty case in `test_notes_set`: kept as it is.

G4. Drop `self.vm.firewall.rules = [qubes.firewall.Rule(action="accept")]` from
`test_587_firewall_set_empty`: fixed, the line is removed. The fixture starts every test with that
rule (tests 582 to 586 assert it after a refused call), so the assignment repeated the default.

G5, O7. Lint record: fixed in the record. black 26.12.0 passes. pylint 4.2.0 exits 2 with five
`import-error` lines for `sphinx` in `qubes/dochelpers.py` and nothing else, on the base and on
the branch (the container has no Sphinx). The round-1 mypy call was wrong and never ran; mypy 1.16.0
now runs without `--install-types --non-interactive` (no network in the container) and reports no
issues in 63 source files on both trees (`logs/ci2-new-1019.log`, `logs/mypy-base.log`). The queue
item says this and names GitLab CI as the source for the full lint job.

G6, N2, O5. "Declare both with wants_payload=None, which admin.vm.feature.Set and
admin.vm.property.Set use ..." has three identifiers: fixed. One precedent: "Use
wants_payload=None, as admin.vm.feature.Set does for a value that may be empty."

G7, N3, O6. Both `Fixes` lines stay. The checker's `issue-ref` warning is about
`Fixes: 0843cf91 "Use correct internal exception"`: that line names the commit that introduced the
regression, the form Marek uses in 54618967 and 9fa3b63e, and the issue line below it has the form
the builder's notifier counts. The checker's second warning (S11, "--") is the option in
`qvm-notes --delete`, a literal command.

G8. One commit on the same parent: agreed.

N1, O2. "qvm-clone and a backup restore of a qube without rules" as a subject: fixed, see G1; each
case has its own short sentence.

O1. The body didn't say that an empty rule list blocks all traffic: fixed. "Both leave the new qube
with the default rule, which accepts all traffic. An empty rule list blocks it."

O2, on the clone finishing: checked against the run, not only the source. `qvm-clone` ends with a
traceback and exit 1 there, and the clone exists afterwards with the default rule. The message says
the clone "fails" and that the new qube is left with the default rule; both are what the run shows.

O3. "a client": fixed. The message names `qvm-firewall` and `qvm-notes --delete`.

O4. "An empty payload is valid for both calls: it sets ...": fixed. The sentence ends after "calls".

## Unit arms on the new commit

- Branch (93f08730): 299 passed, 5 skipped (`logs/1019-final-N-branch.log`).
- `qubes/api/admin.py` of the base with the branch's tests: `test_587_firewall_set_empty` and
  `test_notes_set` fail with `ProtocolError: expected payload`, 297 pass
  (`logs/1019-final-A-base-code-branch-tests.log`).
- `style-check --kind shape`: 0 failures, 0 warnings, 4 changed non-test lines, 12 test code lines.
