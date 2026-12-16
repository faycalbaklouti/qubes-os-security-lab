FAIL disclosure: end with one sentence 'Written with AI assistance: <what the AI did and what was checked by hand>.' (the model for each step goes on the proof page)
FAIL disclosure: the last line must be 'Written with AI assistance: <one sentence>.' on QubesOS/qubes-core-agent-windows
FAIL model-name: 'Claude' at line 45: model names go only in the model line and the disclosure
FAIL model-name: 'Opus 5.5' at line 45: model names go only in the model line and the disclosure
FAIL model-name: 'Claude' at line 46: model names go only in the model line and the disclosure
FAIL model-name: 'Opus 5.5' at line 46: model names go only in the model line and the disclosure
FAIL model-name: 'claude' at line 46: model names go only in the model line and the disclosure
FAIL model-name: 'opus-5' at line 46: model names go only in the model line and the disclosure
FAIL model-name: 'Claude' at line 46: model names go only in the model line and the disclosure
FAIL model-name: 'Opus 5.5' at line 46: model names go only in the model line and the disclosure
FAIL model-name: 'GPT 6.3' at line 46: model names go only in the model line and the disclosure
FAIL internal: lab qube name 'e2e-l7-win' at line 7
FAIL internal: lab qube name 'e2e-l7-mgmt' at line 9
FAIL internal: lab qube name 'e2e-l7-win' at line 9
FAIL internal: KSM outside a timing or memory claim: 'No KSM in dom0.'
FAIL title: the title must end with [bug|sec|perf|feat:low|mid|high]
INFO title: 75 characters before the tag
WARN lead: the first sentence names code: 'PR head tested: `c37142d9310e5473ce3d1d963b9fa8be015506cc` (base `02d5'
INFO words: 618 visible words; human bug reports: median 144, p75 225 (information, never a gate)
WARN S6 long_sentence: [high] line 3: "This is the version that follows the maintainer review on the PR: n..." -> split after the main clause; one proposition per sentence
WARN W11 identifier_density: [high] line 3: "This is the version that follows the maintainer review on the PR: n..." -> name the behaviour in words; keep one identifier
WARN S6 dash_semicolon: [high] line 3: ";" -> end the sentence at the semicolon
INFO S3 agentless_passive: [low] line 3: "is opened" -> name the actor as subject: `qubesd removes the rule`
WARN S11 parenthetical: [high] line 9: "Calling qube `e2e-l7-mgmt` (Fedora 44), `qvm-open-in-vm e2e-l7-win ..." -> keep one, move the rest out
WARN S11 parenthetical: [high] line 10: "PR build: `vm-file-editor.exe` built with the EWDK through qubes-bu..." -> keep one, move the rest out
WARN W11 identifier_density: [high] line 10: "PR build: `vm-file-editor.exe` built with the EWDK through qubes-bu..." -> name the behaviour in words; keep one identifier
WARN S6 dash_semicolon: [high] line 10: ";" -> end the sentence at the semicolon
WARN S11 parenthetical: [high] line 18: "`run-pr21.sh` sends two files from the Fedora qube: `payload.bat` (..." -> keep one, move the rest out
WARN W11 identifier_density: [high] line 18: "`run-pr21.sh` sends two files from the Fedora qube: `payload.bat` (..." -> name the behaviour in words; keep one identifier
INFO S2 heavy_subject: [low] line 18: "types "edited in Windows" into the editor window with real key events," -> start with a short subject; move the detail after the verb or into its own sentence
WARN S11 parenthetical: [high] line 26: "Screenshots (full dom0 screen, PNG): `runs/pr21-before-stock-b/scre..." -> keep one, move the rest out
WARN W11 identifier_density: [high] line 26: "Screenshots (full dom0 screen, PNG): `runs/pr21-before-stock-b/scre..." -> name the behaviour in words; keep one identifier
INFO S3 agentless_passive: [low] line 28: "is closed" -> name the actor as subject: `qubesd removes the rule`
WARN S6 dash_semicolon: [high] line 30: ";" -> end the sentence at the semicolon
WARN W5 intensifier: [high] line 30: "seamless" -> delete it, or state the fact that earns it
INFO S3 agentless_passive: [low] line 33: "was run" -> name the actor as subject: `qubesd removes the rule`
WARN S6 dash_semicolon: [high] line 34: ";" -> end the sentence at the semicolon
INFO S2 heavy_subject: [low] line 34: "a full QWT installer built from this branch" -> start with a short subject; move the detail after the verb or into its own sentence
INFO S3 agentless_passive: [low] line 34: "was replaced" -> name the actor as subject: `qubesd removes the rule`
WARN S6 long_sentence: [high] line 35: "In the stock edit run the editor window title did not contain `note..." -> split after the main clause; one proposition per sentence
INFO S3 agentless_passive: [low] line 35: "was typed" -> name the actor as subject: `qubesd removes the rule`
WARN S6 dash_semicolon: [high] line 35: ";" -> end the sentence at the semicolon
result: 16 failures, 17 warnings
