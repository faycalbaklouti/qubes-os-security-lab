# mirage/qubes-mirage-firewall#241 (judgement, CL-other)
Point clear in first two lines; the port table is the decisive, visible evidence.
Problem: 6 blocks of ~7 KB, mostly firewall boot console. Applied: 3 blocks (main boots 1+2, PR boots 1+2 + live rule change, versions), runs cut before the console, full files linked; one line tying the table to the captures.
Open maintainer point (not a body issue, not in this lane): palainp asked (2026-12-12 09:27) to use Randomconv like mirage-tcpip instead of the modulo approach; needs a code change + reply by the PR owner lane.
