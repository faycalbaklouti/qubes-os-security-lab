# RESUBMIT-V3-desktop-linux-manager-PR-366-notify: posted

- time: 2026-12-16T22:24:26Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-desktop-linux-manager-PR-366-notify.json
- PR: https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366
- body sha256: 4d9c56f51ff7c485edfd3ac2d29ad9ed339bb6ab268dda7f2bfd0b1dd957c1fa
- new head: 950cf747f16a60cb62d9a1fb75b07a8e57b82c76

pushed signed 950cf747f16a (tree 69378b22b267) and set the body

Already done:
- rebuilt 4 signed commit(s) locally, head 950cf747f16a60cb62d9a1fb75b07a8e57b82c76, tree 69378b22b2677a3d8e212208f8fa2f89110cbd95
- pushed 950cf747f16a60cb62d9a1fb75b07a8e57b82c76 to https://github.com/faycalbaklouti/qubes-desktop-linux-manager.git branch fix/qui-devices-escape-markup (lease 810f446bb5e5b2e6ea9f5069b5a402fcb93d9bbf)
- PATCHed body
- logged with log_action.sh: pushed signed 950cf747f16a (tree 69378b22b267) and set the body

style-check output:

    INFO title: 52 characters before the tag
    INFO words: 242 visible words; QubesOS/qubes-desktop-linux-manager non-empty merged PRs: median 16, p75 32, p90 52; reference 70 typical, 100 long (information, never a gate)
    INFO S2 heavy_subject: [low] line 1: "The qube that provides a device (sys-usb for USB devices)" -> start with a short subject; move the detail after the verb or into its own sentence
    WARN W12 possessive: [high] line 1: "The qube that provides a device (sys-usb for USB devices) sets its ..." -> keep one; turn the rest into `of` phrases or compounds
    WARN S6 long_sentence: [high] line 57: "Written with AI assistance: AI models found the bug, Claude Opus 5...." -> split after the main clause; one proposition per sentence
    result: 0 failures, 2 warnings
