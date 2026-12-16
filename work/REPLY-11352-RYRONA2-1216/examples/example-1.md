> I continue to think that qvm-clone should not duplicate the IP address: this is unexpected behavior.

I don't think it's unexpected. Clone is supposed to make a copy of a qube, not "almost copy, except this and that". And yes, there are cases where a clone needs some "post-processing" to be usable at the same time, for example when they involve (PCI or other) devices, or (as seen here) manually set IP addresses.
