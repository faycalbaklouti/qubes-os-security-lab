# Round 3 responses (prose: MR title and body), EXP-U35-F07-MR

RESULT of the round: blocking (3 valid critiques, 2 blocking points, both from GPT 6.3 Astra; Gemini 4 Neon's answer
was empty and is counted as not done; Gemini 4 Carbon ran as the spare).

Author of this revision and of these responses: Claude Fable 5.2 (the lane's own model, back in the session from
18:50Z). The text reviewed in this round was Claude Opus 5.5's, so round 4 names Fable 5.2 as the author and the
council picks Claude Opus 5.5 as its Anthropic critic.

Outcomes: FIXED (changed in the text), REJECTED (reason and evidence), OUT OF SCOPE (own tracker item).

## openai/gpt-6.3-astra (blocks submission)

B1 the proof link points at `tree/main`, not at the tested revision: FIXED as far as this lane can. The link now has
  the permalink form, `.../tree/TRACKER_SHA/proofs/virgl__virglrenderer__amdgpu-gem-blob-size`. The commit hash
  exists only after the folder is published, and this lane has no credentials (lane brief: judges publish proof
  folders). The queue item makes these required steps before posting: publish the folder, put the tracker commit hash
  in place of `TRACKER_SHA`, open the link logged out. Round 4 tells the critics this in its question.
B2 the leak sentence claims more than the leak check ran: FIXED: "LeakSanitizer found no leak in the two rejection
  cases I checked."
N1 title and Draft: kept.
N2 opening and security grounds: kept. The opening now also says what gets mapped (Fable N3).
N3 "I expect QEMU to do this": FIXED: "I expect QEMU to use these mapping calls with `drm_native_context=on` (off by
  default), hostmem and blobs."
N4 fix explanation: kept. The shmem distinction moved into paragraph 1 (Fable N4); the reason for the free stays.
N5 scope of "rejects a mismatch": FIXED: "rejects a mismatch with `-EINVAL`, for shareable blobs too".
N6 table and omitted cases: kept; row 3 is relabelled (Fable N7).
N7 "Meson": FIXED.
N8 the question: FIXED: "@pepp, could you or someone else with an AMD GPU check that the patched renderer works with
  a Mesa guest?"
N9 fold label: FIXED: "(complete driver output)", and the fold's first line points at the per-case logs in the
  proof folder.
N10 cc and disclosure: the cc line is merged into the question (Fable N9); the model line and the last line stay.

## anthropic/claude-fable-5-2 (ready after the non-blocking changes)

N1 proof link: as Astra B1.
N2 "backend": FIXED: "renderer" everywhere, in the MR text and the proof README, as upstream and the commit say.
N3 "or map over it": FIXED: "or map one of its GPU buffers over that memory".
N4 the cause stated twice: FIXED. Paragraph 3 no longer opens with it. Paragraph 1 carries it once, with the shmem
  distinction GPT 6.3 Astra asked to keep: "The amdgpu renderer checks the size of the shmem blob, but accepts a blob
  whose size differs from the size of its GEM buffer."
N5 QEMU options (S7): FIXED (Astra N3).
N6 "which I ran locally" (S3): FIXED: "I ran the amdgpu builds and the existing Meson tests locally in the CI image,
  and they passed."
N7 table row 3 overclaims: FIXED: "Blob size equal to the page-rounded buffer size (4 KiB as 4 KiB, 256 bytes as
  4 KiB)". The proof README now says that an unaligned blob size will be rejected even when it equals the buffer
  size, as on msm and asahi, and why real guests don't send one.
N8 vtest: FIXED: "the guest kernel, or the vtest transport in Mesa, rounds it up to a page" (checked at Mesa main:
  `vdrm_vpipe.c:207`, and `amdgpu_virtio_bo.c:84,179` for the allocation size).
N9 the ping apart from the ask: FIXED (Astra N8). `pepp` is the GitLab account of Pierre-Eric Pelloux-Prayer, the
  author of 471447c8 (GitLab users API and `git log`, 19:27Z).
N10 fold 1 names five trees: FIXED: the summary names the sixth, "the patch without its free for the leak check".
N11 drop the scripts fold: REJECTED. The standing rule asks for the exact commands with their output in the body, and
  GPT 6.3 Astra blocked round 2 because the commands pointed at scripts outside it (round 2, B3; kept again in its
  round-3 fold note). The fold is 9 KB and collapsed.
N12 folds and size, N13 the title tag, N14 decisions maintainers would agree with: no change, as the critic says.

## ai-gateway/gemini/gemini-4-carbon (spare; ready after the non-blocking changes)

N1 proof link: as Astra B1. Its check that the commit named in fold 1 equals the commit pushed to the MR branch is a
  step in the queue item.
N2 run narration twice, and the table: FIXED in part. The table's lead-in is now "Results from a build with ASan and
  UBSan, with and without the patch:", so the harness is described once, in paragraph 2. The table stays: it is the one
  example (D1.3), and GPT 6.3 Astra asked to keep both failure directions and the controls visible.
N3 sentence 2 names the whole library: FIXED (Fable N4): its subject is the amdgpu renderer.
N4 "a virglrenderer built with": FIXED: "a virglrenderer build with", in the MR text and the proof README.
N5 "With the patch, it compares" and the colon: FIXED: "The amdgpu renderer now compares ...", and the reason for the
  free is two sentences.
N6 "the project's CI image, which I ran locally": FIXED (Fable N6); no possessive.
N7 fold labels: FIXED. Fold 1 names the sixth tree. Folds 2 and 3 are "Builds and tests in the CI image on <tree>:
  two CI jobs and two extra -Werror builds (complete output)".

## ai-gateway/gemini/gemini-4-neon

Empty answer (1 byte). Counted as not done; nothing to answer.

## Other changes in this revision

- The proof README's reproduction commands were run as written on Ubuntu 24.04 with rootless Podman (19:17Z and
  19:21Z). The first run showed that the tar files must record root as owner, or the extracted trees can't be deleted
  afterwards; the commands now pass `--owner=0 --group=0`.
- Model line: "review by ..." gains Claude Opus 5.5, the Anthropic critic of round 4.
