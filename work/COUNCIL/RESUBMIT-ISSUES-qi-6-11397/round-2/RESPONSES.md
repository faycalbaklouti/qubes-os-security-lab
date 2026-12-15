# RESUBMIT-ISSUES-qi-6-11397, round 2 (prose): responses

Written by anthropic/claude-opus-5-5, 15 Dec 2026. RESULT: clean (GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, 0 blocking points). The non-blocking points below improve accuracy, so the text changed and round 3 checks the changed text.

## openai/gpt-6.3-astra

- NB "runs `qpdf`" implies it starts: accepted ("then `qvm-convert-pdf` tries to run `qpdf` in the qube").
- NB name the tested template: accepted (step 1: "Start a qube based on `fedora-44-xfce`."; split into two sentences so no sentence has more than two code spans).
- NB long negated subject: accepted in part. The sentence stays because it is the cause a packager acts on and the other contributor's PR may still change; it now reads "On main (7ea66b6), the RPM spec, `debian/control` and the PKGBUILD don't list `qpdf`."
- NB workaround sentence: accepted ("With `qpdf` installed, the same command succeeds. The converted PDF requires a password and opens with `secret`.").
- NB log label: accepted ("Log of this run (section P1): ..."), since runP-pdf.log also has a P3 section that an unrelated qubesd restart cut off.
- NB passives in Expected and Actual: kept, as the critic suggested.
- NB symptom first, title, headings: kept.
- NB neutral PR pointer and one fold: kept.
- NB disclosure: kept.

## ai-gateway/gemini/gemini-4-neon

- NB heavy subject in the packaging sentence: accepted (see GPT NB above).
- NB step 2 bare command: accepted ("Run `qvm-convert-pdf --password secret locked.pdf`.").
- NB "The shipped 2.2.1 then converts": accepted (see GPT NB above).
- NB "the client" without referent: accepted (`qvm-convert-pdf` named).

## ai-gateway/gemini/gemini-4-carbon

- NB release, title, headings: kept.
- NB lead: kept.
- NB step parallelism: accepted (both steps are imperatives).
- NB packaging sentence: accepted (see GPT NB).
- NB workaround narration: accepted (see GPT NB).
- NB fold summary and the `[...]` line: kept. The marker says which two lines are left out (the hashes of the test files, whose paths carry an internal tag), which an excerpt needs.
