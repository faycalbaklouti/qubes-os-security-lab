# EXP-U35-XFAM: independent review of EXP-U35 and EXP-U35-ver

F07 holds. It is a security fix for upstream virglrenderer, tagged `[sec:mid]`, and Qubes OS is not affected. F01-F05 are bugs, not security issues. F06 and the finder's dropped `actx` NULL item duplicate work already done upstream. The verdict table, the F07 security grounds and the corrections the queue item needs are in `VERDICTS.md`.

Nothing was posted, pushed, mailed or queued, and no subagent was started. No VM or lab was started either: the code at the cited commits settled every verdict, and both lanes' logs show what that code predicts.

## What this lane did

- Read both lanes' summaries, findings, reports, PoCs, patches, logs and the held queue item `EXP-U35-ver-virglrenderer-amdgpu-blob-size`.
- Re-read the code at the cited commits:
  - virglrenderer: main `9dd17211` (still the upstream head) and 1.3.0 `ca50e008`, including the sibling backends, the drm_context helpers and the 2024 blob-size history.
  - QEMU master: `virtio-gpu-virgl.c`, `virtio-gpu-gl.c` and `util/mmap-alloc.c`, plus the release tags that contain the native-context commits (first in v11.0.0).
  - rutabaga_gfx main `5b1daf8`.
  - QubesOS/qubes-virtgpu-host `b81683f` (still the head).
  - rust-vmm/vhost-device main, for the verifier's pattern note.
- Reviewed the F07 harness. The libdrm mock supplies only the device fd and the mmap offset; every mapped and unmapped length comes from virglrenderer.
- Checked distro build flags for the amdgpu renderer: Arch builds it, Fedora and Debian don't.
- Searched for duplicates: GitLab MRs and issues in all states, a diff scan of all 66 open virglrenderer MRs, GitHub, our tracker `docs/submissions.md` and the judge queue. Details are in `VERDICTS.md`.
- Measured from both lanes' transcripts which model wrote each finding.

## Which model did which part (this lane)

| Step | Model |
|---|---|
| Intake and reading of both lanes | anthropic/claude-opus-5-5 |
| Code review at the cited commits (virglrenderer, QEMU, rutabaga_gfx, qubes-virtgpu-host, rust-vmm/vhost-device) | anthropic/claude-opus-5-5 |
| Harness review of the F07 PoCs | anthropic/claude-opus-5-5 |
| Duplicate searches | anthropic/claude-opus-5-5 |
| Transcript model measurement (small Python scripts) | anthropic/claude-opus-5-5 |
| Verdicts, `VERDICTS.md`, `SUMMARY.md`, `STATUS` | anthropic/claude-opus-5-5 |
| Reruns | none needed |

At 14:48 UTC this session's transcript had 31 of 31 assistant messages from anthropic/claude-opus-5-5, with no refusal and no fallback model. The review is therefore independent of the Gemini family that wrote F07 and ran the whole verification lane.

## Model record of the reviewed work (for the judge's `Models used:` line)

Measured on aws2 from `/srv/lanes/EXP-U35/out.jsonl` and `/srv/lanes/EXP-U35-ver/out.jsonl`, counting assistant messages. "Writing" means a message that writes, edits or commits and names the finding's files.

| Finding | Finding, patch and text (EXP-U35) | Verification (EXP-U35-ver) | Cross-family review |
|---|---|---|---|
| F07 | Finding: gemini-4-carbon, which first triaged the fuzzer crash ("never validates"). Patch and proof README: gemini-4-carbon and gemini-4-neon, which wrote all 33 writing messages about finding-07 | gemini-4-carbon and gemini-4-neon (141 of 141 messages) | claude-opus-5-5 (this lane) |
| F01 | Mostly claude-opus-5-5 (46 Opus, 8 Gemini writing messages) | Gemini | claude-opus-5-5 |
| F02-F04 | Mostly claude-opus-5-5 (F02: 18 Opus, 8 Gemini) | Gemini | claude-opus-5-5 |
| F05 | Split: 30 claude-opus-5-5, 30 Gemini | Gemini | claude-opus-5-5 |

All EXP-U35 assistant messages by model: claude-fable-5-2 1,560 (1,272 via ai-gateway-anthropic, 288 direct), claude-opus-5-5 432, gemini-4-carbon 363, gemini-4-neon 261. EXP-U35-ver: gemini-4-carbon 84, gemini-4-neon 57. These counts differ from the brief's mix, which counted other transcript events. The per-finding attribution above is what the `Models used:` line needs.

F01-F05 now each have one Anthropic pass and one Gemini pass. F07's only Anthropic pass is this lane.

## For the orchestrator and the judge

- F07: the queue item's first HOLD condition, an Anthropic cross-family check, is now met: confirmed, `[sec:mid]`. These steps are still open:
  - Fable 5.2 rewrites the patch in the msm and asahi idiom, and the three arms are run again.
  - Fable 5.2 writes the text (Opus 5.5 if Fable declines), using the corrected grounds in `VERDICTS.md`: only QEMU named as affected, and the precondition stated.
  - The council reviews the plan, the prose and the final shape.
  - One public MR goes to `gitlab.freedesktop.org/virgl/virglrenderer`, which needs a GitLab account.
- F01-F06 and F05b: no queue item; tracker notes at most, under the non-security stop. Re-judge F01 when a runnable Xen preview of the VirtIO-GPU stack is published.
- Lead, no verdict: upstream vhost-device-gpu builds pointers from temporary `ptr_guard_mut()` guards, the same pattern as F01 (`VERDICTS.md`, Leads). It needs its own live Xen grant-mode verification before anything is claimed.

## Hosts and cleanup

This lane used only aws2: scratch under `/srv/lanes/EXP-U35-XFAM/tmp` (blobless virglrenderer and rutabaga_gfx clones, one QEMU source file, copies of both lanes' outputs) plus a few `/tmp/xfam-*` read copies. It made read-only ssh queries to `aws` (lane dirs, repos, tracker, judge queue). No KVM host, lab, qube or VM was used, so none needs removing. The clones and `/tmp/xfam-*` files are deleted at the end of the lane.
