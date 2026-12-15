# Prose round 12 responses, EXP-U35-F07-MR

RESULT: clean (3 valid critiques, 0 blocking points): GPT 6.3 Astra "ready after the non-blocking changes", Gemini 4 Neon "ready", Gemini 4 Carbon "ready after the non-blocking changes". The visible MR text stays as it is. Three non-blocking points found real inaccuracies in comments that make_traces.py writes into the folds, so they are fixed. That changes the posted body, so round 13 confirms exactly these fixes. Points about the proof README are fixed there; the README isn't a council artifact, but it is published next to the MR.

Written 15 Dec 2026 16:45 UTC by Claude Opus 5.5, the writer the 15 Dec rule names while Fable 5.2 is unavailable (writer gate, family.note 14:36:17Z).

## GPT 6.3 Astra (ready after the non-blocking changes)

NB1. Fold 1 said "For each tree ... runs every case", but draft-no-free is built only for the leak check (`run-harness.sh` lines 8-10 and 87). Fixed: "run-harness.sh builds ... for six trees: the five above, and draft-no-free (the patch without its free), which only the leak check in the next fold uses. It links ... against each build, and runs every case on the five trees above as ...".

NB2. Fold 2, "When another thread makes a call in between" was imprecise: at lines 184-186 of the raw trace, thread 5714 returns from an earlier call while thread 5710's call is open. Fixed, with the wording Astra suggests: "When calls from two threads overlap, strace -f writes a call on two lines ("<unfinished ...>" and "<... mmap resumed>")."

NB3. "QEMU maps these blobs with `virgl_renderer_resource_map_fixed()`" could read as unconditional, since QEMU falls back to the map call on `-EOPNOTSUPP`. Rejected. The sentence is about these blobs, and for them the fixed mapping succeeds: fold 1 shows `map_fixed_rc=0` for the mismatched fixed-address case on main, the patch reverted and 1.3.0 (the patched trees refuse that blob at creation), and for its exact-size control on all five trees. The fallback covers resources that return `-EOPNOTSUPP`, which these don't. "First tries" would suggest that QEMU takes both paths for these blobs.

NB4. Proof README, "so no Qubes OS user is affected today" claimed more than the evidence, which covers what Qubes OS ships. Fixed: "so Qubes OS as shipped isn't affected". The MR keeps its narrower sentence.

NB5-NB9 (title, opening and grounds; cause, fix and scope; verification and folds; compatibility and submission conditions; style and attribution): keep as they are. No change.

## Gemini 4 Neon (ready)

NB1. The same strace wording as Astra NB2. Fixed as there: the new comment covers another thread's call starting or returning while this call is open.

NB2. The fold 3 command lines for the three clang jobs showed `CC=clang-19` but not `LLVM_VERSION=19`, which `run-ci.sh` also exports (`use_clang`, lines 20-22: its test is always true, so both are always set). Fixed in make_traces.py: the six lines now read `... LLVM_VERSION=19 CC=clang-19 .gitlab-ci/meson/build.sh`, which is what ran. The `debian/x86_64_build_amdgpu` lines stay as they are, because that job doesn't call `use_clang`.

## Gemini 4 Carbon (ready after the non-blocking changes)

NB1. The same strace wording. Fixed as in Astra NB2.

NB2. Proof README: the two passive observation sentences on line 32, and the opener on line 42 that dangled from "the guest kernel". Fixed. Line 32 now reads "For a 4 KiB GEM buffer registered as a 64 KiB blob, virglrenderer unmapped 64 KiB, which removed the mapping after the buffer. For a 64 KiB GEM buffer registered as a 4 KiB blob, it mapped the whole buffer over a canary after the 4 KiB slot." Line 42 now reads "I read the source of the guest kernel and of the vtest transport in Mesa, and both round the blob size up to a page." The same kind of opener on line 36 ("From reading its source at b81683f9, it maps ...") now reads "Its source at b81683f9 maps blobs through dmabuf export and not through these calls."

## Checks after the revision

`style-check --kind pr-body --repo virgl/virglrenderer` with the title: 0 failures, 1 warning (S6 on the `Models used:` line). The proof README with `--kind issue`: 0 failures, the same warning. No internal name in the title, the body or the proof folder. The regenerated logs are byte-identical to the run's. traces.md differs from round 12's only in the fold 1 and fold 2 comments and the six clang command lines. The visible text (paragraphs 1-9) is unchanged since round 11.
