# TR2a triage (12 Dec 2026)

All four issues were read live with every comment (copies: `11348.md`, `11350.md`, `11354.md`, `11356.md`).

| Issue | Claim in the current body | Published trace before this lane? | Decision |
|---|---|---|---|
| #11348 | "Actual behavior: each failed startup leaves a stopped `dispXXXX` qube", stated as observed with the `dvm-oom` steps | none (PR #1005 has unit tests and Codecov only; L1's bare-metal run of the PR is unpublished) | run needed: issue's own steps on stock 4.3.2 dom0 |
| #11350 | 3789-byte key file, fingerprint, "tested in a container on the unpacked R4.3 template files" (honestly labelled), pacman accepts/refuses | none for the container test; PR #83 proof covers the build fix only | run needed: install the published template in Qubes and run the issue's steps plus the pacman test there; after = the first comment's re-key commands |
| #11354 | "I reproduced this in a nested Xen ... locked ones did not return within 20 s ... With the patch below, both cases return" | logs existed only in an unpublished lane dir (`saturation-20261204/lane-s1/logs/c1-nested-*.log`); PR #226 has no logs | run needed: re-run with the hypervisor binary Qubes ships plus stock and PR source builds |
| #11356 | visible result seen under Xvfb; dom0 Xvnc `:99` trace published (earlier PR version) | text trace yes, real screen no | run needed: real `:0` screen of perf2bm, stock 4.3.20 vs PR #196 build, full-screen PNGs |

Nothing was skipped as "no run needed".
