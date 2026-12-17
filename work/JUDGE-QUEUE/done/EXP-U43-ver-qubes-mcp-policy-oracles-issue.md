# EXP-U43-ver-qubes-mcp-policy-oracles-issue: posted

- time: 2026-12-17T03:16:00Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/EXP-U43-ver-qubes-mcp-policy-oracles-issue.json
- kind: new-issue
- target: https://github.com/alex-schose/qubes-mcp/issues/4
- result: https://github.com/alex-schose/qubes-mcp/issues/4
- title: The hub and AI qubes can test whether a guessed qube name exists [sec:low]
- body sha256: 799a0f76ead27af688e073ca210a3ea990ba55f85ecd5e68cb2711a7fb24ccb3

opened https://github.com/alex-schose/qubes-mcp/issues/4

Already done:
- opened https://github.com/alex-schose/qubes-mcp/issues/4
- logged with log_action.sh

style-check output:

    INFO title: 64 characters before the tag
    INFO words: 940 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO W7 unclear_anaphora: [low] line 1: "It" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 1: "isn't stopped" -> name the actor as subject: `qubesd removes the rule`
    INFO W7 unclear_anaphora: [low] line 1: "It" -> repeat the noun: `this check`, `the timer`
    INFO W7 unclear_anaphora: [low] line 1: "It" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 26: "is refused" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 28: "be refused" -> name the actor as subject: `qubesd removes the rule`
    INFO S2 heavy_subject: [low] line 28: "The other two object to the deny for `@tag:anon-vm`:" -> start with a short subject; move the detail after the verb or into its own sentence
    WARN S6 long_sentence: [high] line 109: "Models used: finding by Gemini 4 Neon and Claude Fable 5.2, verific..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 1 warnings
