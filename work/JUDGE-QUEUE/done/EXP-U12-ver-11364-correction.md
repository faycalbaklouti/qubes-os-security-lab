# EXP-U12-ver-11364-correction (judge JQ16-U12)

Edited in place: https://github.com/QubesOS/qubes-issues/issues/11364 (body only, PATCH at 2026-12-12T18:21:20Z).
Live body was identical to the copy read before editing; 4 comments (Atrate, us, hippalectryon-0, us), none quotes the
edited sentence. Appended after "On Linux qubes, `vm-file-editor` creates the file without execute permissions and
passes it to `xdg-open`.":
"(Correction: on Xfce templates `xdg-open` uses `exo-open`, which runs `*.desktop` files, so Linux qubes are affected
through those; see QubesOS/qubes-core-agent-linux#715.)"
Nothing else changed; `Written with AI assistance.` still last. Our first comment (2nd paragraph, unquoted) still has
the old claim; left as is (the body correction and PR #715's own text cover it; no extra notification).
