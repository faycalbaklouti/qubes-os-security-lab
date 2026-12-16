# RESUBMIT-V3-core-agent-linux-2-PR-710: posted

- time: 2026-12-16T09:46:03Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-agent-linux-2-PR-710.json
- PR: https://github.com/QubesOS/qubes-core-agent-linux/pull/710
- body sha256: c5da7e2fed90a70a87830cdf6b2892574e6d27e287652b34b803b7dedb691a83
- new head: b6348647bec1fa83e49c29989d17bd465671087f

pushed signed b6348647bec1 (tree a0eb07b6e88f) and set the body

Already done:
- rebuilt 2 signed commit(s) locally, head b6348647bec1fa83e49c29989d17bd465671087f, tree a0eb07b6e88ffcc57c2c65f4ddf2a9837129908c
- pushed b6348647bec1fa83e49c29989d17bd465671087f to https://github.com/faycalbaklouti/qubes-core-agent-linux.git branch fix/qubes-iptables-ipv6-disabled-check (lease a70960a736e6075a7d68b403f7b5475069bf4708)
- PATCHed body
- logged with log_action.sh: pushed signed b6348647bec1 (tree a0eb07b6e88f) and set the body

style-check output:

    INFO title: 54 characters before the tag
    INFO words: 212 visible words; QubesOS/qubes-core-agent-linux non-empty merged PRs: median 33, p75 59, p90 85; reference 90 typical, 120 long (information, never a gate)
    INFO W7 unclear_anaphora: [low] line 1: "It" -> repeat the noun: `this check`, `the timer`
    WARN T6 self_reference: [high] line 3: "This PR" -> state what changes: `qubesd now refuses X`
    WARN S6 long_sentence: [high] line 44: "Written with AI assistance: AI models found the bug in an automated..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 2 warnings
