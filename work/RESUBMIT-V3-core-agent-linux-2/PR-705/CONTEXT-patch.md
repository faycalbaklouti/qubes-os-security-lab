# Context: QubesOS/qubes-core-agent-linux#705, patch round

One commit d5036ed1 (tree 72b61afc), replacing the posted 64d6fd7d (Gemini 4 Carbon). Diff vs main: posted 3 files +76 -3;
this 3 files +39 -2. Owner: `chain forward` of table ip/ip6 qubes (qubes-ipv4.nft, qubes-ipv6.nft), the chain the
issue's discussion (HW42, QubesOS/qubes-issues#11320) names as the one with the accept policy; qubes-firewall's own
table is left alone. Group numbers follow setup-ip (uplink group 1) and vif-route-qubes (vifs group 2); group 3 is new
and only qubes-nmhook sets it (moves interfaces between 0 and 3 only). The hook reads the applied connection over
D-Bus (python3-dbus is a dependency of the core agent in RPM, Debian and Arch), as round 1 asked. C3.7: `ip link set
... group` 2 places on base (setup-ip, vif-route-qubes), 3 on head (a different group). nft loads both files in a
container (nft 1.1.6); sh -n clean; CI: run-tests 35 OK, shellcheck clean. No unit fixture exists for rule files or
the dispatcher hook. Live run on built RPMs pending in this lane.

Base: QubesOS/qubes-core-agent-linux main 573c5c057134 (unchanged on 16 Dec). Code written by Claude Opus 5.5 in this lane
(the writer gate's model; Fable unavailable). Repository checks: ./run-tests and CI's shellcheck line in a Fedora 44 image
(logs in the lane folder ci/logs). Commit author faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, unsigned
(the judge signs), no trailers. Round-1 answers: round-1/RESPONSES.md of this item.
