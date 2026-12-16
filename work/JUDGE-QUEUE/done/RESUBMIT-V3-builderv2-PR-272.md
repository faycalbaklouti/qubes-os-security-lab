# RESUBMIT-V3-builderv2-PR-272: posted

- time: 2026-12-16T09:40:32Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-builderv2-PR-272.json
- PR: https://github.com/QubesOS/qubes-builderv2/pull/272
- body sha256: bac83414fbc7291affbaa2ad340174e4489fd9a78a6b4aa8ca6c88598eb8263f
- new head: 055440caea9f63a37e8f7f651a6fa4b2b5b03975

pushed signed 055440caea9f (tree c5e6555f60a9) and set the body

Already done:
- rebuilt 2 signed commit(s) locally, head 055440caea9f63a37e8f7f651a6fa4b2b5b03975, tree c5e6555f60a97863358151eceb3f7c0728ce946e
- pushed 055440caea9f63a37e8f7f651a6fa4b2b5b03975 to https://github.com/faycalbaklouti/qubes-builderv2.git branch fix/rpmbuildinfo-validate-filenames (lease 5577325734ef9b618207d218a3224f7bf8f7345b)
- PATCHed body
- logged with log_action.sh: pushed signed 055440caea9f (tree c5e6555f60a9) and set the body

style-check output:

    INFO title: 51 characters before the tag
    INFO words: 156 visible words; QubesOS/qubes-builderv2 non-empty merged PRs: median 20, p75 45, p90 65; reference 80 typical, 100 long (information, never a gate)
    WARN W11 identifier_density: [high] line 1: "`update-rpmbuildinfo` hashes every name in `Checksums-Sha256` as `$..." -> name the behaviour in words; keep one identifier
    INFO W7 unclear_anaphora: [low] line 3: "It" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 3: "isn't signed" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 1 warnings
