# PROSE-SPEC: EXP-U73-02 (for Claude writer after EXP-U73-ver verification)

- Target: `Kicksecure/sdwdate` (issue + 1-line PR after `EXP-U73-ver` confirms and Claude writes/tests the 3-arm fix).
- Proposed title tag: `[sec:low]` (or `[bug:low]` if verifier/priority judge treats it as a reliability/hardening bug relative to boot-time `firewall_mode=full`; state the four security grounds clearly if filed as `sec`).
- Cite exact `whonix-firewall` commit `29e36b6` (`67396ed4`) that introduced `--mode` because config files overwrite `firewall_mode`, leaving `suspend-pre` as the lone caller still using the env-var form.
