# RESUBMIT-V3-gui-daemon-3-PR-199: posted

- time: 2026-12-16T09:15:44Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-gui-daemon-3-PR-199.json
- PR: https://github.com/QubesOS/qubes-gui-daemon/pull/199
- body sha256: 28f5815a1f6c26eda0d2472aab1a588c6dde2a6417aa17c56f4f242ae868a7f5
- new head: a290e0c36aced37d7576707627ca917160b7b930

pushed signed a290e0c36ace (tree 245befb58f4f) and set the body and title

Already done:
- rebuilt 1 signed commit(s) locally, head a290e0c36aced37d7576707627ca917160b7b930, tree 245befb58f4fb415eacfd8cf6a711fba9ff1785a
- pushed a290e0c36aced37d7576707627ca917160b7b930 to https://github.com/faycalbaklouti/qubes-gui-daemon.git branch fix/shmoverride-optional-privcmd-9717 (lease 5d74d55e743fe842b1b93adeb00b59825e56675d)
- PATCHed body, title
- logged with log_action.sh: pushed signed a290e0c36ace (tree 245befb58f4f) and set the body and title

style-check output:

    INFO title: 52 characters before the tag
    WARN lead: the first sentence names code: 'An X server that can't open `/dev/xen/privcmd` shows no qube windows.'
    INFO words: 155 visible words; QubesOS/qubes-gui-daemon non-empty merged PRs: median 24, p75 49, p90 98; reference 90 typical, 130 long (information, never a gate)
    INFO S2 heavy_subject: [low] line 1: "An X server that can't open `" -> start with a short subject; move the detail after the verb or into its own sentence
    WARN W11 identifier_density: [high] line 1: "`shmoverride.so` turns itself off when `xc_interface_open()` fails ..." -> name the behaviour in words; keep one identifier
    WARN W11 identifier_density: [high] line 7: "Without a handle, `mmap_mfns()` returns `MAP_FAILED` with EINVAL in..." -> name the behaviour in words; keep one identifier
    result: 0 failures, 3 warnings
