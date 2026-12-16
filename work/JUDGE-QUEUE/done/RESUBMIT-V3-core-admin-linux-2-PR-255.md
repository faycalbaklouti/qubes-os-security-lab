# RESUBMIT-V3-core-admin-linux-2-PR-255: posted

- time: 2026-12-16T08:17:31Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-admin-linux-2-PR-255.json
- PR: https://github.com/QubesOS/qubes-core-admin-linux/pull/255
- body sha256: e09d565fc1dc9f3687c3ea34defa0a729fcb327cb1f147bf37fb665b06fd92a2

set the body

Already done:
- PATCHed body
- logged with log_action.sh: set the body

style-check output:

    INFO title: 48 characters before the tag
    INFO words: 293 visible words; QubesOS/qubes-core-admin-linux non-empty merged PRs: median 19, p75 37, p90 61; reference 70 typical, 100 long (information, never a gate)
    INFO S2 heavy_subject: [low] line 1: "A malicious qube with write access to a second internal disk" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO W7 unclear_anaphora: [low] line 1: "It" -> repeat the noun: `this check`, `the timer`
    WARN W12 possessive: [high] line 1: "Once the user unlocks the real disk, the second disk's system runs ..." -> keep one; turn the rest into `of` phrases or compounds
    INFO S2 heavy_subject: [low] line 7: "the command line names LUKS devices, no-hostonly images" -> start with a short subject; move the detail after the verb or into its own sentence
    result: 0 failures, 1 warnings
