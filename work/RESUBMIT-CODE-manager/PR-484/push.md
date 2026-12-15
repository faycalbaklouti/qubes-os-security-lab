# HOLD: not for execution

Target: QubesOS/qubes-manager#484. The current remote head in the snapshot is `4d4202a404c1db917e308669c5e1c5d368eff2c7`.

`draft-484.bundle` contains `refs/heads/fix/dom0-clipboard-limits-and-metadata`. It requires `55a87fe7ae5d91a0c8fa263dd2f06791cd19e06b` on `main`. `git bundle verify` passed. Both unsigned commits use faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, with no co-author trailer. The size check and image-state correction have separate causes and each has its tests (guide section 5, #425).

| Commit | Tree |
| --- | --- |
| `7abd66a2bf1667282825c53f4acb47343ce10122` | `d3208d8e6b369507277f563f3428afe65d32cd83` |
| `0ae109fe3164d92704de8fc01ebdebf4de0180ca` | `aec8375d4a198879d2e9011cc97a10db19b6c7c0` |

Claude Opus 5.5 wrote the plan, responses to round 1, both commits and their messages. OpenAI GPT 6.3 Astra recovered the lane, checked the commits and prepared internal testing material. The checker output for the draft is not a council shape verdict.

Council: `/srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-CODE-manager-484/`. No judge authorization. No new public text prepared. The PR is tagged `bug:mid` and the maintainer's explicit request already received a reply.
