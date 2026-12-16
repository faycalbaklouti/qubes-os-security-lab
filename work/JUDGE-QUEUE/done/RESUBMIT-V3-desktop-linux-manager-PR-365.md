# RESUBMIT-V3-desktop-linux-manager-PR-365: posted

- time: 2026-12-16T11:03:33Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-desktop-linux-manager-PR-365.json
- PR: https://github.com/QubesOS/qubes-desktop-linux-manager/pull/365
- body sha256: 6d793d56249e471700c31f4ab540af7a7c921219b8554d6e40acc75d1c0adb69
- new head: 8f33cf982739e2a4fc739a24b8bfd6e8482add12

pushed signed 8f33cf982739 (tree c99c7c8faf1c) and set the body and title

Already done:
- rebuilt 2 signed commit(s) locally, head 8f33cf982739e2a4fc739a24b8bfd6e8482add12, tree c99c7c8faf1c623a332c8de0ae0a842b478da6ec
- pushed 8f33cf982739e2a4fc739a24b8bfd6e8482add12 to https://github.com/faycalbaklouti/qubes-desktop-linux-manager.git branch fix/gtk-utils-clipboard-metadata (lease ce1a405d0f540e26cdafb3f8858e6a20c418fc82)
- PATCHed body, title
- logged with log_action.sh: pushed signed 8f33cf982739 (tree c99c7c8faf1c) and set the body and title

style-check output:

    INFO title: 56 characters before the tag
    WARN lead: the first sentence names code: 'With `main`'s image clipboard, copying text from Global Config or the '
    INFO words: 163 visible words; QubesOS/qubes-desktop-linux-manager non-empty merged PRs: median 16, p75 32, p90 52; reference 70 typical, 100 long (information, never a gate)
    WARN T1 framing_opener: [high] line 1: "With `main`'s image clipboard," -> lead with the main clause (what breaks or what changes), then the condition
    WARN W12 possessive: [high] line 1: "`main`'s" -> use a compound or `of`: `qubesd's handler` -> `the handler in qubesd`
    INFO S2 heavy_subject: [low] line 1: "copying text from Global Config or the updater after a qube copied" -> start with a short subject; move the detail after the verb or into its own sentence
    WARN S6 long_sentence: [high] line 40: "Written with AI assistance: AI models found the bug, wrote the patc..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 4 warnings
