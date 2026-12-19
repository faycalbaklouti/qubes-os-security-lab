# REV-SPLITSSH3-DEMI-20261218-PR-3: posted

- time: 2026-12-18T23:51:51Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/REV-SPLITSSH3-DEMI-20261218-PR-3.json
- PR: https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/3
- body sha256: 6250d7a48378e3d1d2abe479f39ec0cbed69cdcad2d91e0d283bd95a89662f2a
- reply sha256: 294e46fba27a101f757d0e13b23834f48429036167b2324162b5ad7ae98f44db
- new head: c4a83de52d4eab9e77495cd389b8482895f01169
- reply comment: https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/3#issuecomment-7856708463

pushed signed c4a83de52d4e (tree 953d3d79570b) and set the body; posted the reply https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/3#issuecomment-7856708463

Already done:
- rebuilt 2 signed commit(s) locally, head c4a83de52d4eab9e77495cd389b8482895f01169, tree 953d3d79570b72facc1e8a6007bca98e669c38b9
- pushed c4a83de52d4eab9e77495cd389b8482895f01169 to https://github.com/faycalbaklouti/qubes-app-linux-split-ssh.git branch selinux-option-files (lease 612d6d38cf889944e41044269777f9e287b4b9bf)
- PATCHed body
- logged with log_action.sh: pushed signed c4a83de52d4e (tree 953d3d79570b) and set the body
- posted the reply as https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/3#issuecomment-7856708463
- logged with log_action.sh: posted the reply https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/3#issuecomment-7856708463

style-check output:

    INFO title: 39 characters before the tag
    INFO words: 355 visible words; QubesOS/qubes-app-linux-split-ssh non-empty merged PRs: median 19, p75 19, p90 19; reference 70 typical, 100 long (information, never a gate)
    INFO W7 unclear_anaphora: [low] line 1: "It" -> repeat the noun: `this check`, `the timer`
    WARN W12 possessive: [high] line 5: "The service's script is labelled `lib_t`, so systemd runs it as `in..." -> keep one; turn the rest into `of` phrases or compounds
    INFO S3 agentless_passive: [low] line 5: "are skipped" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 7: "are read" -> name the actor as subject: `qubesd removes the rule`
    WARN S6 long_sentence: [high] line 64: "Written with AI assistance: Claude Fable 5.1 wrote the code, the te..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 2 warnings

style-check output (reply):

    INFO words: 247 visible words; replies maintainers approved: median 13 words (information, never a gate)
    WARN W11 identifier_density: [high] line 1: "The agent service, `split-ssh add` and `reload` now share `load-key..." -> name the behaviour in words; keep one identifier
    INFO S3 agentless_passive: [low] line 3: "be read" -> name the actor as subject: `qubesd removes the rule`
    WARN W11 identifier_density: [high] line 3: "The service runs `load-keys` through `runuser` as the vault user, a..." -> name the behaviour in words; keep one identifier
    WARN W11 identifier_density: [high] line 5: "The client can sign with plain and `-t` keys but not `-c`, `-h` or ..." -> name the behaviour in words; keep one identifier
    WARN S6 long_sentence: [high] line 7: "Written with AI assistance (code, tests and this reply by Claude Fa..." -> split after the main clause; one proposition per sentence
    WARN S6 dash_semicolon: [high] line 7: ";" -> end the sentence at the semicolon
    WARN S6 dash_semicolon: [high] line 7: ";" -> end the sentence at the semicolon
    result: 0 failures, 6 warnings
