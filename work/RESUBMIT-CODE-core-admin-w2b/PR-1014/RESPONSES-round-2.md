# Responses, council RCW2B-1014 round 2 (patch, commit 3283b049)

Written by Claude Fable 5.2 on 2026-12-14T16:14:55Z. Result of the round: blocking, 3 valid critiques, 4 blocking points, all
about the commit message. The answer is commit c1edd258 (tree 08d674f1): the same code and tests, two reworded
comments, a new message. `git diff --shortstat` against `main`: +47 -1 before the round, +47 -1 after.

## openai/gpt-6.3-astra

- BLOCKING, `@tag:guivm-*` reads as policy syntax and the tests show a tag, not a policy decision:
  **accepted.** The body now says "A qrexec policy rule for that tag can then match the disposable."
- NON-BLOCKING, open with the symptom: **accepted.** First paragraph: a disposable keeps the tag of the system
  default guivm or audiovm when its disposable template is set to another one or to none.
- NON-BLOCKING, the sequence sentence: **accepted.** "The GUI and audio extensions set these tags on
  domain-init. DispVM.__init__() copies the template's properties afterwards with clone_properties(), which
  fires no property-set event."
- NON-BLOCKING, keep the handlers, the filter entry, the direct helper call and both tests: nothing to change.
- NON-BLOCKING, keep the template-tag copy in `DispVM.__init__` separate and don't claim that every
  disposable's tags match its properties: **accepted.** The message claims only the default's tag; the other
  case is a tracker note and one sentence in FACTS.md for the text.
- NON-BLOCKING, say that the live run tested 2e89e6fd until the new commit has its own: **accepted.** The live
  run is repeated on the final tree; FACTS.md names the commit each run tested.

## anthropic/claude-opus-5-5

- BLOCKING, the body is ambiguous and puts the point last: **accepted**, rewritten as above. "that is still the
  system default" is gone.
- NON-BLOCKING, whole-module runs and CI's lint jobs: **accepted.** CI's four commands run on `main` and on
  the final commit (logs/full, logs/lint); results in the lane notes.
- NON-BLOCKING, the handler comments use a conditional: **accepted in my own words.** "clone_properties() fires
  no property-set:guivm, so the tag set on domain-init still names the default guivm" (same for audiovm).
- NON-BLOCKING, one PR-text sentence about the explicit-guivm case: **accepted** for FACTS.md.
- NON-BLOCKING, write the PR text again, say whether 4.3 is affected: **accepted** for FACTS.md.
- NON-BLOCKING, the commit is unsigned: the judge signs it; the tree must stay 08d674f1 or what the shape round
  records.

## ai-gateway/gemini/gemini-4-neon

- BLOCKING, sentence 2 of the body (garden path, ambiguous "that", three propositions): **accepted**,
  rewritten.
- BLOCKING, sentence 3 (38 words, "it" far from its noun, "the one"): **accepted**, rewritten as two short
  sentences.
- NON-BLOCKING, check that `guivm` or `audiovm` is in `proplist` before syncing: **rejected.** The handlers
  set the tag from the qube's current value, which is right whether or not the property was in the list, and
  for guivm it changes nothing when the tag is already right. For audiovm the unchanged tag is removed and added
  again while the qube is constructed. A condition on the list would be a second place that decides whether the
  tag needs syncing (code skill C3.7), for a case with no wrong result (GPT 6.3 Astra says the same).
- NON-BLOCKING, a mock test for the `"clone-properties"` entry in the audio event filter: **rejected.** It
  would only reach a guard (code skill C4.3), like the untested `"domain-init"` and `"domain-load"` entries
  beside it; the critic marks it optional.
