# RESUBMIT-V3-ISSUES-other-2-qubes-mirage-firewall-239: posted

- time: 2026-12-16T07:20:33Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-other-2-qubes-mirage-firewall-239.json
- kind: issue-edit
- target: https://github.com/mirage/qubes-mirage-firewall/issues/239
- result: https://github.com/mirage/qubes-mirage-firewall/issues/239
- title: Mirage firewall skips drop dsthost= rules when the DNS lookup fails [sec:low]
- body sha256: fad87cf4e216038d156b2cb60e80a74c0ff76486a54619577eeb0c5d16eee700

set the body and title of https://github.com/mirage/qubes-mirage-firewall/issues/239

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 67 characters before the tag
    INFO words: 456 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO W7 unclear_anaphora: [low] line 1: "This" -> repeat the noun: `this check`, `the timer`
    WARN W11 identifier_density: [high] line 3: "Behind an OpenBSD-like net qube (`netvm` empty, `--ipv4-gw`), the f..." -> name the behaviour in words; keep one identifier
    INFO S3 agentless_passive: [low] line 3: "are skipped" -> name the actor as subject: `qubesd removes the rule`
    INFO S2 heavy_subject: [low] line 4: "A failed lookup, including a timeout in the normal setup," -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S2 heavy_subject: [low] line 5: "A late reply to the firewall's lookup" -> start with a short subject; move the detail after the verb or into its own sentence
    WARN W12 possessive: [high] line 5: "A late reply to the firewall's lookup can then reach that client, a..." -> keep one; turn the rest into `of` phrases or compounds
    INFO W3 light_verb: [low] line 5: "take the client's own reply" -> use the verb the noun names (reply)
    INFO W7 unclear_anaphora: [low] line 5: "This" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 7: "being skipped" -> name the actor as subject: `qubesd removes the rule`
    WARN W11 identifier_density: [high] line 9: "On affected builds, allow lists (`accept dsthost=<name>`, then `dro..." -> name the behaviour in words; keep one identifier
    INFO S2 heavy_subject: [low] line 18: "Then connect from the client to TCP port 80 on the address" -> start with a short subject; move the detail after the verb or into its own sentence
    result: 0 failures, 3 warnings
