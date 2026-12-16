# RESUBMIT-V3-rust-vmm-PR-1: held

- time: 2026-12-16T11:16:58Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-rust-vmm-PR-1.json
- PR: https://github.com/QubesOS/rust-vmm/pull/1
- body sha256: fc665539930383f53bb476b97470d62f884c61a352d5b2e3bf2d7983c8f45bad

Reason: style-check --kind pr-body exit 1:
es-description-quality/tools/style_check.py", line 439, in check_prose
    words_info(text, kind, repo, rep)
  File "/root/.omo/agent/skills/qubes-description-quality/tools/style_check.py", line 375, in words_info
    rep.add("INFO", "words", "%d visible words; %s non-empty merged PRs: median %d, p75 %d, p90 %d; reference "
                             ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
TypeError: %d format: a real number is required, not NoneType


Already done:
- nothing
