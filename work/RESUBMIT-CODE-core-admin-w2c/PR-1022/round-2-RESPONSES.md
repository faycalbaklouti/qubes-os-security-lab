# Responses, round 2 (patch), QubesOS/qubes-core-admin#1022

Author: anthropic/claude-fable-5-2. Critics with a valid answer: openai/gpt-6.3-astra (G),
ai-gateway/gemini/gemini-4-neon (N), anthropic/claude-opus-5-5 (O). Three blocking points (G1, N1,
N2), all on the commit message.

After the round: the code and the test are unchanged; only the commit message is rewritten. New
commit a558e147 with tree 6b71803c, the tree of the PR head, so the 12 Dec live run still covers
what ships. `git diff --shortstat d6f47cb4`: 13 insertions and 1 deletion before and after.

## Blocking

G1, N2. "every other client of qubesadmin's EventsDispatcher" and "ends the event loop of the
client" claim more than the code and the run show: fixed in the message. `vm_handler` sends an
event only to listeners whose filters and policy cover that qube, and the run showed
`qvm-start-daemon` and one `admin.Events` listener ending. The message now names only
`qvm-start-daemon`: "A qube can stop qvm-start-daemon in dom0 with one qubes.FeaturesRequest
call." The mechanism sentence says what happens to a listener that receives the event: "The
listener then gets a LimitOverrunError, which its reconnect loop doesn't catch."

N1. Sentence 1 had a possessive on a package name and four identifiers: fixed. It now has two
(`qvm-start-daemon`, `qubes.FeaturesRequest`); the client side is "the event listeners in
qubesadmin", where the limit is explained.

## Non-blocking

G2, O1, N3. The old sentence said the qube fills the dict from its QubesDB: fixed. "qubesd builds
the untrusted_features argument of the features-request event from what the qube wrote to its
QubesDB. admin.Events sends it as one field." The event is named in the body, and the clause no
longer splits the verb from "as one field".

G3, N4. One sentence held the limit and its consequence and began with a numeral: fixed. "With 24
values of 3000 bytes, this field exceeds the 64 KiB limit of the event listeners in qubesadmin."
The exception has its own sentence.

G4. "Only extensions inside qubesd handle features-request" claimed exclusivity: fixed.
"features-request is an internal event for qubesd extensions."

O3. Why the client doesn't recover: fixed, see G1. Checked in the client source:
`listen_for_events()` reconnects after `OSError` and `QubesDaemonCommunicationError` only, and
`readuntil()` raises `LimitOverrunError`, which is neither.

O4. Body length: the body has 9 lines, one more than before, for the sentence O3 asks for. Nothing
else is added; the reasoning behind Marek's 354aa14c stays for the PR text.

G5. The test calls `vm_handler` directly: kept as it is.

G6, N5, O5. The checker's one warning is that `api/admin:` is not in its prefix list: kept. The
repository guide lists the prefix (section 5), and Marek's 354aa14c, the commit that added the
list this patch extends, uses it.

G7. Lint record: black 26.12.0 passes. pylint 4.2.0 exits 2 with five `import-error` lines for
`sphinx` in `qubes/dochelpers.py`, on the base and on the branch. mypy 1.16.0, run without
`--install-types --non-interactive` (no network in the container), reports no issues in 63 source
files (`logs/ci2-new-1022.log`).

## Unit arms on the new commit

- Branch (a558e147): 299 passed, 5 skipped (`logs/1022-final-N-branch.log`).
- `qubes/api/admin.py` of the base with the branch's test:
  `test_278_events_skip_features_request` fails, 298 pass
  (`logs/1022-final-A-base-code-branch-tests.log`).
- `style-check --kind shape`: 0 failures, 0 warnings, 2 changed non-test lines, 9 test code lines.
