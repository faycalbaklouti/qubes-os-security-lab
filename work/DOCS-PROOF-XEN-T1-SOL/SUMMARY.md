# XenStore proof handoff

`docs.patch` adds two files under `proofs/xenproject__xen__xenstored-domid-any-socket/`. No existing tracker page, upstream code, or upstream thread was changed.

## What the two files show

- `README.md` gives the privileged dom0 scope, the passed `n0` and `r1` control, the outcomes, and the exact tested build and fingerprints. The source tag, qubes-vmm-xen revision, and binary build IDs are distinct. The lab log leaves `xen_changeset` blank, so the proof does not assign a Xen Git commit to the tested binary.
- `observed-output.md` carries 23 byte-matched lines from the four run logs. Selected lines include normal-use readback, task counts, kernel segmentation faults and the follow-up read exit code. The excerpts omit crash-triggering requests, payloads, and lab identifiers.
- `XEN-DEVEL-T1-LAB-20261222/RESULTS.md` and `logs/run{1,2,3,4}-*.log` record three CLI crashes and a fourth client-library crash, with follow-up reads timing out in all four. The kernel reported segmentation faults rather than asserts. Systemd kept reporting `active (exited)` as the task count reached zero.
- `RESULTS.md`, `logs/env-and-versions.log`, and the image information record Xen 4.22.0, the unmodified release image, and KSM `0` in dom0 and on the host. Xen's pinned `AGENTS.md` §5.1 treats a defect requiring trusted dom0 access as ordinary. These runs did not demonstrate a guest crossing an isolation boundary.

## Checks

- Reviewed both pages at desktop and phone widths in light and dark, plus the desktop open-fold render. Both paths are additions at the base, so there is no before page to capture. The long raw output lines scroll inside their code blocks rather than widening the page.
- `render_md.py --check` and `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab` passed on both final files, with no errors, failures, or warnings. Final `git diff --check`, the tracker ignore checks, and the byte and identifier checks passed.
- The ordinary clone ran into missing promised objects. A blob-free clone with the two verified Git metadata files hydrated locally produced the patch. `BASE.txt` records `106a24a59e4da0f716c44a8d44029679bc8cb07c`.
- `git apply --check --cached --whitespace=error-all` passed against the base and, read-only, against the publisher checkout at `e081d8faa87f2fd83de7e02c83e1bd84e83bb1fd`. `git apply --numstat` matches `FILES.txt`. The staged lab-host artifacts match their local SHA-256 hashes. `docs.patch` SHA-256: `bd1f42be3489d5a1fbc2d36491fb40c9aab34d5af80a2209217abcc0b6e49806`.

## Council and models

- Round 1 was the plan review. `RESPONSES-1.md` records which recommendations were taken and why the verified proof remains an outcome record rather than a reproducer.
- Round 2 was the final `council.py --kind prose` review of `docs.patch`. Both passes ran on Gemini 4 Neon. Result: clean, zero cuts, zero open reader points. The council's input, cut output, and publisher patch are byte-for-byte identical on both hosts. `RESPONSES-2.md` records the decisions on the reader's questions.

| Step | Actual model |
|---|---|
| Original live verification | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`) |
| Proof writing and excerpt checks | GPT 6.2 Sol (`openai/gpt-6.2-sol`) |
| Plan, final cut and final reader reviews | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`) |

## Limits

No crash test was rerun. The original testing did not cover `oxenstored`, bare metal, a shipped Qubes OS installation, or a fix. The artifact is an observation record, not a reproducer. No upstream submission, direct push, or public post was made from this lane.

The orchestrator's documentation queue is not visible from the writer lane. The handoff verifies artifact integrity, review eligibility, and a read-only apply against the lab checkout; it does not verify publication. The publisher writes `PUBLISHED.md` after a successful push.
