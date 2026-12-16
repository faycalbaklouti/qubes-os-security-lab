# Responses, council RESUBMIT-V3-arkenoi-qubes-win-idd-driver-PR-11-title, round 1 (plan)

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra. Scope of this council: the PR title only (the pre-judge's hold asks for a Claude-written title; it found the code, the councils and the body clean).

- BLOCKING 1 (option C overstates the screenshot fix): fixed. "stop screenshots of dom0 windows" is wrong: commit 2 changes window selection only, and `local.WinFullScreen` still returns the whole screen (body, last visible paragraph). The title now says "stop matching windows by title", as the critic proposes.
- BLOCKING 2 (the introduction repeats the test run): rejected, out of scope for this title council. For a `sec` item the visible lead must carry "one short factual clause of what was shown" (qubes-description-quality D2.1 item 2, D4.1), and the body's prose council (COUNCIL/RESUBMIT-V3-arkenoi-qubes-win-idd-driver-PR-11-body, round 1, clean) and the pre-judge both kept it. Rewriting the body would reopen a text the hold did not question.
- BLOCKING 3 (one "Decisive lines" fold without commands and offline test output): rejected. The 15 Dec standard sets the testing fold to three to five sentences and "at most the decisive verbatim lines", with full commands and logs on the proof page, which the fold links. The body's prose round and the pre-judge accepted this layout. Not part of the title.
- NON-BLOCKING (dev qube vs management qube): fixed in the title. The body says "management qube" throughout, so the title uses it too; the commits keep the owner's own "dev qube" (both name `win-idd-mgmt`).
- NON-BLOCKING (A stacks nouns): agreed; the chosen title uses the critic's verb phrase.
- NON-BLOCKING (B's "inside the testbed" blurs created vs tagged qubes): agreed; B not chosen.
- NON-BLOCKING (keep the imperative clauses, `testbed:` prefix and `[sec:low]`): kept.
- NON-BLOCKING (the rest of the plan's placement): kept.

Result: title "testbed: scope the management qube's tag rules and stop matching windows by title [sec:low]" (91 characters). Next: one cut-only prose round on title.txt.
