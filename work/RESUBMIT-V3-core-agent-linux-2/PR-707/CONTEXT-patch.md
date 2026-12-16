# Context: QubesOS/qubes-core-agent-linux#707, patch round

Two commits: 755ce94d (the drop-in, tree 257c4907) then e0466c9b (test and its %files line, tree 7307b825), replacing the
posted 584cd300 (no recorded author session). Diff vs main: posted 3 files +67; this 3 files +43 (test module 40
lines). The drop-in is byte for byte the posted file (blob ae77f016), so the published live run on Debian 13 covers the
runtime change; the base is the same commit. Three arms: the test alone on main fails; on the series 36 tests pass;
the fix commit alone passes 35. Packaging: Makefile `*.desktop` loop and `*.desktop.d/30_qubes.conf` globs, no change.

Base: QubesOS/qubes-core-agent-linux main 573c5c057134 (unchanged on 16 Dec). Code written by Claude Opus 5.5 in this lane
(the writer gate's model; Fable unavailable). Repository checks: ./run-tests and CI's shellcheck line in a Fedora 44 image
(logs in the lane folder ci/logs). Commit author faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, unsigned
(the judge signs), no trailers. Round-1 answers: round-1/RESPONSES.md of this item.
