# Responses, round 1 (plan), QubesOS/qubes-core-admin#1022

Author: anthropic/claude-fable-5-2. Critics with a valid answer: ai-gateway/gemini/gemini-4-neon (N),
anthropic/claude-opus-5-5 (O), ai-gateway/gemini/gemini-4-carbon (C). openai/gpt-6.3-astra returned
a progress note without a verdict; it is recorded as not done.

Choice after the round: option A with a rewritten commit message. Tree 6b71803c unchanged
(`git diff c15d3ca2 47b4360d` is empty), parent d6f47cb4 kept.

## Blocking

N1. Wrong precedent (#915): accepted. The evidence is Marek's 354aa14c, "api/admin: don't send
internal events in admin.Events", which added the list in `vm_handler`, and the documentation of
`features-request` as an event for extensions (`doc/qubes-features.rst`, `qubes/vm/qubesvm.py:757`).
#915 filtered `admin.vm.Stats` by policy and is dropped from the plan.

N2. Verification plan: accepted.
- Arms: 298 passed on the base, 299 with the change (`logs/1022-new-unit.log`),
  `test_278_events_skip_features_request` fails with the fix reverted (`logs/arm-reverted-1022.log`).
- CI commands on the branch before the patch round ends.
- The 12 Dec live run covers this tree: it is the same tree.
- release4.3: the commit applies cleanly to d092db8b.
- The judge signs the new commit and checks the tree.

N3, O1, C1. Commit message: accepted, rewritten (`PR-1022/commit.msg`). The symptom comes first,
`untrusted_features` is named where the old text said "it", the present tense is used throughout,
"already" is gone, and the last paragraph names `features-request` and `vm_handler`. O's point on
the analogy is taken: the message no longer says "like domain-is-fully-usable".
No qubes-issues ticket exists for this (tracker `docs/submissions.md`; the judge's note of 12 Dec
found none), so there is no `Fixes` line.
`qubes.NotifyTools` fires the same event, but with five fixed keys whose values can't reach 64 KiB;
the message doesn't name it, FACTS.md does (also C3).

## Non-blocking

N4. Test through `QubesAdminAPI`: rejected. The test calls `vm_handler`, the function that owns the
list, with the module's `self.vm` and the neighbours' `Mock(spec=[])`. It needs no event loop and no
policy directory and has 12 lines. An `admin.Events` version would repeat about 20 lines of
`test_270_events`. O and C accept the test as it is.

N5, O6. Head versus tree hash, base: accepted. Head commit c15d3ca2, tree 6b71803c. No rebase.

N6. "204 audited repositories": accepted. FACTS.md rests on the documentation and on the handlers in
`qubes/ext/`; the count stays out of public text.

N7. Scope and kind: accepted. FACTS.md: `features-request` is the only event that carries an
`untrusted_*` argument; other internal events are not touched; the kind is `bug` (a dom0 service
stops, no data crosses a boundary).

O2. Evidence: accepted, see N1. FACTS.md adds that the change widens Marek's list from events that
collect data to an event that only extensions consume.

O3. #1023 and a byte cap: accepted for FACTS.md. #1023 limits the number of keys, not their size:
1024 values of 3000 bytes still make one field of about 3 MB, so this change is still needed. A byte
cap in the handler would tie qubesd to a client's buffer size.

O4. Shape round and arms as the record: accepted.

O5. The 12 Dec writer: accepted. RESUBMIT-ATTRIB names Claude Opus 5.5 (lane EXP-U5-ver) for the
12 Dec commit. The production line and the test are unchanged; the commit message is new, by
Claude Fable 5.2. SUMMARY.md and FACTS.md say so.

O6. Push steps: accepted in push.md (amend on d6f47cb4, no rebase, judge signs, same tree).

C2. #915: see N1. C3. NotifyTools: see N3. C4. CI and base: see N2, N5. C5. Hand-over for the text:
accepted; FACTS.md leads with the symptom, drops the offer of a client patch and lists the lane
identifiers in the live body's folds.
