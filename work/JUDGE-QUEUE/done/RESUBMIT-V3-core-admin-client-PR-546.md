# RESUBMIT-V3-core-admin-client-PR-546: posted

- time: 2026-12-16T08:17:19Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-admin-client-PR-546.json
- PR: https://github.com/QubesOS/qubes-core-admin-client/pull/546
- body sha256: 1a15f4e799d41ea867e5f7a6a6c4dd8678b9d76f77e3c8b431a322cf20271810
- new head: 834de1983818ae3ba6ba14678a0e9c8d43f586e6

pushed signed 834de1983818 (tree d3341bcf38f8) and set the body and title

Already done:
- rebuilt 2 signed commit(s) locally, head 834de1983818ae3ba6ba14678a0e9c8d43f586e6, tree d3341bcf38f82820eb67777a83865f92e9948d75
- pushed 834de1983818ae3ba6ba14678a0e9c8d43f586e6 to https://github.com/faycalbaklouti/qubes-core-admin-client.git branch qvm-template-regular-files (lease 1657a8a416281ac38c38d1b0cb4538c6babc99b5)
- PATCHed body, title
- logged with log_action.sh: pushed signed 834de1983818 (tree d3341bcf38f8) and set the body and title

style-check output:

    INFO title: 54 characters before the tag
    WARN lead: the first sentence names code: 'A malicious template package installed with `qvm-template install` con'
    INFO words: 216 visible words; QubesOS/qubes-core-admin-client non-empty merged PRs: median 23, p75 45, p90 88; reference 80 typical, 130 long (information, never a gate)
    WARN S6 long_sentence: [high] line 1: "On Qubes OS 4.3.2, I showed that symlinks let one package truncate ..." -> split after the main clause; one proposition per sentence
    WARN W12 possessive: [high] line 1: "On Qubes OS 4.3.2, I showed that symlinks let one package truncate ..." -> keep one; turn the rest into `of` phrases or compounds
    INFO S2 heavy_subject: [low] line 5: "The latest packages for all 18 R4.3 templates in `templates-itl` and `" -> start with a short subject; move the detail after the verb or into its own sentence
    result: 0 failures, 3 warnings
