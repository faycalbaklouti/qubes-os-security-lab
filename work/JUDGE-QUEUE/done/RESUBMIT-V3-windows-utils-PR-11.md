# RESUBMIT-V3-windows-utils-PR-11: posted

- time: 2026-12-16T07:30:12Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-windows-utils-PR-11.json
- PR: https://github.com/QubesOS/qubes-windows-utils/pull/11
- body sha256: 08c192521af7f8371c4b23bd9c8ec04b37fde3c14697aa2a81d7b8fd7616fff6
- new head: e67fd496636c205c0a6494afc1e4fa0737917f1e

pushed signed e67fd496636c (tree be4cfa3e9de9) and set the body

Already done:
- rebuilt 1 signed commit(s) locally, head e67fd496636c205c0a6494afc1e4fa0737917f1e, tree be4cfa3e9de9c152a488d4cac3e42769c505ed0a
- pushed e67fd496636c205c0a6494afc1e4fa0737917f1e to https://github.com/faycalbaklouti/qubes-windows-utils.git branch fix/pipe-server-client-token (lease 69793a08ec158e7c373b49ba8b100b642ecc6b97)
- PATCHed body
- logged with log_action.sh: pushed signed e67fd496636c (tree be4cfa3e9de9) and set the body

style-check output:

    INFO title: 48 characters before the tag
    WARN lead: the first sentence names code: 'Any local account can connect to pipes such as qrexec-agent's `qrexec_'
    INFO words: 198 visible words; QubesOS/qubes-windows-utils non-empty merged PRs: median 4, p75 18, p90 29; reference 70 typical, 100 long (information, never a gate)
    INFO S3 agentless_passive: [low] line 3: "was captured" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 5: "be reused" -> name the actor as subject: `qubesd removes the rule`
    WARN T6 self_reference: [high] line 7: "This PR" -> state what changes: `qubesd now refuses X`
    WARN S6 long_sentence: [high] line 35: "Written with AI assistance: AI models found the problem, wrote the ..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 3 warnings
