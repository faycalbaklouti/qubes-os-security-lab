# RESUBMIT-V3-ISSUES-other-5-Whonix-Installer-4: posted

- time: 2026-12-16T08:08:35Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-other-5-Whonix-Installer-4.json
- kind: issue-edit
- target: https://github.com/Whonix/Whonix-Installer/issues/4
- result: https://github.com/Whonix/Whonix-Installer/issues/4
- title: Elevated installer runs VBoxManage.exe or cmd.exe from the folder it is started in [bug:low]
- body sha256: 685f35262671f7a38e2e4cf5aefc26dbcd71b93bb5d5dcb61884bf98dd7ba6f8

set the body and title of https://github.com/Whonix/Whonix-Installer/issues/4

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 82 characters before the tag
    INFO words: 310 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO S3 agentless_passive: [low] line 3: "been completed" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 3: "be installed" -> name the actor as subject: `qubesd removes the rule`
    INFO S2 heavy_subject: [low] line 5: "Anything that can save either filename in the launch folder" -> start with a short subject; move the detail after the verb or into its own sentence
    result: 0 failures, 0 warnings
