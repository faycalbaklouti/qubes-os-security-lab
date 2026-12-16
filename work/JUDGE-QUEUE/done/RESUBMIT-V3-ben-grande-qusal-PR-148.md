# RESUBMIT-V3-ben-grande-qusal-PR-148: posted

- time: 2026-12-16T12:28:07Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ben-grande-qusal-PR-148.json
- PR: https://github.com/ben-grande/qusal/pull/148
- body sha256: 8e1f0ed699d06732920d932a1051ad20d87f032336101bb309a926481f6faa5f
- new head: 950c5a6156ee398e36e395b97187cc70dfaf2a42

pushed signed 950c5a6156ee (tree effefb8824fd) and set the body

Already done:
- rebuilt 3 signed commit(s) locally, head 950c5a6156ee398e36e395b97187cc70dfaf2a42, tree effefb8824fdecc07512eacb74ab3761871b7edf
- pushed 950c5a6156ee398e36e395b97187cc70dfaf2a42 to https://github.com/faycalbaklouti/qusal.git branch fix/wireguard-endpoint-ssh-agent-audiovm (lease 5d329b7a163b64f1c02011f53eee2f5e10adc0e8)
- PATCHed body
- logged with log_action.sh: pushed signed 950c5a6156ee (tree effefb8824fd) and set the body

style-check output:

    WARN headings: 2 heading(s) outside folds and code (first: 'What does this PR aims to accomplish'); a PR body is plain paragraphs
    INFO title: 60 characters before the tag
    INFO words: 437 visible words; the project (no repository data) non-empty merged PRs: median 15, p75 34, p90 66; reference 70 typical, 100 long (information, never a gate)
    WARN W11 identifier_density: [high] line 5: "`Endpoint=198.51.100.7:51820` (no spaces) is reported as not found,..." -> name the behaviour in words; keep one identifier
    INFO S3 agentless_passive: [low] line 5: "is reported" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 16: "is paused" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 16: "is touched" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 17: "is set" -> name the actor as subject: `qubesd removes the rule`
    WARN W11 identifier_density: [high] line 18: "The sys-audio and sys-usb policies allow `property-pre-set`, `prope..." -> name the behaviour in words; keep one identifier
    WARN W11 identifier_density: [high] line 18: "core-admin moves the `audiovm-<name>` tag before filtering `propert..." -> name the behaviour in words; keep one identifier
    WARN W11 identifier_density: [high] line 22: "The network hook that `qvm-wireguard` runs doesn't flush `custom-fo..." -> name the behaviour in words; keep one identifier
    INFO S3 agentless_passive: [low] line 22: "was added" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 23: "was paused" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 24: "is dropped" -> name the actor as subject: `qubesd removes the rule`
    WARN S6 long_sentence: [high] line 36: "Written with AI assistance: AI models found these bugs, wrote the p..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 6 warnings
