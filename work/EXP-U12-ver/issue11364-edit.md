Planned in-place edit of QubesOS/qubes-issues#11364 (issue body only; do it after the qubes-core-agent-linux PR exists, fill in its number).

Replace exactly:
On Linux qubes, `vm-file-editor` creates the file without execute permissions and passes it to `xdg-open`.

With:
On Linux qubes, `vm-file-editor` creates the file without execute permissions and passes it to `xdg-open`. (Correction: on Xfce templates `xdg-open` uses `exo-open`, which runs `*.desktop` files, so Linux qubes are affected through those; see QubesOS/qubes-core-agent-linux#<PR>.)

Nothing else changes. The sentence was not quoted by anyone in the thread (checked 12 Dec: Atrate quoted the "Expected behavior" line, hippalectryon-0 quoted our first comment's first paragraph). Our first comment repeats the claim ("so binaries and scripts are not executed"); leave it, the PR link in the body covers the correction, unless the judge prefers a one-line edit there too (its second paragraph was not quoted).
