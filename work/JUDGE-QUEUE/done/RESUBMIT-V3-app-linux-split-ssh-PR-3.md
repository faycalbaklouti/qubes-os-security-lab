# RESUBMIT-V3-app-linux-split-ssh-PR-3: posted

- time: 2026-12-16T18:05:09Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-app-linux-split-ssh-PR-3.json
- PR: https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/3
- body sha256: f4cfb6f53867a8fbfee48cb0a394e972f0643180281528c3fe20d1054434dba2
- reply sha256: a3c9ed7dafb8220e9ece3e48154551814bfbb858636cc84a3921e2f2c4e59ca9
- new head: 612d6d38cf889944e41044269777f9e287b4b9bf
- reply comment: https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/3#issuecomment-7780729994

pushed signed 612d6d38cf88 (tree e519a7d4912e) and set the body and title; posted the reply https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/3#issuecomment-7780729994

Already done:
- rebuilt 2 signed commit(s) locally, head 612d6d38cf889944e41044269777f9e287b4b9bf, tree e519a7d4912ea96868ddf7c09f0b683fe887975f
- pushed 612d6d38cf889944e41044269777f9e287b4b9bf to https://github.com/faycalbaklouti/qubes-app-linux-split-ssh.git branch selinux-option-files (lease b17a6d9a2db27edecdd5b4801ae63ccee47fce07)
- PATCHed body, title
- logged with log_action.sh: pushed signed 612d6d38cf88 (tree e519a7d4912e) and set the body and title
- posted the reply as https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/3#issuecomment-7780729994
- logged with log_action.sh: posted the reply https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/3#issuecomment-7780729994

style-check output:

    INFO title: 39 characters before the tag
    INFO words: 332 visible words; QubesOS/qubes-app-linux-split-ssh non-empty merged PRs: median 19, p75 19, p90 19; reference 70 typical, 100 long (information, never a gate)
    INFO S2 heavy_subject: [low] line 1: "An attacker controlling a client qube with qrexec access to the vau..." -> start with a short subject; move the detail after the verb or into its own sentence
    INFO W7 unclear_anaphora: [low] line 1: "This" -> repeat the noun: `this check`, `the timer`
    INFO S2 heavy_subject: [low] line 5: "An unreadable file or a dangling link prints the file and the reaso..." -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 5: "is loaded" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 5: "is fixed" -> name the actor as subject: `qubesd removes the rule`
    WARN S6 long_sentence: [high] line 55: "Written with AI assistance: Claude Opus 5.5 wrote the patch and the..." -> split after the main clause; one proposition per sentence
    INFO S3 agentless_passive: [low] line 55: "was not recorded" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 1 warnings

style-check output (reply):

    INFO words: 160 visible words; replies maintainers approved: median 13 words (information, never a gate)
    INFO S3 agentless_passive: [low] line 1: "is fixed" -> name the actor as subject: `qubesd removes the rule`
    INFO W3 light_verb: [low] line 3: "make either change" -> use the verb the noun names (change)
    result: 0 failures, 0 warnings
