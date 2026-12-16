# RESUBMIT-V3-builder-archlinux-PR-83: posted

- time: 2026-12-16T04:52:01Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-builder-archlinux-PR-83.json
- PR: https://github.com/QubesOS/qubes-builder-archlinux/pull/83
- body sha256: 60f84294ddcc132d8274db1ab9685cfd8d648c25ca2570d57f6e076936340fd1
- new head: 15378956eba95b37273347f8cc7c83a6d1956f3e

pushed signed 15378956eba9 (tree bccb8e2642bd) and set the body and title

Already done:
- rebuilt 1 signed commit(s) locally, head 15378956eba95b37273347f8cc7c83a6d1956f3e, tree bccb8e2642bdf66e9332abb8ef1d9d88a01dfeeb
- pushed 15378956eba95b37273347f8cc7c83a6d1956f3e to https://github.com/faycalbaklouti/qubes-builder-archlinux.git branch fix/pacman-master-key-ramfs (lease 620536335c04cfd69aab21931c25321031aadbee)
- PATCHed body, title
- logged with log_action.sh: pushed signed 15378956eba9 (tree bccb8e2642bd) and set the body and title

style-check output:

    INFO title: 61 characters before the tag
    INFO words: 351 visible words; QubesOS/qubes-builder-archlinux non-empty merged PRs: median 20, p75 33, p90 49; reference 70 typical, 100 long (information, never a gate)
    INFO S2 heavy_subject: [low] line 1: "An attacker controlling a community Arch Linux template's update mi..." -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S2 heavy_subject: [low] line 1: "Clones and standalone qubes made from such a template" -> start with a short subject; move the detail after the verb or into its own sentence
    WARN W12 possessive: [high] line 3: "This mounts the ramfs on the build host's key directory instead of ..." -> keep one; turn the rest into `of` phrases or compounds
    INFO W7 unclear_anaphora: [low] line 10: "This" -> repeat the noun: `this check`, `the timer`
    result: 0 failures, 1 warnings
