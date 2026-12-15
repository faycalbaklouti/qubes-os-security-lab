# RESUBMIT-ISSUES-qi-6-11397, round 1 (plan): responses

Written by anthropic/claude-opus-5-5, 15 Dec 2026. Valid critiques: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon.

## openai/gpt-6.3-astra

- B1, "no package installs it": accepted. Now "But `qubes-pdf-converter` doesn't depend on `qpdf`, and the default template doesn't have it."
- NB "Proposed fix:" pointer, drop "is your call": accepted.
- NB workaround names the right template, "opens only with the same password": <redacted> "install `qpdf` in the template of the qube where you run the command ... the result needs a password and opens with `secret`" (P3 of the proof).
- NB packaging inventory: accepted in part. One sentence stays ("None of the RPM spec, `debian/control` and the PKGBUILD on main (7ea66b6) lists `qpdf`."), because it is the cause a packager acts on; the Debian versions, P3 and P4 stay on the proof page.
- NB lead sentence: accepted ("fails in a qube based on the default Fedora template").
- NB steps with the input password: <redacted> (two numbered steps, `locked.pdf` with `secret`).
- NB title, template, disclosure: accepted.

## ai-gateway/gemini/gemini-4-neon

- B1, unverified claims (current repository, #10610, 2.1.26, unit tests): accepted; all removed. The release line is "R4.3 (qubes-pdf-converter 2.2.1)".
- B2, terminology and lead: accepted (see GPT NB); the option stays in the steps.
- B3, trailer: accepted.
- NB PR #68 pointer wording: accepted ("Proposed fix:").
- NB D2 rationale: accepted; the question is dropped because a bug report states the bug and the workaround, and discussing `Requires:` vs `Recommends:` would review another contributor's PR.
- NB steps, Expected, Actual tense: accepted ("the original stays in place").
- NB one workaround sentence: accepted.
- NB fold summary: accepted ("The shipped 2.2.1 package without qpdf: the password-protected PDF, then a PDF without a password").
- NB trade-offs listed: accepted here: one observed-failure fold in the issue, P3/P4 on the proof page (CONSTRAINTS, ISSUES.md rule 8).

## ai-gateway/gemini/gemini-4-carbon

- B1, false cause and semicolon: accepted (see GPT B1); no semicolons.
- B2, trailer and review attribution: accepted; review names this council's critics.
- B3, unlinked claims and Debian scope: accepted; the Debian sentence is gone, the unit-test and 2.1.26 claims are gone.
- NB release line: accepted.
- NB lead precision: accepted.
- NB numbered steps: accepted.
- NB plain-PDF baseline out of Actual: accepted; it is in the fold.
- NB Additional information: accepted.
- NB fold summary: accepted.

Decision: D1a ("Proposed fix:"), D2a, D3, D4, D5a as revised.
