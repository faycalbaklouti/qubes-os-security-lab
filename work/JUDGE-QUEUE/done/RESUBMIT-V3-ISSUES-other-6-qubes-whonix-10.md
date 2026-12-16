# RESUBMIT-V3-ISSUES-other-6-qubes-whonix-10: posted

- time: 2026-12-16T10:02:31Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-ISSUES-other-6-qubes-whonix-10.json
- kind: issue-edit
- target: https://github.com/Whonix/qubes-whonix/issues/10
- result: https://github.com/Whonix/qubes-whonix/issues/10
- title: replace-ips follows user-controlled symlinks under /home as root [bug:low]
- body sha256: 433ace4a7225fe119af9766eebaa8e8b33b3b85be58ab74d963e1c84638b9a37

set the body and title of https://github.com/Whonix/qubes-whonix/issues/10

Already done:
- PATCHed body, title
- logged with log_action.sh

style-check output:

    INFO title: 64 characters before the tag
    INFO words: 362 visible words; human bug reports: median 144, p75 225 (information, never a gate)
    INFO W7 unclear_anaphora: [low] line 1: "It" -> repeat the noun: `this check`, `the timer`
    WARN W11 identifier_density: [high] line 3: "I saw this on a `whonix-workstation-18` clone (Debian 13.5) on Qube..." -> name the behaviour in words; keep one identifier
    WARN W11 identifier_density: [high] line 12: "Expected: `replace-ips` leaves the symlink and the FIFO alone, `/rw..." -> name the behaviour in words; keep one identifier
    WARN W11 identifier_density: [high] line 14: "Actual: `/rw/root-test.conf` reads `default_ws = 10.137.0.231`, and..." -> name the behaviour in words; keep one identifier
    WARN S6 dash_semicolon: [high] line 30: ";" -> end the sentence at the semicolon
    result: 0 failures, 4 warnings
