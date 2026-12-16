# RESUBMIT-V3-core-agent-linux-704: posted

- time: 2026-12-16T09:46:58Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-agent-linux-704.json
- PR: https://github.com/QubesOS/qubes-core-agent-linux/pull/704
- body sha256: 273aa37003b3417394acbc930068620332bd53f109a554cf28363c124d1716d8
- new head: bb68edc878d2fda9ab379ff92d969768d0e4d998

pushed signed bb68edc878d2 (tree 3e2c1a389d96) and set the body

Already done:
- rebuilt 3 signed commit(s) locally, head bb68edc878d2fda9ab379ff92d969768d0e4d998, tree 3e2c1a389d96caff1d85c3e9a883ef02bf49e08b
- pushed bb68edc878d2fda9ab379ff92d969768d0e4d998 to https://github.com/faycalbaklouti/qubes-core-agent-linux.git branch fix/firewall-conntrack-tightening (lease 4278ce10f8385b15ed429fef86cfb6e65000a47e)
- PATCHed body
- logged with log_action.sh: pushed signed bb68edc878d2 (tree 3e2c1a389d96) and set the body

style-check output:

    INFO title: 58 characters before the tag
    INFO words: 216 visible words; QubesOS/qubes-core-agent-linux non-empty merged PRs: median 33, p75 59, p90 85; reference 90 typical, 120 long (information, never a gate)
    WARN S6 long_sentence: [high] line 1: "When a user tightens firewall rules, a compromised qube that contro..." -> split after the main clause; one proposition per sentence
    INFO S2 heavy_subject: [low] line 1: "a compromised qube that controls its own traffic can keep using con..." -> start with a short subject; move the detail after the verb or into its own sentence
    INFO W7 unclear_anaphora: [low] line 3: "It" -> repeat the noun: `this check`, `the timer`
    INFO S2 heavy_subject: [low] line 5: "Check portless entries as nft does: port and DNS rules never match ..." -> start with a short subject; move the detail after the verb or into its own sentence
    WARN S6 long_sentence: [high] line 5: "Check portless entries as nft does: port and DNS rules never match ..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 2 warnings
