# Context: QubesOS/qubes-core-agent-linux#705, shape round on the final tree

Final commit f752f1b4 (tree 9ffd21e4246d72d95de82e6e9f77e62d01372dad) on main 573c5c05, replacing the posted 64d6fd7d
(written by Gemini 4 Carbon). Written by Claude Opus 5.5 in this lane. Diff vs main: posted 3 files +76 -3; this 3 files
+36 -2. Round 1 (plan) and round 2 (patch) answers: round-1/RESPONSES.md, round-2/RESPONSES.md; round 2 made the hook
smaller (Python exits with the decision) and the message more exact.

Owner: chain forward of table ip/ip6 qubes (network/qubes-ipv4.nft, qubes-ipv6.nft), policy drop plus accepts for
group 2 (vifs, vif-route-qubes), group 3 (NetworkManager shared, set only by network/qubes-nmhook) and bridges in group 0.
qubes-nmhook reads the applied connection over D-Bus on up and reapply, uses no D-Bus on down, and only moves an
interface between groups 0 and 3. python3-dbus is a core-agent dependency in RPM, Debian and Arch.

Live, bare-metal Qubes OS 4.3.2, RPMs from v4.3.48 plus this commit (runtime blobs equal to main's), official 4.3.48 and a
control rebuild as the other arms, net qube with NetworkManager and emulated interfaces (veth into namespaces), ping
replies out of 4:
- uplink -> inner interface / second NIC / bridge: official 4/4/4, control 4/4/4, patched 0/0/0.
- patched, still 4/4: bridge -> uplink, downstream qube -> uplink, custom-forward rule, NM shared client.
- patched hotspot group: 3 after up, 0 after `nmcli device modify hs0 ipv4.method disabled` (profile still shared),
  3 after modifying back, 0 after down. Official and control: 0 throughout.
- ./run-tests 35 OK and shellcheck clean on f752f1b4; nft 1.1.6 loads both files.
Not run: Debian, real Docker, IPv6 traffic. Known limits kept on purpose (round 2 answers): any group-0 bridge is
accepted; group 3 covers both families.
