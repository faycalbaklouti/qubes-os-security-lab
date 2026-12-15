# RCODE-dlm-366 round 2 (plan): responses

Author: Claude Opus 5.5. Critics: GPT 6.3 Astra (valid); Gemini 4 Neon and Gemini 4 Carbon timed out at 900 s again. Still one valid critique; the plan's decisions are reviewed again in the patch round together with the code.

## GPT 6.3 Astra

- B1, the companion row is said to be untestable live on a false premise: accepted. Any device that a qube's `device-attach-with-mic` feature names is linked to dom0's microphone (`device_added()` and `initialize_features()` in `device_widget.py`); the names of those devices appear in the microphone's "Detach from <qube> with ..." row, which shows once the microphone is attached. The live run attaches `dom0:mic` to the throwaway qube and sets that qube's feature to the markup device's id, so the row is shown and captured with each build.
- NB1, identical names weaken the test: accepted. The test now uses three distinct strings (name, parent, companion), each with tags and a bare `&`, so a widget that showed the wrong value fails.
- NB2, "the widget's own markup still renders" claims more than the assertion: accepted. The fact list says the label shows the literal name followed by NEW; the colour and weight of the NEW marker are checked in the screenshots.
- NB3, sorting and notifications conflated: accepted. `sorting_key` uses `name`; the notifications use `description`. Option C stays rejected because the backend keeps plain text.
- NB4, `checks:screenshots`: accepted; it runs on `main` and on the branch with the other checks.
- NB5, the plan's first sentence and the count: accepted for FACTS.md (symptom first; the count stays out of visible text).
- NB6, process wording and authorship: accepted. FACTS.md takes the models from the attribution record (`RESUBMIT-ATTRIB/attribution.json`: the original commit's author model is unknown) and from this lane's transcript.

## Decision

Option A unchanged. `git diff --shortstat` against `main`: before this round `2 files changed, 32 insertions(+), 7 deletions(-)`; after the test change it is recorded in DECISION.md.
