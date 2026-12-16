# RESUBMIT-V3-core-agent-linux-2-PR-707: posted

- time: 2026-12-16T09:45:36Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-agent-linux-2-PR-707.json
- PR: https://github.com/QubesOS/qubes-core-agent-linux/pull/707
- body sha256: e299f4015d8c74fb02ed96971169df0e2e142c55216934bf88deafa848d2893c
- new head: 72e69b71d1a484ae2526f07540b1c25b4e0a4060

pushed signed 72e69b71d1a4 (tree 39816272757d) and set the body

Already done:
- rebuilt 2 signed commit(s) locally, head 72e69b71d1a484ae2526f07540b1c25b4e0a4060, tree 39816272757dabd302bc1fe5376970992f11b2a4
- pushed 72e69b71d1a484ae2526f07540b1c25b4e0a4060 to https://github.com/faycalbaklouti/qubes-core-agent-linux.git branch printer-applet-only-with-cups (lease 584cd3007b7d059bd4f973b4b7eed0bd27e5a354)
- PATCHed body
- logged with log_action.sh: pushed signed 72e69b71d1a4 (tree 39816272757d) and set the body

style-check output:

    INFO title: 60 characters before the tag
    INFO words: 124 visible words; QubesOS/qubes-core-agent-linux non-empty merged PRs: median 33, p75 59, p90 85; reference 90 typical, 120 long (information, never a gate)
    WARN T1 framing_opener: [high] line 1: "In Debian qubes," -> lead with the main clause (what breaks or what changes), then the condition
    INFO S3 agentless_passive: [low] line 1: "is disabled" -> name the actor as subject: `qubesd removes the rule`
    WARN S6 long_sentence: [high] line 48: "Written with AI assistance: AI models found the problem, wrote the ..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 2 warnings
