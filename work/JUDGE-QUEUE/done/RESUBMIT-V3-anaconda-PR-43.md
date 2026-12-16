# RESUBMIT-V3-anaconda-PR-43: posted

- time: 2026-12-16T06:23:30Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-anaconda-PR-43.json
- PR: https://github.com/QubesOS/qubes-anaconda/pull/43
- body sha256: d960ff9897d23a7e7d9a6a8c083d0b5317a0e8c17bd0ecb7f69ce3cf5a2c4ec9
- new head: 9c648e6efeef4a42a57f07b39134090c623e45fb

pushed signed 9c648e6efeef (tree 0b28108a4026) and set the body and title

Already done:
- rebuilt 1 signed commit(s) locally, head 9c648e6efeef4a42a57f07b39134090c623e45fb, tree 0b28108a4026929e8a37962504ad5c2707c42f8b
- pushed 9c648e6efeef4a42a57f07b39134090c623e45fb to https://github.com/faycalbaklouti/qubes-anaconda.git branch fix/no-auto-oemdrv (lease f5dbb1bfacf5b547d4efb128df2cd86b8d4a982b)
- PATCHed body, title
- logged with log_action.sh: pushed signed 9c648e6efeef (tree 0b28108a4026) and set the body and title

style-check output:

    INFO title: 56 characters before the tag
    INFO words: 229 visible words; QubesOS/qubes-anaconda non-empty merged PRs: median 22, p75 47, p90 98; reference 80 typical, 200 long (information, never a gate)
    INFO S2 heavy_subject: [low] line 1: "A qube with write access to a USB drive, such as a compromised sys-..." -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 1: "is installed" -> name the actor as subject: `qubesd removes the rule`
    INFO W7 unclear_anaphora: [low] line 1: "It" -> repeat the noun: `this check`, `the timer`
    INFO W7 unclear_anaphora: [low] line 1: "This" -> repeat the noun: `this check`, `the timer`
    INFO W3 light_verb: [low] line 1: "gives no indication" -> use the verb the noun names (indication)
    INFO S2 heavy_subject: [low] line 1: "The kickstart's `%pre` script and a file from the unsigned RPM" -> start with a short subject; move the detail after the verb or into its own sentence
    WARN T6 self_reference: [high] line 3: "The patch" -> state what changes: `qubesd now refuses X`
    WARN W11 identifier_density: [high] line 3: "One loads `/ks.cfg` from `LABEL=OEMDRV` when no `inst.ks` is given." -> name the behaviour in words; keep one identifier
    INFO S3 agentless_passive: [low] line 3: "is given" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 3: "is requested" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 2 warnings
