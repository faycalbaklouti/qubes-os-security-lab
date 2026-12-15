> INTERIM, written 2026-12-14T20:39Z: prose council round 4 (the last round this item needs) has been waiting for a critic slot
> since 19:41Z in the shared queue on aws2. No STATUS and no queue item exist yet; both follow that round.

# EXP-U35-F07-FABLE: virglrenderer amdgpu blob-size fix

The fix for upstream virglrenderer is ready for a judge as a Draft GitLab merge request on main 8b5ac358. With the
patch, `amdgpu_renderer_get_blob()` rejects a GEM-backed blob whose size doesn't match its page-rounded GEM buffer,
with the check msm and asahi use, and frees the object that the lookup has already taken out of the blob table.
On main 8b5ac358, with the patch reverted, and on 1.3.0, a guest-chosen mismatch unmaps the mapping after the buffer or maps
over the memory after a `map_fixed` slot. With the patch, every mismatch returns `-EINVAL`, the page-rounded sizes
keep working and the rejected blobs leak nothing.
The MR is a Draft because no lab host has an AMD GPU, so the fix ran against a mocked libdrm_amdgpu, never on hardware
or under QEMU. No Qubes OS release ships this code. Posting also waits for the user's choice of channel: we have no
freedesktop GitLab account (orchestrator hold of 15:23Z on the superseded item).

## What is queued

- Queue item: `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/EXP-U35-F07-FABLE.json`. It supersedes
  `EXP-U35-ver-virglrenderer-amdgpu-blob-size` (held), as the brief says.
- Channel: GitLab merge request on gitlab.freedesktop.org/virgl/virglrenderer against main 8b5ac358b3cb, opened as
  Draft. Fallback if the user chooses mail: the patch to virglrenderer-devel@lists.freedesktop.org; that mail text is
  not prepared here and needs its own council round.
- Title: `Draft: drm/amdgpu: Validate blob size of GEM buffers [sec:mid]`
- Text: `mr-title.txt`, `mr-body.md` (the proof link points at `proofs/virgl__virglrenderer__amdgpu-gem-blob-size` on
  the tracker's main branch; it resolves once the judge publishes the folder there).
- Patch: `0001-drm-amdgpu-Validate-blob-size-of-GEM-buffers.patch`; bundle `virglrenderer-amdgpu-blob-size.bundle`
  (requires 8b5ac358b3cb; ref `refs/heads/amdgpu-blob-size`); commit 3e917e432994e574d2e19345cb61130eae45f021; tree
  798e8e38ebae66c3985c215412445c2cccc4ee20 (the shape-reviewed tree).
- Proof folder: `proof-for-publish/virgl__virglrenderer__amdgpu-gem-blob-size/`.

## Proof on the shipping tree (RESULTS-r5.md)

Run in the project's CI image (clang 19.1.7) on aws4 at 18:14-18:18Z, after `lab-capacity.sh` answered CAPACITY OK.
The library is built with ASan and UBSan and called the way a VMM calls it; libdrm and libdrm_amdgpu are mocked.

| Case (GEM buffer, blob) | main 8b5ac358, and the patch reverted | main + patch (tree 798e8e38) | 1.3.0 | 1.3.0 + patch |
|---|---|---|---|---|
| 4096, 65536: map, unmap | accepted; reported 65536; the unmap removed the next page | `-EINVAL` | same, then ASan SEGV | `-EINVAL` |
| 65536, 4096: `map_fixed` | accepted; canary after the slot overwritten | `-EINVAL`, canary intact | same as main | `-EINVAL` |
| controls (4096/4096, 256/4096, 65536/65536 `map_fixed`, shareable exact, 4 GiB + 4096 exact) | clean | clean | clean | clean |

- Four more mismatches (4097-byte blob, 2^64-16, shareable 64 KiB on 4 KiB, 4 KiB on 4 GiB + 4 KiB) are accepted
  without the patch and rejected with it.
- Leak check: no leak for rejected blobs with the patch; the same patch without its free leaks the 40-byte object.
- CI image, main and main + patch, all exit 0: `debian/x86_64_build_amdgpu`, `mesa check meson` (9 Ok, 0 Fail), the
  amdgpu renderer with `-Dwerror=true` and `meson test` (9 Ok, 0 Fail), the amdgpu renderer alone with
  `-Dwerror=true`; `clang-format-diff-19` prints nothing.
- Same harness as the round-3 run on the old base: 77 result lines on each side, and only the fault addresses of four
  ASan reports differ (`compare_runs.py`).
- The proof README's reproduction commands were run as written on aws4 (19:17Z and 19:21Z, Ubuntu 24.04, rootless
  Podman 4.9): main ends with rc=3 and rc=4, the patched tree prints `create_blob=-22`.
- Not tested: an AMD GPU, a VMM, a real guest driver, a host page size larger than the guest's.
- Cleanup: every container ran with `--rm`; the build, ci and recipe directories on aws4 are removed. No VM was
  started.

Files: `RESULTS-r5.md`, raw logs in `proof/run-r5/`, `proof/recipe-test.out`, the public copy in
`proof-for-publish/virgl__virglrenderer__amdgpu-gem-blob-size/` (README.md, tested-paragraph.md, traces.md, patch/,
harness/, logs/; scanned for host names, addresses, internal IDs and secrets: none).

## Council record

Records: `/srv/qubes-lab/runs/completion-20261212/COUNCIL/EXP-U35-F07/` (plan, patch, shape) and
`.../COUNCIL/EXP-U35-F07-MR/` (MR text); lane copies under `/srv/lanes/council/` on aws2.

| Item, round | Kind | Critics with a valid answer | Result |
|---|---|---|---|
| EXP-U35-F07, 1 | plan | GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2 | blocking (11), all answered; option B (free the object) |
| EXP-U35-F07, 2 | patch | Gemini 4 Neon, Claude Fable 5.2, Gemini 4 Carbon (Astra cut off) | blocking (4), answered |
| EXP-U35-F07, 3 | patch | GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2 | clean |
| EXP-U35-F07, 4 | shape, tree ba2d71ca on 9dd17211 | GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2 | clean, three "ship" |
| EXP-U35-F07, 5 | shape, tree 798e8e38 on 8b5ac358 (the shipping tree) | Gemini 4 Neon, Gemini 4 Carbon, Claude Fable 5.2 (Astra empty) | clean, three "ship"; the two Gemini verdicts are the other-family shape review |
| EXP-U35-F07-MR, 1 | prose | Gemini 4 Neon, Claude Fable 5.2, Gemini 4 Carbon (Astra failed) | blocking (10), answered |
| EXP-U35-F07-MR, 2 | prose | GPT 6.3 Astra, Gemini 4 Neon (Fable empty, Carbon cut off with the lane) | blocking (4), answered; SUMMARY.md reconstructed from the critic files |
| EXP-U35-F07-MR, 3 | prose | GPT 6.3 Astra, Claude Fable 5.2, Gemini 4 Carbon (Neon empty) | blocking (2), answered |
| EXP-U35-F07-MR, 4 | prose | queued since 19:41Z, no critic started yet | pending |

The patch's code was written by Claude Opus 5.5, so the shape verdicts that count are the Gemini ones (round 5) and,
on the old base, GPT 6.3 Astra's and Gemini 4 Neon's (round 4).

Mechanical checks on the final files: `style_check.py --kind commit-msg` 0 failures, 0 warnings; `--kind shape`
0 failures, 0 warnings (tree 798e8e38, 11 changed lines); `--kind pr-body` on mr-body.md 0 failures, 1 warning;
`--kind issue` on the proof README 0 failures, 1 warning. Both warnings are S6 on the `Models used:` line: the
disclosure rule asks for one line naming every model, which can't fit in 35 words.

## Model record (from the transcripts)

| Step | Model | Evidence |
|---|---|---|
| Finding | Gemini 4 Carbon and Gemini 4 Neon; Claude Opus 5.5 edited the fuzz target | EXP-U35 transcript: `fuzz_drm.c` written by gemini-4-carbon 10:25Z, edited by claude-opus-5-5 11:18Z; finding-07 PoC and report written by gemini-4-carbon and gemini-4-neon 12:28-12:37Z |
| Verification | Gemini 4 Carbon and Gemini 4 Neon; independent review by Claude Opus 5.5 | EXP-U35-ver: gemini-4-carbon 28, gemini-4-neon 19 messages; EXP-U35-XFAM: claude-opus-5-5 35 |
| Plan, patch, commit message, rebase | Claude Opus 5.5, as the refusal fallback for Claude Fable 5.2 | this lane: Fable 5.2 declined at 14:59Z (session 1) and at 17:21Z (session 2); every file was written by Opus 5.5 |
| Tests (harness and CI runs) | Claude Opus 5.5 | this lane |
| Review | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Fable 5.2 | council SUMMARY.md files |
| MR text, proof README, this summary, the queue item | Claude Opus 5.5, as the refusal fallback for Claude Fable 5.2 | this lane |

Transcript model mix of this lane: session 1 (01a2750a): claude-fable-5-2 16 messages to 15:00:59Z, claude-opus-5-5
252 messages 15:01-17:02Z, ai-gateway/gemini/gemini-4-neon 3 turns 17:02:07-17:03:59Z; session 2 (01a27583):
claude-fable-5-2 17:04-17:12Z and ai-gateway-anthropic/claude-fable-5-2 17:12-17:21Z (reading only), then
claude-opus-5-5 from 17:27Z.

The Gemini span (17:02:07-17:03:59Z) only read files: `prompt.md`, two council critiques, directory listings, a README
diff and a model count. No file on aws2 or on the lab host changed in that span, so no Gemini-written file existed to
redo; the files rewritten after the resume are listed below because of the upstream move, not because of Gemini.

Files rewritten or added after the resume (all by Claude Opus 5.5): the commit on the new base (3e917e43, same
patch-id), the patch file and bundle, SHAPE-TREE.md, the PLAN.md rebase note, council round 5 (shape) and its answers,
the reconstructed SUMMARY.md and RESPONSES.md of prose round 2, mr-body.visible.md, models-line.txt, make_traces.py,
assemble_mr_body.py, compare_runs.py, the proof run scripts for the new trees, RESULTS-r5.md, the proof README,
traces.md and logs, mr-body.md, the queue item, NOTES.md and this file.

## Where this lane departs from the brief

- The brief expected Claude Fable 5.2 to write the patch and the text. Fable 5.2 declined twice (usage-policy stops at
  14:59Z and 17:21Z), so Claude Opus 5.5 wrote them as the refusal fallback; the model line says so.
- The MR text leaves out the line that no Qubes OS release ships this code and the note on the missing Signed-off-by.
  All three plan critics asked for this: the project has no DCO rule (README.rst), 146 of its last 200 merged commits
  have no Signed-off-by, and the Qubes fact doesn't bear on a virglrenderer merge. Both facts are in the proof README
  and the queue notes; if a maintainer asks for a sign-off, the judge says we can't certify the DCO under a pseudonym
  and asks them to take the patch over.
- The MR is a Draft: no AMD GPU on any lab host (lspci on aws3, aws4, e2e1, aws, perf2bm and perf3bm at 15:28Z).
- The commit carries `Assisted-by:` trailers, the form this repository has merged (ec7b7cd9, !1685).

## Follow-ups (tracker only, not in this MR)

- msm, asahi, i915, panfrost and panthor leave the looked-up object in neither table when their size check fails, so
  it outlives the context. A fix belongs to all backends at once.
- F05 (shmem NULL before the shmem blob) stays its own item.
- A run on an AMD GPU (Mesa's amdgpu driver against the patched library, then QEMU 11 with `drm_native_context=on`)
  would let the MR leave Draft; it needs a host with an AMD GPU.

## Duplicate check

17:51Z: upstream main still 8b5ac358; the diffs of all 65 open MRs scanned, none adds the amdgpu GEM blob-size check
(MRs touching `amdgpu_renderer.c`: !1651, !1414, !1413; size-related lines only in the ROCm MRs !1708, !1568, !1370,
!1645 and !1268); MR and issue searches for `blob_size`, `amdgpu_renderer_get_blob`, `Invalid blob size`,
`blob size`, `amdgpu`, `munmap`, `map_fixed` found nothing new. Ours: tracker `docs/submissions.md` (5e4143f) has no
virglrenderer entry; the judge queue holds only the superseded item; GitHub search `author:faycalbaklouti
virglrenderer`: 0.
