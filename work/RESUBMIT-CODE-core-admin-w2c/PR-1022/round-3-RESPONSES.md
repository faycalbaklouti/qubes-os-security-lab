# Responses, round 3 (patch), QubesOS/qubes-core-admin#1022

Author: anthropic/claude-fable-5-2. Critics: openai/gpt-6.3-astra (G, ready),
ai-gateway/gemini/gemini-4-neon (N, ready), anthropic/claude-opus-5-5 (O, ready after the
non-blocking changes). RESULT: clean, no blocking point.

After the round: four wording changes in the commit message, nothing else. New commit c1cf21dd,
tree 6b71803c (unchanged, the tree of the PR head). `git diff --shortstat d6f47cb4`: 13 insertions
and 1 deletion before and after.

## Non-blocking

O1, N2. "the event listeners" then "The listener": fixed. Both sentences are singular now: "the
field exceeds the 64 KiB limit of an event listener in qubesadmin. The listener then fails with a
LimitOverrunError, which its reconnect loop doesn't catch." "fails" says what happens next; "so it
exits" would be true of `qvm-start-daemon` but not of every program with a listener.

O2. "from what the qube wrote": fixed, "writes".

O3. The second paragraph began with a bare identifier: fixed. "The features-request event is
internal to qubesd extensions."

N1. "admin.Events sends it as one field": fixed. "admin.Events sends this argument as one field."

O4, G3. The `api/admin:` prefix warning: kept, with the sentence already recorded (Marek's 354aa14c
uses the prefix; the repository guide lists it).

O5. `qvm-events` in dom0 no longer shows `features-request`, and the `domain-feature-set:*` events
that follow a request are still sent: accepted for FACTS.md, as the one behaviour change a reviewer
should know. The commit message stays as it is on this point.

O6, G1, G2. Filter location and the direct test of `vm_handler`: kept.

O7. The commit is unsigned here; the judge signs it and checks that the tree is still 6b71803c.

G4. Wording of the evidence in the record: accepted. The 12 Dec live run tested the same production
change on 4.3.53: its package was v4.3.53 plus commit 3bc2c0e9, whose hunk in `qubes/api/admin.py`
is this line. It did not install a package built from tree 6b71803c. FACTS.md says it this way.
