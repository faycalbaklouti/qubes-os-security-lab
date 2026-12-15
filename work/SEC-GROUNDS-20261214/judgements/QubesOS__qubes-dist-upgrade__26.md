# QubesOS/qubes-dist-upgrade#26

Build the LVM devices file only from devices R4.2 used [sec:mid]

Decision: left as is.

First paragraph names the attacker (sys-net), what it gets (dom0's LVM trusting a disk it writes, so it can stop dom0 from starting or creating qubes), the precondition (in-place upgrade from R4.2 with ephemeral volatile volumes; file-backed pools checked by hand) and ties it to QSB-078; the nested-lab test follows.
