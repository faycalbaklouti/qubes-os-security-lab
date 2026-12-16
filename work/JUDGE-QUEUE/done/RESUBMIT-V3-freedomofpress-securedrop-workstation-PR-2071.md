# RESUBMIT-V3-freedomofpress-securedrop-workstation-PR-2071: posted

- time: 2026-12-16T09:14:52Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-freedomofpress-securedrop-workstation-PR-2071.json
- PR: https://github.com/freedomofpress/securedrop-workstation/pull/2071
- body sha256: 04e3de1ddc1e12d8db5d265825e306190a28663003972920349f8b07417de9d1
- new head: 653db997764ae54a4c86c7e92ed4f30c917f8cea

pushed signed 653db997764a (tree a5cf1f564d0a) and set the body

Already done:
- rebuilt 2 signed commit(s) locally, head 653db997764ae54a4c86c7e92ed4f30c917f8cea, tree a5cf1f564d0ad6edf29944f74209f4f3981983dc
- pushed 653db997764ae54a4c86c7e92ed4f30c917f8cea to https://github.com/faycalbaklouti/securedrop-workstation.git branch fix/usb-mount-path-with-spaces (lease 73e75e307195e068467e71f466964c908e0cb00d)
- PATCHed body
- logged with log_action.sh: pushed signed 653db997764a (tree a5cf1f564d0a) and set the body

style-check output:

    WARN headings: 2 heading(s) outside folds and code (first: 'Test plan'); a PR body is plain paragraphs
    INFO title: 53 characters before the tag
    INFO words: 294 visible words; the project (no repository data) non-empty merged PRs: median 15, p75 34, p90 66; reference 70 typical, 100 long (information, never a gate)
    INFO S2 heavy_subject: [low] line 1: "Exporting the public key to a USB drive" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S2 heavy_subject: [low] line 1: "The leading quote that `shlex.quote()` adds to paths with spaces" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 1: "was unmounted" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 3: "were printed" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 10: "is written" -> name the actor as subject: `qubesd removes the rule`
    WARN T6 self_reference: [high] line 88: "This change" -> state what changes: `qubesd now refuses X`
    INFO S2 heavy_subject: [low] line 89: "any necessary RPM packaging updates (e.g., added/removed files," -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 89: "are added" -> name the actor as subject: `qubesd removes the rule`
    WARN S6 long_sentence: [high] line 94: "Written with AI assistance: AI agents found the bug, wrote the patc..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 3 warnings
