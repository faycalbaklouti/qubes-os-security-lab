# QubesOS/qubes-issues#11406

installer: default boot entry runs /ks.cfg and unsigned driver updates from any OEMDRV-labelled volume [sec:mid]

Decision: left as is.

Lead already says any qube can set the OEMDRV label on a block device attached to it, and that a drive left connected during a (re)install runs code as root in the installer and the new dom0, shown with %pre. marmarek answered the body (closed, then reopened: 'we can disable OEMDRV as an extra hardening'), so it is not edited.
