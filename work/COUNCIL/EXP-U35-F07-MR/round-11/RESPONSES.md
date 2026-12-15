# Prose round 11 responses, EXP-U35-F07-MR

RESULT: incomplete (1 valid critique, 0 blocking points). GPT 6.3 Astra returned only its opening line (163 bytes, no review sections), as in rounds 7 and 8, and Gemini 4 Carbon timed out after 900 s; both count as not done. Gemini 4 Neon's critique is valid: "ready after the non-blocking changes", with four points. All four are applied, and round 12 judges the revised text with the same critics.

Written 15 Dec 2026 16:10 UTC by Claude Opus 5.5, the writer the 15 Dec rule names while Fable 5.2 is unavailable (writer gate, family.note 14:36:17Z).

## Gemini 4 Neon (ready after the non-blocking changes)

NB1. The fold 2 comment said strace -f "splits a call between threads", but it splits one thread's call over two lines when another thread's call comes in between. Accepted: "When another thread makes a call in between, strace -f writes a call on two lines ("<unfinished ...>"). The address then comes on the later line, so the filter skips that mmap() and its munmap()". That matches lines 183-186 of `strace-patched-undersize-map-fixed.txt`.

NB2. The proof README called ff1e0496 "the submitted commit", but nothing has been sent. Accepted: "the proposed commit". RESULTS-r9.md (internal) had the same wording and now says "the commit proposed for the merge request".

NB3. "the amdgpu renderer alone" overstated what that extra build switches off: its meson summary shows `venus: true`, `vrend: false`, `tests: false` (`logs/ci-patched-amdgpu-novrend-werror.log`, lines 125-139). Accepted. The proof README now says "an amdgpu build with vrend and the tests switched off", and the two fold 3 headers say "amdgpu build with vrend and the tests off, with -Werror (not a CI job)" (make_traces.py). RESULTS-r9.md now notes that Venus stays on in that build. The comment inside `run-ci.sh` keeps its old words, because the published script must stay byte-identical to the one that ran.

NB4. The README sentence "A QEMU built against virglrenderer 1.2.0 and run with 1.3.0 or later uses ..." had a 12-word subject. Accepted: "Built against virglrenderer 1.2.0 and run with 1.3.0 or later, QEMU uses `virgl_renderer_resource_map()` and the matching unmap, the first case." That's the structure paragraph 2 of the MR already uses.

## GPT 6.3 Astra

No review: the answer stops after its opening line. Counted as not done; round 12 runs it again.

## Gemini 4 Carbon

Timed out after 900 s without an answer. Counted as not done; round 12 runs it again.

## Checks after the revision

`style-check --kind pr-body --repo virgl/virglrenderer` with the title: 0 failures, 1 warning (S6 on the `Models used:` line). The proof README with `--kind issue`: 0 failures, the same warning; the S2 note on its line 30 is gone. No internal name in the title, the body or the proof folder. The regenerated logs are byte-identical to the run's; traces.md differs from round 11's only in the fold 2 comment and the two fold 3 headers. The visible MR text (paragraphs 1-9) is unchanged since round 11.
