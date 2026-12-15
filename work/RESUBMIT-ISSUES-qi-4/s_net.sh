#!/bin/bash
T=/srv/qubes-lab/tracker/proofs
echo "===== 710 before-stock (ruleset, RA)"; grep -n -E "^###|table ip6|hook (input|forward)|inet6|default via|\(end\)|ipv6 feature|qubes-core-agent-networking|transmitted|active" $T/QubesOS__qubes-core-agent-linux__710/logs/before-stock.txt | head -60
echo "===== 710 after-pr710"; grep -n -E "table ip6|hook (input|forward)|inet6|default via|\(end\)" $T/QubesOS__qubes-core-agent-linux__710/logs/after-pr710.txt | head -30
echo "===== 711 before-stock"; grep -n -E "^###|^--- |dnat|drop|OFFLOAD|sport=40053|count |MARK|tcp client|send error|Connection reset|OLD|NEW|replies|answered" $T/QubesOS__qubes-core-agent-linux__711/logs/before-stock.txt | head -90
echo "===== 66 header"; head -30 /srv/qubes-lab/tracker/traces/66-baremetal-open-prs-live-verify-2026-12-12.txt | cut -c1-200
