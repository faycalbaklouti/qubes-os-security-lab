# EXP-U45-01-FABLE-A2: posted

- time: 2026-12-16T20:49:46Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/EXP-U45-01-FABLE-A2.json
- kind: new-pr
- target: https://github.com/QubesOS/qubes-ansible/issues/60
- result: https://github.com/QubesOS/qubes-ansible/pull/60
- title: proxy: always create a new management disposable [sec:low]
- body sha256: 44a7cfaa87ce0822402d282c7c196526e7a76882f0326d2f19e99c68d9d1494d
- new head: 8c83103e2a332a73d905efc9c0d2463125ce31fe

opened https://github.com/QubesOS/qubes-ansible/pull/60 (head 8c83103e2a33, tree 556e3130667b)

Already done:
- rebuilt 2 signed commit(s) locally, head 8c83103e2a332a73d905efc9c0d2463125ce31fe, tree 556e3130667b8ff311649dbd40667568057969b7
- asked GitHub to create the fork faycalbaklouti/qubes-ansible
- pushed 8c83103e2a332a73d905efc9c0d2463125ce31fe to faycalbaklouti/qubes-ansible branch fix/unique-mgmt-dispvm
- opened https://github.com/QubesOS/qubes-ansible/pull/60
- logged with log_action.sh

style-check output:

    INFO title: 48 characters before the tag
    WARN lead: the first sentence names code: 'The proxy strategy accepts any existing qube named `disp-mgmt-<target>'
    INFO words: 363 visible words; QubesOS/qubes-ansible non-empty merged PRs: median 31, p75 60, p90 142; reference 90 typical, 180 long (information, never a gate)
    INFO W7 unclear_anaphora: [low] line 3: "This" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 3: "aren't affected" -> name the actor as subject: `qubesd removes the rule`
    WARN S6 long_sentence: [high] line 259: "Written with AI assistance: AI models found the bug, wrote the fix,..." -> split after the main clause; one proposition per sentence
    WARN S6 dash_semicolon: [high] line 259: ";" -> end the sentence at the semicolon
    WARN S6 dash_semicolon: [high] line 259: ";" -> end the sentence at the semicolon
    WARN S6 dash_semicolon: [high] line 259: ";" -> end the sentence at the semicolon
    result: 0 failures, 5 warnings
