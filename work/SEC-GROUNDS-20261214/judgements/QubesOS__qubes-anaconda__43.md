# QubesOS/qubes-anaconda#43

dracut: do not autoload kickstart or drivers from OEMDRV [sec:mid]

Decision: left as is.

Second paragraph says any qube can set the OEMDRV label on a block device attached to it, and that a drive left connected during a (re)install runs /ks.cfg as root (%pre, %post in the new dom0) with nothing on screen; the official-ISO KVM runs follow. Note: marmarek called the OEMDRV removal 'extra hardening' on qubes-issues#11406.
