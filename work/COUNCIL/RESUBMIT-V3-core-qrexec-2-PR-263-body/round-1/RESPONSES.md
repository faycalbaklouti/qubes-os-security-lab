# Prose round 1 answers, RESUBMIT-V3-core-qrexec-2-PR-263-body

Author of the text: Claude Fable 5.1 (prose_writer.py, clean context). Critic: GPT 6.3 Astra (cut and reader). Result: clean.

- Cut text taken as the body, with one restoration. The cut replaced "I showed it with the stock `ask` rule for file copies: the file landed in the RemoteVM the caller named, while dom0 logged the one the user picked." by a sentence without "I showed it". That clause is the "what was shown" part of the security grounds, which a `sec` item must keep (description skill D4.1; style-check failed on it with "missing: what was shown"). The writer's sentence is restored as it was; nothing else differs from `cut-body-r1.md`.
- The reader's answer 6 quoted two sentences. The disclosure sentence always stays. "The same happened with `allow target=`, by name and by UUID." stays too: it is the shown part of the `target=` half of the security grounds.
- Style-check on the final body: 0 failures, 3 warnings, each in a sentence of the writer or the cut critic, kept as the round left it: W12 (two possessives in "The caller's choice overrode the user's selection ..."; both name people and read plainly), S6 (the semicolon in "RemoteVMs are opt-in and set up by hand; a default install has none."), W12 ("the resolved target's name" next to "the caller's target" in the cause sentence).
