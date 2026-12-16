# RESUBMIT-V3-core-admin-PR-1036: posted

- time: 2026-12-16T08:16:29Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-admin-PR-1036.json
- PR: https://github.com/QubesOS/qubes-core-admin/pull/1036
- body sha256: 4dcf1910000f0b3ff11adf4e47b0b2904bb6a811f807173dda9f6ae0155692c5
- new head: 98edf0cbaffec23e7db6488cd6895ec86d9ced03

pushed signed 98edf0cbaffe (tree 4207ceb7078d) and set the body and title

Already done:
- rebuilt 3 signed commit(s) locally, head 98edf0cbaffec23e7db6488cd6895ec86d9ced03, tree 4207ceb7078d32d28ce309b858093929ac2214e8
- pushed 98edf0cbaffec23e7db6488cd6895ec86d9ced03 to https://github.com/faycalbaklouti/qubes-core-admin.git branch fix/firewall-expire-on-resume (lease d3b9831115ef7250acb06b605d02b08b7bd5ad29)
- PATCHed body, title
- logged with log_action.sh: pushed signed 98edf0cbaffe (tree 4207ceb7078d) and set the body and title

style-check output:

    INFO title: 37 characters before the tag
    INFO words: 306 visible words; QubesOS/qubes-core-admin non-empty merged PRs: median 37, p75 59, p90 116; reference 90 typical, 180 long (information, never a gate)
    WARN W12 possessive: [high] line 1: "Untrusted software controlling only its qube's traffic can bypass t..." -> keep one; turn the rest into `of` phrases or compounds
    WARN S6 dash_semicolon: [high] line 1: ";" -> end the sentence at the semicolon
    WARN S6 long_sentence: [high] line 1: "On Qubes OS 4.3.2 with the signed `qubes-core-dom0` 4.3.53-1 I show..." -> split after the main clause; one proposition per sentence
    WARN W12 possessive: [high] line 1: "On Qubes OS 4.3.2 with the signed `qubes-core-dom0` 4.3.53-1 I show..." -> keep one; turn the rest into `of` phrases or compounds
    WARN T6 self_reference: [high] line 5: "This change" -> state what changes: `qubesd now refuses X`
    result: 0 failures, 5 warnings
