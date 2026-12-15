# Gizooyx/qubes-os-helper#1

Untrusted qube can write arbitrary files to dom0 (~ or /srv/salt) and spoof Salt formula names (_grains) [sec:high]

Decision: left as is.

First line names the attacker (an untrusted qube), the boundary (files written into dom0's home or as root under /srv/salt) and the precondition (fetching a file or formula from it); the last paragraph states the evidence tier honestly (pytest with a fake qvm-run here, live dom0 cases in #2).
