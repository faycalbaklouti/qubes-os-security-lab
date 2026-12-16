# Context: QubesOS/qubes-core-agent-linux#710, patch round

Two commits: 21edfec8 (fix, tree c7bf7668) then 2568ca56 (test and its %files line, tree e83f7e0d), replacing the posted
a70960a7 (Gemini 4 Carbon). Diff vs main: posted 5 files +129 -1; this 5 files +62 -1 (test module 46 lines).
Behaviour = posted (option A after round 1): one word in qubes-iptables, established/related and the two reserved chains
in qubes-ipv6-disabled.nft, the idempotent cleanup at the top of qubes-ipv6.nft. Three arms: the test alone on main
fails test_00 (IPv6 off loads qubes-ipv6.nft); on the series all 38 tests pass; the fix commit alone passes 35.
nft 1.1.6 in a container: antispoof + ipv4 + disabled load, a rule goes into ip6 qubes custom-input, loading
qubes-ipv6.nft afterwards removes qbs-filter, loading it again succeeds. Live run on built RPMs pending in this lane.

Base: QubesOS/qubes-core-agent-linux main 573c5c057134 (unchanged on 16 Dec). Code written by Claude Opus 5.5 in this lane
(the writer gate's model; Fable unavailable). Repository checks: ./run-tests and CI's shellcheck line in a Fedora 44 image
(logs in the lane folder ci/logs). Commit author faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, unsigned
(the judge signs), no trailers. Round-1 answers: round-1/RESPONSES.md of this item.
