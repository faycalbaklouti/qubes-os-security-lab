BLOCKING: none

NON-BLOCKING:
- Fold 1, `mr-body.md:34` (T7, D2.6): “`harness/fuzzer-input-blob-size.bin`” is relative to the wrong directory. `run-harness.sh:76,94` runs from `/w/build` and supplies an absolute path. The recorded output at `mr-body.md:66` confirms it. This predates the three corrections. | Use `/w/harness/fuzzer-input-blob-size.bin` in the comment.
- Fold 1, `mr-body.md:27-31`: the six builds, five case trees and separate leak comparison match `run-harness.sh:8-10,30,87,99,114`. | Keep the distinction.
- Fold 2, `mr-body.md:134-138`: the overlap explanation matches `strace-patched-undersize-map-fixed.txt:183-186,218` and the single-line filter in `run-harness.sh:123-133`. | Keep the revised wording.
- Fold 3: all six Clang commands match `run-ci.sh:20-37`. The corresponding logs identify LLVM and Clang 19.1.7. Both ordinary amdgpu builds correctly omit those exports. | Keep all six corrections.
- Title, opening, security grounds, cause, compatibility limit, comparison table, proof link, hardware request, Draft state, DCO explanation and disclosure: no new factual objection. The supplied writing norms concern Qubes OS, so they establish no separate virglrenderer preference. The description checker returned zero failures and only the expected S6 disclosure warning. | No change.

CHOICE: B. Keep the renderer-local check and cleanup. The placement follows the precedents identified in [!1124](https://gitlab.freedesktop.org/virgl/virglrenderer/-/merge_requests/1124) and [!1130](https://gitlab.freedesktop.org/virgl/virglrenderer/-/merge_requests/1130). The leak comparison justifies the additional cleanup over copying the sibling checks unchanged. Keep the hardware limitation visible and the detailed evidence folded.

VERDICT: ready after the non-blocking changes
