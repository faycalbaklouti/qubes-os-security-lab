# Context: QubesOS/qubes-core-agent-linux#707, shape round on the final tree

Final series on main 573c5c05: 45cf8725 (the drop-in autostart-dropins/print-applet.desktop, 2 lines, blob ae77f016,
the same bytes as the posted file) then 880380d0 (qubesagent/test_autostart_dropins.py and its RPM %files line).
Tree 39816272757dabd302bc1fe5376970992f11b2a4. Written by Claude Opus 5.5 in this lane. Diff vs main: posted 3 files +67; this 3 files +42.
Packaging: the Makefile installs every *.desktop as <name>.d/30_qubes.conf; RPM and Debian take the directory by glob.
Three arms: the test alone on main fails; the fix alone passes ./run-tests (35); the series passes 36; shellcheck clean.
Runtime proof: the published live run on Debian 13 qubes (bare-metal Qubes OS 4.3.2, built .deb) used this exact
drop-in on the same base commit. Earlier rounds: round 1 (plan: B chosen), round 2 (patch: message and test changes).
style-check --kind shape output: /srv/lanes/RESUBMIT-V3-core-agent-linux-2/out/PR-707/shape-check.txt.
