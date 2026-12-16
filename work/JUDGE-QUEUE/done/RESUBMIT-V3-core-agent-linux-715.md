# RESUBMIT-V3-core-agent-linux-715: posted

- time: 2026-12-16T06:24:42Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-agent-linux-715.json
- PR: https://github.com/QubesOS/qubes-core-agent-linux/pull/715
- body sha256: 6e0ca99bc269210606417543a21f8ebc38039233e34bc423a4ef2786958c0b9e
- new head: 28096c8f17def3bb49267e1f79342f30964b319b

pushed signed 28096c8f17de (tree ed0ed97a857e) and set the body

Already done:
- rebuilt 1 signed commit(s) locally, head 28096c8f17def3bb49267e1f79342f30964b319b, tree ed0ed97a857e6f21a25967663a565b6c7331fb69
- pushed 28096c8f17def3bb49267e1f79342f30964b319b to https://github.com/faycalbaklouti/qubes-core-agent-linux.git branch qubes-open-desktop-entry (lease eb8df40478e1cab2900d419b6b7c37721b790e3f)
- PATCHed body
- logged with log_action.sh: pushed signed 28096c8f17de (tree ed0ed97a857e) and set the body

style-check output:

    INFO title: 42 characters before the tag
    WARN lead: the first sentence names code: 'A compromised qube allowed to call `qubes.OpenInVM` on another qube ca'
    INFO words: 223 visible words; QubesOS/qubes-core-agent-linux non-empty merged PRs: median 33, p75 59, p90 85; reference 90 typical, 120 long (information, never a gate)
    INFO S2 heavy_subject: [low] line 1: "A compromised qube allowed to call `qubes.OpenInVM` on another qube" -> start with a short subject; move the detail after the verb or into its own sentence
    WARN W11 identifier_density: [high] line 3: "`qubes-open` exports `DE=generic`, but `xdg-open` checks the sessio..." -> name the behaviour in words; keep one identifier
    WARN W11 identifier_density: [high] line 3: "On Xfce it calls `exo-open`, which runs a local `.desktop` file's `..." -> name the behaviour in words; keep one identifier
    WARN W11 identifier_density: [high] line 5: "`qubes-open` now rejects `application/x-desktop` files before calli..." -> name the behaviour in words; keep one identifier
    INFO S3 agentless_passive: [low] line 7: "are affected" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 4 warnings
